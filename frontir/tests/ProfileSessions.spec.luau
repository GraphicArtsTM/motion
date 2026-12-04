--!strict
-- Сессии профилей (GDD §11.2, правка по аудиту): ложный успех сохранения, покупки только после записи, гонка
-- «вышел, пока профиль грузился». Хранилище — подделка DataStore (копия при чтении и записи, как сериализация).
local T = require("./lib/TestKit")
local Config = require("../src/shared/Config")
local Profile = require("../src/shared/Profile")
local ProfileSessions = require("../src/shared/ProfileSessions")

type Fake = {
	records: { [string]: any },
	calls: number,
	fail: boolean,
	yieldOnUpdate: boolean,
	before: (() -> ())?, -- до transform (другой сервер или игрок успели что-то сделать)
	tick: (() -> ())?, -- перед каждым запросом (живая чужая сессия обновляет блокировку)
	failNext: number, -- столько следующих запросов — ошибка DataStore
	store: ProfileSessions.Store,
}

local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end

local function fake(): Fake
	local f: Fake = {} :: any
	f.records = {}
	f.calls = 0
	f.fail = false
	f.yieldOnUpdate = false
	f.failNext = 0
	f.store = {
		update = function(key: string, transform: (old: any) -> any): (boolean, string?)
			f.calls += 1
			if f.yieldOnUpdate then
				coroutine.yield() -- запрос к DataStore «в пути»
			end
			local hook = f.before
			if hook ~= nil then
				f.before = nil
				hook()
			end
			local tick = f.tick
			if tick ~= nil then
				tick()
			end
			if f.failNext > 0 then
				f.failNext -= 1
				return false, "DataStore error"
			end
			if f.fail then
				return false, "DataStore error"
			end
			local result = transform(copy(f.records[key]))
			if result ~= nil then
				f.records[key] = copy(result)
			end
			return true, nil
		end,
	}
	return f
end

local clock = 1000
local yieldWaits = false -- ожидание уступает ход (только внутри своих сопрограмм теста)
local function manager(f: Fake?, jobId: string?): ProfileSessions.Manager
	return ProfileSessions.new({
		store = if f ~= nil then f.store else nil,
		jobId = jobId or "A",
		now = function(): number
			return clock
		end,
		wait = function(sec: number)
			clock += sec
			if yieldWaits then
				coroutine.yield()
			end
		end,
	})
end

local KEY = ProfileSessions.key(1)

local function grantMedals(n: number): (Profile.Data) -> boolean
	return function(d: Profile.Data): boolean
		d.medals += n
		return true
	end
end

T.describe("Сессии профилей: сохранение (правка по аудиту)", function()
	T.it(
		"загрузка берёт блокировку, сохранение пишет данные и продлевает её",
		function()
			local f = fake()
			local m = manager(f)
			local s = m.load(1)
			T.expect(s.saving).toBe(true)
			T.expect(f.records[KEY].lock.jobId).toBe("A")
			s.data.medals = 77
			T.expect(m.save(1)).toBe(true)
			T.expect(f.records[KEY].data.medals).toBe(77)
		end
	)

	T.it(
		"блокировку забрал другой сервер — сохранение НЕ успех, чужие данные целы, автосохранение молчит",
		function()
			local f = fake()
			local m = manager(f)
			local s = m.load(1)
			f.records[KEY].lock = { jobId = "B", at = clock }
			f.records[KEY].data.medals = 5 -- данные сервера B
			s.data.medals = 999
			T.expect(m.save(1)).toBe(false)
			T.expect(s.saving).toBe(false)
			T.expect(f.records[KEY].data.medals).toBe(5)
			local calls = f.calls
			m.autosave()
			T.expect(f.calls).toBe(calls)
		end
	)

	T.it("ошибка DataStore — сохранение не успех", function()
		local f = fake()
		local m = manager(f)
		m.load(1)
		f.fail = true
		T.expect(m.save(1)).toBe(false)
	end)

	T.it("снятая (nil) блокировка — тоже не наша: не пишем", function()
		local f = fake()
		local m = manager(f)
		m.load(1)
		f.records[KEY].lock = nil
		T.expect(m.save(1)).toBe(false)
	end)

	T.it(
		"чужая живая блокировка — профиль только в памяти; старая — забираем",
		function()
			local f = fake()
			f.records[KEY] = { data = Profile.new(), lock = { jobId = "B", at = clock } }
			f.tick = function()
				f.records[KEY].lock.at = clock -- сервер B жив: блокировка обновляется
			end
			local m = manager(f)
			local s = m.load(1)
			T.expect(s.saving).toBe(false)
			T.expect(f.records[KEY].lock.jobId).toBe("B")
			local g = fake()
			g.records[KEY] =
				{ data = Profile.new(), lock = { jobId = "B", at = clock - Config.Profile.LockStaleSec - 1 } }
			T.expect(manager(g).load(1).saving).toBe(true)
			T.expect(g.records[KEY].lock.jobId).toBe("A")
		end
	)
end)

T.describe(
	"Сессии профилей: выход во время загрузки (правка по аудиту)",
	function()
		T.it(
			"вышел, пока грузился: блокировка снята, сессии нет, автосохранение не продлевает",
			function()
				local f = fake()
				local m = manager(f)
				f.before = function()
					m.release(1) -- PlayerRemoving пришёл, пока UpdateAsync в пути
				end
				local s = m.load(1)
				T.expect(s.released).toBe(true)
				T.expect(m.get(1)).toBe(nil)
				T.expect(m.loading(1)).toBe(false)
				T.expect(f.records[KEY].lock).toBe(nil)
				local calls = f.calls
				m.autosave()
				T.expect(f.calls).toBe(calls)
			end
		)

		T.it(
			"вернулся до конца загрузки — та же загрузка, сессия одна и с блокировкой",
			function()
				local f = fake()
				f.yieldOnUpdate = true
				yieldWaits = true
				local m = manager(f)
				local first: ProfileSessions.Session? = nil
				local co1 = coroutine.create(function()
					first = m.load(1)
				end)
				coroutine.resume(co1) -- запрос в пути
				m.release(1) -- вышел
				local second: ProfileSessions.Session? = nil
				local co2 = coroutine.create(function()
					second = m.load(1) -- и вернулся
				end)
				coroutine.resume(co2) -- ждёт первую загрузку
				f.yieldOnUpdate = false
				coroutine.resume(co1)
				coroutine.resume(co2)
				yieldWaits = false
				T.expect(first ~= nil and first == second).toBe(true)
				T.expect(m.get(1) == first).toBe(true)
				T.expect(f.records[KEY].lock.jobId).toBe("A")
				T.expect((first :: ProfileSessions.Session).released).toBe(false)
			end
		)

		T.it(
			"выход: сессия убрана сразу, блокировка снята; закрытие сервера снимает все",
			function()
				local f = fake()
				local m = manager(f)
				m.load(1)
				m.load(2)
				m.release(1)
				T.expect(m.get(1)).toBe(nil)
				T.expect(f.records[KEY].lock).toBe(nil)
				m.closeAll()
				T.expect(m.get(2)).toBe(nil)
				T.expect(f.records[ProfileSessions.key(2)].lock).toBe(nil)
			end
		)
	end
)

T.describe(
	"Покупки: «куплено» только после записи (правка по аудиту)",
	function()
		T.it("запись прошла — granted, начисление уже в хранилище", function()
			local f = fake()
			local m = manager(f)
			m.load(1)
			T.expect(m.grant(1, grantMedals(10), false)).toBe("granted")
			T.expect(f.records[KEY].data.medals).toBe(10)
		end)

		T.it(
			"профиль только в памяти — retry и ничего не начислено; в Studio можно",
			function()
				local f = fake()
				f.records[KEY] = { data = Profile.new(), lock = { jobId = "B", at = clock } }
				f.tick = function()
					f.records[KEY].lock.at = clock
				end
				local m = manager(f)
				local s = m.load(1)
				local called = false
				T.expect(m.grant(1, function(_d: Profile.Data): boolean
					called = true
					return true
				end, false)).toBe("retry")
				T.expect(called).toBe(false)
				T.expect(m.grant(1, grantMedals(3), true)).toBe("granted")
				T.expect(s.data.medals).toBe(3)
				T.expect(manager(nil).grant(1, grantMedals(1), false)).toBe("retry") -- профиля нет
			end
		)

		T.it(
			"запись не прошла или блокировку забрали — retry (Roblox повторит)",
			function()
				local f = fake()
				local m = manager(f)
				m.load(1)
				f.fail = true
				T.expect(m.grant(1, grantMedals(1), false)).toBe("retry")
				f.fail = false
				f.records[KEY].lock = { jobId = "B", at = clock }
				T.expect(m.grant(1, grantMedals(1), false)).toBe("retry")
			end
		)

		T.it(
			"повтор той же покупки после сбоя записи не задваивает (PurchaseId)",
			function()
				local f = fake()
				local m = manager(f)
				m.load(1)
				local function buy(d: Profile.Data): boolean
					return Profile.grantProduct(d, "unlock", "All", "p-1", clock)
				end
				f.fail = true
				T.expect(m.grant(1, buy, false)).toBe("retry")
				f.fail = false
				T.expect(m.grant(1, buy, false)).toBe("granted")
				local purchases = f.records[KEY].data.purchases
				local n = 0
				for _, id in purchases do
					if id == "p-1" then
						n += 1
					end
				end
				T.expect(n).toBe(1)
			end
		)
	end
)

T.describe(
	"Сессии профилей: гонки входа и выхода (правка по аудиту 2)",
	function()
		T.it(
			"ушёл раньше, чем загрузка встала в очередь (release её не видел) — блокировка снята, сессии нет",
			function()
				local f = fake()
				local m = manager(f)
				m.release(1) -- PlayerRemoving пришёл первым: загрузки ещё нет, снимать нечего
				local s = m.load(1, function(): boolean
					return false -- игрока на сервере уже нет
				end)
				T.expect(s.released).toBe(true)
				T.expect(m.get(1)).toBe(nil)
				T.expect(m.loading(1)).toBe(false)
				T.expect(f.records[KEY].lock).toBe(nil) -- автосохранение не будет держать блокировку до конца сервера
				local calls = f.calls
				m.autosave()
				T.expect(f.calls).toBe(calls)
			end
		)

		T.it("игрок здесь — сессия как обычно", function()
			local f = fake()
			local m = manager(f)
			local s = m.load(1, function(): boolean
				return true
			end)
			T.expect(s.released).toBe(false)
			T.expect(m.get(1) == s).toBe(true)
			T.expect(f.records[KEY].lock.token).toBe(s.token)
		end)

		T.it("у каждого захвата свой токен, и он — в блокировке", function()
			local f = fake()
			local m = manager(f)
			local a = m.load(1)
			local tokenA = a.token
			m.release(1)
			local b = m.load(1)
			T.expect(tokenA ~= b.token).toBe(true)
			T.expect(f.records[KEY].lock.jobId).toBe("A")
			T.expect(f.records[KEY].lock.token).toBe(b.token)
		end)

		T.it(
			"запоздавшее автосохранение старой сессии не перезаписывает новую сессию того же игрока",
			function()
				local f = fake()
				local m = manager(f)
				local old = m.load(1)
				old.data.medals = 10
				f.yieldOnUpdate = true
				local co = coroutine.create(function()
					m.autosave() -- запрос старой сессии ушёл в DataStore и «завис»
				end)
				coroutine.resume(co)
				f.yieldOnUpdate = false
				m.release(1) -- вышел: блокировка снята (данные 10 записаны)
				local new = m.load(1) -- вернулся на этот же сервер: тот же jobId, новый токен
				new.data.medals = 50
				T.expect(m.save(1)).toBe(true)
				old.data.medals = 999 -- старые данные в памяти (старая сессия больше не своя)
				coroutine.resume(co) -- старый запрос всё-таки выполнился
				T.expect(f.records[KEY].data.medals).toBe(50)
				T.expect(f.records[KEY].lock.token).toBe(new.token)
				T.expect(m.get(1) == new).toBe(true)
			end
		)

		T.it(
			"запоздавшее снятие блокировки старой сессией не снимает блокировку новой",
			function()
				local f = fake()
				local m = manager(f)
				local new = m.load(1)
				local record =
					ProfileSessions.write(f.records[KEY], "A", "старый-токен", Profile.new(), true, clock)
				T.expect(record).toBe(nil) -- не наша блокировка: запись отменена
				T.expect(ProfileSessions.isOurs(f.records[KEY].lock, "A", new.token)).toBe(true)
				T.expect(ProfileSessions.isOurs(f.records[KEY].lock, "A", "старый-токен")).toBe(false)
				T.expect(ProfileSessions.isOurs(f.records[KEY].lock, "B", new.token)).toBe(false)
			end
		)

		T.it(
			"блокировка этого же сервера с чужим токеном (след прошлой сессии) — забираем; чужого сервера — нет",
			function()
				local f = fake()
				f.records[KEY] = { data = Profile.new(), lock = { jobId = "A", token = "прошлый", at = clock } }
				local s = manager(f).load(1)
				T.expect(s.saving).toBe(true)
				T.expect(f.records[KEY].lock.token).toBe(s.token)
				local g = fake()
				g.records[KEY] = { data = Profile.new(), lock = { jobId = "B", token = "чужой", at = clock } }
				g.tick = function()
					g.records[KEY].lock.at = clock
				end
				T.expect(manager(g).load(1).saving).toBe(false)
				T.expect(g.records[KEY].lock.token).toBe("чужой")
			end
		)
	end
)

T.describe(
	"Сессии профилей: сбой записи при выходе (живой тест 04.12.2026)",
	function()
		T.it(
			"снятие блокировки сорвалось — повтор: награда записана, блокировка снята",
			function()
				local f = fake()
				local m = manager(f)
				local s = m.load(1)
				f.failNext = 1 -- запись после матча сорвалась
				s.data.medals = 120
				T.expect(m.save(1)).toBe(false)
				f.failNext = 2 -- и первые две попытки при выходе
				m.release(1)
				T.expect(f.records[KEY].lock).toBe(nil)
				T.expect(f.records[KEY].data.medals).toBe(120)
			end
		)

		T.it(
			"не снялась совсем — повтор при автосохранении; тот же сервер — данные переходят в новый вход",
			function()
				local f = fake()
				local m = manager(f)
				local s = m.load(1)
				s.data.medals = 50
				f.failNext = Config.Profile.ReleaseRetries
				m.release(1)
				T.expect(f.records[KEY].lock ~= nil).toBe(true)
				T.expect(f.records[KEY].data.medals).toBe(0)
				m.autosave()
				T.expect(f.records[KEY].lock).toBe(nil)
				T.expect(f.records[KEY].data.medals).toBe(50)
				-- Вернулся на этот же сервер, пока блокировка висит: новые данные не теряются.
				local s2 = m.load(1)
				s2.data.medals = 70
				f.failNext = Config.Profile.ReleaseRetries
				m.release(1)
				local s3 = m.load(1)
				T.expect(s3.saving).toBe(true)
				T.expect(s3.data.medals).toBe(70)
				T.expect(f.records[KEY].data.medals).toBe(70)
			end
		)

		T.it(
			"другой сервер: блокировка не обновляется — забираем за LockStealSec, профиль настоящий",
			function()
				local f = fake()
				local a = manager(f, "A")
				local s = a.load(1)
				s.data.medals = 300
				s.data.xp = 900
				T.expect(a.save(1)).toBe(true)
				f.failNext = Config.Profile.ReleaseRetries
				a.release(1) -- выход сорвался целиком: блокировка A висит
				local start = clock
				local b = manager(f, "B").load(1)
				T.expect(b.saving).toBe(true)
				T.expect(b.data.medals).toBe(300)
				T.expect(b.data.xp).toBe(900)
				T.expect(clock - start <= Config.Profile.LockStealSec + Config.Profile.LockRetrySec).toBe(true)
				T.expect(f.records[KEY].lock.jobId).toBe("B")
				-- Старый сервер больше не пишет: его повтор не трогает данные B.
				b.data.medals = 301
				a.autosave()
				T.expect(f.records[KEY].lock.jobId).toBe("B")
			end
		)

		T.it(
			"пульс блокировки чаще порога, ожидание входа дольше порога (живой тест 2)",
			function()
				local cfg = Config.Profile
				T.expect(cfg.LockStealSec > 3 * cfg.AutosaveSec).toBe(true)
				T.expect(cfg.LockRetries * cfg.LockRetrySec > cfg.LockStealSec + cfg.LockRetrySec).toBe(true)
			end
		)

		T.it(
			"живая сессия с автосохранением не забирается — её свежая награда доходит до нового сервера",
			function()
				local f = fake()
				local a = manager(f, "A")
				local s = a.load(1)
				s.data.medals = 10
				T.expect(a.save(1)).toBe(true)
				s.data.medals = 500 -- свежая награда: ещё не записана
				local cfg = Config.Profile
				local nextBeat = clock + cfg.AutosaveSec
				local leaveAt = clock + cfg.LockStealSec + 5 -- игрок держится на A дольше порога
				local busy = false
				f.tick = function()
					if busy then
						return
					end
					busy = true
					if clock >= leaveAt and a.get(1) ~= nil then
						a.release(1)
					elseif clock >= nextBeat then
						nextBeat = clock + cfg.AutosaveSec
						a.autosave() -- живая сессия: пульс блокировки
					end
					busy = false
				end
				local b = manager(f, "B").load(1)
				f.tick = nil
				T.expect(b.saving).toBe(true)
				T.expect(b.data.medals).toBe(500)
				T.expect(f.records[KEY].lock.jobId).toBe("B")
			end
		)
	end
)

T.describe("Буст после повтора чека (живой тест 04.12.2026)", function()
	T.it(
		"первая запись сорвалась — повтор применяет буст сразу, один раз",
		function()
			local Shop = require("../src/shared/Shop")
			local f = fake()
			local m = manager(f)
			local s = m.load(1)
			local delivery = Shop.delivery()
			local applied = 0
			local function receipt(): ProfileSessions.Grant
				local r: ProfileSessions.Grant = m.grant(1, function(d: Profile.Data): boolean
					local fresh = not Profile.hasPurchase(d, "p-mob")
					local ok = Profile.grantProduct(d, "boost", "Mobilize", "p-mob", clock)
					delivery.granted("p-mob", fresh and ok)
					return ok
				end, false)
				if r == "granted" and delivery.confirm("p-mob") then
					applied += 1
				end
				return r
			end
			f.failNext = 1
			T.expect(receipt()).toBe("retry")
			T.expect(applied).toBe(0)
			T.expect(receipt()).toBe("granted")
			T.expect(applied).toBe(1) -- в бою — сразу, а не в запас
			T.expect(s.data.stock.Mobilize).toBe(1)
			T.expect(receipt()).toBe("granted")
			T.expect(applied).toBe(1)
		end
	)
end)
