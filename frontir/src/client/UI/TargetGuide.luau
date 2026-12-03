--!strict
--[[
	TargetGuide — первая цель игрока (GDD §15ь Л5): ближайший ничей город (cs.firstTarget — ищет сервер).
	На карте — золотое «дышащее» кольцо и подпись «🎯 Цель: <город>» (нажатие на город — атака туда, как обычно).
	Кому: в «Обучении» — всегда (сервер держит цель до шага «Город»); в обычном матче — новичкам (сыграно меньше
	Tutorial.Target.NewbieMatches), сервер снимает цель через Target.GuideSec. Новичку вне обучения ещё пульсирует
	рамка вокруг кнопки атаки (в обучении её подсвечивает TutorialPanel), пока он не отдал первую атаку.
	Цель взята — событие targetTaken: подпись «Цель взята!» на секунды.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraMath = require(Shared:WaitForChild("CameraMath"))
local ClientState = require(Shared:WaitForChild("ClientState"))
local Config = require(Shared:WaitForChild("Config"))
local MapData = require(Shared:WaitForChild("MapData"))
local Provinces = require(Shared:WaitForChild("Provinces"))
local Strings = require(Shared:WaitForChild("Strings"))

local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local UiScale = require(script.Parent:WaitForChild("UiScale"))

type ClientState = ClientState.ClientState
type CameraState = CameraMath.CameraState

export type TargetGuide = {
	update: (now: number, state: CameraState) -> (),
	onEvents: (events: { any }) -> (),
	onAttack: () -> (), -- игрок отдал атаку: пульс кнопки атаки больше не нужен
}

local TargetGuide = {}

local TAKEN_SEC = 2.5 -- «Цель взята!» столько секунд
local Z_FOCUS = 48 -- рамка у кнопки атаки: над полосой, под наставником обучения

function TargetGuide.new(
	hudGui: ScreenGui,
	canvas: Frame,
	cs: ClientState,
	map: MapData.MapData,
	provinces: Provinces.ProvinceSet,
	lang: Strings.Lang
): TargetGuide
	local cfg = Config.Tutorial.Target
	local function t(key: string): string
		return Strings.get(key, lang)
	end

	local ring = Instance.new("Frame")
	ring.Name = "TargetRing"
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

	-- Подпись над кольцом: плашка, чтобы читалась поверх любой карты.
	local label = Instance.new("TextLabel")
	label.Name = "TargetLabel"
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.BackgroundColor3 = Theme.Colors.PanelBg
	label.BackgroundTransparency = 0.15
	label.BorderSizePixel = 0
	label.Active = false
	label.FontFace = Theme.FontBold
	label.TextColor3 = Theme.Colors.Gold
	label.Visible = false
	label.ZIndex = 10
	label.Parent = canvas
	local labelCorner = Instance.new("UICorner")
	labelCorner.CornerRadius = UDim.new(0, 8)
	labelCorner.Parent = label
	local labelPad = Instance.new("UIPadding")
	labelPad.PaddingLeft = UDim.new(0, 8)
	labelPad.PaddingRight = UDim.new(0, 8)
	labelPad.PaddingTop = UDim.new(0, 3)
	labelPad.PaddingBottom = UDim.new(0, 3)
	labelPad.Parent = label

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
	local takenUntil = 0
	local takenCell = -1

	local function cityName(cell: number): string
		local name = Provinces.cityName(provinces, map, cell)
		return if lang == "en" then name.en else name.ru
	end

	-- Кому показывать: обучение — всегда, обычный матч — новичку.
	local function wanted(): boolean
		if cs.tutorialStep ~= nil then
			return true
		end
		local p = cs.profile
		return p ~= nil and p.matches < cfg.NewbieMatches
	end

	local attackButton: GuiObject? = nil
	local function findAttack(): GuiObject?
		local g = attackButton
		if g ~= nil and g.Parent ~= nil then
			return g
		end
		local bar = hudGui:FindFirstChild("CommandBar", true)
		local found = if bar ~= nil then bar:FindFirstChild("Attack") else nil
		attackButton = if found ~= nil and found:IsA("GuiObject") then found else nil
		return attackButton
	end

	local function visibleOnScreen(g: GuiObject): boolean
		local node: Instance? = g
		while node ~= nil and node ~= hudGui do
			if node:IsA("GuiObject") and not node.Visible then
				return false
			end
			node = node.Parent
		end
		return hudGui.Enabled
	end

	local function placeAt(cell: number, now: number, state: CameraState, text: string, showRing: boolean)
		local zoom = state.zoom
		local cx, cy = cell % cs.width, cell // cs.width
		local x = (CameraMath.cellEdge(zoom, cx) + CameraMath.cellEdge(zoom, cx + 1)) / 2
		local y = (CameraMath.cellEdge(zoom, cy) + CameraMath.cellEdge(zoom, cy + 1)) / 2
		local pulse = 0.5 + 0.5 * math.sin(now * 2 * math.pi / cfg.PulseSec)
		local side = math.max(cfg.RingMinPx * 2, cfg.RingCells * 2 * zoom) * (1 + 0.15 * pulse)
		ring.Position = UDim2.fromOffset(x, y)
		ring.Size = UDim2.fromOffset(side, side)
		ringStroke.Transparency = 0.1 + 0.4 * pulse
		ring.Visible = showRing
		-- Подписи карты растут с экраном (§15ш Ш4): размер текста × UiScale.factor.
		label.TextSize = math.floor(15 * UiScale.factor() + 0.5)
		label.Text = text
		label.Position = UDim2.fromOffset(x, y - side / 2 - 4)
		label.Visible = true
	end

	local function hideMap()
		ring.Visible = false
		label.Visible = false
	end

	local function update(now: number, state: CameraState)
		local me = if cs.myNation ~= nil then cs.nations[cs.myNation] else nil
		local playing = cs.phase == "Play" and me ~= nil and me.alive and not cs.demo
		if not playing then
			hideMap()
			focus.Visible = false
			return
		end
		local cell = cs.firstTarget
		if now < takenUntil and takenCell >= 0 then
			placeAt(takenCell, now, state, string.format(t("target.taken"), cityName(takenCell)), false)
		elseif cell ~= nil and wanted() then
			placeAt(cell, now, state, string.format(t("target.label"), cityName(cell)), true)
		else
			hideMap()
		end

		-- Пульс кнопки атаки: новичку вне обучения, пока есть цель и он не атаковал.
		local g = if cell ~= nil and not attacked and cs.tutorialStep == nil and wanted() then findAttack() else nil
		if g == nil or not visibleOnScreen(g) then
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
				takenCell = e.cell
				takenUntil = os.clock() + TAKEN_SEC
			end
		end
	end

	return {
		update = update,
		onEvents = onEvents,
		onAttack = function()
			attacked = true
		end,
	}
end

return table.freeze(TargetGuide)
