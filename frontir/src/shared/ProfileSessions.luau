--!strict
--[[
	ProfileSessions — сессии профилей с блокировкой (GDD §11.2, правка по аудиту). Чистый модуль: хранилище, время,
	ожидание и id сервера подставляются (в игре — DataStore, os.time, task.wait, game.JobId; в тестах — подделки).

	Запись по ключу "u<UserId>": { data = Profile.Data, lock = { jobId, token, at } }.
	- Токен (правка по аудиту 2): у каждого захвата профиля — свой (`newToken`). Пишет только сессия, у которой
	  совпали и jobId, и токен: запоздавший запрос старой сессии того же игрока на том же сервере (вышел и вернулся)
	  не перезапишет данные новой и не снимет её блокировку.
	- «Игрок ещё здесь» (`load(userId, isHere)`): проверка сразу после захвата, до регистрации сессии и без уступки
	  хода между ними. Игрок ушёл раньше, чем загрузка встала в очередь (release её не видел), — блокировку снимаем,
	  сессию не создаём.
	- Загрузка (`claim`): чужая живая блокировка (моложе LockStaleSec) — не пишем и пробуем снова через LockRetrySec
	  (до LockRetries раз); старая — забираем. Не вышло — профиль только в памяти (`saving = false`).
	- Сохранение (`write`) — только если блокировка наша. Иначе запись отменена, и это НЕ успех: сессия перестаёт
	  писать (её забрал другой сервер).
	- Игрок вышел, пока профиль грузился, — загрузка сразу снимает взятую блокировку и сессию не создаёт; вернулся до
	  конца загрузки — ждёт ту же загрузку (и идущее снятие блокировки).
	- Покупка (`grant`): «куплено» — только после записи в хранилище; профиль только в памяти — товар не начисляем.
	- Живой тест 04.12.2026: снятие блокировки сорвалось — до ReleaseRetries попыток с растущей паузой; не вышло —
	  сессия «неснятая» (`unreleased`): пробуем при автосохранении и закрытии, а вернулся на этот же сервер — её данные
	  (новее хранилища) переходят в новый захват. Чужая блокировка не менялась (`sameLock`) LockStealSec, пока ждём, —
	  её сессия уже не пишет: забираем (`claim(..., steal)`), а не отдаём пустой профиль только в памяти.
	- Живой тест 2: живая сессия обновляет блокировку каждым автосохранением (AutosaveSec — пульс), порог
	  LockStealSec больше трёх пульсов — живую сессию не забираем, её свежая награда доходит до следующего сервера.
]]

local Config = require("./Config")
local Profile = require("./Profile")

-- Хранилище: update — как DataStore:UpdateAsync (transform может вызываться несколько раз; nil — не писать).
-- Возвращает ok (без ошибки) и текст ошибки.
export type Store = {
	update: (key: string, transform: (old: any) -> any) -> (boolean, string?),
}

export type Deps = {
	store: Store?, -- nil — хранилища нет (Studio без доступа к API)
	jobId: string,
	newToken: (() -> string)?, -- уникальный токен захвата (в игре — GUID); nil — jobId#счётчик
	now: () -> number,
	wait: (sec: number) -> (),
	warn: ((...any) -> ())?,
}

export type Session = {
	userId: number,
	data: Profile.Data,
	saving: boolean, -- false — только в памяти (или блокировку забрал другой сервер)
	released: boolean,
	token: string, -- токен захвата: пишем, только если блокировка с ним
}

export type Grant = "granted" | "retry"

export type Manager = {
	-- isHere — игрок ещё на сервере (проверяется после захвата); nil — не проверять.
	load: (userId: number, isHere: (() -> boolean)?) -> Session,
	get: (userId: number) -> Session?,
	save: (userId: number) -> boolean,
	release: (userId: number) -> (),
	-- Начислить покупку: apply меняет данные (false — не вышло). allowMemory — можно и без хранилища (Studio).
	grant: (userId: number, apply: (data: Profile.Data) -> boolean, allowMemory: boolean) -> Grant,
	autosave: () -> (),
	closeAll: () -> (),
	loading: (userId: number) -> boolean,
}

local ProfileSessions = {}

function ProfileSessions.key(userId: number): string
	return "u" .. tostring(userId)
end

-- Блокировка этой сессии: тот же сервер И тот же захват (токен).
function ProfileSessions.isOurs(lock: any, jobId: string, token: string): boolean
	return type(lock) == "table" and lock.jobId == jobId and lock.token == token
end

-- Та же блокировка: сервер, токен и время записи не менялись.
function ProfileSessions.sameLock(a: any, b: any): boolean
	return type(a) == "table" and type(b) == "table" and a.jobId == b.jobId and a.token == b.token and a.at == b.at
end

-- Забрать блокировку: новая запись и данные; nil — чужая живая сессия (ничего не пишем). Блокировка этого же
-- сервера с другим токеном — след прошлой сессии игрока здесь (менеджер держит одну сессию на игрока) — забираем.
-- steal — чужая блокировка, которая не менялась LockStealSec (сессия не пишет): если она всё та же — забираем.
function ProfileSessions.claim(old: any, jobId: string, token: string, now: number, steal: any?): (any, Profile.Data?)
	local record = if type(old) == "table" then old else {}
	local lock = record.lock
	if
		type(lock) == "table"
		and lock.jobId ~= jobId
		and type(lock.at) == "number"
		and now - lock.at < Config.Profile.LockStaleSec
		and not ProfileSessions.sameLock(lock, steal)
	then
		return nil, nil
	end
	local data = Profile.migrate(record.data)
	record.data = data
	record.lock = { jobId = jobId, token = token, at = now }
	return record, data
end

-- Записать данные: новая запись; nil — блокировка не наша (сессию забрали — не затираем).
function ProfileSessions.write(
	old: any,
	jobId: string,
	token: string,
	data: Profile.Data,
	release: boolean,
	now: number
): any
	local record = if type(old) == "table" then old else {}
	if not ProfileSessions.isOurs(record.lock, jobId, token) then
		return nil
	end
	record.data = data
	record.lock = if release then nil else { jobId = jobId, token = token, at = now }
	return record
end

type Pending = { cancelled: boolean, done: boolean }

function ProfileSessions.new(deps: Deps): Manager
	local cfg = Config.Profile
	local sessions: { [number]: Session } = {}
	local pending: { [number]: Pending } = {}
	local releasing: { [number]: boolean } = {}
	local unreleased: { [number]: Session } = {} -- снятие блокировки сорвалось: данные новее хранилища
	local closing = false
	local tokens = 0
	local function newToken(): string
		local make = deps.newToken
		if make ~= nil then
			return make()
		end
		tokens += 1
		return deps.jobId .. "#" .. tostring(tokens)
	end
	local function say(...: any)
		local w = deps.warn
		if w ~= nil then
			w(...)
		end
	end

	-- Записать сессию; true — только если запись правда ушла в хранилище.
	local function writeOut(session: Session, release: boolean): boolean
		local store = deps.store
		if store == nil or not session.saving then
			return false
		end
		local written = false
		local ok, err = store.update(ProfileSessions.key(session.userId), function(old: any): any
			local record = ProfileSessions.write(old, deps.jobId, session.token, session.data, release, deps.now())
			written = record ~= nil -- transform может вызываться повторно: итог — по последнему вызову
			return record
		end)
		if not ok then
			say("[Frontir] не удалось сохранить профиль", session.userId, err)
			return false
		end
		if not written then
			-- Блокировку забрал другой сервер: дальше не пишем, чтобы не затереть его данные.
			session.saving = false
			say(
				"[Frontir] блокировка профиля потеряна — сохранение остановлено",
				session.userId
			)
			return false
		end
		return true
	end

	-- Снять блокировку с повторами; не вышло (а блокировка ещё наша) — сессия в `unreleased`.
	local function releaseOut(session: Session): boolean
		for attempt = 1, cfg.ReleaseRetries do
			if writeOut(session, true) then
				unreleased[session.userId] = nil
				return true
			end
			if not session.saving then
				unreleased[session.userId] = nil -- блокировку забрали: писать больше нечего
				return false
			end
			if attempt < cfg.ReleaseRetries then
				deps.wait(cfg.ReleaseRetrySec * attempt)
			end
		end
		unreleased[session.userId] = session
		say(
			"[Frontir] блокировка профиля не снята — повторим позже",
			session.userId
		)
		return false
	end

	-- Одна попытка забрать блокировку: данные или nil и причина ("locked" — чужая живая сессия) и что за блокировка.
	-- carry — неснятая сессия этого сервера: если блокировка всё ещё её, её данные новее хранилища.
	local function tryLock(userId: number, token: string, steal: any?, carry: Session?): (Profile.Data?, string?, any)
		local store = deps.store
		if store == nil then
			return nil, "noStore", nil
		end
		local data: Profile.Data? = nil
		local busy = false
		local seen: any = nil
		local ok, err = store.update(ProfileSessions.key(userId), function(old: any): any
			local lock = if type(old) == "table" then old.lock else nil
			seen = if type(lock) == "table" then { jobId = lock.jobId, token = lock.token, at = lock.at } else nil
			local fromCarry = carry ~= nil and ProfileSessions.isOurs(lock, deps.jobId, carry.token)
			local record, d = ProfileSessions.claim(old, deps.jobId, token, deps.now(), steal)
			busy = record == nil
			if record ~= nil and fromCarry and carry ~= nil then
				record.data = carry.data
				d = carry.data
			end
			data = d
			return record
		end)
		if not ok then
			return nil, err or "error", nil
		end
		if busy then
			return nil, "locked", seen
		end
		return data, nil, nil
	end

	local function waitWhile(cond: () -> boolean)
		while cond() do
			deps.wait(cfg.WaitPollSec)
		end
	end

	local self: Manager
	self = {
		load = function(userId: number, isHere: (() -> boolean)?): Session
			-- Вернулся, пока снималась блокировка прошлого захода, — дождаться (иначе снятие сотрёт новую).
			waitWhile(function(): boolean
				return releasing[userId] == true
			end)
			local existing = sessions[userId]
			if existing ~= nil then
				return existing
			end
			local p = pending[userId]
			if p ~= nil then
				-- Вернулся до конца загрузки: та же загрузка, только уже не отменённая.
				p.cancelled = false
				local job = p
				waitWhile(function(): boolean
					return not job.done
				end)
				local s = sessions[userId]
				if s ~= nil then
					return s
				end
				if closing then
					return { userId = userId, data = Profile.new(), saving = false, released = true, token = "" }
				end
				-- Та загрузка успела отмениться и снять блокировку — загрузить заново.
				return self.load(userId, isHere)
			end
			local mine: Pending = { cancelled = false, done = false }
			pending[userId] = mine
			local token = newToken() -- свой на каждый захват
			local data: Profile.Data? = nil
			local carry = unreleased[userId]
			local seen: any = nil -- чужая блокировка, какой её увидели впервые
			local seenAt = 0
			local steal: any = nil
			local attempt = 0
			while true do
				attempt += 1
				if mine.cancelled or closing then
					break
				end
				local d, why, lock = tryLock(userId, token, steal, carry)
				if d ~= nil then
					data = d
					if carry ~= nil and unreleased[userId] == carry then
						unreleased[userId] = nil -- её данные — уже в новом захвате
						carry.saving = false
					end
					break
				end
				if why ~= "locked" then
					break
				end
				if steal == nil and ProfileSessions.sameLock(seen, lock) then
					if deps.now() - seenAt >= cfg.LockStealSec then
						steal = seen -- не менялась, пока ждали: её сессия не пишет — забрать сразу
						say(
							"[Frontir] блокировка профиля не обновлялась — забираем",
							userId
						)
						continue
					end
				elseif not ProfileSessions.sameLock(seen, lock) then
					seen, seenAt, steal = lock, deps.now(), nil
				end
				if attempt >= cfg.LockRetries then
					break
				end
				deps.wait(cfg.LockRetrySec)
			end
			local session: Session = {
				userId = userId,
				data = data or Profile.new(),
				saving = data ~= nil,
				released = false,
				token = token,
			}
			-- Игрок ушёл раньше, чем загрузка встала в очередь (release её не видел), — та же отмена. Между этой
			-- проверкой и регистрацией сессии ход не уступается: уйдёт позже — release найдёт сессию.
			if not mine.cancelled and isHere ~= nil and not isHere() then
				mine.cancelled = true
			end
			if mine.cancelled or closing then
				-- Игрок ушёл (или сервер закрывается), пока грузили: блокировку снять, сессию не создавать.
				session.released = true
				releasing[userId] = true
				pending[userId] = nil
				mine.done = true
				releaseOut(session)
				releasing[userId] = nil
				return session
			end
			sessions[userId] = session
			pending[userId] = nil
			mine.done = true
			return session
		end,
		get = function(userId: number): Session?
			return sessions[userId]
		end,
		save = function(userId: number): boolean
			local session = sessions[userId]
			return session ~= nil and writeOut(session, false)
		end,
		release = function(userId: number)
			local p = pending[userId]
			if p ~= nil then
				p.cancelled = true -- загрузка ещё идёт: снимет блокировку сама, когда закончит
			end
			local session = sessions[userId]
			if session == nil or session.released then
				return
			end
			session.released = true
			sessions[userId] = nil -- сначала убрать: автосохранение больше не трогает (и не продлевает блокировку)
			releasing[userId] = true
			releaseOut(session)
			releasing[userId] = nil
		end,
		grant = function(userId: number, apply: (data: Profile.Data) -> boolean, allowMemory: boolean): Grant
			local session = sessions[userId]
			if session == nil or session.released then
				return "retry"
			end
			if not session.saving and not allowMemory then
				return "retry" -- не сохранится — не начисляем: Roblox повторит, когда профиль будет записываться
			end
			if not apply(session.data) then
				return "retry"
			end
			if session.saving and not writeOut(session, false) then
				return "retry" -- начислено в памяти (по PurchaseId не задвоится), но не записано — повторить
			end
			return "granted"
		end,
		autosave = function()
			local list: { Session } = {}
			for _, s in sessions do
				table.insert(list, s)
			end
			for _, s in list do
				if not s.released then
					writeOut(s, false)
				end
			end
			-- Неснятые блокировки — ещё раз (данные новее хранилища).
			local stuck: { Session } = {}
			for _, s in unreleased do
				table.insert(stuck, s)
			end
			for _, s in stuck do
				if unreleased[s.userId] == s and (writeOut(s, true) or not s.saving) then
					unreleased[s.userId] = nil
				end
			end
		end,
		closeAll = function()
			closing = true
			for _, p in pending do
				p.cancelled = true
			end
			local ids: { number } = {}
			for userId in sessions do
				table.insert(ids, userId)
			end
			for _, userId in ids do
				self.release(userId)
			end
			for userId, s in unreleased do
				if writeOut(s, true) or not s.saving then
					unreleased[userId] = nil
				end
			end
			-- Незаконченные загрузки снимут свои блокировки сами — подождать их (не дольше CloseWaitSec).
			local waited = 0
			while next(pending) ~= nil and waited < cfg.CloseWaitSec do
				deps.wait(cfg.WaitPollSec)
				waited += cfg.WaitPollSec
			end
		end,
		loading = function(userId: number): boolean
			return pending[userId] ~= nil
		end,
	}
	return self
end

return table.freeze(ProfileSessions)
