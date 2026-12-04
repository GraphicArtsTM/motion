--!strict
--[[
	TargetGuide — первый город — выбор (GDD §15ь Л5, Л7). Варианты ищет сервер (cs.firstOptions — через
	Tutorial.Target.ChoiceDelaySec после старта): прибрежный город (будущий порт) и город в глубине суши (снабжение).
	На карте у каждого — «дышащее» кольцо, подпись «🎯 <город> · у моря → порт» / «· в глубине → снабжение» и одна
	кнопка следующего шага (чистый NextStep.pick): «Расшириться», «Нанять пехоту (нужно ещё N)» или «Отправить N% —
	хватит». Кнопка — это и выбор (намерение firstChoice; атака рядом с городом — тоже выбор, решает сервер): выбранное
	кольцо яркое, другое гаснет (передумать — его кнопкой). Город взят — событие targetTaken с планом: у города на
	Target.PlanSec плашка «ПЛАН: МОРЕ / СУША» с кнопкой стройки (порт / казармы) и тусклое кольцо «→ Дальше: <город>»
	у ближайшего ничьего города от взятого (§15ь Л8, поле next события). На экране старта (Opening) — подпись
	«⭐ Ваша столица».
	Новичку вне обучения (сыграно меньше Target.NewbieMatches) пульсирует рамка вокруг кнопки атаки, пока он не отдал
	первую атаку (в обучении её подсвечивает TutorialPanel).
	§15ь Л12: пока активна задача-город, вариантов на карте нет (одно кольцо — у карточки задачи); они — на экране
	старта и по кнопке «Сменить цель» карточки (setChoosing): у вариантов тогда кнопка «Выбрать», у текущего — нет.
	Кнопка шага — разовый приказ: общий процент атаки не меняется.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraMath = require(Shared:WaitForChild("CameraMath"))
local ClientState = require(Shared:WaitForChild("ClientState"))
local Config = require(Shared:WaitForChild("Config"))
local MapData = require(Shared:WaitForChild("MapData"))
local NextStep = require(Shared:WaitForChild("NextStep"))
local Provinces = require(Shared:WaitForChild("Provinces"))
local Strings = require(Shared:WaitForChild("Strings"))
local Types = require(Shared:WaitForChild("Types"))

local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local UiScale = require(script.Parent:WaitForChild("UiScale"))

type ClientState = ClientState.ClientState
type CameraState = CameraMath.CameraState

export type Deps = {
	send: (kind: string, payload: { [string]: any }) -> (),
	percent: () -> number, -- текущая доля атаки (полоса)
	hireInfantry: () -> (),
	pickBuild: (kind: Types.BuildingKind) -> (), -- включить стройку здания (плашка плана)
}

export type TargetGuide = {
	update: (now: number, state: CameraState, opening: boolean) -> (),
	onEvents: (events: { any }) -> (),
	onAttack: () -> (), -- игрок отдал атаку: пульс кнопки атаки больше не нужен
	-- §15ь Л12: «Сменить цель» — есть ли из чего выбирать, показаны ли варианты, показать / скрыть.
	available: () -> boolean,
	choosing: () -> boolean,
	setChoosing: (on: boolean) -> (),
}

local TargetGuide = {}

local Z_FOCUS = 48 -- рамка у кнопки атаки: над полосой, под наставником обучения
local STEP_EVERY = 0.25 -- шаг у города пересчитывать не чаще, секунд

type Marker = {
	ring: Frame,
	ringStroke: UIStroke,
	box: Frame, -- подпись и кнопка над кольцом
	label: TextLabel,
	button: TextButton,
	buttonPad: UIPadding,
	onPress: (() -> ())?,
}

function TargetGuide.new(
	hudGui: ScreenGui,
	canvas: Frame,
	cs: ClientState,
	map: MapData.MapData,
	provinces: Provinces.ProvinceSet,
	lang: Strings.Lang,
	deps: Deps
): TargetGuide
	local cfg = Config.Tutorial.Target
	local function t(key: string): string
		return Strings.get(key, lang)
	end

	local function newMarker(name: string): Marker
		local ring = Instance.new("Frame")
		ring.Name = name .. "Ring"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.BackgroundColor3 = Theme.Colors.Gold
		ring.BackgroundTransparency = 0.85
		ring.BorderSizePixel = 0
		ring.Active = false
		ring.Visible = false
		ring.ZIndex = 9
		ring.Parent = canvas
		local ringCorner = Instance.new("UICorner")
		ringCorner.CornerRadius = UDim.new(0.5, 0)
		ringCorner.Parent = ring
		local ringStroke = Instance.new("UIStroke")
		ringStroke.Color = Theme.Colors.Gold
		ringStroke.Thickness = 3
		ringStroke.Parent = ring

		-- Подпись и кнопка — плашка над кольцом, читается поверх любой карты.
		local box = Instance.new("Frame")
		box.Name = name
		box.AnchorPoint = Vector2.new(0.5, 1)
		box.AutomaticSize = Enum.AutomaticSize.XY
		box.Size = UDim2.fromOffset(0, 0)
		box.BackgroundColor3 = Theme.Colors.PanelBg
		box.BackgroundTransparency = 0.15
		box.BorderSizePixel = 0
		box.Visible = false
		box.ZIndex = 10
		box.Parent = canvas
		MenuKit.corner(box, 8)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = box
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Vertical
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 4)
		list.Parent = box

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.LayoutOrder = 1
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.Size = UDim2.fromOffset(0, 0)
		label.BackgroundTransparency = 1
		label.FontFace = Theme.FontBold
		label.TextColor3 = Theme.Colors.Gold
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.ZIndex = 11
		label.Parent = box

		local button = MenuKit.button(box, "", "primary", 30, 2)
		button.Name = "Step"
		button.AutomaticSize = Enum.AutomaticSize.X
		button.Size = UDim2.fromOffset(0, 30)
		button.ZIndex = 11
		local buttonPad = Instance.new("UIPadding")
		buttonPad.PaddingLeft = UDim.new(0, 10)
		buttonPad.PaddingRight = UDim.new(0, 10)
		buttonPad.Parent = button

		local marker: Marker = {
			ring = ring,
			ringStroke = ringStroke,
			box = box,
			label = label,
			button = button,
			buttonPad = buttonPad,
			onPress = nil,
		}
		button.Activated:Connect(function()
			local fn = marker.onPress
			if fn ~= nil then
				fn()
			end
		end)
		return marker
	end

	local markers = { newMarker("TargetA"), newMarker("TargetB") }
	local plan = newMarker("TargetPlan")
	local nextMark = newMarker("TargetNext") -- §15ь Л8: куда дальше
	local capitalMark = newMarker("CapitalMark") -- §15ь Л8: «⭐ Ваша столица» на экране старта
	capitalMark.label.TextColor3 = Theme.Colors.Text

	-- Рамка вокруг кнопки атаки (условные пиксели слоя HUD).
	local focus = Instance.new("Frame")
	focus.Name = "TargetFocus"
	focus.BackgroundTransparency = 1
	focus.Active = false
	focus.Visible = false
	focus.ZIndex = Z_FOCUS
	focus.Parent = hudGui
	local focusCorner = Instance.new("UICorner")
	focusCorner.CornerRadius = UDim.new(0, 10)
	focusCorner.Parent = focus
	local focusStroke = MenuKit.stroke(focus, Theme.Colors.Gold, 3)

	local attacked = false
	local planCell = -1
	local planKind = ""
	local planUntil = 0
	local nextCell = -1
	local steps: { [number]: NextStep.Step } = {} -- клетка → шаг (пересчёт раз в STEP_EVERY)
	local stepsAt = -math.huge
	local choosing = false -- §15ь Л12: варианты показаны кнопкой «Сменить цель»

	local function cityName(cell: number): string
		local name = Provinces.cityName(provinces, map, cell)
		return if lang == "en" then name.en else name.ru
	end

	-- Новичок вне обучения: пульс кнопки атаки.
	local function newbie(): boolean
		local p = cs.profile
		return cs.tutorialStep == nil and p ~= nil and p.matches < cfg.NewbieMatches
	end

	-- Факты для шага у города: своя земля рядом, атака на ничью землю, войска дома и в ней, гарнизон.
	local function stepFor(cell: number): NextStep.Step
		local me = cs.myNation or -1
		local home = 0
		local forces = cs.myForces
		if forces ~= nil then
			for _, kf in forces.kinds do
				home += kf.home
			end
		end
		local onFront, attacking = 0, false
		local stats = cs.stats
		if stats ~= nil then
			for _, a in stats.attacks do
				if a.attacker == me and a.target == 0 then
					attacking = true
					onFront += math.max(0, a.power)
				end
			end
		end
		local rebel = cs.rebelSet[MapData.getProvince(map, cell)] == true
		return NextStep.pick({
			near = NextStep.nearOwn(cs.width, cs.height, cell, cfg.ExpandCells, me, function(i: number): number
				return ClientState.ownerAt(cs, i)
			end),
			attacking = attacking,
			home = home,
			onFront = onFront,
			percent = deps.percent(),
			need = if rebel then Config.Stability.RebelGarrison else Config.Combat.NeutralCityGarrison,
			steps = Config.Render.CommandBar.Percents,
		})
	end

	local function stepText(s: NextStep.Step): string
		if s.kind == "expand" then
			return t("target.step.expand")
		elseif s.kind == "hire" then
			return string.format(t("target.step.hire"), Strings.formatInt(math.ceil(s.missing)))
		end
		return string.format(t("target.step.send"), math.round(s.percent * 100))
	end

	-- Нажатие шага: выбор города и само действие.
	local function press(cell: number, s: NextStep.Step)
		deps.send("firstChoice", { cell = cell })
		if s.kind == "hire" then
			deps.hireInfantry()
			return
		end
		-- §15ь Л12: разовый приказ — доля шага, ползунок атаки не трогаем.
		deps.send("attack", { target = 0, percent = s.percent, focus = cell })
		stepsAt = -math.huge -- пересчитать сразу
	end

	local function place(mk: Marker, cell: number, now: number, state: CameraState, showRing: boolean, dim: boolean)
		local zoom = state.zoom
		local cx, cy = cell % cs.width, cell // cs.width
		local x = (CameraMath.cellEdge(zoom, cx) + CameraMath.cellEdge(zoom, cx + 1)) / 2
		local y = (CameraMath.cellEdge(zoom, cy) + CameraMath.cellEdge(zoom, cy + 1)) / 2
		local pulse = if dim then 0 else 0.5 + 0.5 * math.sin(now * 2 * math.pi / cfg.PulseSec)
		local side = math.max(cfg.RingMinPx * 2, cfg.RingCells * 2 * zoom) * (1 + 0.15 * pulse)
		mk.ring.Position = UDim2.fromOffset(x, y)
		mk.ring.Size = UDim2.fromOffset(side, side)
		mk.ringStroke.Transparency = if dim then 0.7 else 0.1 + 0.4 * pulse
		mk.ring.BackgroundTransparency = if dim then 0.95 else 0.85
		mk.ring.Visible = showRing
		-- Подписи карты растут с экраном (§15ш Ш4): размеры × UiScale.factor.
		local f = UiScale.factor()
		mk.label.TextSize = math.floor(15 * f + 0.5)
		mk.label.TextTransparency = if dim then 0.4 else 0
		mk.button.TextSize = math.floor(14 * f + 0.5)
		mk.button.Size = UDim2.fromOffset(0, math.floor(30 * f + 0.5))
		mk.button.BackgroundTransparency = if dim then 0.5 else 0
		mk.button.TextTransparency = if dim then 0.3 else 0
		mk.box.BackgroundTransparency = if dim then 0.45 else 0.15
		mk.box.Position = UDim2.fromOffset(x, y - side / 2 - 4)
		mk.button.Visible = mk.onPress ~= nil
		mk.box.Visible = true
	end

	local function hide(mk: Marker)
		mk.ring.Visible = false
		mk.box.Visible = false
		mk.onPress = nil
	end

	local function update(now: number, state: CameraState, opening: boolean)
		local me = if cs.myNation ~= nil then cs.nations[cs.myNation] else nil
		local playing = cs.phase == "Play" and me ~= nil and me.alive and not cs.demo
		if not playing then
			hide(markers[1])
			hide(markers[2])
			hide(plan)
			hide(nextMark)
			hide(capitalMark)
			focus.Visible = false
			return
		end
		-- §15ь Л8: столица на виду на экране старта.
		local cap = if me ~= nil then me.capital else nil
		if opening and cap ~= nil then
			capitalMark.label.Text = t("target.capital")
			capitalMark.onPress = nil
			place(capitalMark, cap, now, state, false, false)
		else
			hide(capitalMark)
		end

		-- Варианты первого города.
		local opts = cs.firstOptions
		if #opts == 0 then
			choosing = false
		end
		-- §15ь Л12: при задаче-городе варианты — только на экране старта и по «Сменить цель».
		local msg = cs.task
		local task = if msg ~= nil then msg.task else nil
		local current = if task ~= nil and task.kind == "City" and task.target == 0 then task.cell else nil
		local showOpts = opening or choosing or current == nil
		if now - stepsAt >= STEP_EVERY then
			stepsAt = now
			table.clear(steps)
			for _, o in opts do
				steps[o.cell] = stepFor(o.cell)
			end
		end
		local chosen = cs.firstTarget
		for i, mk in markers do
			local o = opts[i]
			local s = if o ~= nil then steps[o.cell] else nil
			if o == nil or s == nil or not showOpts then
				hide(mk)
				continue
			end
			local key = if o.kind == "coast" then "target.coast" else "target.inland"
			mk.label.Text = string.format(t(key), cityName(o.cell))
			local cell, step = o.cell, s
			if choosing and not opening then
				-- Выбор цели: у текущей кнопки нет, у другой — «Выбрать» (только выбор, без приказа).
				local isCurrent = cell == (current or chosen)
				mk.button.Text = t("target.choose")
				mk.onPress = if isCurrent
					then nil
					else function()
						deps.send("firstChoice", { cell = cell })
						choosing = false
					end
				place(mk, o.cell, now, state, true, isCurrent)
				continue
			end
			mk.button.Text = stepText(s)
			mk.onPress = function()
				press(cell, step)
			end
			place(mk, o.cell, now, state, true, chosen ~= nil and chosen ~= o.cell)
		end

		-- План партии после взятия первого города.
		if now < planUntil and planCell >= 0 then
			local coast = planKind == "coast"
			plan.label.Text = string.format(t("target.taken"), cityName(planCell))
				.. "\n"
				.. (
					if coast
						then t("target.plan.coast")
						else string.format(t("target.plan.inland"), Config.Combat.SupplyRange)
				)
			plan.button.Text = t(if coast then "target.plan.port" else "target.plan.barracks")
			plan.onPress = function()
				deps.pickBuild(if coast then "Port" else "Barracks")
				planUntil = 0
			end
			place(plan, planCell, now, state, false, false)
			if nextCell >= 0 then
				nextMark.label.Text = string.format(t("target.next"), cityName(nextCell))
				nextMark.onPress = nil
				place(nextMark, nextCell, now, state, true, true)
			else
				hide(nextMark)
			end
		else
			hide(plan)
			hide(nextMark)
		end

		-- Пульс кнопки атаки: новичку вне обучения, пока есть варианты и он не атаковал.
		local g: GuiObject? = nil
		if #opts > 0 and not attacked and newbie() then
			local bar = hudGui:FindFirstChild("CommandBar", true)
			local found = if bar ~= nil then bar:FindFirstChild("Attack") else nil
			g = if found ~= nil and found:IsA("GuiObject") then found else nil
		end
		local node: Instance? = g
		local shown = g ~= nil and hudGui.Enabled
		while shown and node ~= nil and node ~= hudGui do
			if node:IsA("GuiObject") and not node.Visible then
				shown = false
			end
			node = node.Parent
		end
		if g == nil or not shown then
			focus.Visible = false
			return
		end
		local f = UiScale.factor()
		local pos = (g.AbsolutePosition - hudGui.AbsolutePosition) / f
		local size = g.AbsoluteSize / f
		focus.Position = UDim2.fromOffset(pos.X - 5, pos.Y - 5)
		focus.Size = UDim2.fromOffset(size.X + 10, size.Y + 10)
		local pulse = 0.5 + 0.5 * math.sin(now * 2 * math.pi / cfg.PulseSec)
		focusStroke.Transparency = 0.5 * pulse
		focusStroke.Thickness = 2 + 2 * (1 - pulse)
		focus.Visible = true
	end

	local function onEvents(events: { any })
		for _, e in events do
			if
				type(e) == "table"
				and e.kind == "targetTaken"
				and e.nation == cs.myNation
				and type(e.cell) == "number"
			then
				planCell = e.cell
				planKind = if e.plan == "coast" then "coast" else "inland"
				nextCell = if type(e.next) == "number" then e.next else -1
				planUntil = os.clock() + cfg.PlanSec
			end
		end
	end

	return {
		update = update,
		onEvents = onEvents,
		onAttack = function()
			attacked = true
		end,
		available = function(): boolean
			return #cs.firstOptions > 1
		end,
		choosing = function(): boolean
			return choosing
		end,
		setChoosing = function(on: boolean)
			choosing = on and #cs.firstOptions > 1
		end,
	}
end

return table.freeze(TargetGuide)
