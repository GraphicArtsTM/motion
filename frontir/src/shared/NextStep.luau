--!strict
--[[
	NextStep — один понятный следующий шаг к городу-цели (GDD §15ь Л7). Чистый выбор для кнопки у цели на карте.

	1. «expand» — город далеко от своей земли (дальше expandCells) и атаки на ничью землю нет: атака в его сторону
	   (людьми — земля растёт к городу).
	2. «hire» — войск дома и в атаке на ничью землю меньше гарнизона: нанять пехоту (missing — сколько не хватает).
	3. «send» — силы хватает: атака на город долей percent (наименьшей достаточной — CityForce.plan).
]]

local CityForce = require("./CityForce")

export type Kind = "expand" | "hire" | "send"
export type Facts = {
	near: boolean, -- своя земля не дальше expandCells от города
	attacking: boolean, -- уже идёт атака на ничью землю
	home: number, -- войска дома
	onFront: number, -- войска в атаке на ничью землю
	percent: number, -- текущая доля атаки
	need: number, -- гарнизон города
	steps: { number }, -- доли кнопок полосы
}
export type Step = { kind: Kind, percent: number, missing: number }

local NextStep = {}

function NextStep.pick(f: Facts): Step
	if not f.near and not f.attacking then
		return { kind = "expand", percent = f.percent, missing = 0 }
	end
	local plan = CityForce.plan(f.home, f.onFront, f.percent, f.need, f.steps)
	if plan.missing > 0 then
		return { kind = "hire", percent = f.percent, missing = plan.missing }
	end
	return { kind = "send", percent = if plan.enough then f.percent else (plan.suggest or 1), missing = 0 }
end

-- Есть ли клетка owner == me в квадрате радиуса radius вокруг cell (выборка с шагом — дёшево каждые полсекунды).
function NextStep.nearOwn(
	width: number,
	height: number,
	cell: number,
	radius: number,
	me: number,
	ownerAt: (i: number) -> number
): boolean
	local cx, cy = cell % width, cell // width
	local r = math.max(1, math.floor(radius))
	local step = math.max(1, r // 8)
	for dy = -r, r, step do
		local y = cy + dy
		if y >= 0 and y < height then
			for dx = -r, r, step do
				local x = cx + dx
				if x >= 0 and x < width and ownerAt(y * width + x) == me then
					return true
				end
			end
		end
	end
	return false
end

return table.freeze(NextStep)
