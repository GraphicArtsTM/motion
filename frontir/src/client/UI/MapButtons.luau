--!strict
--[[
	MapButtons — §15ц Ц3: справа снизу над мини-картой — подписанные кнопки окон (значок + название + клавиша):
	Дипломатия [T], Технологии [Y], Стабильность [N], Меню [Tab]. Слева от мини-карты — «+» и «−» (зум камеры,
	как колесо мыши). Где стоят — решает aboveBar в Main.client (рамки «MapButtons» и «ZoomButtons»).
	Кнопка окна подсвечена золотом, пока окно открыто; видна, только пока видна прежняя кнопка окна (visible).
	§15ё телефон (setCompact): кнопки окон — строкой квадратов в верхней строке экрана (без «Меню» — есть «≡»),
	квадраты Угроз, Меток, Логистики — строкой слева от мини-карты, «+ / −» скрыты (зум — щипком).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Strings = require(Shared:WaitForChild("Strings"))

local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Session = require(script.Parent.Parent:WaitForChild("Session"))

export type Item = {
	icon: string, -- ключ PixelIcons
	name: string, -- ключ Strings
	key: string, -- клавиша
	toggle: () -> (),
	isOpen: () -> boolean,
	visible: (() -> boolean)?,
}

export type MapButtons = {
	frame: Frame, -- столбик кнопок окон
	zoom: Frame, -- «+» и «−»
	height: () -> number, -- высота столбика (условные px)
	update: () -> (), -- подсветка открытых окон и видимость
	setCompact: (compact: boolean) -> (), -- §15ё телефон: строки квадратов (окна — сверху, инструменты — у мини-карты)
	setFolded: (on: boolean) -> (), -- §15ь Л8 экран старта (ПК): инструменты — одной кнопкой, нажатие разворачивает
	width: () -> number,
	count: () -> number, -- видимых кнопок окон
	toolCount: () -> number, -- видимых квадратов-инструментов
}

local MapButtons = {}

function MapButtons.new(
	gui: ScreenGui,
	lang: Strings.Lang,
	items: { Item },
	zoomBy: (dir: number) -> (),
	tools: { Item }? -- §15ш Ш4: квадратные кнопки над «+ / −» (значок и клавиша): Угрозы, Метки
): MapButtons
	local cfg = Config.Render.MapButtons
	local phoneCfg = Config.Render.Phone.Hud

	local frame = Instance.new("Frame")
	frame.Name = "MapButtons"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(1, 1)
	frame.Size = UDim2.fromOffset(cfg.WidthPx, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Parent = gui
	local list = MenuKit.list(frame, cfg.GapPx)
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom

	type Row = { button: TextButton, edge: UIStroke, item: Item, icon: Frame, name: TextLabel, key: TextLabel }
	local rows: { Row } = {}
	for k, item in items do
		local b = Instance.new("TextButton")
		b.Name = "Open" .. item.icon
		b.Text = ""
		b.LayoutOrder = k
		b.Size = UDim2.fromOffset(cfg.WidthPx, cfg.HeightPx)
		b.BackgroundColor3 = Theme.Colors.PanelBg
		b.BackgroundTransparency = 0.05
		b.BorderSizePixel = 0
		b.AutoButtonColor = true
		b.Parent = frame
		MenuKit.corner(b, 6)
		local edge = MenuKit.stroke(b, Theme.Colors.PanelBorder, 2)
		local icon = MenuKit.icon(b, item.icon, 2)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 8, 0.5, 0)
		local name = MenuKit.label(b, Strings.get(item.name, lang), 14, Theme.Colors.Text, true)
		name.AnchorPoint = Vector2.new(0, 0.5)
		name.Position = UDim2.new(0, 32, 0.5, 0)
		local key = MenuKit.label(b, item.key, 12, Theme.Colors.Gold, true)
		key.AnchorPoint = Vector2.new(1, 0.5)
		key.Position = UDim2.new(1, -8, 0.5, 0)
		key.TextXAlignment = Enum.TextXAlignment.Right
		Session.connect(b.Activated, item.toggle)
		table.insert(rows, { button = b, edge = edge, item = item, icon = icon, name = name, key = key })
	end

	local compact = false
	-- §15ъ Ч3: на телефоне кнопки окон — одна кнопка-значок; нажатие — квадраты окон столбиком вниз под ней (ничего
	-- в верхней строке не сдвигают); открыли окно — столбик свернулся. Значок — картинкой («▦» шрифт не рисует).
	local function fanToggle(parent: Instance, name: string, iconKey: string, order: number): (TextButton, Frame)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.TextSize = 26
		b.FontFace = Theme.FontBold
		b.TextColor3 = Theme.Colors.Gold
		b.LayoutOrder = order
		b.BackgroundColor3 = Theme.Colors.PanelBg
		b.BackgroundTransparency = 0.05
		b.BorderSizePixel = 0
		b.AutoButtonColor = true
		b.Visible = false
		b.Parent = parent
		MenuKit.corner(b, 6)
		MenuKit.stroke(b, Theme.Colors.Gold, 2)
		local icon = MenuKit.icon(b, iconKey, 3)
		MenuKit.center(icon)
		return b, icon
	end
	local fanOpen = false
	local fanButton, fanIcon = fanToggle(frame, "WindowsToggle", "menu", -1)
	local update: () -> () = function() end
	Session.connect(fanButton.Activated, function()
		fanOpen = not fanOpen
		update()
	end)
	for _, r in rows do
		Session.connect(r.button.Activated, function()
			if compact and fanOpen then
				fanOpen = false
				update()
			end
		end)
	end

	local zoom = Instance.new("Frame")
	zoom.Name = "ZoomButtons"
	zoom.BackgroundTransparency = 1
	zoom.AnchorPoint = Vector2.new(1, 1)
	zoom.Size = UDim2.fromOffset(cfg.ZoomPx, 0)
	zoom.AutomaticSize = Enum.AutomaticSize.Y
	zoom.Parent = gui
	local zoomList = MenuKit.list(zoom, cfg.GapPx)
	zoomList.VerticalAlignment = Enum.VerticalAlignment.Bottom
	-- §15ъ: на телефоне квадраты у мини-карты (Угрозы, Метки, Логистика) — тоже одной кнопкой: столбиком вверх.
	local toolsOpen = false
	local toolsFolded = false -- §15ь Л8: экран старта на ПК — квадраты инструментов свёрнуты в одну кнопку
	local toolsUnfolded = false -- игрок развернул их сам — больше не сворачиваем
	local toolsButton, toolsIcon = fanToggle(zoom, "ToolsToggle", "land", 1000)
	Session.connect(toolsButton.Activated, function()
		if toolsFolded and not compact then
			toolsFolded = false
			toolsUnfolded = true
		else
			toolsOpen = not toolsOpen
		end
		update()
	end)
	type Tool = { button: TextButton, edge: UIStroke, item: Item, key: TextLabel }
	local toolRows: { Tool } = {}
	local toolItems: { Item } = tools or {}
	for k, item in toolItems do
		local b = Instance.new("TextButton")
		b.Name = "Tool" .. item.icon
		b.Text = ""
		b.LayoutOrder = k - 100 -- над «+» и «−»
		b.Size = UDim2.fromOffset(cfg.ZoomPx, cfg.ZoomPx)
		b.BackgroundColor3 = Theme.Colors.PanelBg
		b.BackgroundTransparency = 0.05
		b.BorderSizePixel = 0
		b.AutoButtonColor = true
		b.Parent = zoom
		MenuKit.corner(b, 6)
		local edge = MenuKit.stroke(b, Theme.Colors.PanelBorder, 2)
		local icon = MenuKit.icon(b, item.icon, 2)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.42)
		local key = MenuKit.label(b, item.key, 11, Theme.Colors.Gold, true)
		key.AnchorPoint = Vector2.new(1, 1)
		key.Position = UDim2.new(1, -3, 1, -1)
		key.TextXAlignment = Enum.TextXAlignment.Right
		Session.connect(b.Activated, item.toggle)
		Session.connect(b.Activated, function()
			if compact and toolsOpen then
				toolsOpen = false
				update()
			end
		end)
		table.insert(toolRows, { button = b, edge = edge, item = item, key = key })
	end
	type ZoomSpec = { text: string, dir: number }
	local specs: { ZoomSpec } = { { text = "+", dir = 1 }, { text = "−", dir = -1 } }
	local zoomButtons: { TextButton } = {}
	for k, spec in specs do
		local b = Instance.new("TextButton")
		b.Name = if spec.dir > 0 then "ZoomIn" else "ZoomOut"
		b.LayoutOrder = k
		b.Size = UDim2.fromOffset(cfg.ZoomPx, cfg.ZoomPx)
		b.BackgroundColor3 = Theme.Colors.PanelBg
		b.BackgroundTransparency = 0.05
		b.BorderSizePixel = 0
		b.FontFace = Theme.FontBold
		b.TextSize = 22
		b.TextColor3 = Theme.Colors.Text
		b.Text = spec.text
		b.Parent = zoom
		MenuKit.corner(b, 6)
		MenuKit.stroke(b, Theme.Colors.PanelBorder, 2)
		Session.connect(b.Activated, function()
			zoomBy(spec.dir)
		end)
		table.insert(zoomButtons, b)
	end

	-- §15ц Ц5в, §15ё: телефон — квадраты строками (палец, а не клавиатура): без названий и клавиш.
	local function setCompact(c: boolean)
		compact = c
		local w = if c then phoneCfg.WindowPx else cfg.WidthPx
		local h = if c then phoneCfg.WindowPx else cfg.HeightPx
		-- §15ъ: на телефоне — столбик вниз от кнопки-значка (раньше — строка квадратов, она сдвигала верх матча).
		list.FillDirection = Enum.FillDirection.Vertical
		list.VerticalAlignment = if c then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
		list.Padding = UDim.new(0, if c then phoneCfg.Gap else cfg.GapPx)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.Size = UDim2.fromOffset(w, 0)
		fanButton.Size = UDim2.fromOffset(w, h)
		if not c then
			fanOpen = false
			toolsOpen = false
		end
		for _, r in rows do
			r.button.Size = UDim2.fromOffset(w, h)
			r.name.Visible = not c
			r.key.Visible = not c
			r.icon.AnchorPoint = if c then Vector2.new(0.5, 0.5) else Vector2.new(0, 0.5)
			r.icon.Position = if c then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, 8, 0.5, 0)
			-- §15ё Ё7: на телефоне значок окна крупнее (квадрат WindowPx).
			local iconScale = r.icon:FindFirstChild("PhoneScale") :: UIScale?
			if iconScale == nil then
				local sc = Instance.new("UIScale")
				sc.Name = "PhoneScale"
				sc.Parent = r.icon
				iconScale = sc
			end
			(iconScale :: UIScale).Scale = if c then phoneCfg.WindowIconScale else 1
		end
		local t = if c then phoneCfg.ToolPx else cfg.ZoomPx
		zoomList.FillDirection = Enum.FillDirection.Vertical
		zoomList.Padding = UDim.new(0, if c then phoneCfg.Gap else cfg.GapPx)
		zoom.AutomaticSize = Enum.AutomaticSize.Y
		zoom.Size = UDim2.fromOffset(t, 0)
		toolsButton.Size = UDim2.fromOffset(t, t)
		toolsButton.LayoutOrder = if c then 1000 else -1000 -- ПК (свёрнуто): над «+»
		for _, tool in toolRows do
			tool.button.Size = UDim2.fromOffset(t, t)
			tool.key.Visible = not c
		end
		for _, b in zoomButtons do
			b.Visible = not c
		end
	end

	update = function()
		local any = false
		for _, r in rows do
			local fn = r.item.visible
			-- §15ё: на телефоне «Меню» не дублируем — есть «≡» слева сверху.
			local want = (fn == nil or fn()) and not (compact and r.item.icon == "menu")
			any = any or want
			-- §15ъ Ч3: на телефоне — только когда веер открыт.
			r.button.Visible = want and (not compact or fanOpen)
			local open = r.item.isOpen()
			r.edge.Color = if open then Theme.Colors.Gold else Theme.Colors.PanelBorder
		end
		fanButton.Visible = compact and any
		fanButton.Text = if fanOpen then "×" else ""
		fanIcon.Visible = not fanOpen
		local anyTool = false
		for _, t in toolRows do
			local fn = t.item.visible
			local want = fn == nil or fn()
			anyTool = anyTool or want
			local folded = compact or (toolsFolded and not t.item.isOpen())
			t.button.Visible = want and (not folded or toolsOpen)
			t.edge.Color = if t.item.isOpen() then Theme.Colors.Gold else Theme.Colors.PanelBorder
		end
		toolsButton.Visible = (compact or toolsFolded) and anyTool
		toolsButton.Text = if toolsOpen then "×" else ""
		toolsIcon.Visible = not toolsOpen
	end
	update()

	return {
		frame = frame,
		zoom = zoom,
		height = function(): number
			local n = 0
			for _, r in rows do
				if r.button.Visible then
					n += 1
				end
			end
			if compact then
				n = if fanButton.Visible then 1 else 0
				return if n == 0 then 0 else phoneCfg.WindowPx
			end
			return if n == 0 then 0 else n * cfg.HeightPx + (n - 1) * cfg.GapPx
		end,
		count = function(): number
			-- §15ъ: на телефоне место в верхней строке — одна кнопка-значок (квадраты окон — столбиком вниз).
			if compact then
				return if fanButton.Visible then 1 else 0
			end
			local n = 0
			for _, r in rows do
				if r.button.Visible then
					n += 1
				end
			end
			return n
		end,
		toolCount = function(): number
			if compact then
				return if toolsButton.Visible then 1 else 0 -- §15ъ: одна кнопка, квадраты — столбиком вверх
			end
			local n = 0
			for _, tool in toolRows do
				if tool.button.Visible then
					n += 1
				end
			end
			return n
		end,
		update = update,
		setCompact = setCompact,
		setFolded = function(on: boolean)
			local want = on and not toolsUnfolded
			if want ~= toolsFolded then
				toolsFolded = want
				update()
			end
		end,
		width = function(): number
			return if compact then phoneCfg.WindowPx else cfg.WidthPx
		end,
	}
end

return table.freeze(MapButtons)
