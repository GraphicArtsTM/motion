--!strict
--[[
	TaskAction — одна главная кнопка карточки задачи-города (GDD §15ь Л12). Чистый выбор по фактам:

	0. «expand» — своя земля далеко от города и атаки на ничью землю нет (§15ь Л14): «Расшириться к городу» —
	   разовый приказ текущей долей (людьми, земля растёт к городу).
	1. «hire»   — силы не хватает даже всеми войсками дома, пехота не нанимается: «Нанять пехоту».
	2. «hiring» — не хватает, но найм уже идёт: «Найм…» (кнопка ждёт).
	3. «goto»   — силы хватает, город не в кадре: «К Ниамею».
	4. «send»   — хватает и город в кадре: «Отправить N силы» — разовый приказ наименьшей достаточной долей
	   (общий процент атаки не меняется). Уйдут войска дома × доля и люди × доля.
]]

local Config = require("./Config")

export type Kind = "expand" | "hire" | "hiring" | "goto" | "send"
export type Facts = {
	home: number, -- сила войск дома
	onFront: number, -- сила войск, уже идущих в атаке на ничью землю
	need: number, -- гарнизон города
	people: number, -- люди дома
	hiring: boolean, -- в очереди найма есть сухопутные войска
	inView: boolean, -- город на экране
	near: boolean?, -- своя земля не дальше Tutorial.Target.ExpandCells от города (nil — рядом)
	attacking: boolean?, -- уже идёт атака на ничью землю
	percent: number?, -- текущая доля атаки (для «Расшириться»)
}
export type Action = {
	kind: Kind,
	percent: number, -- доля разового приказа (0, если приказа нет)
	force: number, -- сколько силы уйдёт из дома
	people: number, -- сколько людей уйдёт
	missing: number, -- сколько силы не хватает даже всеми войсками
}

local TaskAction = {}

local EPS = 1e-3

-- Наименьшая доля, которой хватит: (need − onFront) / home, вверх до целого процента, не меньше Expansion.MinPercent.
function TaskAction.share(home: number, onFront: number, need: number): number
	local minShare = Config.Expansion.MinPercent
	if home <= EPS then
		return 1
	end
	local p = (need - math.max(0, onFront)) / home
	p = math.ceil(p * 100 - EPS) / 100
	return math.clamp(p, minShare, 1)
end

function TaskAction.pick(f: Facts): Action
	local home = math.max(0, f.home)
	local onFront = math.max(0, f.onFront)
	if f.near == false and not f.attacking then
		local p = math.clamp(f.percent or Config.Expansion.MinPercent, Config.Expansion.MinPercent, 1)
		return {
			kind = "expand",
			percent = p,
			force = math.floor(home * p + EPS),
			people = math.floor(math.max(0, f.people) * p + EPS),
			missing = math.max(0, math.ceil(f.need - (home + onFront) - EPS)),
		}
	end
	local missing = f.need - (home + onFront)
	if missing > EPS then
		return {
			kind = if f.hiring then "hiring" else "hire",
			percent = 0,
			force = 0,
			people = 0,
			missing = math.ceil(missing - EPS),
		}
	end
	local p = TaskAction.share(home, onFront, f.need)
	return {
		kind = if f.inView then "send" else "goto",
		percent = p,
		force = math.floor(home * p + EPS),
		people = math.floor(math.max(0, f.people) * p + EPS),
		missing = 0,
	}
end

return table.freeze(TaskAction)
