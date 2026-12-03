--!strict
--[[
	FirstTarget — первая цель игрока (GDD §15ь Л5): ближайший ничей город, до которого можно дойти.

	Поиск в ширину от столицы по суше (захватываемые клетки и реки — узкую реку граница людей переходит), только
	через свою и ничью землю: чужая страна без войны не пускает, море — тоже. Первый найденный ничей город — ближайший
	по пути. Поиск ограничен maxCells клетками (Config.Tutorial.Target.SearchCells), чтобы не обходить всю карту.
]]

local Grid = require("./Grid")
local MapData = require("./MapData")
local Types = require("./Types")

type Grid = Grid.Grid

local FirstTarget = {}

-- Ближайший ничей город от клетки from для державы me; nil — в пределах поиска такого нет.
function FirstTarget.find(g: Grid, map: MapData.MapData, me: number, from: number, maxCells: number): number?
	if from < 0 or from >= g.size then
		return nil
	end
	local river = Types.Terrain.River
	local seen: { [number]: boolean } = { [from] = true }
	local queue: { number } = { from }
	local head = 1
	local found: number? = nil
	while head <= #queue and found == nil do
		local i = queue[head]
		head += 1
		if i ~= from and Grid.isCity(g, i) and Grid.getOwner(g, i) == 0 then
			found = i
			break
		end
		if #queue >= maxCells then
			continue -- предел: досматриваем уже найденные клетки, новых не добавляем
		end
		Grid.forNeighbours(g, i, function(j)
			if seen[j] then
				return
			end
			if not Grid.isCapturable(g, j) and MapData.getTerrain(map, j) ~= river then
				return -- море и озёра
			end
			local owner = Grid.getOwner(g, j)
			if owner ~= 0 and owner ~= me then
				return -- чужая страна
			end
			seen[j] = true
			table.insert(queue, j)
		end)
	end
	return found
end

return table.freeze(FirstTarget)
