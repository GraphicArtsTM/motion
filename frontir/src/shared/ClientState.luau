--!strict
--[[
	ClientState — что клиент знает о матче: копия владельцев клеток, державы, фаза, статистика.
	Собирается только из сообщений сервера (Net/Protocol + таблица info), поэтому у всех клиентов
	одинаковые границы (критерий этапа 2). Чистый модуль: тест прогоняет матч через сериализацию
	и сравнивает копию клиента с сеткой сервера побайтно.
]]

local Config = require("./Config")
local Fog = require("./Fog")
local Cosmetics = require("./Cosmetics")
local Modes = require("./Modes")
local Rails = require("./Rails")
local ServerSettings = require("./ServerSettings")
local Protocol = require("./Net/Protocol")
local Types = require("./Types")

export type NationInfo = {
	id: number,
	name: string,
	nameEn: string,
	colorIndex: number,
	capital: number?,
	isBot: boolean,
	botLevel: Types.BotLevel?, -- уровень бота (§9.1), метка в таблице лидеров
	personality: Types.BotPersonality?,
	commander: Types.CommanderId?, -- генерал (§6.15)
	alive: boolean,
	team: number?, -- команда («Команды», §5.1)
	hunt: number?, -- исходных столиц врагов держит («Охота на столицы»)
	huntLeft: number?, -- секунд до победы охотой (держит нужное число)
	cosmetic: Cosmetics.Public?, -- косметика и флаг игрока (§11.4); у ботов — nil
}

-- Режим матча (§5.1, этап 8а): голосование в лобби, против ботов, пауза и ×2.
export type ModeInfo = {
	mode: Types.ModeId, -- выбранный (до конца лобби — «Каждый сам за себя»)
	options: { Types.ModeId }, -- варианты голосования
	counts: { number }, -- голоса по вариантам
	myVote: Types.ModeId?,
	humans: number, -- игроков в матче (один — выбор сложности)
	solo: boolean,
	difficulty: Types.BotLevel?,
	paused: boolean,
	fast: boolean,
}

-- Таблица, которую сервер шлёт при смене фазы и состава держав.
export type Info = {
	kind: "info",
	phase: Types.Phase,
	phaseLeft: number, -- секунд до конца фазы выбора
	time: number, -- секунд с начала игры
	myNation: number?, -- держава этого игрока (nil — зритель)
	nations: { NationInfo },
	cities: { number }?, -- клетки городов (владелец — по сетке)
	buildings: { Types.Building }?, -- все здания и уровни городов (§6.9)
	matchId: number?, -- новый матч — клиент сбрасывает состояние
	targetNations: number?,
	timeLimit: number?, -- лимит времени матча, с
	result: Types.MatchResult?, -- итог (фаза Over)
	mode: ModeInfo?,
	mapId: string?, -- карта матча (§5.2): другая — клиент загружает её заново
	place: string?, -- §15л ч.3: роль сервера — "hub", "match" или "combined" (как раньше)
	demo: boolean?, -- §15л ч.7: идёт показательный бой ботов (матча ещё нет)
	mapVote: MapVoteInfo?, -- голосование за карту на экране итогов
	flood: { step: number, nextIn: number }?, -- «Потоп» (§5.3): ступень воды и секунд (часы матча) до следующей
	server: ServerInfo?, -- частный сервер (§5.4)
	invite: InviteInfo?, -- §15ъ: что вписать в приглашение друзьям (сервер матча)
	tutorialStep: number?, -- «Обучение» (§5.5): текущий шаг
	firstTarget: number?, -- §15ь Л5, Л7: выбранная первая цель (клетка ничьего города)
	firstOptions: { FirstOption }?, -- §15ь Л7: два варианта первого города
}

export type FirstOption = { cell: number, kind: "coast" | "inland" } -- §15ь Л7: у моря / в глубине суши

export type InviteInfo = { psid: string, code: string? } -- §15ъ: сервер матча и код своего матча
export type ServerInfo = { settings: ServerSettings.Settings, isOwner: boolean, code: string? } -- code — свой матч (§15л ч.4)

-- Профиль игрока (§11.2, этап 9а): сообщение profile от сервера.
export type ProfileInfo = {
	kind: "profile",
	level: number,
	xp: number, -- опыта внутри уровня
	need: number, -- до следующего уровня
	medals: number,
	tokens: number,
	matches: number,
	wins: number,
	stock: { [string]: number }, -- бусты в запасе
	passes: { [string]: boolean },
	premium: boolean,
	unlocked: { [string]: boolean }, -- открытые генералы
	tutorialDone: boolean?, -- §15ф Ф1
	tutorialAsked: boolean?, -- §15ь Л4: окно «пройти обучение?» уже было
	arsenal: { owned: { [string]: boolean }, loadout: string?, commander: string?, used: boolean }?, -- §15л ч.6; генерал — §15ф Ф1
	used: { [string]: boolean }, -- бусты, взятые в этом матче
	boosts: boolean, -- бусты в этом матче разрешены
	packs: { [string]: boolean }, -- какие наборы можно купить
	reward: { xp: number, medals: number, levels: number }?, -- итог последнего матча
	-- Этап 9б (§11.3)
	crates: number,
	pityLeft: number, -- через сколько ящиков гарантированный джекпот
	-- §15щ Щ1 / §15ю: «Путь командира» — забрано до уровня (бесплатная / премиум), премиум-дорога, бонусы после 100-го
	-- (заработано, забрано бесплатных / премиум, опыт к следующему). Старый сервер — только claimed.
	path: {
		claimed: number,
		premium: boolean?,
		paid: number?,
		bonusEarned: number?,
		bonus: number?,
		bonusPaid: number?,
		bonusXp: number?,
		bonusPer: number?,
	}?,
	unitUnlocks: { [string]: boolean }?,
	pathPasses: { [string]: boolean }?, -- §15я Я1: улучшения с «Пути» / купленные геймпассом
	ownedPasses: { [string]: boolean }?,
	xpBoostLeft: number?, -- §15я: секунд ускорителя опыта -- §15э Э1: открытая техника (Tanks / Artillery / AntiAir / Missile)
	weekly: {
		key: string?, -- набор этой недели (свой товар; живой тест 04.12.2026)
		offer: { stock: { [string]: number }, crates: number?, tokens: number, medals: number? },
		left: number,
		endsAt: number?, -- unix смены недели (живой отсчёт)
	},
	noPaidRandom: boolean?, -- сводная правка ч.4: в стране игрока ящики за Robux не продаются (PolicyService)
	dailyStreak: number,
	wardrobe: { owned: { [string]: boolean }, equipped: { [string]: string }, flag: Cosmetics.Flag }, -- §11.4
	-- §11.5: задания дня, жетон за все, секунд до новых заданий, рейтинг дуэлей.
	quests: { { kind: string, target: number, progress: number, done: boolean, medals: number, xp: number } },
	questsBonus: boolean,
	dayLeft: number,
	dayEndsAt: number?, -- unix смены дня UTC (живой тест 04.12.2026: отсчёт от времени сервера)
	elo: number,
	volume: { sfx: number, music: number }?, -- громкости (§13, этап 10б)
	hudDensity: string?, -- §15ъ Ч3: плотность интерфейса ("min" | "normal" | "full")
	autoNo: { [string]: boolean }?, -- §15ъ Ч3: автоответы «всегда нет» по виду предложения
}

-- Таблицы лидеров (§11.5).
export type LeaderEntry = { userId: number, name: string, value: number }
export type LeadersInfo = { weekly: { LeaderEntry }, duel: { LeaderEntry } }

-- §15л ч.3, §15ц Ц2: строка «Матчи» (Lobbies.Row): action — "join", "teams", "watch", "full", "new" или "busy";
-- id "" — сервера пары ещё нет (новое лобби), "here" — свой сервер («как раньше»).
export type ServerRow = {
	id: string,
	slot: number, -- номер пары плейлиста (0 — не из плейлиста)
	map: string,
	mode: string,
	phase: string,
	players: number,
	max: number,
	left: number,
	action: string,
}

export type MapVoteInfo = { options: { string }, counts: { number }, myVote: string? }

-- Договоры (§8.1) глазами клиента: сообщение diplo. Сроки — в секундах игрового времени от момента отправки.
export type DiploTreaty = {
	kind: Types.TreatyKind,
	a: number,
	b: number,
	left: number?,
	breakLeft: number?,
	trust: boolean?, -- §15у: союз с полным доверием
	age: number?, -- §15у: сколько игровых секунд длится договор (на момент сообщения)
}
export type DiploOffer = { kind: Types.OfferKind, from: number, to: number, province: number?, left: number }
export type DiploMessage = {
	kind: "diplo",
	treaties: { DiploTreaty },
	offers: { DiploOffer },
	traitors: { { id: number, left: number } },
	vassals: { { vassal: number, overlord: number, rebelLeft: number } },
	history: { { kind: string, a: number, b: number, minutes: number? } },
	-- §8.2: торговые соглашения, эмбарго (from → to), Совет держав
	trade: { { a: number, b: number } },
	embargoes: { { from: number, to: number } },
	council: DiploCouncil,
}

export type DiploCouncil = {
	vote: { options: { Types.Resolution }, left: number, tallies: { number } }?,
	active: { { kind: Types.Resolution, left: number, target: number? } },
	nextLeft: number,
}

-- Стабильность (§6.10, этап 7а): своя (средняя, провинции) и повстанцы на карте. Сроки — секунды игрового времени.
export type StabilityMessage = {
	kind: "stability",
	average: number, -- средняя стабильность своих провинций (по клеткам), целое
	lowCells: number, -- клеток с половинным доходом
	ids: { number }, -- свои провинции…
	values: { number }, -- …и их стабильность (целые)
	rebels: { number }, -- провинции повстанцев…
	rebelLeft: { number }, -- …и сколько им осталось
}

-- Технологии (§6.14, этап 7в-1): свои уровни веток и текущее исследование (осталось — игровые секунды).
export type TechMessage = {
	kind: "tech",
	levels: { Army: number, Economy: number, Fleet: number },
	research: { branch: Types.TechBranch, level: number, left: number, total: number }?,
}

-- Генерал (§6.15, этап 7в-2): свой генерал, до готовности способностей Q / E, действующие эффекты (игровые секунды).
export type CommanderMessage = {
	kind: "commander",
	commander: Types.CommanderId,
	left: { number },
	surge: number,
	reveal: number,
	triumph: number, -- §15й Й2: секунд «Триумфа» (игровых)
}

-- §15й Й1: задача матча игрока (left — игровые секунды до конца; nextIn — до новой, если задачи нет).
export type TaskInfo = {
	id: number,
	kind: string, -- "City" | "Land" | "Build" | "Front"
	cell: number,
	target: number,
	building: string,
	need: number,
	have: number,
	base: number,
	left: number,
	total: number,
	reward: number,
}
export type TaskMessage = {
	kind: "task",
	task: TaskInfo?,
	streak: number,
	nextIn: number,
	land: number, -- вся захватываемая суша карты (для «до N% суши»)
	stats: { cities: number, trophies: number, tasks: number, peak: number, warheads: number? }?, -- §15й Й5: счётчики матча
}

-- Мир (§6.16, §6.9, этап 7г): шторм, аукцион наёмников, ракеты в полёте, новые нефтяные поля, своя шахта.
-- Сроки — игровые секунды «осталось» на момент сообщения.
export type WorldMessage = {
	kind: "world",
	storm: { cell: number, radius: number, left: number }?,
	auction: { left: number, top: number, topId: number, minBid: number }?,
	missiles: { { cell: number, owner: number, left: number, radius: number?, warhead: string? } }, -- radius — по боеголовке (§15ж)
	oilExtra: { number },
	silo: boolean, -- у меня есть работающая шахта
	missileLeft: number, -- до готовности пуска
	intelLeft: number?, -- §15э Э1б: до следующей разведки (секунды игры)
	batteries: { { cell: number, ready: number, max: number } }?, -- заряды батарей ПВО (§15д ч.3, видны всем)
	fallout: { { cell: number, radius: number, left: number } }?, -- заражённые зоны (§15ж)
	doom: DoomInfo?, -- «часы судного дня» (§15з)
	pockets: { PocketInfo }?, -- котлы (§15х ч.8)
	sites: { SiteInfo }?, -- §15ч Ч5а: стройки
}

-- §15ч Ч5а: стройка — клетка, секунд игры до готовности (на момент cs.worldAt) и всего.
export type SiteInfo = { cell: number, left: number, total: number }

-- Котёл (§15х ч.8): чей, клетка в нём (от неё клиент находит кусок), клеток, секунд до сдачи (-1 — не сдаётся).
export type PocketInfo = { owner: number, cell: number, cells: number, left: number }

-- «Часы судного дня» (§15з): планка доли суши, номер волны (0 — ещё не начались), следующая планка и секунды
-- (часов матча) до неё / до начала, кто ниже планки и сколько секунд до распада.
export type DoomInfo = {
	bar: number,
	wave: number,
	nextBar: number?,
	nextIn: number?,
	marked: { { id: number, left: number } },
}

export type ApplyResult = "snapshot" | "delta" | "stats" | "forces" | "wars" | "ships" | "air" | "partial" | "ignored"

-- §15ч Ч1: железные дороги. cells — клетка дороги → 1 / 2 (рельсы, шпала через клетку) или 3 (мост);
-- nets — по державам: пути и станции главной сети (со столицей).
-- junctions — §15ч Ч3б: станция стыка → союзник.
-- water — §15ч Ч4: номера путей в paths, которые идут по реке (водные пути); sea — §15ч Ч6: морские линии.
export type RailNet = {
	paths: { { number } },
	water: { [number]: boolean },
	sea: { [number]: boolean },
	connected: { [number]: boolean },
	junctions: { [number]: number },
}
-- damaged — §15ч Ч3в: разрушенные мосты, клетка → когда починят (время матча, ClientState.matchTime).
export type RailsState = {
	nets: { [number]: RailNet },
	cells: { [number]: number },
	owner: { [number]: number },
	damaged: { [number]: number },
	damagedOwner: { [number]: number }, -- §15ч Ч5б: чей мост разрушен
	waterway: { [number]: number }, -- §15ч Ч4: клетка реки на водном пути → держава
	seaway: { [number]: number }, -- §15ч Ч6: клетка моря на морской линии → держава
}

-- §15ь Л3 «Отряд»: участники (лидер первым) и входящее приглашение.
export type PartyMember = { id: number, name: string, level: number }
export type PartyInfo = { leader: number, members: { PartyMember } }
export type PartyInviteInfo = { from: number, name: string, untilAt: number }

export type ClientState = {
	width: number,
	height: number,
	size: number,
	owners: buffer,
	hasSnapshot: boolean,
	snapshotTick: number,
	assembler: Protocol.Assembler,
	nations: { [number]: NationInfo },
	phase: Types.Phase,
	phaseEndsAt: number, -- по часам клиента
	timeAt: number, -- момент (часы клиента), когда пришло time
	time: number,
	myNation: number?,
	stats: Protocol.Stats?,
	cities: { number },
	myForces: Protocol.MyForces?, -- свои войска (только у игрока с державой)
	wars: Protocol.WarsMessage, -- войны и запреты после мира (§6.7а)
	buildings: { [number]: Types.Building }, -- клетка → здание (владелец — по сетке)
	rails: RailsState, -- §15ч Ч1: железные дороги держав
	warsAt: number, -- когда пришли wars (часы клиента; для обратных отсчётов)
	bytes: number, -- принято байт с начала (для F3: байт/с)
	matchId: number,
	targetNations: number,
	timeLimit: number,
	result: Types.MatchResult?,
	diplo: DiploMessage, -- договоры (§8.1)
	diploAt: number, -- когда пришло diplo (часы клиента; для обратных отсчётов)
	-- Туман (§6.11, этап 7а): обзор, последний увиденный владелец; fogOff — «Туман выкл» панели разработчика.
	fog: Fog.FogState,
	fogOff: boolean,
	stability: StabilityMessage, -- своя стабильность и повстанцы (§6.10)
	ships: Protocol.ShipsMessage, -- корабли в обзоре, заблокированные порты, своя очередь (§6.12)
	shipsAt: number, -- когда пришли ships (часы клиента; для плавного движения)
	air: Protocol.AirMessage, -- самолёты в обзоре, выведенные из строя здания, своя очередь (§6.13)
	airAt: number,
	rebelSet: { [number]: boolean }, -- провинции повстанцев (из stability)
	-- §15ъ: выжженная авиаударом земля (из событий scorched): круг, кто может занять, до какого os.clock.
	scorchZones: { { cell: number, radius: number, owner: number, untilAt: number } },
	tech: TechMessage, -- свои технологии (§6.14)
	commander: CommanderMessage, -- свой генерал и способности (§6.15)
	commanderAt: number, -- когда пришло commander (часы клиента; для обратных отсчётов)
	task: TaskMessage?, -- §15й Й1: задача матча (nil — ещё не приходила)
	taskAt: number,
	world: WorldMessage, -- события и ракеты (§6.16, §6.9)
	worldAt: number,
	mode: ModeInfo, -- режим (§5.1)
	mapVote: MapVoteInfo?, -- голосование за карту (§5.2)
	flood: { step: number, nextIn: number }?, -- «Потоп» (§5.3)
	floodAt: number, -- когда пришла ступень (часы клиента)
	server: ServerInfo?, -- частный сервер (§5.4): настройки и владелец ли я
	invite: InviteInfo?, -- §15ъ: приглашение друзей в этот матч (nil — нельзя: хаб, «одному»)
	place: string, -- §15л ч.3: роль сервера ("hub", "match", "combined")
	demo: boolean, -- §15л ч.7: за меню — показательный бой
	servers: { ServerRow }, -- хаб: серверы матча
	party: PartyInfo?, -- §15ь Л3: отряд (nil — не в отряде)
	partyInvite: PartyInviteInfo?, -- §15ь Л3: зовут в отряд
	serversAt: number, -- когда пришёл список (часы клиента; для отсчётов)
	travel: string?, -- переход в другое место: "going", "failed" или nil
	travelReason: string?, -- почему не вышло ("badCode" — нет такого кода)
	travelAt: number,
	profile: ProfileInfo?, -- профиль (§11.2)
	tutorialStep: number?, -- «Обучение» (§5.5)
	firstTarget: number?, -- §15ь Л5, Л7: выбранная первая цель
	firstOptions: { FirstOption }, -- §15ь Л7: варианты первого города (пусто — нет)
	leaders: LeadersInfo?, -- таблицы лидеров (§11.5)
	rules: Modes.Rules,
	speed: number, -- темп игрового времени: Match.Speed × режим («Блиц» — ×2)
}

local ClientState = {}

-- §15л ч.3: список матчей из хаба (что угодно → строки; кривые строки отбрасываем).
function ClientState.applyServers(cs: ClientState, list: any, now: number)
	local out: { ServerRow } = {}
	if type(list) == "table" then
		for _, r in list do
			if
				type(r) == "table"
				and type(r.id) == "string"
				and type(r.map) == "string"
				and type(r.mode) == "string"
				and type(r.phase) == "string"
				and type(r.players) == "number"
				and type(r.max) == "number"
				and type(r.left) == "number"
				and type(r.action) == "string"
			then
				table.insert(out, {
					id = r.id,
					slot = if type(r.slot) == "number" then r.slot else 0,
					map = r.map,
					mode = r.mode,
					phase = r.phase,
					players = r.players,
					max = r.max,
					left = r.left,
					action = r.action,
				})
			end
		end
	end
	cs.servers = out
	cs.serversAt = now
end

function ClientState.emptyMode(): ModeInfo
	return {
		mode = "Ffa",
		options = {},
		counts = {},
		myVote = nil,
		humans = 0,
		solo = false,
		difficulty = nil,
		paused = false,
		fast = false,
	}
end

-- Во сколько раз часы матча идут быстрее реальных: пауза — 0, ×2 «Против ботов» — 2.
function ClientState.clockRate(cs: ClientState): number
	if cs.mode.paused and cs.phase == "Play" then
		return 0
	end
	return if cs.mode.fast then Config.Modes.SoloFastSpeed else 1
end

-- Темп игрового времени относительно часов клиента (обратные отсчёты сроков, перезарядок).
-- §15ъ Выжженная земля: запомнить зону из события scorched (срок — игровые секунды, переведённые в настоящие).
function ClientState.noteScorched(cs: ClientState, e: { [string]: any }, now: number)
	local cell, sec = tonumber(e.cell), tonumber(e.sec)
	if cell == nil or sec == nil then
		return
	end
	local keep = {}
	for _, z in cs.scorchZones do
		if z.untilAt > now then
			table.insert(keep, z)
		end
	end
	table.insert(keep, {
		cell = cell,
		radius = tonumber(e.radius) or 0,
		owner = tonumber(e.nation) or 0,
		untilAt = now + sec / math.max(ClientState.simRate(cs), 1e-3),
	})
	cs.scorchZones = keep
end

-- Ничья клетка в живой зоне гари: кто может её занять и сколько секунд ещё; nil — не выжжена.
function ClientState.scorchedAt(cs: ClientState, cell: number, now: number): (number?, number)
	if ClientState.ownerAt(cs, cell) ~= 0 then
		return nil, 0
	end
	local w = cs.width
	for _, z in cs.scorchZones do
		local dx, dy = cell % w - z.cell % w, cell // w - z.cell // w
		if z.untilAt > now and dx * dx + dy * dy <= z.radius * z.radius then
			return z.owner, z.untilAt - now
		end
	end
	return nil, 0
end

-- Прогноз прицела «Авиаудара»: сколько клеток врага (в активной войне с me) выжжет удар по at. burnable — можно ли
-- выжечь клетку (суша, не город, не здание, не столица: решает вызывающий — у него карта).
function ClientState.scorchPreview(
	cs: ClientState,
	me: number,
	at: number,
	radius: number,
	burnable: (cell: number) -> boolean
): number
	local w, h = cs.width, cs.height
	local count = 0
	for dy = -radius, radius do
		for dx = -radius, radius do
			local x, y = at % w + dx, at // w + dy
			if x >= 0 and y >= 0 and x < w and y < h and dx * dx + dy * dy <= radius * radius then
				local cell = y * w + x
				local o = ClientState.ownerAt(cs, cell)
				local war = if o ~= 0 and o ~= me then ClientState.warBetween(cs, me, o) else nil
				if war ~= nil and (war :: any).active and burnable(cell) then
					count += 1
				end
			end
		end
	end
	return count
end

function ClientState.simRate(cs: ClientState): number
	return cs.speed * ClientState.clockRate(cs)
end

-- Время матча сейчас (часы матча, с паузой и ×2).
function ClientState.matchTime(cs: ClientState, now: number): number
	return cs.time + (now - cs.timeAt) * ClientState.clockRate(cs)
end

function ClientState.emptyDiplo(): DiploMessage
	return {
		kind = "diplo",
		treaties = {},
		offers = {},
		traitors = {},
		vassals = {},
		history = {},
		trade = {},
		embargoes = {},
		council = { vote = nil, active = {}, nextLeft = 0 },
	}
end

function ClientState.new(width: number, height: number): ClientState
	return {
		width = width,
		height = height,
		size = width * height,
		owners = buffer.create(width * height * 2),
		hasSnapshot = false,
		snapshotTick = -1,
		assembler = Protocol.newAssembler(),
		nations = {},
		phase = "Waiting",
		phaseEndsAt = 0,
		timeAt = 0,
		time = 0,
		myNation = nil,
		stats = nil,
		cities = {},
		myForces = nil,
		wars = { wars = {}, cooldowns = {} },
		buildings = {},
		rails = { nets = {}, cells = {}, owner = {}, damaged = {}, damagedOwner = {}, waterway = {}, seaway = {} },
		matchId = 0,
		targetNations = 0,
		timeLimit = 0,
		result = nil,
		diplo = ClientState.emptyDiplo(),
		diploAt = 0,
		warsAt = 0,
		bytes = 0,
		fog = Fog.new(width, height),
		fogOff = false,
		mode = ClientState.emptyMode(),
		mapVote = nil,
		flood = nil,
		floodAt = 0,
		server = nil,
		invite = nil,
		place = "combined",
		demo = false,
		servers = {},
		party = nil,
		partyInvite = nil,
		serversAt = 0,
		travel = nil,
		travelReason = nil,
		travelAt = 0,
		firstOptions = {},
		profile = nil,
		leaders = nil,
		rules = Modes.rules("Ffa"),
		speed = Config.Match.Speed,
		stability = ClientState.emptyStability(),
		rebelSet = {},
		scorchZones = {},
		ships = { ships = {}, blocked = {}, queue = {} },
		shipsAt = 0,
		air = { planes = {}, disabled = {}, queue = {} },
		airAt = 0,
		tech = ClientState.emptyTech(),
		commander = ClientState.emptyCommander(),
		commanderAt = 0,
		task = nil,
		taskAt = 0,
		world = ClientState.emptyWorld(),
		worldAt = 0,
	}
end

function ClientState.emptyWorld(): WorldMessage
	return { kind = "world", storm = nil, auction = nil, missiles = {}, oilExtra = {}, silo = false, missileLeft = 0 }
end

-- Мир (сообщение world). Возвращает новые нефтяные поля (провинции), которых клиент ещё не знал.
function ClientState.applyWorld(cs: ClientState, msg: any, now: number): { number }
	local fresh: { number } = {}
	if type(msg) ~= "table" or type(msg.missiles) ~= "table" or type(msg.oilExtra) ~= "table" then
		return fresh
	end
	local function num(v: any): number
		return if type(v) == "number" and v == v then v else 0
	end
	local storm = nil
	if type(msg.storm) == "table" then
		storm = { cell = num(msg.storm.cell), radius = num(msg.storm.radius), left = num(msg.storm.left) }
	end
	local auction = nil
	if type(msg.auction) == "table" then
		local a = msg.auction
		auction = { left = num(a.left), top = num(a.top), topId = num(a.topId), minBid = num(a.minBid) }
	end
	local missiles: { { cell: number, owner: number, left: number, radius: number?, warhead: string? } } = {}
	for _, mi in msg.missiles do
		if type(mi) == "table" then
			table.insert(missiles, {
				cell = num(mi.cell),
				owner = num(mi.owner),
				left = num(mi.left),
				radius = if type(mi.radius) == "number" then mi.radius else nil,
				warhead = if type(mi.warhead) == "string" then mi.warhead else nil, -- §15х ч.3
			})
		end
	end
	local batteries: { { cell: number, ready: number, max: number } } = {}
	if type(msg.batteries) == "table" then
		for _, b in msg.batteries do
			if type(b) == "table" then
				table.insert(batteries, { cell = num(b.cell), ready = num(b.ready), max = num(b.max) })
			end
		end
	end
	local known: { [number]: boolean } = {}
	for _, p in cs.world.oilExtra do
		known[p] = true
	end
	local oil: { number } = {}
	for _, p in msg.oilExtra do
		if type(p) == "number" then
			table.insert(oil, p)
			if not known[p] then
				table.insert(fresh, p)
			end
		end
	end
	local fallout: { { cell: number, radius: number, left: number } } = {}
	if type(msg.fallout) == "table" then
		for _, f in msg.fallout :: { any } do
			if type(f) == "table" then
				table.insert(fallout, { cell = num(f.cell), radius = num(f.radius), left = num(f.left) })
			end
		end
	end
	local pockets: { PocketInfo } = {}
	if type(msg.pockets) == "table" then
		for _, p in msg.pockets :: { any } do
			if type(p) == "table" then
				table.insert(
					pockets,
					{ owner = num(p.owner), cell = num(p.cell), cells = num(p.cells), left = num(p.left) }
				)
			end
		end
	end
	local sites: { SiteInfo } = {}
	if type(msg.sites) == "table" then
		for _, s in msg.sites :: { any } do
			if type(s) == "table" then
				table.insert(sites, { cell = num(s.cell), left = num(s.left), total = math.max(num(s.total), 1e-6) })
			end
		end
	end
	local doom: DoomInfo? = nil
	if type(msg.doom) == "table" then
		local d = msg.doom :: any
		local marked: { { id: number, left: number } } = {}
		if type(d.marked) == "table" then
			for _, e in d.marked do
				if type(e) == "table" then
					table.insert(marked, { id = num(e.id), left = num(e.left) })
				end
			end
		end
		doom = {
			bar = num(d.bar),
			wave = num(d.wave),
			nextBar = if type(d.nextBar) == "number" then d.nextBar else nil,
			nextIn = if type(d.nextIn) == "number" then d.nextIn else nil,
			marked = marked,
		}
	end
	cs.world = {
		kind = "world",
		storm = storm,
		auction = auction,
		missiles = missiles,
		oilExtra = oil,
		silo = msg.silo == true,
		missileLeft = num(msg.missileLeft),
		intelLeft = num(msg.intelLeft),
		batteries = batteries,
		fallout = fallout,
		doom = doom,
		pockets = pockets,
		sites = sites,
	}
	cs.worldAt = now
	return fresh
end

function ClientState.emptyCommander(): CommanderMessage
	return { kind = "commander", commander = "Marshal", left = { 0, 0 }, surge = 0, reveal = 0, triumph = 0 }
end

-- §15й Й1: задача матча (сообщение task). Неверное сообщение не меняет состояние.
function ClientState.applyTask(cs: ClientState, msg: any, now: number)
	if type(msg) ~= "table" then
		return
	end
	local function num(v: any): number
		return if type(v) == "number" and v == v and v < math.huge then v else 0
	end
	local task: TaskInfo? = nil
	local t = msg.task
	if type(t) == "table" and table.find({ "City", "Land", "Build", "Front" }, t.kind) ~= nil then
		task = {
			id = num(t.id),
			kind = t.kind,
			cell = num(t.cell),
			target = num(t.target),
			building = if type(t.building) == "string" then t.building else "",
			need = num(t.need),
			have = num(t.have),
			base = num(t.base),
			left = math.max(0, num(t.left)),
			total = math.max(1, num(t.total)),
			reward = math.max(0, num(t.reward)),
		}
	end
	cs.task = {
		kind = "task",
		task = task,
		streak = math.max(0, num(msg.streak)),
		nextIn = math.max(0, num(msg.nextIn)),
		land = math.max(1, num(msg.land)),
		stats = if type(msg.stats) == "table"
			then {
				cities = math.max(0, num(msg.stats.cities)),
				trophies = math.max(0, num(msg.stats.trophies)),
				tasks = math.max(0, num(msg.stats.tasks)),
				peak = math.max(0, num(msg.stats.peak)),
				warheads = math.max(0, num(msg.stats.warheads)), -- §15ь Л1: боевой отчёт
			}
			else nil,
	}
	cs.taskAt = now
end

-- §15й Й1: сколько игровых секунд осталось у задачи сейчас (между сообщениями — по часам клиента).
function ClientState.taskLeft(cs: ClientState, now: number): number
	local msg = cs.task
	local t = if msg ~= nil then msg.task else nil
	if t == nil then
		return 0
	end
	return math.max(0, t.left - (now - cs.taskAt) * ClientState.simRate(cs))
end

-- Генерал (сообщение commander). Неверное сообщение не меняет состояние.
function ClientState.applyCommander(cs: ClientState, msg: any, now: number)
	if type(msg) ~= "table" or table.find(Types.CommanderIds, msg.commander) == nil or type(msg.left) ~= "table" then
		return
	end
	local function num(v: any): number
		return if type(v) == "number" and v == v then math.max(0, v) else 0
	end
	cs.commander = {
		kind = "commander",
		commander = msg.commander,
		left = { num(msg.left[1]), num(msg.left[2]) },
		surge = num(msg.surge),
		reveal = num(msg.reveal),
		triumph = num(msg.triumph),
	}
	cs.commanderAt = now
end

-- §15э Э1: открыта ли игроку техника (Tanks / Artillery / AntiAir / Missile). §15ю Ю2: дуэль — как везде; профиль ещё не
-- пришёл — не прячем (сервер всё равно проверит). Возвращает открыто ли и с какого уровня «Пути» откроется.
function ClientState.unitOpen(cs: ClientState, key: string): (boolean, number?)
	local item = Config.Unlocks.Items[key]
	if item == nil or (cs.mode.mode == "Duel" and Config.Unlocks.OpenInDuel) then
		return true, nil
	end
	local p = cs.profile
	local set = if p ~= nil then p.unitUnlocks else nil
	if set == nil or set[key] == true then
		return true, nil
	end
	local premium = p ~= nil and p.path ~= nil and p.path.premium == true
	return false, if premium then item.premiumLevel else item.level
end

-- §15ю: сколько наград «Пути командира» ждёт — бесплатная дорога, премиум, бонусы после 100-го (метки окна и меню).
function ClientState.rewardsPending(cs: ClientState): (number, number, number)
	local p = cs.profile
	local path = if p ~= nil then p.path else nil
	if p == nil or path == nil then
		return 0, 0, 0
	end
	local free = math.max(0, p.level - path.claimed)
	local premium = path.premium == true
	local paid = if premium then math.max(0, p.level - (path.paid or p.level)) else 0
	local earned = path.bonusEarned or 0
	local bonus = math.max(0, earned - (path.bonus or earned))
		+ (if premium then math.max(0, earned - (path.bonusPaid or earned)) else 0)
	return free, paid, bonus
end

-- Мой генерал: из сообщения commander в игре, до неё — из info (выбор в лобби).
function ClientState.myCommander(cs: ClientState): Types.CommanderId
	local me = if cs.myNation ~= nil then cs.nations[cs.myNation] else nil
	if cs.phase ~= "Play" and me ~= nil and me.commander ~= nil then
		return me.commander
	end
	return cs.commander.commander
end

-- Сколько секунд осталось «Радарной вспышке» (часы клиента, темп матча).
function ClientState.revealLeft(cs: ClientState, now: number): number
	return math.max(0, cs.commander.reveal - (now - cs.commanderAt) * ClientState.simRate(cs))
end

function ClientState.emptyTech(): TechMessage
	return { kind = "tech", levels = { Army = 0, Economy = 0, Fleet = 0 }, research = nil }
end

function ClientState.emptyStability(): StabilityMessage
	return { kind = "stability", average = 0, lowCells = 0, ids = {}, values = {}, rebels = {}, rebelLeft = {} }
end

function ClientState.ownerAt(cs: ClientState, i: number): number
	return buffer.readu16(cs.owners, i * 2)
end

-- Владелец, которого игрок видит на карте: в тумане — последний увиденный (§6.11).
function ClientState.knownOwnerAt(cs: ClientState, i: number): number
	return Fog.knownOwner(cs.fog, i)
end

-- Владельцы клеток для рисования карты (последние увиденные).
function ClientState.knownOwners(cs: ClientState): buffer
	return cs.fog.known
end

-- Индекс цвета державы (1..24) или 0, если цвета ещё нет.
function ClientState.colorIndexOf(cs: ClientState, owner: number): number
	local n = cs.nations[owner]
	return if n ~= nil then n.colorIndex else 0
end

-- Применяет info. Возвращает true, если поменялись цвета держав (нужна полная перерисовка).
-- Новый матч (другой matchId) — сетка, статистика, войны, здания и войска сбрасываются.
function ClientState.applyInfo(cs: ClientState, info: Info, now: number): boolean
	local colorsChanged = false
	if info.matchId ~= nil and info.matchId ~= cs.matchId then
		if cs.matchId ~= 0 then
			buffer.fill(cs.owners, 0, 0)
			cs.hasSnapshot = false
			cs.snapshotTick = -1
			cs.assembler = Protocol.newAssembler()
			cs.stats = nil
			cs.myForces = nil
			cs.wars = { wars = {}, cooldowns = {} }
			cs.diplo = ClientState.emptyDiplo()
			table.clear(cs.buildings)
			cs.rails =
				{ nets = {}, cells = {}, owner = {}, damaged = {}, damagedOwner = {}, waterway = {}, seaway = {} }
			cs.fog = Fog.new(cs.width, cs.height)
			cs.stability = ClientState.emptyStability()
			cs.rebelSet = {}
			cs.ships = { ships = {}, blocked = {}, queue = {} }
			cs.air = { planes = {}, disabled = {}, queue = {} }
			cs.tech = ClientState.emptyTech()
			cs.commander = ClientState.emptyCommander()
			cs.world = ClientState.emptyWorld()
			colorsChanged = true
		end
		cs.matchId = info.matchId
	end
	cs.targetNations = info.targetNations or cs.targetNations
	cs.timeLimit = info.timeLimit or cs.timeLimit
	cs.mapVote = info.mapVote
	cs.place = info.place or cs.place
	cs.demo = info.demo == true
	cs.flood = info.flood
	cs.server = info.server
	cs.invite = info.invite
	cs.tutorialStep = info.tutorialStep
	cs.firstTarget = if type(info.firstTarget) == "number" then info.firstTarget else nil
	local opts: { FirstOption } = {}
	if type(info.firstOptions) == "table" then
		for _, o in info.firstOptions do
			if type(o) == "table" and type(o.cell) == "number" and (o.kind == "coast" or o.kind == "inland") then
				table.insert(opts, { cell = o.cell, kind = o.kind })
			end
		end
	end
	cs.firstOptions = opts
	cs.floodAt = now
	local mode = info.mode
	if mode ~= nil then
		cs.mode = mode
		cs.rules = Modes.rules(mode.mode)
		cs.speed = Config.Match.Speed * cs.rules.speed
		-- «Мгла» прячет чужие границы; до игры туман «видно всё», так что смена правила безопасна.
		cs.fog.hideTerritory = cs.rules.hideTerritory
	end
	cs.result = info.result
	local fresh: { [number]: NationInfo } = {}
	for _, n in info.nations do
		local old = cs.nations[n.id]
		if old == nil or old.colorIndex ~= n.colorIndex then
			colorsChanged = true
		end
		fresh[n.id] = n
	end
	cs.nations = fresh
	cs.phase = info.phase
	cs.phaseEndsAt = now + info.phaseLeft
	cs.time = info.time
	cs.timeAt = now
	cs.myNation = info.myNation
	if info.cities ~= nil then
		cs.cities = info.cities
	end
	if info.buildings ~= nil then
		table.clear(cs.buildings)
		ClientState.applyBuildings(cs, info.buildings)
	end
	return colorsChanged
end

-- Применяет бинарное сообщение. Возвращает, что это было, и изменённые клетки (для дельты).
function ClientState.applyBuffer(cs: ClientState, b: buffer): (ApplyResult, { number }?)
	local kind = Protocol.kind(b)
	cs.bytes += buffer.len(b)
	if kind == Protocol.FORCES then
		cs.myForces = Protocol.decodeForces(b)
		return "forces", nil
	end
	if kind == Protocol.WARS then
		cs.wars = Protocol.decodeWars(b)
		return "wars", nil
	end
	if kind == Protocol.SHIPS then
		cs.ships = Protocol.decodeShips(b)
		return "ships", nil
	end
	if kind == Protocol.AIR then
		cs.air = Protocol.decodeAir(b)
		return "air", nil
	end
	if kind == Protocol.SNAPSHOT then
		local owners = Protocol.assemble(cs.assembler, Protocol.decodeSnapshotPart(b), cs.size)
		if owners == nil then
			return "partial", nil
		end
		cs.owners = owners
		cs.hasSnapshot = true
		cs.snapshotTick = cs.assembler.tick
		if cs.fog.all then
			buffer.copy(cs.fog.known, 0, owners, 0, cs.size * 2)
		end
		return "snapshot", nil
	elseif kind == Protocol.DELTA then
		local d = Protocol.decodeDelta(b, cs.size)
		if not cs.hasSnapshot or d.tick <= cs.snapshotTick then
			return "ignored", nil -- изменения уже вошли в снимок
		end
		for k, i in d.cells do
			buffer.writeu16(cs.owners, i * 2, d.owners[k])
		end
		-- В тумане видны только изменения в обзоре (§6.11): их и возвращаем для перерисовки.
		return "delta", Fog.applyDelta(cs.fog, cs.owners, d.cells)
	elseif kind == Protocol.STATS then
		cs.stats = Protocol.decodeStats(b)
		return "stats", nil
	end
	return "ignored", nil
end

-- Статистика державы из последнего сообщения STATS.
function ClientState.statsOf(cs: ClientState, nationId: number): Protocol.NationStats?
	local s = cs.stats
	if s == nil then
		return nil
	end
	for _, n in s.nations do
		if n.id == nationId then
			return n
		end
	end
	return nil
end

-- Война между a и b (в мобилизации или идущая) или nil.
function ClientState.warBetween(cs: ClientState, a: number, b: number): Protocol.WarStats?
	for _, war in cs.wars.wars do
		if (war.a == a and war.b == b) or (war.a == b and war.b == a) then
			return war
		end
	end
	return nil
end

-- Войны державы.
function ClientState.warsOf(cs: ClientState, nation: number): { Protocol.WarStats }
	local out: { Protocol.WarStats } = {}
	for _, war in cs.wars.wars do
		if war.a == nation or war.b == nation then
			table.insert(out, war)
		end
	end
	return out
end

-- Сколько секунд (на момент прихода сообщения) a и b ещё не могут объявить друг другу войну.
function ClientState.cooldownBetween(cs: ClientState, a: number, b: number): number
	for _, c in cs.wars.cooldowns do
		if (c.a == a and c.b == b) or (c.a == b and c.b == a) then
			return c.left
		end
	end
	return 0
end

-- Новые здания (сообщение buildings или полный список из info). Неверные записи пропускаются.
-- §15ч Ч1: сообщение rails (MatchSim.railsMessage): nations[id] = { links = { { s, d } }, connected = { клетки } }
-- или false (сети нет). full — весь список (прежние сети забыть). isRiver — клетка реки (мост).
-- Возвращает клетки, у которых сменился вид (старые и новые рельсы) — их перерисовать.
-- §15ч Ч3в: damaged = { { cell, left } } — разрушенные мосты (весь список); now — os.clock() для matchTime.
-- isSea — §15ч Ч6: клетка моря (морские линии; нет — морские клетки считаются рельсами).
function ClientState.applyRails(
	cs: ClientState,
	msg: any,
	isRiver: (cell: number) -> boolean,
	now: number?,
	isSea: ((cell: number) -> boolean)?
): { number }
	local changed: { number } = {}
	if type(msg) ~= "table" or type(msg.nations) ~= "table" then
		return changed
	end
	local rails = cs.rails
	if type(msg.damaged) == "table" then
		table.clear(rails.damaged)
		table.clear(rails.damagedOwner)
		local t = ClientState.matchTime(cs, now or cs.timeAt)
		local speed = math.max(cs.speed, 1e-6)
		for _, d in msg.damaged do
			if type(d) == "table" and type(d.cell) == "number" and type(d.left) == "number" then
				rails.damaged[d.cell] = t + d.left / speed
				if type(d.owner) == "number" then
					rails.damagedOwner[d.cell] = d.owner
				end
			end
		end
	end
	local function forget(id: number)
		local old = rails.nets[id]
		if old == nil then
			return
		end
		for _, path in old.paths do
			for _, cell in path do
				if rails.owner[cell] == id then
					rails.cells[cell] = nil
					rails.owner[cell] = nil
					table.insert(changed, cell)
				end
				if rails.waterway[cell] == id then
					rails.waterway[cell] = nil
				end
				if rails.seaway[cell] == id then
					rails.seaway[cell] = nil
				end
			end
		end
		rails.nets[id] = nil
	end
	if msg.full == true then
		for id in rails.nets do
			forget(id)
		end
	end
	for key, data in msg.nations do
		local id = tonumber(key)
		if id ~= nil then
			forget(id)
			if type(data) == "table" and type(data.links) == "table" then
				local net: RailNet = { paths = {}, water = {}, sea = {}, connected = {}, junctions = {} }
				for _, link in data.links do
					if type(link) == "table" and type(link.s) == "number" and type(link.d) == "string" then
						local path = Rails.decode(link.s, link.d, cs.width)
						table.insert(net.paths, path)
						local water = link.w == true
						if water then
							net.water[#net.paths] = true
						end
						local sea = link.o == true -- §15ч Ч6: морская линия (клетки моря — не рельсы)
						if sea then
							net.sea[#net.paths] = true
						end
						-- Концы пути — станции (здание или город), рельсы между ними; §15ч Ч4: река водного пути —
						-- не рельсы (рисует RailLayer линией вдоль реки).
						for k = 2, #path - 1 do
							local cell = path[k]
							if water and isRiver(cell) then
								rails.waterway[cell] = id
							elseif sea and isSea ~= nil and isSea(cell) then
								rails.seaway[cell] = id
							else
								rails.cells[cell] = if isRiver(cell) then 3 else 1 + (k % 2)
								rails.owner[cell] = id
								table.insert(changed, cell)
							end
						end
					end
				end
				if type(data.connected) == "table" then
					for _, cell in data.connected do
						if type(cell) == "number" then
							net.connected[cell] = true
						end
					end
				end
				if type(data.junctions) == "table" then
					for _, j in data.junctions do
						if type(j) == "table" and type(j.cell) == "number" and type(j.ally) == "number" then
							net.junctions[j.cell] = j.ally
						end
					end
				end
				rails.nets[id] = net
			end
		end
	end
	return changed
end

-- §15э Э1б: секунд игры до следующей разведки (0 — можно).
function ClientState.intelLeft(cs: ClientState, now: number): number
	return math.max(0, (cs.world.intelLeft or 0) - (now - cs.worldAt) * ClientState.simRate(cs))
end

-- §15ч Ч5а: клетка у главной сети дорог державы id (её станции и столица не дальше дальности связи) — стройка
-- быстрее (как MatchSim.siteSec).
function ClientState.nearRailNetwork(cs: ClientState, id: number, cell: number): boolean
	local stations: { number } = {}
	local n = cs.nations[id]
	if n ~= nil and n.capital ~= nil then
		table.insert(stations, n.capital :: number)
	end
	local net = cs.rails.nets[id]
	if net ~= nil then
		for s in net.connected do
			table.insert(stations, s)
		end
	end
	return Rails.nearNetwork(stations, cell, cs.width)
end

-- §15ч Ч5а: стройка в клетке — секунд игры до готовности и доля готовности (0..1); nil — не стройка.
function ClientState.siteAt(cs: ClientState, cell: number, now: number): (number?, number)
	local sites = cs.world.sites
	if sites == nil then
		return nil, 1
	end
	for _, s in sites do
		if s.cell == cell then
			local left = math.max(0, s.left - (now - cs.worldAt) * ClientState.simRate(cs))
			return left, math.clamp(1 - left / s.total, 0, 1)
		end
	end
	return nil, 1
end

-- §15ч Ч3в: мост в клетке разрушен — через сколько секунд матча починят (nil — цел или не мост).
function ClientState.bridgeRepairIn(cs: ClientState, cell: number, now: number): number?
	local at = cs.rails.damaged[cell]
	return if at ~= nil then math.max(0, at - ClientState.matchTime(cs, now)) else nil
end

-- §15ч Ч3б: станция державы id — стык с союзником (его номер) или nil.
function ClientState.railJunction(cs: ClientState, id: number, cell: number): number?
	local net = cs.rails.nets[id]
	return if net ~= nil then net.junctions[cell] else nil
end

-- §15ч Ч1: станция (город, завод, порт) державы id — в её главной сети (дорога до столицы)?
function ClientState.railConnected(cs: ClientState, id: number, cell: number): boolean
	local net = cs.rails.nets[id]
	return net ~= nil and net.connected[cell] == true
end

function ClientState.applyBuildings(cs: ClientState, list: { any })
	for _, b in list do
		if
			type(b) == "table"
			and type(b.cell) == "number"
			and type(b.kind) == "string"
			and type(b.level) == "number"
		then
			if b.level <= 0 then
				cs.buildings[b.cell] = nil -- снесено (§15д)
			else
				cs.buildings[b.cell] = { kind = b.kind :: Types.BuildingKind, cell = b.cell, level = b.level }
			end
		end
	end
end

-- Уровень города в клетке (1, если не улучшали).
function ClientState.cityLevel(cs: ClientState, cell: number): number
	local b = cs.buildings[cell]
	return if b ~= nil and b.kind == "City" then b.level else 1
end

-- Договоры (сообщение diplo). Неполное сообщение не ломает клиента.
function ClientState.applyDiplo(cs: ClientState, msg: any, now: number)
	if type(msg) ~= "table" then
		return
	end
	cs.diplo = {
		kind = "diplo",
		treaties = if type(msg.treaties) == "table" then msg.treaties else {},
		offers = if type(msg.offers) == "table" then msg.offers else {},
		traitors = if type(msg.traitors) == "table" then msg.traitors else {},
		vassals = if type(msg.vassals) == "table" then msg.vassals else {},
		history = if type(msg.history) == "table" then msg.history else {},
		trade = if type(msg.trade) == "table" then msg.trade else {},
		embargoes = if type(msg.embargoes) == "table" then msg.embargoes else {},
		council = if type(msg.council) == "table" and type(msg.council.active) == "table"
			then msg.council
			else { vote = nil, active = {}, nextLeft = 0 },
	}
	cs.diploAt = now
end

-- Сколько секунд осталось из «left» сообщения diplo (игровое время идёт в Match.Speed раз быстрее).
function ClientState.diploLeft(cs: ClientState, left: number, now: number, speed: number): number
	return math.max(0, left - (now - cs.diploAt) * speed)
end

function ClientState.treatyBetween(cs: ClientState, a: number, b: number): DiploTreaty?
	for _, t in cs.diplo.treaties do
		if (t.a == a and t.b == b) or (t.a == b and t.b == a) then
			return t
		end
	end
	return nil
end

function ClientState.overlordOf(cs: ClientState, vassal: number): number?
	for _, v in cs.diplo.vassals do
		if v.vassal == vassal then
			return v.overlord
		end
	end
	return nil
end

function ClientState.isTraitor(cs: ClientState, id: number, now: number, speed: number): boolean
	for _, t in cs.diplo.traitors do
		if t.id == id then
			return ClientState.diploLeft(cs, t.left, now, speed) > 0
		end
	end
	return false
end

function ClientState.hasTrade(cs: ClientState, a: number, b: number): boolean
	for _, t in cs.diplo.trade do
		if (t.a == a and t.b == b) or (t.a == b and t.b == a) then
			return true
		end
	end
	return false
end

-- Объявил ли from эмбарго to.
function ClientState.embargoBy(cs: ClientState, from: number, to: number): boolean
	for _, e in cs.diplo.embargoes do
		if e.from == from and e.to == to then
			return true
		end
	end
	return false
end

-- Друзья державы для обзора (§6.11): она сама, союзники, вассалы, сюзерен.
function ClientState.friendsOf(cs: ClientState, id: number): { [number]: boolean }
	local out: { [number]: boolean } = { [id] = true }
	for _, ally in ClientState.alliesOf(cs, id) do
		out[ally] = true
	end
	for _, v in cs.diplo.vassals do
		if v.overlord == id then
			out[v.vassal] = true
		elseif v.vassal == id then
			out[v.overlord] = true
		end
	end
	return out
end

-- §15у ч.2: друзья по полному доверию (как Diplomacy.trustFriends): союзники с полным доверием, вассалы, сюзерен.
function ClientState.trustFriendsOf(cs: ClientState, id: number): { [number]: boolean }
	local out: { [number]: boolean } = { [id] = true }
	for _, t in cs.diplo.treaties do
		if t.kind == "alliance" and t.trust then
			if t.a == id then
				out[t.b] = true
			elseif t.b == id then
				out[t.a] = true
			end
		end
	end
	for _, v in cs.diplo.vassals do
		if v.overlord == id then
			out[v.vassal] = true
		elseif v.vassal == id then
			out[v.overlord] = true
		end
	end
	return out
end

-- Что даёт обзор игроку сейчас; nil — видно всё (нет своей живой державы, не фаза игры, туман выключен).
function ClientState.fogSources(cs: ClientState): Fog.Sources?
	local me = cs.myNation
	local n = if me ~= nil then cs.nations[me] else nil
	if
		me == nil
		or n == nil
		or not n.alive
		or cs.phase ~= "Play"
		or not Config.Fog.Enabled
		or not cs.rules.fog
		or cs.fogOff
	then
		return nil
	end
	-- Радарная вспышка Разведчика (§6.15): пока идёт — видно всё.
	if ClientState.revealLeft(cs, os.clock()) > 0 then
		return nil
	end
	local friends = ClientState.trustFriendsOf(cs, me) -- §15у ч.2: общий обзор — при полном доверии
	local fronts: { { mine: number, other: number } } = {}
	local stats = cs.stats
	if stats ~= nil then
		for _, a in stats.attacks do
			if a.target ~= 0 then
				if friends[a.attacker] then
					table.insert(fronts, { mine = a.attacker, other = a.target })
				end
				if friends[a.target] then
					table.insert(fronts, { mine = a.target, other = a.attacker })
				end
			end
		end
	end
	local radars: { number } = {}
	local ports: { number } = {}
	local commander = cs.commander.commander
	for cell, b in cs.buildings do
		if b.kind == "Airfield" and friends[ClientState.ownerAt(cs, cell)] then
			table.insert(radars, cell) -- §15х ч.6: аэродром — и радар
		elseif b.kind == "Port" and commander == "Admiral" and ClientState.ownerAt(cs, cell) == me then
			table.insert(ports, cell) -- Адмирал (§6.15): обзор вокруг своих портов больше
		end
	end
	local ships: { number } = {}
	for _, s in cs.ships.ships do
		if friends[s.owner] then
			table.insert(ships, math.floor(s.y) * cs.width + math.floor(s.x))
		end
	end
	local planes: { number } = {}
	for _, p in cs.air.planes do
		if friends[p.owner] then
			table.insert(planes, math.floor(p.y) * cs.width + math.floor(p.x))
		end
	end
	return {
		friends = friends,
		fronts = fronts,
		radars = radars,
		ships = ships,
		planes = planes,
		ports = ports,
		visionMul = cs.rules.visionMul, -- «Мгла» (§5.1)
	}
end

-- Пересчитать обзор. Возвращает: перерисовать всё (сменился режим «туман / видно всё») и клетки,
-- у которых сменилась видимость или известный владелец.
function ClientState.refreshFog(cs: ClientState): (boolean, { number })
	if not cs.hasSnapshot then
		return false, {}
	end
	local sources = ClientState.fogSources(cs)
	if sources == nil then
		return Fog.revealAll(cs.fog, cs.owners), {}
	end
	return Fog.compute(cs.fog, cs.owners, sources)
end

-- Стабильность (сообщение stability). Возвращает провинции, где появились или ушли повстанцы (перерисовать).
function ClientState.applyStability(cs: ClientState, msg: any): { number }
	local changed: { number } = {}
	if type(msg) ~= "table" or type(msg.ids) ~= "table" or type(msg.values) ~= "table" then
		return changed
	end
	local rebels = if type(msg.rebels) == "table" then msg.rebels else {}
	cs.stability = {
		kind = "stability",
		average = if type(msg.average) == "number" then msg.average else 0,
		lowCells = if type(msg.lowCells) == "number" then msg.lowCells else 0,
		ids = msg.ids,
		values = msg.values,
		rebels = rebels,
		rebelLeft = if type(msg.rebelLeft) == "table" then msg.rebelLeft else {},
	}
	local fresh: { [number]: boolean } = {}
	for _, p in rebels do
		if type(p) == "number" then
			fresh[p] = true
			if not cs.rebelSet[p] then
				table.insert(changed, p)
			end
		end
	end
	for p in cs.rebelSet do
		if not fresh[p] then
			table.insert(changed, p)
		end
	end
	cs.rebelSet = fresh
	return changed
end

-- Технологии (сообщение tech). Неверное сообщение не меняет состояние.
function ClientState.applyTech(cs: ClientState, msg: any)
	if type(msg) ~= "table" or type(msg.levels) ~= "table" then
		return
	end
	local function lvl(v: any): number
		return if type(v) == "number" then math.clamp(math.floor(v), 0, #Config.Tech.Cost) else 0
	end
	local r = msg.research
	local research = nil
	if
		type(r) == "table"
		and (r.branch == "Army" or r.branch == "Economy" or r.branch == "Fleet")
		and type(r.level) == "number"
		and type(r.left) == "number"
		and type(r.total) == "number"
	then
		research = { branch = r.branch, level = r.level, left = r.left, total = r.total }
	end
	cs.tech = {
		kind = "tech",
		levels = { Army = lvl(msg.levels.Army), Economy = lvl(msg.levels.Economy), Fleet = lvl(msg.levels.Fleet) },
		research = research,
	}
end

-- Выведено ли здание в клетке из строя налётом (§6.13).
function ClientState.isDisabled(cs: ClientState, cell: number): boolean
	for _, d in cs.air.disabled do
		if d.cell == cell then
			return true
		end
	end
	return false
end

-- Заблокирован ли порт в клетке (§6.12).
function ClientState.isBlocked(cs: ClientState, cell: number): boolean
	return table.find(cs.ships.blocked, cell) ~= nil
end

-- Стабильность своей провинции (nil — не своя).
function ClientState.stabilityOf(cs: ClientState, province: number): number?
	local k = table.find(cs.stability.ids, province)
	return if k ~= nil then cs.stability.values[k] else nil
end

function ClientState.alliesOf(cs: ClientState, id: number): { number }
	local out: { number } = {}
	for _, t in cs.diplo.treaties do
		if t.kind == "alliance" then
			if t.a == id then
				table.insert(out, t.b)
			elseif t.b == id then
				table.insert(out, t.a)
			end
		end
	end
	return out
end

-- §15о: суша державы к победе — своя + вассалы с весом Diplomacy.VassalVictoryShare (как MatchSim.victoryLandOf).
function ClientState.victoryLand(cs: ClientState, id: number): number
	local s = ClientState.statsOf(cs, id)
	local land = if s ~= nil then s.cells else 0
	for _, v in cs.diplo.vassals do
		if v.overlord == id then
			local vs = ClientState.statsOf(cs, v.vassal)
			land += (if vs ~= nil then vs.cells else 0) * Config.Diplomacy.VassalVictoryShare
		end
	end
	return land
end

-- Суша блока к победе (§8.1): держава и её союзники, каждый со своими вассалами — как checkVictory на сервере.
function ClientState.blocLand(cs: ClientState, id: number): number
	local land = ClientState.victoryLand(cs, id)
	for _, ally in ClientState.alliesOf(cs, id) do
		land += ClientState.victoryLand(cs, ally)
	end
	return land
end

-- Ближе всех к победе: глава блока (не вассал) и суша блока в клетках; ничья — у кого больше своей суши с вассалами.
function ClientState.victoryLeader(cs: ClientState): (number, number)
	local stats = cs.stats
	if stats == nil then
		return 0, 0
	end
	local best, bestLand = 0, -1
	for _, s in stats.nations do
		if ClientState.overlordOf(cs, s.id) == nil then
			local land = ClientState.blocLand(cs, s.id)
			if
				land > bestLand
				or (land == bestLand and ClientState.victoryLand(cs, s.id) > ClientState.victoryLand(cs, best))
			then
				best, bestLand = s.id, land
			end
		end
	end
	return best, math.max(bestLand, 0)
end

-- §15ь Л3: сообщение «party» — отряд (меньше двух участников или мусор — не в отряде).
function ClientState.applyParty(cs: ClientState, msg: any)
	cs.party = nil
	if type(msg) ~= "table" or type(msg.leader) ~= "number" or type(msg.members) ~= "table" then
		return
	end
	local members: { PartyMember } = {}
	for _, m in msg.members do
		if type(m) == "table" and type(m.id) == "number" and type(m.name) == "string" then
			table.insert(members, {
				id = m.id,
				name = string.sub(m.name, 1, 40),
				level = if type(m.level) == "number" then math.clamp(math.floor(m.level), 1, 999) else 1,
			})
		end
		if #members >= Config.Party.Max then
			break
		end
	end
	if #members >= 2 then
		cs.party = { leader = msg.leader, members = members }
	end
end

-- §15ь Л3: сообщение «partyInvite» — кто зовёт; действует left секунд от now.
function ClientState.applyPartyInvite(cs: ClientState, msg: any, now: number)
	if type(msg) ~= "table" or type(msg.from) ~= "number" or type(msg.name) ~= "string" then
		return
	end
	local left = if type(msg.left) == "number" then math.clamp(msg.left, 0, Config.Party.InviteSec) else 0
	cs.partyInvite = { from = msg.from, name = string.sub(msg.name, 1, 40), untilAt = now + left }
end

return table.freeze(ClientState)
