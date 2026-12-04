--!strict
--[[
	Opening — экран старта обычного матча (GDD §15ь Л8), без Roblox API.
	active — идёт ли старт: игра, своя держава жива, не «Обучение» (там наставник) и не показ; варианты первого города
	(Л7) ищутся (первые Target.ChoiceDelaySec + Opening.GraceSec секунд) или показаны (сервер снимает их, когда город
	взят или вышло Target.GuideSec). На старте на виду столица, цель, найм и сила; удары, инструменты и стройка —
	свёрнуты в свои кнопки (решает Main.client), сверху по центру — только Opening.Cards.
	frame — куда поставить камеру, чтобы столица и варианты были видны вместе: центр рамки и приближение.
]]

local Config = require("./Config")

export type Facts = {
	phase: string,
	alive: boolean, -- своя держава есть и жива
	demo: boolean,
	tutorial: boolean,
	time: number, -- секунд игры (часы матча)
	hasOptions: boolean, -- сервер прислал варианты первого города
}

local Opening = {}

function Opening.active(f: Facts): boolean
	if f.phase ~= "Play" or not f.alive or f.demo or f.tutorial then
		return false
	end
	return f.hasOptions or f.time < Config.Tutorial.Target.ChoiceDelaySec + Config.Opening.GraceSec
end

-- Центр (в клетках) и приближение (px на клетку), чтобы клетки cells с полями margin поместились в долю share
-- экрана viewW × viewH; приближение — не больше Opening.FrameMaxZoom и не меньше minZoom.
function Opening.frame(
	cells: { number },
	width: number,
	viewW: number,
	viewH: number,
	minZoom: number
): (number, number, number)
	local cfg = Config.Opening
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, c in cells do
		local x, y = c % width, c // width
		x0, y0 = math.min(x0, x), math.min(y0, y)
		x1, y1 = math.max(x1, x + 1), math.max(y1, y + 1)
	end
	if x0 == math.huge then
		return 0, 0, minZoom
	end
	local m = cfg.FrameMargin
	local w, h = x1 - x0 + 2 * m, y1 - y0 + 2 * m
	local zoom = math.min(viewW * cfg.FrameShare / w, viewH * cfg.FrameShare / h, cfg.FrameMaxZoom)
	return (x0 + x1) / 2, (y0 + y1) / 2, math.max(minZoom, zoom)
end

return table.freeze(Opening)
