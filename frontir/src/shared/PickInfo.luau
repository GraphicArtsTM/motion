--!strict
--[[
	PickInfo — что подсказать о точке при выборе столицы (GDD §15ь Л6). Чистый расчёт для подсказки над картой.

	Честно: соседей считаем только среди уже выбранных столиц и говорим, сколько держав встанет после выбора (боты
	ставятся автоподбором в конце фазы — как можно дальше от выбранных). Оценку «спокойно / тесно» даём, только когда
	все места известны. Ориентиры: ближайший город, выход к морю, доля суши вокруг.
]]

export type Input = {
	width: number,
	height: number,
	cell: number,
	capitals: { number }, -- уже выбранные чужие столицы
	chosen: number, -- держав с выбранной столицей (вместе со своей)
	total: number, -- держав в матче будет (с ботами)
	cities: { number }, -- клетки городов
	isLand: (i: number) -> boolean, -- захватываемая суша
	isSea: (i: number) -> boolean, -- море (не маленькое озеро)
	radius: number, -- «рядом», клеток
	seaCells: number, -- «выход к морю» — не дальше стольких клеток
	calmMax: number, -- соседей не больше — «спокойно»
	roomWide: number, -- доля суши «много места»
	roomTight: number, -- доля суши «мало места»
}

export type Info = {
	near: number, -- выбранных чужих столиц в радиусе
	chosen: number,
	total: number,
	pending: number, -- держав встанет после выбора
	verdict: string?, -- "calm" / "crowded" — только когда все места известны
	city: number?, -- ближайший город
	cityDist: number, -- клеток до него (math.huge — нет)
	sea: number?, -- клеток до моря (nil — дальше seaCells)
	land: number, -- доля суши в круге radius (0..1)
	room: string, -- "wide" / "mid" / "tight"
}

local PickInfo = {}

local SAMPLES = 24 -- выборка суши — сетка примерно SAMPLES × SAMPLES по кругу

function PickInfo.describe(input: Input): Info
	local w, h = input.width, input.height
	local cx, cy = input.cell % w, input.cell // w
	local r = input.radius

	local near = 0
	for _, cap in input.capitals do
		local dx, dy = cap % w - cx, cap // w - cy
		if dx * dx + dy * dy <= r * r then
			near += 1
		end
	end
	local pending = math.max(0, input.total - input.chosen)
	local verdict: string? = nil
	if pending == 0 then
		verdict = if near <= input.calmMax then "calm" else "crowded"
	end

	local city: number? = nil
	local cityD2 = math.huge
	for _, c in input.cities do
		if c ~= input.cell then
			local dx, dy = c % w - cx, c // w - cy
			local d2 = dx * dx + dy * dy
			if d2 < cityD2 then
				city, cityD2 = c, d2
			end
		end
	end

	local sea: number? = nil
	local s = math.max(1, math.floor(input.seaCells))
	local seaD2 = math.huge
	for dy = -s, s do
		local y = cy + dy
		if y >= 0 and y < h then
			for dx = -s, s do
				local x = cx + dx
				local d2 = dx * dx + dy * dy
				if x >= 0 and x < w and d2 <= s * s and d2 < seaD2 and input.isSea(y * w + x) then
					seaD2 = d2
				end
			end
		end
	end
	if seaD2 < math.huge then
		sea = math.sqrt(seaD2)
	end

	local step = math.max(1, math.floor(2 * r / SAMPLES))
	local inCircle, land = 0, 0
	local ri = math.floor(r)
	for dy = -ri, ri, step do
		for dx = -ri, ri, step do
			if dx * dx + dy * dy <= r * r then
				inCircle += 1
				local x, y = cx + dx, cy + dy
				if x >= 0 and y >= 0 and x < w and y < h and input.isLand(y * w + x) then
					land += 1
				end
			end
		end
	end
	local share = if inCircle > 0 then land / inCircle else 0
	local room = if share >= input.roomWide then "wide" elseif share < input.roomTight then "tight" else "mid"

	return {
		near = near,
		chosen = input.chosen,
		total = input.total,
		pending = pending,
		verdict = verdict,
		city = city,
		cityDist = if city ~= nil then math.sqrt(cityD2) else math.huge,
		sea = sea,
		land = share,
		room = room,
	}
end

return table.freeze(PickInfo)
