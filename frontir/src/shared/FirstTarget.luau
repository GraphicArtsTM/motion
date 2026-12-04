--!strict
--!native
--[[
	FirstTarget — первые цели игрока (GDD §15ь Л5, Л7): ничейные города, до которых можно дойти.

	Поиск в ширину от столицы по суше (захватываемые клетки и реки — узкую реку граница людей переходит), только
	через свою и ничью землю: чужая страна без войны не пускает, море — тоже. Города встречаются в порядке пути —
	ближайший первым. Поиск ограничен maxCells клетками (Config.Tutorial.Target.SearchCells).

	Л7: options — два варианта первого города: ближайший прибрежный (isCoast — в провинции есть причал, можно строить
	порт) и ближайший в глубине суши; нет одного из видов не дальше otherMul × пути до ближайшего города — следующий
	ближайший город любого вида (дальняя «идеальная» цель — плохой первый город, а поиск до предела дорог).
]]

local Grid = require("./Grid")
local MapData = require("./MapData")
local Types = require("./Types")

type Grid = Grid.Grid

export type Kind = "coast" | "inland"
export type Option = { cell: number, kind: Kind, dist: number } -- dist — шагов пути от столицы

local FirstTarget = {}

-- Обход: visit(город, шагов) для каждого ничейного города по порядку пути; true — хватит. Горячий путь (до
-- SearchCells клеток): посещённые — байты в buffer, соседи — без замыканий.
local function walk(
	g: Grid,
	map: MapData.MapData,
	me: number,
	from: number,
	maxCells: number,
	visit: (cell: number, dist: number) -> boolean
)
	local size, w = g.size, g.width
	if from < 0 or from >= size then
		return
	end
	local river = Types.Terrain.River
	local seen = buffer.create(size)
	buffer.writeu8(seen, from, 1)
	local queue: { number } = { from }
	local dists: { number } = { 0 }
	local count = 1
	local head = 1
	local function try(j: number, d: number)
		if buffer.readu8(seen, j) ~= 0 then
			return
		end
		buffer.writeu8(seen, j, 1)
		if not Grid.isCapturable(g, j) and MapData.getTerrain(map, j) ~= river then
			return -- море и озёра
		end
		local owner = Grid.getOwner(g, j)
		if owner ~= 0 and owner ~= me then
			return -- чужая страна
		end
		count += 1
		queue[count] = j
		dists[count] = d
	end
	while head <= count do
		local i, d = queue[head], dists[head]
		head += 1
		if i ~= from and Grid.isCity(g, i) and Grid.getOwner(g, i) == 0 then
			if visit(i, d) then
				return
			end
		end
		if count >= maxCells then
			continue -- предел: досматриваем уже найденные клетки, новых не добавляем
		end
		local x = i % w
		if x > 0 then
			try(i - 1, d + 1)
		end
		if x < w - 1 then
			try(i + 1, d + 1)
		end
		if i >= w then
			try(i - w, d + 1)
		end
		if i + w < size then
			try(i + w, d + 1)
		end
	end
end

-- Ближайший ничей город от клетки from для державы me; nil — в пределах поиска такого нет.
function FirstTarget.find(g: Grid, map: MapData.MapData, me: number, from: number, maxCells: number): number?
	local found: number? = nil
	walk(g, map, me, from, maxCells, function(cell: number): boolean
		found = cell
		return true
	end)
	return found
end

-- Л8: первые limit ничьих городов по порядку пути (для задачи «Возьмите город»: только достижимые).
function FirstTarget.reachable(
	g: Grid,
	map: MapData.MapData,
	me: number,
	from: number,
	maxCells: number,
	limit: number
): { { cell: number, dist: number } }
	local out: { { cell: number, dist: number } } = {}
	if limit <= 0 then
		return out
	end
	walk(g, map, me, from, maxCells, function(cell: number, dist: number): boolean
		table.insert(out, { cell = cell, dist = dist })
		return #out >= limit
	end)
	return out
end

-- Л7: до двух вариантов первого города — прибрежный и в глубине суши (ближайший первым).
function FirstTarget.options(
	g: Grid,
	map: MapData.MapData,
	me: number,
	from: number,
	maxCells: number,
	isCoast: (cell: number) -> boolean,
	otherMul: number
): { Option }
	local coast: Option? = nil
	local inland: Option? = nil
	local firstTwo: { Option } = {}
	walk(g, map, me, from, maxCells, function(cell: number, dist: number): boolean
		local kind: Kind = if isCoast(cell) then "coast" else "inland"
		local o: Option = { cell = cell, kind = kind, dist = dist }
		if #firstTwo < 2 then
			table.insert(firstTwo, o)
		end
		if kind == "coast" and coast == nil then
			coast = o
		elseif kind == "inland" and inland == nil then
			inland = o
		end
		local first = firstTwo[1]
		return (coast ~= nil and inland ~= nil) or (#firstTwo >= 2 and dist > first.dist * otherMul)
	end)
	local c, i = coast, inland
	local first = firstTwo[1]
	if c ~= nil and i ~= nil and math.max(c.dist, i.dist) <= first.dist * otherMul then
		return if c.dist <= i.dist then { c, i } else { i, c }
	end
	return firstTwo
end

return table.freeze(FirstTarget)
