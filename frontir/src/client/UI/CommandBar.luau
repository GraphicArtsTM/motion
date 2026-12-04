--!strict
--[[
	CommandBar — командная полоса матча (GDD §15л ч.2): одна полоса снизу по центру, только у живой державы в игре.
	Слева направо: держава (цвет, имя, «N% мира»); люди «N / максимум», прирост и столбик с зелёной зоной лучшего
	роста (Render.PeopleZone); атака — кнопки долей (Render.CommandBar.Percents) и «пошлёт N людей»; деньги и нефть
	с приростом; найм Z / X / C / V (значок юнита, цена, очередь, замок без казарм); стройка — клетки всех зданий
	(цена, клавиши 1–0; блёкло — не хватает денег или технологии); магазин.
	§15ц Ц3: у каждой группы заголовок (ДЕРЖАВА · ЛЮДИ · АТАКА · ДЕНЬГИ · ВОЙСКА · СТРОЙКА), в заголовке ВОЙСК
	справа — «в армии N» / красное «нет войск»; значки найма и стройки — своим цветом вида
	(Render.CommandBar.KindColors / UnitColors), под значком — короткое название.
	Подсказка при наведении на клетку — над ней. Числа берёт у MatchHud (values), найм — у ForcesPanel,
	стройку — у BuildPanel: логика окон не дублируется. Узкий экран — полоса ужимается (UIScale) до MinScale,
	дальше переносится в два ряда.
	§15ё телефон (UiScale.isPhone): одна строка ЛЮДИ · АТАКА · ДЕНЬГИ · ВОЙСКА · СТРОЙКА · Арсенал · Магазин;
	ВОЙСКА и СТРОЙКА — кнопки, нажатие выдвигает над полосой ящик «BarDrawer» с клетками найма или стройки.
	§15ь Л9 короткая полоса (компьютер): ЛЮДИ · ВОЙСКА ДОМА (сила дома, ниже — в атаках) · ДЕНЬГИ · АТАКА (доли) ·
	НАЙМ (пехота; другие юниты — когда их открыли казармы) · «Строить»: здания — ящиком над полосой (как на телефоне),
	выбрал — ящик закрылся; выбрано здание — кнопка «Отмена». Держава — в верхней полосе, Магазин — в меню «≡»,
	Арсенал — только пока взятый в бой предмет не применён. Заголовки и числа крупнее (CaptionPx, ValuePx).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientState = require(Shared:WaitForChild("ClientState"))
local Config = require(Shared:WaitForChild("Config"))
local PhoneLayout = require(Shared:WaitForChild("PhoneLayout"))
local Strings = require(Shared:WaitForChild("Strings"))
local Types = require(Shared:WaitForChild("Types"))
local UnitSprites = require(Shared:WaitForChild("UnitSprites"))

local IconImage = require(script.Parent:WaitForChild("IconImage"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local ResourceBar = require(script.Parent:WaitForChild("ResourceBar"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local UiScale = require(script.Parent:WaitForChild("UiScale"))
local Session = require(script.Parent.Parent:WaitForChild("Session"))

type ClientState = ClientState.ClientState

export type HireInfo = {
	cost: number,
	oil: number,
	people: number,
	sec: number,
	queued: number,
	needLevel: number?,
	pathLevel: number?, -- §15э Э1: закрыта в профиле до этого уровня «Пути командира»
	affordable: boolean,
}

export type Deps = {
	values: () -> ResourceBar.Values?,
	percent: () -> number,
	setPercent: (p: number) -> (),
	hire: (k: number) -> (),
	hireInfo: (k: number) -> HireInfo,
	army: () -> (number, number), -- §15ц Ц3: войска дома и на фронтах
	armyTip: () -> string, -- состав войск (подсказка заголовка ВОЙСКА)
	build: {
		pick: (kind: Types.BuildingKind) -> (),
		price: (kind: Types.BuildingKind) -> number?,
		unlocked: (kind: Types.BuildingKind) -> boolean,
		pathLevel: (kind: Types.BuildingKind) -> number?, -- §15э Э1: шахта закрыта в профиле до уровня «Пути»
		selected: () -> Types.BuildingKind?,
		canBuild: () -> boolean,
		color: () -> Color3,
	},
	buildIcon: (parent: Instance, kind: string, color: Color3) -> Frame,
	shop: () -> (),
	-- §15л ч.6 Арсенал: взятый в бой предмет (nil — нет), применён ли; применить.
	arsenal: {
		info: () -> (string?, boolean),
		use: () -> (),
		aiming: () -> boolean, -- ждём нажатия на карту (предмет с целью)
		icons: { [string]: string },
	},
}

export type CommandBar = {
	frame: Frame,
	update: (now: number) -> (),
	visible: () -> boolean,
	drawer: Frame, -- §15ё ящик над полосой (телефон)
	moneyLabel: TextLabel, -- §15й Й4: сюда летят монеты
	armyLabel: TextLabel, -- §15й Й4: «+N» над готовыми войсками
	drawerOpen: () -> boolean,
	closeDrawer: () -> (),
	-- §15ь Л12: телефон — карточка страны занимает место полосы (полоса скрыта, пока она открыта).
	setHidden: (on: boolean) -> (),
}

local CommandBar = {}

-- §15ь Л9: группы шире под крупные подписи; «Строить» — кнопка BUILD_W.
local PEOPLE_W, HOME_W, ATTACK_W, MONEY_W, SHOP_W, BUILD_W = 180, 150, 236, 150, 64, 84
local GAP, PAD = 12, 10
-- §15ё телефон: группы уже, кнопки ящиков ВОЙСКА и СТРОЙКА, промежутки меньше.
local PHONE_PEOPLE_W, PHONE_ATTACK_W, PHONE_MONEY_W, PHONE_TAB_W, PHONE_SHOP_W, PHONE_GAP = 120, 206, 104, 62, 56, 8
local KEY_HIRE = { "Z", "X", "C", "V" }
local INK = Color3.fromRGB(11, 14, 26) -- Palette Ink

local function caption(parent: Instance, text: string, size: number): (TextLabel, TextLabel)
	local row = Instance.new("Frame")
	row.Name = "Caption"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, size + 3) -- §15ш Ш4: заголовки групп — 12; §15ь Л9: на компьютере — CaptionPx
	row.LayoutOrder = 0
	row.Parent = parent
	local left = MenuKit.label(row, text, size, Theme.Colors.Muted, true)
	local right = MenuKit.label(row, "", size, Theme.Colors.Sky, true)
	right.AnchorPoint = Vector2.new(1, 0)
	right.Position = UDim2.fromScale(1, 0)
	right.TextXAlignment = Enum.TextXAlignment.Right
	return left, right
end

function CommandBar.new(gui: ScreenGui, _cs: ClientState, lang: Strings.Lang, deps: Deps): CommandBar
	local cfg = Config.Render.CommandBar
	local phoneCfg = Config.Render.Phone.Hud
	local slotW, slotH = cfg.SlotW, cfg.SlotH
	local pcContentH = math.max(cfg.HeightPx - 2 * PAD, 18 + slotH)
	local phoneContentH = phoneCfg.BarH - 2 * phoneCfg.BarPad
	local contentH = pcContentH
	local function t(key: string): string
		return Strings.get(key, lang)
	end
	local function signed(n: number): string
		return (if n >= 0 then "+" else "") .. Strings.formatInt(n) .. t("res.perSec")
	end

	local root = Instance.new("Frame")
	root.Name = "CommandBar"
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.new(0.5, 0, 1, -cfg.BottomPx)
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.BackgroundColor3 = Theme.Colors.Backdrop
	root.BackgroundTransparency = 0.08
	root.BorderSizePixel = 0
	root.Active = true -- клики по полосе не уходят в карту
	root.Visible = false
	root.Parent = gui
	MenuKit.corner(root, 10)
	MenuKit.stroke(root, Theme.Colors.PanelBorder, 2)
	MenuKit.pad(root, PAD, PAD)
	local rootPad = root:FindFirstChildOfClass("UIPadding") :: UIPadding
	local list = MenuKit.list(root, GAP, true)
	list.Wraps = true
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local scale = Instance.new("UIScale")
	scale.Parent = root

	-- §15ё: ширина и высота групп меняются с раскладкой (компьютер / телефон).
	type Widths = { pc: number, phone: number }
	local sectionW: { [Frame]: Widths } = {}
	local function section(name: string, width: number, order: number, phoneW: number?): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.LayoutOrder = order
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(width, contentH)
		f.Parent = root
		MenuKit.list(f, 3)
		sectionW[f] = { pc = width, phone = phoneW or width }
		return f
	end
	-- §15ь Л9: заголовки и крупные числа меняют размер с раскладкой (компьютер — CaptionPx / ValuePx, телефон — как был).
	local captionRows: { Frame } = {}
	local captionLabels: { TextLabel } = {}
	local valueLabels: { TextLabel } = {}
	local function cap(parent: Instance, text: string): (TextLabel, TextLabel)
		local left, right = caption(parent, text, cfg.CaptionPx)
		table.insert(captionRows, left.Parent :: Frame)
		table.insert(captionLabels, left)
		table.insert(captionLabels, right)
		return left, right
	end
	local function value(parent: Instance, text: string, color: Color3, order: number): TextLabel
		local l = MenuKit.label(parent, text, cfg.ValuePx, color, true, order)
		table.insert(valueLabels, l)
		return l
	end
	local dividers: { Frame } = {}
	local function divider(order: number): Frame
		local d = Instance.new("Frame")
		d.Name = "Divider"
		d.LayoutOrder = order
		d.Size = UDim2.fromOffset(1, contentH - 8)
		d.BackgroundColor3 = Theme.Colors.Slate
		d.BorderSizePixel = 0
		d.Parent = root
		table.insert(dividers, d)
		return d
	end

	-- Подсказка над клеткой.
	local tip = Instance.new("TextLabel")
	tip.Name = "CommandTip"
	tip.AnchorPoint = Vector2.new(0.5, 1)
	tip.Size = UDim2.fromOffset(0, 0)
	tip.AutomaticSize = Enum.AutomaticSize.XY
	tip.BackgroundColor3 = Theme.Colors.PanelBg
	tip.BorderSizePixel = 0
	tip.FontFace = Theme.Font
	tip.TextSize = 13
	tip.RichText = true
	tip.TextColor3 = Theme.Colors.Text
	tip.TextXAlignment = Enum.TextXAlignment.Left
	tip.Visible = false
	tip.ZIndex = 30
	tip.Parent = gui
	MenuKit.corner(tip, 6)
	MenuKit.stroke(tip, Theme.Colors.PanelBorder)
	MenuKit.pad(tip, 10, 6)
	local tipFor: GuiObject? = nil
	local tipText: { [GuiObject]: () -> string } = {}
	local touchTipUntil: number? = nil -- §15ш Ш4: подсказка, открытая касанием (на телефоне нет наведения)
	local function withTip(g: GuiObject, text: () -> string)
		tipText[g] = text
		Session.connect(g.MouseEnter, function()
			tipFor = g
			touchTipUntil = nil
		end)
		Session.connect(g.InputBegan, function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				tipFor = g
				touchTipUntil = os.clock() + Config.Render.TouchTipSec
			end
		end)
		Session.connect(g.MouseLeave, function()
			if tipFor == g then
				tipFor = nil
			end
		end)
	end

	-- 1. Люди.
	local people = section("People", PEOPLE_W, 1, PHONE_PEOPLE_W)
	local _, growthLabel = cap(people, t("bar.people"))
	local peopleLabel = value(people, "", Theme.Colors.Text, 1)
	local gauge = Instance.new("Frame")
	gauge.Name = "Gauge"
	gauge.LayoutOrder = 2
	gauge.Size = UDim2.new(1, 0, 0, 8)
	gauge.BackgroundColor3 = Theme.Colors.PanelBg
	gauge.BorderSizePixel = 0
	gauge.Parent = people
	MenuKit.corner(gauge, 4)
	local zone = Config.Render.PeopleZone
	local band = Instance.new("Frame")
	band.BorderSizePixel = 0
	band.BackgroundColor3 = Theme.Colors.Good
	band.BackgroundTransparency = 0.6
	band.Position = UDim2.fromScale(zone[1], 0)
	band.Size = UDim2.fromScale(zone[2] - zone[1], 1)
	band.Parent = gauge
	local peopleFill = Instance.new("Frame")
	peopleFill.BorderSizePixel = 0
	peopleFill.Size = UDim2.fromScale(0, 1)
	peopleFill.ZIndex = 2
	peopleFill.Parent = gauge
	MenuKit.corner(peopleFill, 4)
	withTip(people, function(): string
		return t("bar.peopleTip")
	end)
	divider(2)

	-- 2. §15ь Л9 Войска дома: сила дома крупно, ниже — сколько в атаках (без войск — красное «нет войск»).
	local homeGroup = section("Home", HOME_W, 3)
	cap(homeGroup, t("bar.home"))
	local homeLabel = value(homeGroup, "", Theme.Colors.Text, 1)
	local frontLabel = MenuKit.label(homeGroup, "", 14, Theme.Colors.Muted, false, 2)
	withTip(homeGroup, function(): string
		return deps.armyTip()
	end)
	divider(4)

	-- 3. Деньги и нефть.
	local money = section("Money", MONEY_W, 5, PHONE_MONEY_W)
	local _, incomeLabel = cap(money, t("bar.money"))
	local moneyLabel = value(money, "", Theme.Colors.Gold, 1)
	local oilLabel = MenuKit.label(money, "", 14, Theme.Colors.Muted, false, 2)
	local moneyDivider = divider(6)

	-- 4. Атака: кнопки долей.
	local attack = section("Attack", ATTACK_W, 7, PHONE_ATTACK_W)
	local _, attackPercent = cap(attack, t("bar.attack"))
	attackPercent.TextColor3 = Theme.Colors.Gold
	local buttonsRow = MenuKit.box(attack, "Percents", 1)
	MenuKit.list(buttonsRow, 4, true)
	type PercentButton = { button: TextButton, value: number }
	local percentButtons: { PercentButton } = {}
	local function buttonW(width: number): number
		return (width - 4 * (#cfg.Percents - 1)) // #cfg.Percents
	end
	for k, value in cfg.Percents do
		local b = Instance.new("TextButton")
		b.Name = "P" .. math.round(value * 100)
		b.LayoutOrder = k
		b.Size = UDim2.fromOffset(buttonW(ATTACK_W), 28)
		b.BackgroundColor3 = Theme.Colors.Slate
		b.BorderSizePixel = 0
		b.FontFace = Theme.FontBold
		b.TextSize = 15
		b.TextColor3 = Theme.Colors.Text
		b.Text = string.format("%d%%", math.round(value * 100))
		b.Parent = buttonsRow
		MenuKit.corner(b, 4)
		Session.connect(b.Activated, function()
			deps.setPercent(value)
		end)
		withTip(b, function(): string
			return t("bar.attackTip")
		end)
		table.insert(percentButtons, { button = b, value = value })
	end
	-- §15ц Ц5в: на узком экране этот разделитель — линия во всю ширину: дальше вторая строка полосы.
	local rowBreak = divider(8)

	-- §15ц Ц3 клетка: значок своим цветом вида, под ним короткое название; клавиша — в левом верхнем уголке,
	-- цена — в правом; не хватает денег — блёкло, нет технологии или казарм — замок вместо цены.
	type Slot = {
		button: TextButton,
		icon: GuiObject?,
		price: TextLabel,
		badge: TextLabel,
		name: TextLabel,
		edge: UIStroke,
	}
	local function makeSlot(parent: Instance, name: string, order: number, key: string?, short: string): Slot
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.LayoutOrder = order
		b.Size = UDim2.fromOffset(slotW, slotH)
		b.BackgroundColor3 = Theme.Colors.PanelBg
		b.BorderSizePixel = 0
		b.AutoButtonColor = true
		b.Parent = parent
		MenuKit.corner(b, 6)
		local edge = MenuKit.stroke(b, Theme.Colors.Slate, 2)
		local price = MenuKit.label(b, "", 12, Theme.Colors.Gold, true) -- §15ш Ш4: было 10; §15ь Л9: 12
		price.AnchorPoint = Vector2.new(1, 0)
		price.Position = UDim2.new(1, -3, 0, 1)
		price.TextXAlignment = Enum.TextXAlignment.Right
		price.TextStrokeTransparency = 0.3
		price.ZIndex = 3
		local badge = MenuKit.label(b, key or "", 12, Theme.Colors.Gold, true)
		badge.Position = UDim2.fromOffset(4, 1)
		badge.TextStrokeTransparency = 0.3
		badge.ZIndex = 3
		badge.Visible = key ~= nil
		local caption2 = Instance.new("TextLabel")
		caption2.Name = "Short"
		caption2.BackgroundTransparency = 1
		caption2.AnchorPoint = Vector2.new(0.5, 1)
		caption2.Position = UDim2.new(0.5, 0, 1, -2)
		caption2.Size = UDim2.new(1, -4, 0, 13)
		caption2.FontFace = Theme.FontBold
		caption2.Text = short
		caption2.TextColor3 = Theme.Colors.Text
		caption2.TextScaled = true
		caption2.ZIndex = 3
		caption2.Parent = b
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 13 -- §15ь Л9: было 12
		limit.MinTextSize = 7
		limit.Parent = caption2
		return { button = b, icon = nil, price = price, badge = badge, name = caption2, edge = edge }
	end
	local function dim(s: Slot, on: boolean)
		local icon = s.icon
		if icon ~= nil and icon:IsA("ImageLabel") then
			icon.ImageTransparency = if on then 0.6 else 0 -- §15ш Ш5: иконка-картинка
		elseif icon ~= nil then
			for _, f in icon:GetChildren() do
				if f:IsA("Frame") then
					f.BackgroundTransparency = if on then 0.6 else 0
				end
			end
		end
		s.price.TextColor3 = if on then Theme.Colors.Muted else Theme.Colors.Gold
		s.name.TextColor3 = if on then Theme.Colors.Muted else Theme.Colors.Text
	end
	-- Значок (¾ размера) по центру клетки: сверху строка «клавиша · цена», под значком — название.
	local function placeIcon(s: Slot, icon: Frame)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 14)
		local fit = Instance.new("UIScale")
		fit.Scale = 0.75
		fit.Parent = icon
		s.icon = icon
	end
	-- §15ш Ш5: иконка-картинка (IconArt) — во всю высоту между строкой «клавиша · цена» и названием.
	local ICON_PX = 30
	local function placeImage(s: Slot, name: string): boolean
		local img = IconImage.label(s.button, name, ICON_PX)
		if img == nil then
			return false
		end
		img.AnchorPoint = Vector2.new(0.5, 0)
		img.Position = UDim2.new(0.5, 0, 0, 12)
		s.icon = img
		return true
	end
	local function slotsRow(parent: Instance, name: string): Frame
		local row = MenuKit.box(parent, name, 1)
		MenuKit.list(row, 4, true)
		return row
	end

	-- Значок юнита 12×10 цветом державы (как на карте).
	local function unitIcon(parent: Instance, unit: string, color: Color3): Frame
		local k = 3
		local root2 = Instance.new("Frame")
		root2.Name = "Icon"
		root2.BackgroundTransparency = 1
		root2.AnchorPoint = Vector2.new(0.5, 0)
		root2.Position = UDim2.new(0.5, 0, 0, 3)
		root2.Size = UDim2.fromOffset(UnitSprites.Width * k, UnitSprites.Height * k)
		root2.Parent = parent
		local r, g, b = math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255)
		local shape: { UnitSprites.Part } = UnitSprites.Shapes[unit] or {}
		for _, p in shape do
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = if p.ink then INK else Color3.fromRGB(UnitSprites.shade(r, g, b, p.shade))
			f.Position = UDim2.fromOffset(p.x * k, p.y * k)
			f.Size = UDim2.fromOffset(p.w * k, p.h * k)
			f.Parent = root2
		end
		return root2
	end

	-- 5. Найм Z / X / C / V (§15ь Л9: на компьютере — пехота и то, что открыли казармы; ширина — по числу клеток).
	local function slotsW(n: number): number
		return n * slotW + math.max(0, n - 1) * 4
	end
	local hire = section("Hire", slotsW(#Types.LandUnits), 9)
	cap(hire, t("bar.hire"))
	local hireShown = #Types.LandUnits
	local hireRow = slotsRow(hire, "Slots")
	local hireSlots: { Slot } = {}
	local queueBadges: { TextLabel } = {}
	for k, unit in Types.LandUnits do
		local s = makeSlot(hireRow, "Hire" .. unit, k, KEY_HIRE[k], t("unit." .. unit .. ".short"))
		if not placeImage(s, unit) then
			placeIcon(s, unitIcon(s.button, unit, Theme.color(cfg.UnitColors[unit])))
		end
		local q = MenuKit.label(s.button, "", 11, Theme.Colors.Sky, true)
		q.AnchorPoint = Vector2.new(1, 1)
		q.Position = UDim2.new(1, -3, 1, -14)
		q.TextStrokeTransparency = 0.3
		q.ZIndex = 3
		table.insert(queueBadges, q)
		Session.connect(s.button.Activated, function()
			deps.hire(k)
		end)
		withTip(s.button, function(): string
			local info = deps.hireInfo(k)
			local line = string.format(t("hire.money"), Strings.formatInt(info.cost))
			if info.oil > 0 then
				line ..= " · " .. string.format(t("hire.oil"), Strings.formatInt(info.oil))
			end
			local second = if info.pathLevel ~= nil
				then string.format(t("hire.lockPath"), info.pathLevel)
				elseif info.needLevel ~= nil then string.format(t("hire.needBarracks"), info.needLevel)
				else string.format(t("hire.cost"), Strings.formatInt(info.people), info.sec)
			return string.format(
				"<b>%s</b> [%s]\n%s · %s",
				Strings.get("unit." .. unit, lang),
				KEY_HIRE[k],
				line,
				second
			)
		end)
		table.insert(hireSlots, s)
	end
	local hireDivider = divider(10)

	-- 6. Стройка: все здания; первые 10 — клавиши 1–0.
	local buildKinds: { Types.BuildingKind } = {}
	for _, raw in Config.Buildable do
		local kind: Types.BuildingKind = raw :: any
		table.insert(buildKinds, kind)
	end
	-- §15ь Л9: группа «Build» не на полосе — её ряд клеток живёт в ящике над полосой (кнопка «Строить»).
	local build = section("Build", slotsW(#buildKinds), 11)
	build.Visible = false
	cap(build, t("bar.build"))
	local buildRow = slotsRow(build, "Slots")
	local buildSlots: { Slot } = {}
	for k, kind: Types.BuildingKind in buildKinds do
		local key = if k <= 9 then tostring(k) elseif k == 10 then "0" else nil
		local s = makeSlot(buildRow, "Build" .. kind, k, key, t("building." .. kind .. ".short"))
		local kindColor: string = (cfg.KindColors :: { [string]: string })[kind] or "Mist"
		if not placeImage(s, kind) then
			placeIcon(s, deps.buildIcon(s.button, kind, Theme.color(kindColor)))
		end
		Session.connect(s.button.Activated, function()
			deps.build.pick(kind)
		end)
		withTip(s.button, function(): string
			local price = deps.build.price(kind)
			local head = string.format(
				"<b>%s</b>%s  $%s",
				Strings.get("building." .. kind, lang),
				if key ~= nil then " [" .. key .. "]" else "",
				Strings.formatInt(price or 0)
			)
			local pathLock = deps.build.pathLevel(kind)
			local hint = if pathLock ~= nil
				then string.format(t("hire.lockPath"), pathLock)
				elseif deps.build.unlocked(kind) then Strings.get("building." .. kind .. ".hint", lang)
				else t("build.locked")
			return head .. "\n" .. hint
		end)
		table.insert(buildSlots, s)
	end
	local buildDivider = divider(12)

	-- §15ё телефон: ВОЙСКА и СТРОЙКА — кнопки; нажатие выдвигает ящик над полосой с клетками найма или стройки.
	local function tabTile(
		name: string,
		text: string,
		icon: string,
		order: number
	): (TextButton, UIStroke, TextLabel, TextLabel?)
		local b, slot = MenuKit.tile(root, name, text, phoneContentH, order)
		local label: TextLabel? = nil
		for _, d in b:GetChildren() do
			if d:IsA("TextLabel") and d.Text == text then
				label = d
			end
		end
		b.Size = UDim2.fromOffset(PHONE_TAB_W, phoneContentH)
		b.Visible = false
		slot.Position = UDim2.fromScale(0.5, 0.36)
		local ic = MenuKit.icon(slot, icon, 3)
		MenuKit.center(ic)
		local edge = b:FindFirstChildOfClass("UIStroke") :: UIStroke
		local badge = MenuKit.label(b, "", 11, Theme.Colors.Sky, true)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -4, 0, 2)
		badge.TextXAlignment = Enum.TextXAlignment.Right
		badge.TextStrokeTransparency = 0.3
		return b, edge, badge, label
	end
	local troopsTab, troopsEdge, troopsBadge = tabTile("TroopsTab", t("bar.forces"), "army", 9)
	local buildTab, buildEdge, _, buildCaption = tabTile("BuildTab", t("bar.buildButton"), "build", 11)

	local drawer = Instance.new("Frame")
	drawer.Name = "BarDrawer"
	drawer.AnchorPoint = Vector2.new(0.5, 1)
	drawer.Position = UDim2.new(0.5, 0, 1, -(phoneCfg.BarH + phoneCfg.BarBottom + phoneCfg.Gap))
	drawer.AutomaticSize = Enum.AutomaticSize.XY
	drawer.Size = UDim2.fromOffset(0, 0)
	drawer.BackgroundColor3 = Theme.Colors.Backdrop
	drawer.BackgroundTransparency = 0.04
	drawer.BorderSizePixel = 0
	drawer.Active = true
	drawer.Visible = false
	drawer.ZIndex = 12
	drawer.Parent = gui
	MenuKit.corner(drawer, 10)
	MenuKit.stroke(drawer, Theme.Colors.Gold, 2)
	MenuKit.pad(drawer, 8, 6)
	MenuKit.list(drawer, 4)
	local drawerScale = Instance.new("UIScale")
	drawerScale.Parent = drawer
	local drawerHead = MenuKit.box(drawer, "Head", 0)
	drawerHead.AutomaticSize = Enum.AutomaticSize.None
	drawerHead.Size = UDim2.new(1, 0, 0, 24)
	local drawerTitle = MenuKit.label(drawerHead, "", 13, Theme.Colors.Gold, true)
	drawerTitle.AnchorPoint = Vector2.new(0, 0.5)
	drawerTitle.Position = UDim2.fromScale(0, 0.5)
	drawerTitle.RichText = true
	local drawerClose = Instance.new("TextButton")
	drawerClose.Name = "Close"
	drawerClose.AnchorPoint = Vector2.new(1, 0.5)
	drawerClose.Position = UDim2.fromScale(1, 0.5)
	drawerClose.Size = UDim2.fromOffset(40, 24)
	drawerClose.BackgroundColor3 = Theme.Colors.Slate
	drawerClose.BorderSizePixel = 0
	drawerClose.FontFace = Theme.FontBold
	drawerClose.TextSize = 16
	drawerClose.TextColor3 = Theme.Colors.Text
	drawerClose.Text = "×"
	drawerClose.Parent = drawerHead
	MenuKit.corner(drawerClose, 4)
	local drawerRows = MenuKit.box(drawer, "Rows", 1)
	type DrawerKind = "hire" | "build"
	local drawerOpen: DrawerKind? = nil
	local phone = false

	-- 7. Арсенал (§15л ч.6): значок взятого в бой предмета; применён — притушен.
	local arsenalButton, arsenalSlot = MenuKit.tile(root, "Arsenal", t("bar.arsenal"), contentH, 13)
	arsenalButton.Size = UDim2.fromOffset(SHOP_W, contentH)
	arsenalButton.Visible = false
	local arsenalShown = false
	local arsenalIcons: { [string]: Frame } = {}
	for key, icon in deps.arsenal.icons do
		local f = MenuKit.icon(arsenalSlot, icon, 3)
		MenuKit.center(f)
		f.Visible = false
		arsenalIcons[key] = f
	end
	Session.connect(arsenalButton.Activated, deps.arsenal.use)
	local arsenalStroke = arsenalButton:FindFirstChildOfClass("UIStroke")

	-- 8. Магазин.
	local shopButton, shopSlot = MenuKit.tile(root, "Shop", t("bar.shop"), contentH, 14)
	shopButton.Size = UDim2.fromOffset(SHOP_W, contentH)
	local shopIcon = MenuKit.icon(shopSlot, "shop", 3)
	MenuKit.center(shopIcon)
	Session.connect(shopButton.Activated, deps.shop)

	-- §15ё ящик: ряд клеток переезжает из своей группы в ящик и обратно.
	local function placeRows()
		hireRow.Parent = if phone and drawerOpen == "hire" then drawerRows else hire
		buildRow.Parent = if drawerOpen == "build" then drawerRows else build -- §15ь Л9: и на компьютере
		drawer.Visible = drawerOpen ~= nil and root.Visible
		troopsEdge.Color = if drawerOpen == "hire" then Theme.Colors.Gold else Theme.Colors.PanelBorder
		buildEdge.Color = if drawerOpen == "build" then Theme.Colors.Gold else Theme.Colors.PanelBorder
		local slots = if drawerOpen == "build" then #buildKinds else #Types.LandUnits
		local wide = slots * slotW + (slots - 1) * 4 + 16
		local avail = UiScale.size(gui).X - (if phone then 2 * phoneCfg.Edge else 24)
		drawerScale.Scale = math.clamp(avail / wide, cfg.MinScale, 1)
	end
	local function setDrawer(which: DrawerKind?)
		drawerOpen = which
		placeRows()
	end
	Session.connect(troopsTab.Activated, function()
		setDrawer(if drawerOpen == "hire" then nil else "hire")
	end)
	Session.connect(buildTab.Activated, function()
		-- §15ё: выбрано здание (ждём нажатия на карту) — кнопка отменяет выбор (на телефоне нет Esc).
		local selected: Types.BuildingKind? = deps.build.selected()
		if drawerOpen == nil and selected ~= nil then
			deps.build.pick(selected :: Types.BuildingKind) -- повторный выбор того же здания — отмена
			return
		end
		setDrawer(if drawerOpen == "build" then nil else "build")
	end)
	Session.connect(drawerClose.Activated, function()
		setDrawer(nil)
	end)
	-- Выбрали здание — ящик закрывается: дальше нажатие на карту.
	for _, s in buildSlots do
		Session.connect(s.button.Activated, function()
			setDrawer(nil)
		end)
	end

	-- Ширина: всё в один ряд, ужимаем до MinScale; дальше (и на узком экране) — две строки (PhoneLayout.bar).
	-- §15ь Л9: ЛЮДИ · ДОМА · ДЕНЬГИ · АТАКА | НАЙМ · «Строить» · Арсенал (если есть); разделители по 1 px.
	local function pcWidths(): (number, number)
		local first = PEOPLE_W + HOME_W + MONEY_W + ATTACK_W + 3 + 6 * GAP
		local second = slotsW(hireShown)
			+ BUILD_W
			+ 1
			+ 3 * GAP
			+ SHOP_W -- живой тест 04.12.2026: Магазин снова на полосе
			+ (if arsenalShown then SHOP_W + GAP else 0)
		local natural = first + 1 + 2 * GAP + second + 2 * PAD + 4
		return natural, math.max(first, second) + 2 * PAD + 4
	end
	-- §15ё телефон: одна строка ЛЮДИ · АТАКА · ДЕНЬГИ; войска и стройка — в ящиках.
	local naturalPhone = PHONE_PEOPLE_W
		+ PHONE_ATTACK_W
		+ PHONE_MONEY_W
		+ 2 * PHONE_TAB_W
		+ 2 * PHONE_SHOP_W
		+ 3 -- три разделителя
		+ 9 * PHONE_GAP
		+ 2 * phoneCfg.BarPad
		+ 4
	local function applyMode(p: boolean)
		phone = p
		contentH = if p then phoneContentH else pcContentH
		local pad = if p then phoneCfg.BarPad else PAD
		rootPad.PaddingLeft = UDim.new(0, pad)
		rootPad.PaddingRight = UDim.new(0, pad)
		rootPad.PaddingTop = UDim.new(0, pad)
		rootPad.PaddingBottom = UDim.new(0, pad)
		list.Padding = UDim.new(0, if p then PHONE_GAP else GAP)
		list.Wraps = not p
		for f, w in sectionW do
			f.Size = UDim2.fromOffset(if p then w.phone else w.pc, contentH)
		end
		for _, d in dividers do
			d.Size = UDim2.fromOffset(1, contentH - 8)
		end
		-- §15ь Л9: заголовки и числа — крупнее на компьютере; телефон — как был.
		local capPx = if p then 12 else cfg.CaptionPx
		for _, row in captionRows do
			row.Size = UDim2.new(1, 0, 0, capPx + 3)
		end
		for _, l in captionLabels do
			l.TextSize = capPx
		end
		for _, l in valueLabels do
			l.TextSize = if p then 18 else cfg.ValuePx
		end
		-- Телефон: ЛЮДИ · АТАКА · ДЕНЬГИ (войск дома нет — счётчик на кнопке ВОЙСКА), компьютер: ЛЮДИ · ДОМА · ДЕНЬГИ · АТАКА.
		homeGroup.Visible = not p
		moneyDivider.Visible = not p
		attack.LayoutOrder = if p then 3 else 7
		hire.Visible = not p
		hireDivider.Visible = not p
		buildDivider.Visible = false
		troopsTab.Visible = p
		buildTab.Visible = true
		buildTab.Size = UDim2.fromOffset(if p then PHONE_TAB_W else BUILD_W, contentH)
		shopButton.Visible = true -- живой тест 04.12.2026: и на компьютере (и в «≡»)
		-- Клавиша в уголке клетки на телефоне не нужна.
		for _, s in hireSlots do
			s.badge.Visible = not p
		end
		for k, s in buildSlots do
			s.badge.Visible = not p and k <= 10
		end
		for _, pb in percentButtons do
			pb.button.Size =
				UDim2.fromOffset(buttonW(if p then PHONE_ATTACK_W else ATTACK_W), if p then contentH - 18 else 28)
			pb.button.TextSize = if p then 14 else 15
		end
		local sw = if p then PHONE_SHOP_W else SHOP_W
		arsenalButton.Size = UDim2.fromOffset(sw, contentH)
		shopButton.Size = UDim2.fromOffset(sw, contentH)
		root.Position = UDim2.new(0.5, 0, 1, -(if p then phoneCfg.BarBottom else cfg.BottomPx))
		if not p and drawerOpen == "hire" then
			drawerOpen = nil
		end
		placeRows()
	end
	local function fit()
		local size = UiScale.size(gui)
		local p = UiScale.isPhone(gui)
		if p ~= phone then
			applyMode(p)
		end
		if p then
			local layout = PhoneLayout.phoneBar(naturalPhone, size.X - 2 * phoneCfg.Edge)
			scale.Scale = layout.scale
			root.Size = UDim2.fromOffset(layout.width, 0)
			rowBreak.Size = UDim2.fromOffset(1, contentH - 8)
			placeRows()
			return
		end
		local narrow = PhoneLayout.narrow(size.X, RunService:IsStudio() and Config.Dev.PhoneLayout)
		local natural, second = pcWidths()
		local layout = PhoneLayout.bar(natural, second, size.X - 24, narrow)
		scale.Scale = layout.scale
		root.Size = UDim2.fromOffset(layout.width, 0)
		-- Две строки: разделитель после «Деньги» — линия во всю ширину (перенос), одна — обычная черта.
		rowBreak.Size = if layout.rows == 2 then UDim2.new(1, 0, 0, 1) else UDim2.fromOffset(1, contentH - 8)
	end
	applyMode(false)
	UiScale.onResize(gui, fit)
	fit()

	local nextAt = 0
	local hidden = false
	local function update(now: number)
		local v = deps.values()
		local on = v ~= nil and deps.build.canBuild() and not hidden
		if root.Visible ~= on then
			root.Visible = on
			if not on then
				drawerOpen = nil
			end
			placeRows()
		end
		local item, used = deps.arsenal.info()
		-- Живой тест 04.12.2026: Арсенал виден, пока предмет взят в бой; применён — тусклый; ждём цель — золотая рамка.
		local showArsenal = item ~= nil
		arsenalButton.Visible = showArsenal
		if showArsenal ~= arsenalShown then
			arsenalShown = showArsenal
			fit()
		end
		for key, f in arsenalIcons do
			f.Visible = key == item
		end
		arsenalButton.BackgroundTransparency = if used then 0.6 else 0
		arsenalButton.AutoButtonColor = not used
		if arsenalStroke ~= nil then
			local aiming = deps.arsenal.aiming()
			arsenalStroke.Color = if aiming then Theme.Colors.Gold else Theme.Colors.PanelBorder
			arsenalStroke.Thickness = if aiming then 3 else 2
		end
		if not on then
			tip.Visible = false
			return
		end
		-- Подсказка — каждый кадр (идёт за наведённой клеткой).
		local tipEnd = touchTipUntil
		if tipEnd ~= nil and os.clock() > tipEnd then
			touchTipUntil = nil
			tipFor = nil
		end
		local hovered = tipFor
		if hovered ~= nil and hovered.Visible then
			local textFn = tipText[hovered]
			tip.Text = if textFn ~= nil then UiScale.touchText(gui, textFn()) else ""
			-- §15ц: слой в масштабе экрана — настоящие пиксели переводим в условные.
			local f = UiScale.factor()
			local p = (hovered.AbsolutePosition - gui.AbsolutePosition) / f
			tip.Position = UDim2.fromOffset(p.X + hovered.AbsoluteSize.X / f / 2, p.Y - 8)
			tip.Visible = tip.Text ~= ""
		else
			tip.Visible = false
		end
		if now < nextAt or v == nil then
			return
		end
		nextAt = now + cfg.RefreshSec

		peopleLabel.Text = Strings.formatInt(v.people) .. " / " .. Strings.formatInt(v.maxPeople)
		growthLabel.Text = signed(v.growth)
		growthLabel.TextColor3 = if v.growth >= 0 then Theme.Colors.Sky else Theme.Colors.Alert
		local share = if v.maxPeople > 0 then math.clamp(v.people / v.maxPeople, 0, 1) else 0
		peopleFill.Size = UDim2.fromScale(share, 1)
		-- В зелёной зоне — зелёный, ниже — золотой (копим), выше — серый (рост замедлился, пора в атаку).
		peopleFill.BackgroundColor3 = if share < zone[1]
			then Theme.Colors.Gold
			elseif share <= zone[2] then Theme.Colors.Good
			else Theme.Colors.Muted

		local pct = deps.percent()
		-- §15ь Л9: «пошлёт N» нет — что получится, пишется у цели (OrderPreview).
		attackPercent.Text = string.format("%d%%", math.round(pct * 100))
		for _, pb in percentButtons do
			local active = math.abs(pb.value - pct) < 0.001
			pb.button.BackgroundColor3 = if active then Theme.Colors.Gold else Theme.Colors.Slate
			pb.button.TextColor3 = if active then INK else Theme.Colors.Text
		end

		moneyLabel.Text = "$" .. Strings.formatInt(v.money)
		incomeLabel.Text = signed(v.income)
		incomeLabel.TextColor3 = if v.income >= 0 then Theme.Colors.Sky else Theme.Colors.Alert
		oilLabel.Text = string.format(t("bar.oil"), Strings.formatInt(v.oil)) .. "  " .. signed(v.oilIncome)

		local home, front = deps.army()
		local total = math.floor(home + front)
		local armyText = if total >= 1 then string.format(t("bar.army"), Strings.formatInt(total)) else t("bar.noArmy")
		local armyColor = if total >= 1 then Theme.Colors.Sky else Theme.Colors.Alert
		-- §15ь Л9: ВОЙСКА ДОМА — сила дома крупно; ниже — в атаках (или красное «нет войск»).
		homeLabel.Text = Strings.formatInt(math.floor(home))
		homeLabel.TextColor3 = if home >= 1 then Theme.Colors.Text else Theme.Colors.Alert
		frontLabel.Text = if total < 1
			then t("bar.noArmy")
			else string.format(t("bar.inAttacks"), Strings.formatInt(math.floor(front)))
		frontLabel.TextColor3 = if total < 1 then Theme.Colors.Alert else Theme.Colors.Muted
		-- §15ь Л9 телефон: на кнопке ВОЙСКА — войска дома (то, что уйдёт в атаку); дома 0 — красный «0».
		troopsBadge.Text = Strings.formatInt(math.floor(home))
		troopsBadge.TextColor3 = if home >= 1 then Theme.Colors.Sky else Theme.Colors.Alert
		local homeText = if total >= 1
			then string.format(
				t("bar.homeFront"),
				Strings.formatInt(math.floor(home)),
				Strings.formatInt(math.floor(front))
			)
			else armyText
		drawerTitle.Text = if drawerOpen == "build"
			then t("bar.build")
			else string.format('%s   <font color="#%s">%s</font>', t("bar.forces"), armyColor:ToHex(), homeText)
		local shown = 0
		for k, s in hireSlots do
			local info = deps.hireInfo(k)
			-- §15ш Ш2: причина замка — на клетке (на телефоне подсказки по наведению нет).
			s.price.Text = if info.pathLevel ~= nil
				then string.format(t("bar.lockPath"), info.pathLevel :: number)
				elseif info.needLevel ~= nil then string.format(t("bar.lockLevel"), info.needLevel :: number)
				else "$" .. Strings.formatInt(info.cost)
			queueBadges[k].Text = if info.queued > 0 then string.format(t("bar.queued"), info.queued) else ""
			-- Живой тест 04.12.2026: все юниты видны всегда; закрытые — тусклые, причина — на клетке.
			local locked = info.needLevel ~= nil or info.pathLevel ~= nil
			dim(s, locked or not info.affordable)
			s.button.Visible = true
			shown += 1
		end
		if not phone and shown ~= hireShown then
			hireShown = shown
			hire.Size = UDim2.fromOffset(slotsW(shown), contentH)
			sectionW[hire].pc = slotsW(shown)
			fit()
		end
		local selected = deps.build.selected()
		local cap = buildCaption
		if cap ~= nil then
			cap.Text = if selected ~= nil and drawerOpen == nil then t("bar.cancelBuild") else t("bar.buildButton")
			cap.TextColor3 = if selected ~= nil and drawerOpen == nil then Theme.Colors.Alert else Theme.Colors.Text
		end
		for k, s in buildSlots do
			local kind: Types.BuildingKind = buildKinds[k]
			local price = deps.build.price(kind)
			local unlocked = deps.build.unlocked(kind)
			local pathLock = deps.build.pathLevel(kind)
			s.price.Text = if pathLock ~= nil
				then string.format(t("bar.lockPath"), pathLock)
				elseif not unlocked then t("bar.lockTech")
				elseif price ~= nil then "$" .. Strings.formatInt(price)
				else ""
			dim(s, pathLock ~= nil or not unlocked or price == nil or v.money < price)
			s.edge.Color = if selected == kind then Theme.Colors.Gold else Theme.Colors.Slate
		end
	end

	return {
		frame = root,
		update = update,
		visible = function(): boolean
			return root.Visible
		end,
		drawer = drawer,
		moneyLabel = moneyLabel,
		armyLabel = homeLabel, -- §15ь Л9: «+N» — над войсками дома
		drawerOpen = function(): boolean
			return drawer.Visible
		end,
		closeDrawer = function()
			if drawerOpen ~= nil then
				setDrawer(nil)
			end
		end,
		setHidden = function(on: boolean)
			hidden = on
		end,
	}
end

return table.freeze(CommandBar)
