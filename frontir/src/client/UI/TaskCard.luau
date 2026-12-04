--!strict
--[[
	TaskCard — задача матча (GDD §15й Й1): карточка «ЗАДАЧА» сверху по центру (столбик TopCenter): значок вида,
	что сделать, прогресс, таймер, награда и серия; нажатие — камера к цели, «×» — пропустить (намерение taskSkip).
	Цель-город на карте — «дышащее» золотое кольцо (рамка на canvas). Выполнено — карточка вспыхивает золотом
	«Выполнено! +$N», не успели — гаснет «Не успели»; новая — «выпрыгивает». Данные — cs.task (раз в секунду),
	таймер идёт сам (ClientState.taskLeft); события taskNew / taskDone / taskFailed — сразу.
	§15ь Л10: одна активная цель — сразу под таймером (вне счёта карточек HudFocus), кнопка «📍 Показать на карте» видна
	у задачи любого вида.
	§15ь Л12: одна главная кнопка по ситуации (чистый TaskAction): «Нанять пехоту» → «Найм…» → «📍 К городу» →
	«Отправить N силы» (разовый приказ, общий процент не меняется; первое нажатие — подтверждение «уйдёт N силы и M
	людей»). Вторая — «Сменить цель» (показать варианты первого города). На телефоне плашки прогноза под кольцом нет.
	§15ь Л14: первым шагом — «Расшириться к городу» (своя земля далеко, атаки нет); у кольца — название города;
	setFolded — задание свёрнуто в кнопку-флажок (телефон, пока открыта карточка державы), нажатие — onFlag.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityForce = require(Shared:WaitForChild("CityForce"))
local CameraMath = require(Shared:WaitForChild("CameraMath"))
local ClientState = require(Shared:WaitForChild("ClientState"))
local Config = require(Shared:WaitForChild("Config"))
local MapData = require(Shared:WaitForChild("MapData"))
local NextStep = require(Shared:WaitForChild("NextStep"))
local OrderPreview = require(Shared:WaitForChild("OrderPreview"))
local Provinces = require(Shared:WaitForChild("Provinces"))
local Strings = require(Shared:WaitForChild("Strings"))
local TaskAction = require(Shared:WaitForChild("TaskAction"))

local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local UiScale = require(script.Parent:WaitForChild("UiScale"))
local Session = require(script.Parent.Parent:WaitForChild("Session"))

type ClientState = ClientState.ClientState
type CameraState = CameraMath.CameraState

export type TaskCard = {
	frame: Frame,
	update: (now: number, state: CameraState) -> (),
	onEvents: (events: { any }) -> (),
	setCompact: (on: boolean) -> (),
	setFolded: (on: boolean) -> (), -- §15ь Л14: свернуть в кнопку-флажок
	onFlag: (fn: () -> ()) -> (), -- нажатие на флажок
}

local ICONS: { [string]: string } = { City = "City", Land = "land", Build = "build", Front = "army" }
local KEYS: { [string]: string } = { Barracks = "2", Factory = "3", Housing = "4" }

-- §15ь Л6, Л12: доля атаки (только прочитать — приказ карточки разовый), найм пехоты и «Сменить цель».
export type AttackShare = {
	percent: () -> number,
	people: () -> number, -- люди дома (уйдут с приказом людьми × долю)
	hireInfantry: () -> (),
	changeTarget: { available: () -> boolean, active: () -> boolean, toggle: () -> () },
}

local TaskCard = {}

function TaskCard.new(
	gui: ScreenGui,
	canvas: Frame,
	cs: ClientState,
	map: MapData.MapData,
	provinces: Provinces.ProvinceSet,
	lang: Strings.Lang,
	send: (kind: string, payload: any) -> (),
	focus: (cell: number) -> (),
	attack: AttackShare
): TaskCard
	local cfg = Config.Render.Task
	local function t(key: string): string
		return Strings.get(key, lang)
	end

	local frame = Instance.new("Frame")
	frame.Name = "TaskCard"
	frame.Size = UDim2.fromOffset(cfg.WidthPx, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundColor3 = Theme.Colors.PanelBg
	frame.BackgroundTransparency = Theme.PanelAlpha
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui
	frame:SetAttribute("FrontirStyled", true)
	MenuKit.corner(frame, 10)
	MenuKit.pad(frame, 12, 8)
	MenuKit.stroke(frame, Theme.Colors.Gold, 1)
	local pop = Instance.new("UIScale")
	pop.Parent = frame
	-- Содержимое — столбиком в body; кнопка «к цели» — поверх body (вне раскладки).
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Parent = frame
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = body

	-- Ряд 1: значок | «ЗАДАЧА · серия» и текст | награда и таймер | «×».
	local top = Instance.new("Frame")
	top.Name = "Top"
	top.BackgroundTransparency = 1
	top.Size = UDim2.new(1, 0, 0, 40)
	top.LayoutOrder = 1
	top.Parent = body
	local iconHost = Instance.new("Frame")
	iconHost.Name = "IconHost"
	iconHost.BackgroundTransparency = 1
	iconHost.Size = UDim2.fromOffset(36, 36)
	iconHost.Position = UDim2.fromOffset(0, 2)
	iconHost.Parent = top
	local head = MenuKit.label(top, t("task.title"), 12, Theme.Colors.Gold, true)
	head.Position = UDim2.fromOffset(44, 0)
	local text = MenuKit.label(top, "", 16, Theme.Colors.Text, true)
	text.Position = UDim2.fromOffset(44, 16)
	text.AutomaticSize = Enum.AutomaticSize.None
	text.Size = UDim2.new(1, -170, 0, 22)
	text.TextTruncate = Enum.TextTruncate.AtEnd
	local reward = MenuKit.label(top, "", 18, Theme.Colors.Gold, true)
	reward.AnchorPoint = Vector2.new(1, 0)
	reward.Position = UDim2.new(1, -30, 0, 0)
	reward.TextXAlignment = Enum.TextXAlignment.Right
	local timer = MenuKit.label(top, "", 14, Theme.Colors.Muted, true)
	timer.AnchorPoint = Vector2.new(1, 0)
	timer.Position = UDim2.new(1, -30, 0, 22)
	timer.TextXAlignment = Enum.TextXAlignment.Right
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.fromScale(1, 0)
	skip.Size = UDim2.fromOffset(24, 24)
	skip.BackgroundColor3 = Theme.Colors.Slate
	skip.BorderSizePixel = 0
	skip.FontFace = Theme.FontBold
	skip.TextSize = 14
	skip.TextColor3 = Theme.Colors.Muted
	skip.Text = "×"
	skip.ZIndex = 3
	skip.Parent = top
	MenuKit.corner(skip, 6)

	-- Ряд 2: полоса прогресса и «сколько из скольких».
	local barRow = Instance.new("Frame")
	barRow.Name = "Progress"
	barRow.BackgroundTransparency = 1
	barRow.Size = UDim2.new(1, 0, 0, 14)
	barRow.LayoutOrder = 2
	barRow.Parent = body
	local bar = MenuKit.bar(barRow, 6, Theme.Colors.Gold)
	bar.frame.AnchorPoint = Vector2.new(0, 0.5)
	bar.frame.Position = UDim2.fromScale(0, 0.5)
	bar.frame.Size = UDim2.new(1, -96, 0, 6)
	local count = MenuKit.label(barRow, "", 12, Theme.Colors.Muted, true)
	count.AnchorPoint = Vector2.new(1, 0.5)
	count.Position = UDim2.fromScale(1, 0.5)
	count.TextXAlignment = Enum.TextXAlignment.Right

	-- Ряд 3: как это сделать.
	local hint = MenuKit.wrapLabel(body, "", 12, Theme.Colors.Muted, 3)
	hint.Name = "Hint"

	-- §15ь Л6, ряд 4: хватит ли силы на ничейный город («Отправишь 150 из 300 нужной силы»).
	local force = MenuKit.wrapLabel(body, "", 13, Theme.Colors.Text, 4)
	force.Name = "Force"
	force.RichText = true
	force.Visible = false
	-- Ряд 5: главная кнопка по ситуации и «Сменить цель» (кнопки — над невидимой кнопкой «к цели» во всю карточку).
	local actions = Instance.new("Frame")
	actions.Name = "Actions"
	actions.BackgroundTransparency = 1
	actions.Size = UDim2.new(1, 0, 0, 30)
	actions.LayoutOrder = 5
	actions.Visible = false
	actions.Parent = body
	MenuKit.list(actions, 6, true)
	local mainBtn = MenuKit.button(actions, "", "primary", 30, 1)
	mainBtn.Name = "Main"
	mainBtn.Size = UDim2.new(1, 0, 0, 30)
	mainBtn.TextSize = 13
	mainBtn.TextTruncate = Enum.TextTruncate.AtEnd
	mainBtn.ZIndex = 3
	local mainColor = mainBtn.BackgroundColor3
	local switchBtn = MenuKit.button(actions, t("task.changeTarget"), "normal", 30, 2)
	switchBtn.Name = "ChangeTarget"
	switchBtn.Size = UDim2.new(0.38, -3, 0, 30)
	switchBtn.TextSize = 12
	switchBtn.TextTruncate = Enum.TextTruncate.AtEnd
	switchBtn.ZIndex = 3
	-- §15ь Л12: что делает главная кнопка сейчас; разовый приказ ждёт второго нажатия до confirmUntil.
	local action: TaskAction.Action? = nil
	local confirmUntil = 0
	local inView = false

	-- Нажатие на карточку — камера к цели (кнопка под «×»).
	local hit = Instance.new("TextButton")
	hit.Name = "Focus"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 2
	hit.Parent = frame

	-- Кольцо цели на карте.
	local ring = Instance.new("Frame")
	ring.Name = "TaskRing"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundColor3 = Theme.Colors.Gold
	ring.BackgroundTransparency = 0.88
	ring.BorderSizePixel = 0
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
	-- §15ь Л11: прогноз приказа под кольцом — «Отправишь 150 силы · нужно 300 — не хватает 150».
	local forecast = Instance.new("TextLabel")
	forecast.Name = "TaskForecast"
	forecast.AnchorPoint = Vector2.new(0.5, 0)
	forecast.AutomaticSize = Enum.AutomaticSize.X
	forecast.Size = UDim2.fromOffset(0, cfg.ForecastPx + 8)
	forecast.BackgroundColor3 = Theme.Colors.PanelBg
	forecast.BackgroundTransparency = 0.25
	forecast.BorderSizePixel = 0
	forecast.FontFace = Theme.FontBold
	forecast.TextSize = cfg.ForecastPx
	forecast.TextColor3 = Theme.Colors.Text
	forecast.Visible = false
	forecast.ZIndex = 9
	forecast.Parent = canvas
	local forecastPad = Instance.new("UIPadding")
	forecastPad.PaddingLeft = UDim.new(0, 8)
	forecastPad.PaddingRight = UDim.new(0, 8)
	forecastPad.Parent = forecast
	local forecastCorner = Instance.new("UICorner")
	forecastCorner.CornerRadius = UDim.new(0, 6)
	forecastCorner.Parent = forecast
	local forecastStroke = Instance.new("UIStroke")
	forecastStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	forecastStroke.Thickness = 1.5
	forecastStroke.Parent = forecast
	-- §15ь Л14: название города-цели над кольцом (метки вариантов при задании не показываем).
	local nameTag = Instance.new("TextLabel")
	nameTag.Name = "TaskCityName"
	nameTag.AnchorPoint = Vector2.new(0.5, 1)
	nameTag.AutomaticSize = Enum.AutomaticSize.X
	nameTag.Size = UDim2.fromOffset(0, cfg.ForecastPx + 6)
	nameTag.BackgroundTransparency = 1
	nameTag.FontFace = Theme.FontBold
	nameTag.TextSize = cfg.ForecastPx
	nameTag.TextColor3 = Theme.Colors.Gold
	nameTag.TextStrokeTransparency = 0.3
	nameTag.TextStrokeColor3 = Theme.Colors.Backdrop
	nameTag.Visible = false
	nameTag.ZIndex = 9
	nameTag.Parent = canvas
	-- §15ь Л14: свёрнутое задание — кнопка-флажок на месте карточки.
	local flag = Instance.new("TextButton")
	flag.Name = "TaskFlag"
	flag.Size = UDim2.fromOffset(cfg.FlagPx, cfg.FlagPx)
	flag.BackgroundColor3 = Theme.Colors.PanelBg
	flag.BorderSizePixel = 0
	flag.FontFace = Theme.FontBold
	flag.TextSize = math.floor(cfg.FlagPx * 0.55)
	flag.Text = "🚩"
	flag.Visible = false
	flag.ZIndex = 3
	flag.Parent = frame
	MenuKit.corner(flag, 8)
	MenuKit.stroke(flag, Theme.Colors.Gold, 1)
	local folded = false
	local flagFn: () -> () = function() end
	Session.connect(flag.Activated, function()
		flagFn()
	end)
	local nearCache: { cell: number, at: number, near: boolean } = { cell = -1, at = -math.huge, near = true }
	local pingUntil = 0
	local blinkUntil = 0
	local lastPercent = -1

	local shownId = 0
	local shownKind = ""
	local flashUntil = 0
	local flashText = ""
	local flashGood = false
	local compact = false

	local function nationName(id: number): string
		local n = cs.nations[id]
		if n == nil then
			return "?"
		end
		return if lang == "en" then n.nameEn else n.name
	end
	local function cityName(cell: number): string
		local name = Provinces.cityName(provinces, map, cell)
		return if lang == "en" then name.en else name.ru
	end
	local function clock(sec: number): string
		local s = math.max(0, math.ceil(sec))
		return string.format("%d:%02d", s // 60, s % 60)
	end
	local function target(): number?
		local msg = cs.task
		local task = if msg ~= nil then msg.task else nil
		if task == nil then
			return nil
		end
		if task.kind == "City" then
			return task.cell
		elseif task.kind == "Front" then
			local n = cs.nations[task.target]
			return if n ~= nil then n.capital else nil
		end
		local me = if cs.myNation ~= nil then cs.nations[cs.myNation] else nil
		return if me ~= nil then me.capital else nil
	end

	Session.connect(skip.Activated, function()
		send("taskSkip", {})
	end)
	Session.connect(hit.Activated, function()
		local c = target()
		if c ~= nil then
			focus(c)
		end
	end)
	local function goTo()
		local c = target()
		if c ~= nil then
			focus(c)
			pingUntil = os.clock() + cfg.PingSec -- §15ь Л11: кольцо вспыхивает — «вот он»
		end
	end
	Session.connect(mainBtn.Activated, function()
		local a = action
		if a == nil or a.kind == "goto" then
			goTo()
		elseif a.kind == "hire" then
			attack.hireInfantry()
		elseif a.kind == "expand" then
			-- §15ь Л14: людьми к городу текущей долей (ползунок не трогаем).
			local msg = cs.task
			local task = if msg ~= nil then msg.task else nil
			if task ~= nil and task.kind == "City" then
				send("attack", { target = 0, percent = a.percent, focus = task.cell })
			end
		elseif a.kind == "send" then
			local msg = cs.task
			local task = if msg ~= nil then msg.task else nil
			local now = os.clock()
			if task == nil or task.kind ~= "City" then
				return
			end
			if now >= confirmUntil then
				confirmUntil = now + cfg.ConfirmSec -- первое нажатие — показать, сколько уйдёт
				return
			end
			confirmUntil = 0
			-- §15ь Л12: разовый приказ своей долей — ползунок атаки и HUD не меняются.
			send("attack", { target = 0, percent = a.percent, focus = task.cell })
		end
	end)
	Session.connect(switchBtn.Activated, function()
		attack.changeTarget.toggle()
	end)

	-- §15ь Л6: сила атаки на ничью землю — дома × доля + уже идущая атака на ничью землю.
	local function cityPlan(cell: number): CityForce.Plan
		local home = 0
		local forces = cs.myForces
		if forces ~= nil then
			for _, kf in forces.kinds do
				home += kf.home
			end
		end
		local onFront = 0
		local stats = cs.stats
		if stats ~= nil then
			for _, a in stats.attacks do
				if a.attacker == cs.myNation and a.target == 0 then
					onFront += math.max(0, a.power)
				end
			end
		end
		local rebel = cs.rebelSet[MapData.getProvince(map, cell)] == true
		local need = if rebel then Config.Stability.RebelGarrison else Config.Combat.NeutralCityGarrison
		return CityForce.plan(home, onFront, attack.percent(), need, Config.Render.CommandBar.Percents)
	end

	-- Есть ли сухопутные войска в очереди найма.
	local function hiring(): boolean
		local forces = cs.myForces
		return forces ~= nil and #forces.queue > 0
	end

	-- Строка силы и кнопки под задачей.
	local function fillActions(task: ClientState.TaskInfo)
		local neutral = task.kind == "City" and task.target == 0
		local a: TaskAction.Action? = nil
		if neutral then
			local plan = cityPlan(task.cell)
			local home = 0
			local forces = cs.myForces
			if forces ~= nil then
				for _, kf in forces.kinds do
					home += kf.home
				end
			end
			local onFront = math.max(0, plan.send - home * math.clamp(attack.percent(), 0, 1))
			-- §15ь Л14: своя земля у города и атака на ничью землю — для шага «Расшириться» (рядом — раз в NearSec).
			local me = cs.myNation or -1
			local clockNow = os.clock()
			if nearCache.cell ~= task.cell or clockNow - nearCache.at >= cfg.NearSec then
				nearCache.cell, nearCache.at = task.cell, clockNow
				nearCache.near = NextStep.nearOwn(
					cs.width,
					cs.height,
					task.cell,
					Config.Tutorial.Target.ExpandCells,
					me,
					function(i: number): number
						return ClientState.ownerAt(cs, i)
					end
				)
			end
			local attacking = false
			local stats = cs.stats
			if stats ~= nil then
				for _, at in stats.attacks do
					if at.attacker == me and at.target == 0 then
						attacking = true
						break
					end
				end
			end
			a = TaskAction.pick({
				home = home,
				onFront = onFront,
				need = plan.need,
				people = attack.people(),
				hiring = hiring(),
				inView = inView,
				near = nearCache.near,
				attacking = attacking,
				percent = attack.percent(),
			})
			-- Одна строка силы: сколько есть (дома и в атаке) из нужного.
			local line = string.format(
				t("task.City.force"),
				Strings.formatInt(math.floor(home + onFront + 0.5)),
				Strings.formatInt(plan.need)
			)
			local missing = if a ~= nil then a.missing else 0
			force.Text = if missing > 0
				then string.format(
					'<font color="#%s">%s · %s</font>',
					Theme.Colors.Alert:ToHex(),
					line,
					string.format(t("task.City.missing"), Strings.formatInt(missing))
				)
				else string.format(
					'<font color="#%s">%s · %s</font>',
					Theme.color("Lime"):ToHex(),
					line,
					t("task.City.enough")
				)
		end
		action = a
		force.Visible = neutral
		local now = os.clock()
		if a == nil or a.kind ~= "send" then
			confirmUntil = 0
		end
		-- Главная кнопка — одна, по ситуации (§15ь Л12).
		local primary = true
		if a == nil then
			-- §15ь Л10, Л11: задачи без приказа — к цели (город назван, остальные — «Показать на карте»).
			mainBtn.Text = if task.kind == "City"
				then string.format(t("task.goto"), cityName(task.cell))
				else t("task.showOnMap")
			primary = false
		elseif a.kind == "expand" then
			mainBtn.Text = t("target.step.expand")
		elseif a.kind == "hire" then
			mainBtn.Text = t("task.act.hire")
		elseif a.kind == "hiring" then
			mainBtn.Text = t("task.act.hiring")
			primary = false
		elseif a.kind == "goto" then
			mainBtn.Text = string.format(t("task.goto"), cityName(task.cell))
		elseif now < confirmUntil then
			mainBtn.Text = string.format(
				t("task.act.confirm"),
				Strings.formatInt(a.force),
				Strings.formatInt(a.people),
				OrderPreview.peopleWord(a.people, lang)
			)
		else
			mainBtn.Text = string.format(t("task.act.send"), Strings.formatInt(a.force))
		end
		local confirming = a ~= nil and a.kind == "send" and now < confirmUntil
		mainBtn.BackgroundColor3 = if confirming
			then Theme.Colors.Gold
			elseif primary then mainColor
			else Theme.Colors.Slate
		mainBtn.AutoButtonColor = a == nil or a.kind ~= "hiring"
		mainBtn.Visible = target() ~= nil
		-- «Сменить цель» — пока есть варианты первого города (§15ь Л12).
		local canSwitch = neutral and attack.changeTarget.available()
		switchBtn.Visible = canSwitch
		switchBtn.Text = t(if attack.changeTarget.active() then "task.keepTarget" else "task.changeTarget")
		mainBtn.Size = if canSwitch then UDim2.new(0.62, -3, 0, 30) else UDim2.new(1, 0, 0, 30)
		actions.Visible = mainBtn.Visible or canSwitch
	end

	local function setIcon(kind: string)
		for _, child in iconHost:GetChildren() do
			child:Destroy()
		end
		local icon = MenuKit.icon(iconHost, ICONS[kind] or "quests", if compact then 3 else 4)
		icon.Position = UDim2.fromOffset(2, 2)
	end

	local function fill(task: ClientState.TaskInfo, msg: ClientState.TaskMessage, now: number)
		if task.kind == "City" then
			text.Text = string.format(t("task.City"), cityName(task.cell))
			hint.Text = UiScale.touchText(frame, t(if task.target ~= 0 then "task.City.enemy" else "task.City.hint"))
		elseif task.kind == "Land" then
			local pct = math.floor(task.need / math.max(1, msg.land) * 1000 + 0.5) / 10
			text.Text = string.format(t("task.Land"), tostring(pct))
			hint.Text = t("task.Land.hint")
		elseif task.kind == "Build" then
			text.Text = string.format(t("task.Build"), t("building." .. task.building))
			hint.Text = UiScale.touchText(frame, string.format(t("task.Build.hint"), KEYS[task.building] or "B"))
		else
			text.Text = string.format(t("task.Front"), Strings.formatInt(task.need), nationName(task.target))
			hint.Text = t("task.Front.hint")
		end
		local mul = 1 + Config.Tasks.Streak.Step * msg.streak
		head.Text = t("task.title")
			.. (
				if msg.streak > 0
					then "  ·  " .. string.format(t("task.streak"), tostring(math.min(mul, Config.Tasks.Streak.Max)))
					else ""
			)
		reward.Text = string.format(t("task.reward"), Strings.formatInt(task.reward))
		local left = ClientState.taskLeft(cs, now) / math.max(ClientState.simRate(cs), 1e-3)
		timer.Text = clock(left)
		timer.TextColor3 = if left <= cfg.UrgentSec then Theme.Colors.Alert else Theme.Colors.Muted
		-- Прогресс: земля и фронт — клетками, город и стройка — временем (полоса тает).
		if task.kind == "Land" then
			local done = math.max(0, task.have - task.base)
			local need = math.max(1, task.need - task.base)
			bar.set(done / need)
			count.Text = string.format(t("task.progress"), Strings.formatInt(done), Strings.formatInt(need))
		elseif task.kind == "Front" then
			bar.set(task.have / math.max(1, task.need))
			count.Text = string.format(t("task.progress"), Strings.formatInt(task.have), Strings.formatInt(task.need))
		else
			bar.set(ClientState.taskLeft(cs, now) / math.max(1, task.total))
			count.Text = ""
		end
		hint.Visible = not compact
	end

	local function update(now: number, state: CameraState)
		local msg = cs.task
		local task = if msg ~= nil then msg.task else nil
		local me = if cs.myNation ~= nil then cs.nations[cs.myNation] else nil
		local playing = cs.phase == "Play" and me ~= nil and me.alive
		local flashing = now < flashUntil
		frame.Visible = playing and (task ~= nil or flashing)
		if not frame.Visible then
			ring.Visible = false
			forecast.Visible = false
			nameTag.Visible = false
			return
		end
		skip.Visible = not flashing
		-- §15ь Л14: свёрнуто — только флажок (кольцо и название на карте остаются).
		body.Visible = not folded
		hit.Visible = not folded
		flag.Visible = folded
		if flashing then
			force.Visible = false
			actions.Visible = false
			text.Text = flashText
			text.TextColor3 = if flashGood then Theme.Colors.Gold else Theme.Colors.Muted
			reward.Text = ""
			timer.Text = ""
			count.Text = ""
			hint.Visible = false
			bar.set(if flashGood then 1 else 0)
			local k = math.clamp((flashUntil - now) / cfg.FlashSec, 0, 1)
			frame.BackgroundColor3 = if flashGood
				then Theme.Colors.PanelBg:Lerp(Theme.Colors.Gold, 0.35 * k)
				else Theme.Colors.PanelBg
			frame.BackgroundTransparency = if flashGood then Theme.PanelAlpha else 0.3 + 0.5 * (1 - k)
			ring.Visible = false
			forecast.Visible = false
			nameTag.Visible = false
			return
		end
		frame.BackgroundColor3 = Theme.Colors.PanelBg
		frame.BackgroundTransparency = Theme.PanelAlpha
		text.TextColor3 = Theme.Colors.Text
		if task == nil or msg == nil then
			ring.Visible = false
			forecast.Visible = false
			nameTag.Visible = false
			return
		end
		if task.id ~= shownId then
			shownId = task.id
			pop.Scale = 0.85
			TweenService:Create(pop, TweenInfo.new(cfg.SlideSec, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1,
			}):Play()
		end
		if task.kind ~= shownKind then
			shownKind = task.kind
			setIcon(task.kind)
		end
		fill(task, msg, now)
		fillActions(task)
		-- Кольцо вокруг города-цели: «дышит», не меньше RingMinPx на экране.
		if task.kind == "City" then
			local zoom = state.zoom
			local cx, cy = task.cell % cs.width, task.cell // cs.width
			local x = (CameraMath.cellEdge(zoom, cx) + CameraMath.cellEdge(zoom, cx + 1)) / 2
			local y = (CameraMath.cellEdge(zoom, cy) + CameraMath.cellEdge(zoom, cy + 1)) / 2
			local pulse = 0.5 + 0.5 * math.sin(now * 2 * math.pi / cfg.PulseSec)
			local base = math.max(cfg.RingMinPx * 2, cfg.RingCells * 2 * zoom)
			local side = base * (1 + 0.15 * pulse)
			-- §15ь Л11: после «📍 К городу» кольцо сходится к городу из широкого.
			local clockNow = os.clock()
			local ping = math.clamp((pingUntil - clockNow) / cfg.PingSec, 0, 1)
			side *= 1 + (cfg.PingGrow - 1) * ping * ping
			ring.Position = UDim2.fromOffset(x, y)
			ring.Size = UDim2.fromOffset(side, side)
			ringStroke.Transparency = if ping > 0 then 0 else 0.1 + 0.4 * pulse
			ringStroke.Thickness = 3 + 3 * ping
			ring.Visible = true
			nameTag.Text = "🎯 " .. cityName(task.cell)
			nameTag.TextSize = math.floor(cfg.ForecastPx * UiScale.factor() + 0.5)
			nameTag.Position = UDim2.fromOffset(x, y - side / 2 - cfg.ForecastGapPx)
			nameTag.Visible = true
			-- §15ь Л12: город «в кадре» — кольцо не у края экрана (позиция прошлого кадра).
			local center = ring.AbsolutePosition + ring.AbsoluteSize / 2 - gui.AbsolutePosition
			local margin = cfg.InViewMarginPx * UiScale.factor()
			local size = gui.AbsoluteSize
			inView = center.X >= margin
				and center.Y >= margin
				and center.X <= size.X - margin
				and center.Y <= size.Y - margin
			-- §15ь Л11: прогноз под кольцом — сколько уйдёт при текущей доле; новая доля — надпись мигает.
			if task.target == 0 and not compact then -- §15ь Л12: на телефоне нехватка — только в карточке
				local rebel = cs.rebelSet[MapData.getProvince(map, task.cell)] == true
				local need = if rebel then Config.Stability.RebelGarrison else Config.Combat.NeutralCityGarrison
				local percent = attack.percent()
				if percent ~= lastPercent then
					if lastPercent >= 0 then
						blinkUntil = clockNow + cfg.BlinkSec
					end
					lastPercent = percent
				end
				local p = OrderPreview.compute(OrderPreview.fromClient(cs, 0, percent, need), lang)
				local tone = if p.tone == "good" then Theme.color("Lime") else Theme.Colors.Alert
				local blink = math.clamp((blinkUntil - clockNow) / cfg.BlinkSec, 0, 1)
				forecast.Text = p.text
				forecast.TextColor3 = Theme.Colors.Text:Lerp(tone, 0.6 + 0.4 * blink)
				forecastStroke.Color = tone
				forecast.BackgroundColor3 = Theme.Colors.PanelBg:Lerp(tone, 0.45 * blink)
				forecast.Position = UDim2.fromOffset(x, y + base / 2 + cfg.ForecastGapPx)
				forecast.Visible = true
			else
				forecast.Visible = false
			end
		else
			ring.Visible = false
			forecast.Visible = false
			nameTag.Visible = false
		end
	end

	local function onEvents(events: { any })
		local me = cs.myNation
		if me == nil then
			return
		end
		for _, e in events do
			if type(e) ~= "table" or e.nation ~= me then
				continue
			end
			if e.kind == "taskDone" then
				flashGood = true
				flashText = string.format(t("task.done"), Strings.formatInt(tonumber(e.reward) or 0))
				flashUntil = os.clock() + cfg.FlashSec
				pop.Scale = 1.08
				TweenService:Create(pop, TweenInfo.new(cfg.FlashSec * 0.5, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
			elseif e.kind == "taskFailed" then
				flashGood = false
				flashText = t("task.failed")
				flashUntil = os.clock() + cfg.FlashSec
			end
		end
	end

	local function setCompact(on: boolean)
		compact = on
		if not folded then
			frame.Size = UDim2.fromOffset(if on then cfg.PhoneWidthPx else cfg.WidthPx, 0)
		end
		hint.Visible = not on
		-- §15й: на телефоне карточка ниже и уже: значок меньше, задача в две строки мельче (имя цели не
		-- обрезается), награда и таймер — справа столбиком; полоса — тоньше.
		top.Size = UDim2.new(1, 0, 0, 40)
		iconHost.Size = UDim2.fromOffset(if on then 28 else 36, if on then 28 else 36)
		head.TextSize = if on then 10 else 12
		head.Position = UDim2.fromOffset(if on then 34 else 44, 0)
		text.TextSize = if on then 13 else 16
		text.TextWrapped = on
		text.TextTruncate = if on then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
		text.Position = UDim2.fromOffset(if on then 34 else 44, if on then 12 else 16)
		text.Size = UDim2.new(1, if on then -130 else -170, 0, if on then 30 else 22)
		reward.TextSize = if on then 15 else 18
		timer.TextSize = if on then 12 else 14
		timer.Position = UDim2.new(1, -30, 0, if on then 18 else 22)
		barRow.Size = UDim2.new(1, 0, 0, if on then 10 else 14)
		bar.frame.Size = UDim2.new(1, if on then -64 else -96, 0, if on then 4 else 6)
		count.TextSize = if on then 11 else 12
		shownKind = "" -- значок другого размера — перерисовать
	end

	local function setFolded(on: boolean)
		if on == folded then
			return
		end
		folded = on
		pop.Scale = 1
		frame.Size = if on
			then UDim2.fromOffset(cfg.FlagPx + 24, 0) -- + поля карточки (MenuKit.pad 12)
			else UDim2.fromOffset(if compact then cfg.PhoneWidthPx else cfg.WidthPx, 0)
		body.Visible = not on
		hit.Visible = not on
		flag.Visible = on
	end

	return {
		frame = frame,
		update = update,
		onEvents = onEvents,
		setCompact = setCompact,
		setFolded = setFolded,
		onFlag = function(fn: () -> ())
			flagFn = fn
		end,
	}
end

return table.freeze(TaskCard)
