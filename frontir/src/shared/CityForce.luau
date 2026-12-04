--!strict
--[[
	CityForce — хватит ли силы взять ничейный город (GDD §15ь Л6). Чистый расчёт для карточки задачи.

	Атака на ничью землю забирает долю войск дома (Forces.take(home, доля)) и добавляет их к войскам, что уже идут
	в атаке на ничью землю. Город берётся, если сила атаки не меньше гарнизона (Combat.NeutralCityGarrison, у
	повстанцев — Stability.RebelGarrison). Если не хватает, предлагаем наименьшую долю из кнопок полосы
	(Render.CommandBar.Percents, затем 100%), которой хватит.
]]

export type Plan = {
	send: number, -- сила атаки после приказа с текущей долей
	need: number, -- гарнизон города
	enough: boolean,
	suggest: number?, -- доля, которой хватит (nil — хватает и так или не хватит даже всеми войсками)
	missing: number, -- сколько силы не хватает даже со всеми войсками дома (0 — хватает)
}

local CityForce = {}

local EPS = 1e-3 -- дробные доли: 600 × 0.35 в float — не ровно 210

-- home — войска дома, onFront — уже в атаке на ничью землю, percent — текущая доля, steps — доли кнопок полосы.
function CityForce.plan(home: number, onFront: number, percent: number, need: number, steps: { number }): Plan
	home = math.max(0, home)
	onFront = math.max(0, onFront)
	local send = home * math.clamp(percent, 0, 1) + onFront
	local enough = send + EPS >= need
	local suggest: number? = nil
	local missing = math.max(0, need - (home + onFront))
	if not enough and missing <= EPS then
		local options = table.clone(steps)
		table.insert(options, 1)
		table.sort(options)
		for _, p in options do
			if p > percent and home * p + onFront + EPS >= need then
				suggest = p
				break
			end
		end
	end
	return {
		send = send,
		need = need,
		enough = enough,
		suggest = suggest,
		missing = if missing <= EPS then 0 else missing,
	}
end

return table.freeze(CityForce)
