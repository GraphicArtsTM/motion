--!strict
--[[
	MapTooltip — подсказка при наведении на карту (§15е ч.1, только мышь): чья земля, местность, провинция и
	ЧТО СДЕЛАЕТ КЛИК — «расширение с N людьми», «атака», «объявить войну», «десант на корабле», «ваша земля».
	Над соседом — прогноз до атаки (§15н ч.2, AttackPreview): перевес с ползунком, состояние, причина, сколько нужно.
	Правила те же, что у MatchHud.tapCell и сервера (десант — суша на другом массиве, как MatchSim.overSea:
	берём массивы суши, где у нас есть центр провинции). Над окнами интерфейса и в режиме стройки — не видна.
	§15у: враг за союзником с полным доверием (общей границы у курсора нет) — «Удар через союзника X (~N с)» (Passage).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AttackPreview = require(Shared:WaitForChild("AttackPreview"))
local OrderPreview = require(Shared:WaitForChild("OrderPreview"))
local ClientState = require(Shared:WaitForChild("ClientState"))
local Config = require(Shared:WaitForChild("Config"))
local FrontForecast = require(Shared:WaitForChild("FrontForecast"))
local MapDataModule = require(Shared:WaitForChild("MapData"))
local Naval = require(Shared:WaitForChild("Naval"))
local Passage = require(Shared:WaitForChild("Passage"))
local Buildings = require(Shared:WaitForChild("Buildings"))
local Provinces = require(Shared:WaitForChild("Provinces"))
local PickInfo = require(Shared:WaitForChild("PickInfo"))
local StrikeForecast = require(Shared:WaitForChild("StrikeForecast"))
local Strings = require(Shared:WaitForChild("Strings"))
local Types = require(Shared:WaitForChild("Types"))

local Theme = require(script.Parent:WaitForChild("Theme"))
local UiScale = require(script.Parent:WaitForChild("UiScale"))

type ClientState = ClientState.ClientState

export type MapTooltip = {
	show: (cell: number?, x: number, y: number, percent: number) -> (), -- cell nil — спрятать
	-- §15ш Ш1: каждый кадр — перерисовать открытую подсказку без движения мыши (не чаще PreviewRefreshSec).
	tick: (percent: number) -> (),
	-- §15х: чем целимся сейчас (nil — ничем): подсказка показывает прогноз «собьют / дойдёт».
	setAiming: (aiming: () -> StrikeForecast.Kind?) -> (),
	setAbilityAim: (aim: () -> string?) -> (), -- §15ъ: способность, ждущая цели («Airstrike» — прогноз выжигания)
	-- §15х: прогноз удара по клетке (nil — не целимся или нечего показать) — для кругов защиты на карте.
	forecast: (cell: number) -> StrikeForecast.Result?,
	-- §15х ч.2: здание или город под курсором с кругом действия: радиус и цвет (nil — нет).
	rangeAt: (cell: number) -> (number?, Color3?),
}

local MapTooltip = {}

local terrainNames: { [number]: string } = {}
for name, id in Types.Terrain :: { [string]: number } do
	terrainNames[id] = name
end

local function short(n: number): string
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(math.round(n))
end

function MapTooltip.new(
	gui: ScreenGui,
	cs: ClientState,
	lang: Strings.Lang,
	map: MapDataModule.MapData,
	provinces: Provinces.ProvinceSet
): MapTooltip
	local box = Instance.new("Frame")
	box.Name = "MapTooltip"
	box.BackgroundColor3 = Theme.Colors.PanelBg
	box.BackgroundTransparency = 0.08
	box.BorderSizePixel = 0
	box.Size = UDim2.fromOffset(0, 0)
	box.AutomaticSize = Enum.AutomaticSize.XY
	box.ZIndex = 60
	box.Visible = false
	box.Parent = gui
	Theme.decorate(box)
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" } do
		(pad :: any)[side] = UDim.new(0, 7)
	end
	pad.Parent = box
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromOffset(0, 0)
	text.AutomaticSize = Enum.AutomaticSize.XY
	text.RichText = true
	text.FontFace = Theme.Font
	text.TextSize = 13
	text.TextColor3 = Theme.Colors.Text
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.ZIndex = 61
	text.Parent = box

	local function hex(c: Color3): string
		return string.format("#%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
	end
	local gold, sky, alert, muted =
		hex(Theme.Colors.Gold), hex(Theme.Colors.Sky), hex(Theme.Colors.Alert), hex(Theme.Colors.Muted)

	-- Массивы суши, где у нас есть центр провинции (пересчёт раз в секунду): нажатие на другой — десант.
	local sea: Naval.SeaMap? = nil
	local myLands: { [number]: boolean } = {}
	local landsAt = -math.huge
	local function overSea(cell: number): boolean
		if sea == nil then
			sea = Naval.buildSea(map, provinces)
		end
		local s = sea :: Naval.SeaMap
		local now = os.clock()
		if now - landsAt > 1 then
			landsAt = now
			table.clear(myLands)
			for _, p in provinces.list do
				if ClientState.ownerAt(cs, p.center) == cs.myNation then
					myLands[Naval.landAt(s, p.center)] = true
				end
			end
		end
		-- Ни одного своего центра провинции (начало матча, малая держава) — не знаем, где мы: не обещаем десант.
		if next(myLands) == nil then
			return false
		end
		local island = Naval.landAt(s, cell)
		return island ~= 0 and not myLands[island]
	end

	local function nationName(id: number): string
		local n = cs.nations[id]
		return if n == nil then "?" elseif lang == "en" then n.nameEn else n.name
	end

	local stateColor: { [string]: string } = {
		free = hex(Theme.color("Lime")),
		stalled = alert,
		slow = hex(Theme.color("Orange")),
		advance = hex(Theme.color("Lime")),
		breakthrough = gold,
	}
	-- §15н ч.2: прогноз удара по соседу owner у клетки cell (nil — у курсора нет общей границы или нет данных).
	local function preview(me: number, owner: number, cell: number, percent: number, atWar: boolean): string?
		local stats, forces = cs.stats, cs.myForces
		if stats == nil or forces == nil then
			return nil
		end
		local result = AttackPreview.compute({
			width = cs.width,
			height = cs.height,
			map = map,
			ownerAt = function(i: number): number
				return ClientState.ownerAt(cs, i)
			end,
			me = me,
			myKinds = forces.kinds,
			nations = stats.nations,
			attacks = stats.attacks,
			cities = cs.cities,
			friends = ClientState.trustFriendsOf(cs, me), -- §15у ч.2: снабжают города полного доверия
			buildings = cs.buildings,
		}, owner, cell, percent)
		if result == nil then
			return nil
		end
		local head, detail = FrontForecast.previewLines(result, atWar, lang)
		local out = string.format('<font color="%s">%s</font>', stateColor[result.state] or muted, head)
		if detail ~= nil then
			out ..= string.format('\n<font color="%s">%s</font>', muted, detail)
		end
		return out
	end

	-- §15у: путь через союзника с полным доверием к врагу owner у клетки cell (строка подсказки или nil).
	local cityCells: { [number]: boolean } = {}
	local cityList: { number }? = nil
	-- Клетка — город (список городов приходит в info; набор пересобирается, когда список сменился).
	local function isCityCell(cell: number): boolean
		if cityList ~= cs.cities then
			cityList = cs.cities
			table.clear(cityCells)
			for _, c in cs.cities do
				cityCells[c] = true
			end
		end
		return cityCells[cell] == true
	end
	local function passageLine(me: number, owner: number, cell: number): string?
		local allies: { [number]: boolean } = {}
		for _, t in cs.diplo.treaties do
			if t.kind == "alliance" and t.trust then
				local other = if t.a == me then t.b elseif t.b == me then t.a else 0
				if other ~= 0 then
					allies[other] = true
				end
			end
		end
		if next(allies) == nil then
			return nil
		end
		if cityList ~= cs.cities then
			cityList = cs.cities
			table.clear(cityCells)
			for _, c in cs.cities do
				cityCells[c] = true
			end
		end
		local route = Passage.route({
			width = cs.width,
			height = cs.height,
			ownerAt = function(i: number): number
				return ClientState.ownerAt(cs, i)
			end,
			capturable = function(i: number): boolean
				local stats = Config.Terrain[MapDataModule.getTerrain(map, i)]
				return stats ~= nil and stats.borderPassable
			end,
			isCity = function(i: number): boolean
				return cityCells[i] == true
			end,
		}, me, owner, allies, cell)
		if route == nil then
			return nil
		end
		return string.format(
			'<font color="%s">%s</font>',
			sky,
			string.format(
				Strings.get("tooltip.passage", lang),
				nationName(route.ally),
				math.ceil(route.sec / math.max(cs.speed, 0.01))
			)
		)
	end

	-- §15х: прогноз удара по клетке тем, чем сейчас целимся.
	local aimingFn: () -> StrikeForecast.Kind? = function(): StrikeForecast.Kind?
		return nil
	end
	local abilityAimFn: () -> string? = function(): string?
		return nil
	end
	-- §15ъ Выжженная земля: прогноз прицела «Авиаудара» и строка над выжженной клеткой.
	local function scorchLine(cell: number): string?
		local me = cs.myNation
		if me == nil or cs.phase ~= "Play" then
			return nil
		end
		if abilityAimFn() == "Airstrike" then
			local n = ClientState.scorchPreview(
				cs,
				me,
				cell,
				Config.Commanders.StrikeScorchRadius,
				function(c: number): boolean
					local o = ClientState.ownerAt(cs, c)
					local victim = cs.nations[o]
					return Config.Terrain[MapDataModule.getTerrain(map, c)].borderPassable
						and not isCityCell(c)
						and cs.buildings[c] == nil
						and (victim == nil or victim.capital ~= c)
				end
			)
			if n == 0 then
				return string.format('<font color="%s">%s</font>', muted, Strings.get("tip.scorchNone", lang))
			end
			return string.format(
				'<font color="%s">%s</font>',
				gold,
				string.format(Strings.get("tip.scorchAim", lang), n, Config.Commanders.StrikeScorchSec)
			)
		end
		local by, left = ClientState.scorchedAt(cs, cell, os.clock())
		if by == nil then
			return nil
		end
		if by == me then
			return string.format(
				'<font color="%s">%s</font>',
				gold,
				string.format(Strings.get("tip.scorchMine", lang), math.ceil(left))
			)
		end
		return string.format(
			'<font color="%s">%s</font>',
			alert,
			string.format(Strings.get("tip.scorchOther", lang), nationName(by), math.ceil(left))
		)
	end
	local function strikeForecast(cell: number): StrikeForecast.Result?
		local kind: StrikeForecast.Kind? = aimingFn()
		local me = cs.myNation
		if kind == nil or me == nil then
			return nil
		end
		local victim = ClientState.ownerAt(cs, cell)
		local defs: { StrikeForecast.Defense } = {}
		local batteries: { { cell: number, ready: number, max: number } } = cs.world.batteries or {}
		for _, b in batteries do
			local building = cs.buildings[b.cell]
			if building ~= nil then
				local kindName: string = building.kind
				local d: StrikeForecast.Defense =
					{ cell = b.cell, kind = kindName, ready = b.ready, max = b.max, level = building.level }
				table.insert(defs, d)
			end
		end
		local fighters: { StrikeForecast.Fighter } = {}
		for _, p in cs.air.planes do
			if p.kind == "Fighter" and p.owner ~= me and p.state ~= "based" then
				table.insert(fighters, { x = p.x, y = p.y })
			end
		end
		return StrikeForecast.compute({
			width = cs.width,
			cell = cell,
			kind = kind,
			victim = victim,
			ownerAt = function(i: number): number
				return ClientState.ownerAt(cs, i)
			end,
			friends = (if victim ~= 0 then ClientState.trustFriendsOf(cs, victim) else {}) :: { [number]: boolean },
			defenses = defs,
			fighters = fighters,
		})
	end
	local function strikeLine(cell: number): string?
		local f = strikeForecast(cell)
		if f == nil then
			return nil
		end
		local lines: { string } = {}
		if #f.covers == 0 then
			table.insert(
				lines,
				string.format('<font color="%s">%s</font>', hex(Theme.color("Lime")), Strings.get("strike.open", lang))
			)
		else
			local sams, aas = 0, 0
			for _, c in f.covers do
				if c.long then -- §15х ч.6: дальняя ПВО ур. 3
					sams += 1
				else
					aas += 1
				end
			end
			local what = string.format(Strings.get("strike.covered", lang), aas, sams, f.ready, f.need)
			table.insert(
				lines,
				string.format(
					'<font color="%s">%s</font>',
					if f.stopped then alert else gold,
					what .. "  " .. Strings.get(if f.stopped then "strike.stopped" else "strike.through", lang)
				)
			)
		end
		if f.fighters > 0 then
			table.insert(
				lines,
				string.format(
					'<font color="%s">%s</font>',
					gold,
					string.format(Strings.get("strike.fighters", lang), f.fighters)
				)
			)
		end
		return table.concat(lines, "\n")
	end

	-- §15х ч.2: что под курсором — здание (или город) и что оно делает; у защиты — заряды.
	local RANGE_COLORS: { [string]: string } = {
		AirDefense = "Orange",
		Airfield = "Gold",
		Port = "Sky",
		City = "Gold",
	}
	local function buildingAt(cell: number): string?
		local b = cs.buildings[cell]
		if b ~= nil then
			return b.kind
		end
		for _, c in cs.cities do
			if c == cell then
				return "City"
			end
		end
		return nil
	end
	local function rangeAt(cell: number): (number?, Color3?)
		local kind = buildingAt(cell)
		if kind == nil then
			return nil, nil
		end
		local b = cs.buildings[cell]
		local level = if b ~= nil then b.level else 1
		local r = Buildings.rangeOf(kind, cs.width, level)
		if r == nil then
			return nil, nil
		end
		-- §15х ч.6: дальняя ПВО (ур. 3) — голубой круг, ближняя — оранжевый.
		local long = kind == "AirDefense" and level >= Config.Buildings.AirDefense.longRangeLevel
		return r, Theme.color(if long then "Sky" else RANGE_COLORS[kind] or "Mist")
	end
	local function buildingLine(cell: number): string?
		local kind = buildingAt(cell)
		if kind == nil then
			return nil
		end
		local b = cs.buildings[cell]
		local name = Strings.get("building." .. kind, lang)
		if b ~= nil and b.level > 1 then
			name ..= string.format(" · " .. Strings.get("range.level", lang), b.level)
		end
		local line = string.format(
			'<font color="%s"><b>%s</b></font>  %s',
			gold,
			name,
			Strings.get(
				if kind == "AirDefense"
						and b ~= nil
						and b.level >= Config.Buildings.AirDefense.longRangeLevel
					then "range.AirDefenseLong"
					else "range." .. kind,
				lang
			)
		)
		-- §15ч Ч5а: стройка — сколько осталось.
		local siteLeft = ClientState.siteAt(cs, cell, os.clock())
		if siteLeft ~= nil then
			line ..= string.format(
				'\n<font color="%s">%s</font>',
				gold,
				string.format(Strings.get("build.siteLeft", lang), math.ceil(siteLeft / math.max(cs.speed, 1e-6)))
			)
		end
		local batteries: { { cell: number, ready: number, max: number } } = cs.world.batteries or {}
		for _, bt in batteries do
			if bt.cell == cell then
				line ..= string.format(
					'\n<font color="%s">%s</font>',
					if bt.ready > 0 then sky else alert,
					string.format(Strings.get("range.charges", lang), bt.ready, bt.max)
				)
			end
		end
		-- §15ч Ч1: своя станция — есть ли дорога до столицы.
		local me = cs.myNation
		if me ~= nil and table.find(Config.Rail.Stations, kind) ~= nil and ClientState.ownerAt(cs, cell) == me then
			local onNet = ClientState.railConnected(cs, me, cell)
			line ..= string.format(
				'\n<font color="%s">%s</font>',
				if onNet then sky else alert,
				Strings.get(if onNet then "rail.connected" else "rail.notConnected", lang)
			)
			-- §15ч Ч3б: стык с союзником.
			local ally = ClientState.railJunction(cs, me, cell)
			if ally ~= nil then
				line ..= string.format(
					'\n<font color="%s">%s</font>',
					sky,
					string.format(Strings.get("rail.junction", lang), nationName(ally))
				)
			end
		end
		return line
	end

	-- §15ч Ч1: клетка железной дороги или моста.
	local function railLine(cell: number): string?
		-- §15ч Ч3в: разрушенный мост — сколько до ремонта.
		local repair = ClientState.bridgeRepairIn(cs, cell, os.clock())
		if repair ~= nil then
			return string.format(
				'<font color="%s">%s</font>',
				alert,
				string.format(Strings.get("rail.bridgeBroken", lang), math.ceil(repair))
			)
		end
		-- §15ч Ч4: река водного пути.
		-- §15ч Ч6: морская линия.
		if cs.rails.seaway[cell] ~= nil then
			return string.format(
				'<font color="%s"><b>%s</b></font>  %s',
				sky,
				Strings.get("rail.seaway", lang),
				Strings.get("rail.seawayHint", lang)
			)
		end
		if cs.rails.waterway[cell] ~= nil then
			return string.format(
				'<font color="%s"><b>%s</b></font>  %s',
				sky,
				Strings.get("rail.waterway", lang),
				Strings.get("rail.waterwayHint", lang)
			)
		end
		local kind = cs.rails.cells[cell]
		if kind == nil then
			return nil
		end
		return string.format(
			'<font color="%s"><b>%s</b></font>  %s',
			gold,
			Strings.get(if kind == 3 then "rail.bridge" else "rail.track", lang),
			Strings.get("rail.trackHint", lang)
		)
	end

	-- §15х ч.8: строка о державе под курсором — сила войск («?» — скрыта), доля суши, отношение к вам.
	local totalLand = 0
	local function nationLine(owner: number): string?
		local st = ClientState.statsOf(cs, owner)
		if st == nil then
			return nil
		end
		if totalLand == 0 then
			for i = 0, map.width * map.height - 1 do
				if Config.Terrain[MapDataModule.getTerrain(map, i)].borderPassable then
					totalLand += 1
				end
			end
		end
		local hidden = st.power < 0 or st.frontPower < 0
		local power = if hidden then "?" else short(st.power + st.frontPower)
		local me = cs.myNation
		local rel, relColor = "tip.rel.peace", muted
		if me ~= nil and owner == me then
			rel, relColor = "tip.rel.you", sky
		elseif me ~= nil then
			local war = ClientState.warBetween(cs, me, owner)
			local t = ClientState.treatyBetween(cs, me, owner)
			if war ~= nil then
				rel, relColor = if (war :: any).active then "tip.rel.war" else "tip.rel.mobilizing", alert
			elseif t ~= nil and t.kind == "alliance" then
				rel, relColor = if t.trust then "tip.rel.trust" else "tip.rel.ally", hex(Theme.color("Lime"))
			end
		end
		return string.format(
			'<font color="%s">%s</font> · %s · <font color="%s">%s</font>',
			gold,
			string.format(Strings.get("tip.power", lang), power),
			string.format(Strings.get("tip.land", lang), st.cells / math.max(1, totalLand) * 100),
			relColor,
			Strings.get(rel, lang)
		)
	end

	-- §15ь Л6: ориентиры точки старта — кеш на клетку (подсказка пересчитывается на каждое движение мыши).
	local pickCell, pickChosen = -1, -1
	local pickCached: PickInfo.Info? = nil
	local function pickInfo(cell: number): PickInfo.Info
		local chosen = 0
		local capitals: { number } = {}
		for id, n in cs.nations do
			if n.capital ~= nil then
				chosen += 1
				if id ~= cs.myNation then
					table.insert(capitals, n.capital)
				end
			end
		end
		local cached = pickCached
		if cached ~= nil and cell == pickCell and chosen == pickChosen then
			return cached
		end
		if sea == nil then
			sea = Naval.buildSea(map, provinces)
		end
		local seaMap = sea :: Naval.SeaMap
		local k = cs.width / Config.UnitsReferenceMapWidth
		local info = PickInfo.describe({
			width = cs.width,
			height = cs.height,
			cell = cell,
			capitals = capitals,
			chosen = chosen,
			total = math.max(cs.targetNations, chosen),
			cities = cs.cities,
			isLand = function(i: number): boolean
				return Config.Terrain[MapDataModule.getTerrain(map, i)].borderPassable
			end,
			isSea = function(i: number): boolean
				return Naval.seaAt(seaMap, i) ~= 0
			end,
			radius = Config.Start.NeighbourCells * k,
			seaCells = Config.Start.SeaCells * k,
			calmMax = Config.Start.CalmNeighbours,
			roomWide = Config.Start.RoomWide,
			roomTight = Config.Start.RoomTight,
		})
		pickCell, pickChosen, pickCached = cell, chosen, info
		return info
	end

	local function describe(cell: number, percent: number): string
		local t = MapDataModule.getTerrain(map, cell)
		local terrain = Strings.get("terrain." .. (terrainNames[t] or "?"), lang)
		local owner = ClientState.ownerAt(cs, cell)
		local who = if owner == 0 then Strings.get("tip.neutral", lang) else nationName(owner)
		local p = provinces.list[MapDataModule.getProvince(map, cell)]
		local where = if p ~= nil then Provinces.shortName(if lang == "en" then p.nameEn else p.name) else ""
		local head = string.format("<b>%s</b> · %s", who, terrain)
		if where ~= "" then
			head ..= string.format(' <font color="%s">· %s</font>', muted, where)
		end
		local top = head
		local orderLine: string? = nil
		-- §15ь Л6: выбор старта — честно (сколько выбрано и сколько встанет после) и ориентиры точки.
		if cs.phase == "Pick" and Config.Terrain[t].borderPassable then
			if owner ~= 0 then
				return head .. string.format('\n<font color="%s">%s</font>', muted, Strings.get("tip.pickTaken", lang))
			end
			local info = pickInfo(cell)
			local lines: { string } = {}
			local function line(color: string, text: string)
				table.insert(lines, string.format('<font color="%s">%s</font>', color, text))
			end
			if info.verdict ~= nil then
				local calm = info.verdict == "calm"
				line(
					if calm then hex(Theme.color("Lime")) else hex(Theme.color("Orange")),
					string.format(Strings.get(if calm then "tip.pickCalm" else "tip.pickCrowded", lang), info.near)
				)
			else
				line(sky, string.format(Strings.get("tip.pickNear", lang), info.near, info.chosen, info.total))
				line(hex(Theme.color("Orange")), string.format(Strings.get("tip.pickPending", lang), info.pending))
			end
			local city = info.city
			if city ~= nil then
				local name = Provinces.cityName(provinces, map, city)
				line(
					muted,
					string.format(
						Strings.get("tip.pickCity", lang),
						if lang == "en" then name.en else name.ru,
						math.floor(info.cityDist + 0.5)
					)
				)
			end
			local seaAt = info.sea
			if seaAt ~= nil then
				line(muted, string.format(Strings.get("tip.pickSea", lang), math.floor(seaAt + 0.5)))
			else
				line(muted, Strings.get("tip.pickNoSea", lang))
			end
			line(
				if info.room == "tight" then hex(Theme.color("Orange")) else muted,
				string.format(Strings.get("tip.pickRoom." .. info.room, lang), math.floor(info.land * 100 + 0.5))
			)
			line(gold, Strings.get("tip.pickHere", lang))
			return head .. "\n" .. table.concat(lines, "\n")
		end
		-- §15х: целимся ракетой, бомбой или налётом — вместо «что сделает клик» прогноз удара.
		local strike = if cs.phase == "Play" then strikeLine(cell) else nil
		if strike ~= nil then
			return head .. "\n" .. strike
		end
		local nation = if cs.phase == "Play" and owner ~= 0 then nationLine(owner) else nil
		if nation ~= nil then
			head ..= "\n" .. nation
		end
		-- §15х ч.2: здание или город — что делает (круг его действия рисует Main.client).
		local building = if cs.phase == "Play" then buildingLine(cell) else nil
		if building ~= nil then
			head ..= "\n" .. building
		end
		local scorch = scorchLine(cell)
		if scorch ~= nil then
			head ..= "\n" .. scorch
		end
		local rail = if cs.phase == "Play" and building == nil then railLine(cell) else nil
		if rail ~= nil then
			head ..= "\n" .. rail
		end
		-- Что сделает клик (как MatchHud.tapCell).
		local action: string? = nil
		local me = if cs.myNation ~= nil then cs.nations[cs.myNation] else nil
		local mine = if me ~= nil then ClientState.statsOf(cs, me.id) else nil
		if cs.phase ~= "Play" or me == nil or not me.alive or mine == nil or not Config.Terrain[t].borderPassable then
			action = nil
		elseif owner == me.id then
			action = string.format('<font color="%s">%s</font>', muted, Strings.get("tip.yours", lang))
		elseif owner ~= 0 and ClientState.warBetween(cs, me.id, owner) == nil then
			action = string.format('<font color="%s">%s</font>', alert, Strings.get("tip.declare", lang))
		elseif owner ~= 0 and not (ClientState.warBetween(cs, me.id, owner) :: any).active then
			action = string.format('<font color="%s">%s</font>', muted, Strings.get("tip.mobilizing", lang))
		elseif overSea(cell) then
			action = string.format('<font color="%s">%s</font>', sky, Strings.get("tip.boat", lang))
		elseif owner == 0 then
			-- §15ь Л9: что получится — первой строкой: «Расширение · N человек» или «X / Y силы · хватит / не хватает Z».
			local need: number? = nil
			if isCityCell(cell) then
				local rebel = cs.rebelSet[MapDataModule.getProvince(map, cell)] == true
				need = if rebel then Config.Stability.RebelGarrison else Config.Combat.NeutralCityGarrison
			end
			local o = OrderPreview.compute(OrderPreview.fromClient(cs, mine.people, percent, need), lang)
			local color = if o.tone == "good" then hex(Theme.color("Lime")) elseif o.tone == "bad" then alert else gold
			orderLine = string.format('<b><font color="%s">%s</font></b>', color, o.text)
		else
			action = string.format('<font color="%s">%s</font>', alert, Strings.get("tip.attack", lang))
		end
		-- Прогноз до атаки: сосед (не ничья земля, не за морем) — в войне, мобилизации и в мире.
		if action ~= nil and me ~= nil and owner ~= 0 and owner ~= me.id and not overSea(cell) then
			local war = ClientState.warBetween(cs, me.id, owner)
			local active = war ~= nil and (war :: any).active
			local line = preview(me.id, owner, cell, percent, active)
			if line ~= nil then
				action ..= "\n" .. line
			elseif active then
				-- Общей границы у курсора нет — может, через союзника с полным доверием (§15у).
				local via = passageLine(me.id, owner, cell)
				if via ~= nil then
					action ..= "\n" .. via
				end
			end
		end
		if orderLine ~= nil then
			return top .. "\n" .. orderLine .. string.sub(head, #top + 1)
		end
		return if action ~= nil then head .. "\n" .. action else head
	end

	-- §15ь Л12: нижний край верхних панелей над отрезком [x0, x1] (условные px): видимые элементы HUD, прижатые к
	-- верху экрана и не выше TopPanelMaxShare его высоты. Пересчёт не чаще TopScanSec.
	local topCache: { { x0: number, x1: number, bottom: number } } = {}
	local topAt = -math.huge
	local function topEdge(x0: number, x1: number, now: number): number
		local f = UiScale.factor()
		if now - topAt >= Config.Render.Tooltip.TopScanSec then
			topAt = now
			table.clear(topCache)
			local origin = gui.AbsolutePosition
			local maxH = UiScale.size(gui).Y * Config.Render.Tooltip.TopPanelMaxShare
			for _, child in gui:GetChildren() do
				if child == box or not child:IsA("GuiObject") or not child.Visible then
					continue
				end
				local pos = (child.AbsolutePosition - origin) / f
				local size = child.AbsoluteSize / f
				if pos.Y <= Config.Render.Tooltip.TopTouchPx and size.Y > 0 and size.Y <= maxH and size.X > 0 then
					table.insert(topCache, { x0 = pos.X, x1 = pos.X + size.X, bottom = pos.Y + size.Y })
				end
			end
		end
		local edge = 8
		for _, r in topCache do
			if r.x1 > x0 and r.x0 < x1 then
				edge = math.max(edge, r.bottom + 6)
			end
		end
		return edge
	end

	local lastCell, lastPercent, lastAt = -1, -1, 0
	local lastX, lastY = 0, 0
	local function show(cell: number?, x: number, y: number, percent: number)
		if cell == nil then
			box.Visible = false
			lastCell = -1
			return
		end
		-- Перерисовка: другая клетка, другой ползунок или раз в Forecast.PreviewRefreshSec (силы меняются).
		local now = os.clock()
		if cell ~= lastCell or percent ~= lastPercent or now - lastAt >= Config.Forecast.PreviewRefreshSec then
			lastCell, lastPercent, lastAt = cell, percent, now
			text.Text = describe(cell, percent)
		end
		lastX, lastY = x, y
		-- §15ё: не уходит за край экрана (телефон) — у правого / нижнего края переезжает по другую сторону пальца.
		local screen = UiScale.size(gui)
		local size = box.AbsoluteSize / UiScale.factor()
		local bx = if x + 18 + size.X > screen.X - 8 then math.max(8, x - 18 - size.X) else x + 18
		local by = if y + 18 + size.Y > screen.Y - 8 then math.max(8, y - 18 - size.Y) else y + 18
		-- §15ь Л12: не залезает под верхнюю панель (таймер, карточка задачи, места) — ниже её нижнего края.
		local top = topEdge(bx, bx + size.X, now)
		if by < top then
			by = math.min(top, math.max(8, screen.Y - 8 - size.Y))
		end
		box.Position = UDim2.fromOffset(bx, by)
		box.Visible = true
	end

	return {
		show = show,
		-- §15ш Ш1: мышь стоит — подсказка всё равно обновляется (доля, сила, прогноз), не держит старое число.
		tick = function(percent: number)
			if not box.Visible or lastCell < 0 then
				return
			end
			if cs.phase ~= "Play" and cs.phase ~= "Pick" then
				show(nil, 0, 0, 0) -- матч кончился, пока мышь стояла
			else
				show(lastCell, lastX, lastY, percent)
			end
		end,
		setAbilityAim = function(fn: () -> string?)
			abilityAimFn = fn
		end,
		setAiming = function(fn: () -> StrikeForecast.Kind?)
			aimingFn = fn
		end,
		forecast = strikeForecast,
		rangeAt = rangeAt,
	}
end

return table.freeze(MapTooltip)
