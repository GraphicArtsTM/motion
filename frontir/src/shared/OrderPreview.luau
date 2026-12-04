--!strict
--[[
	OrderPreview — что получится из приказа на ничью землю (GDD §15ь Л9), без Roblox API. Пишется у цели: первой
	строкой подсказки под курсором и надписью у точки после приказа.
	- ничья земля — «Расширение · 122 человека» (люди × доля);
	- ничей город — «150 / 300 силы · не хватает 150» или «320 / 300 силы · хватит»: сила — войска дома × доля + уже
	  идущая атака на ничью землю (CityForce.plan), нужно — гарнизон города.
	Цвет («good» / «bad» / «info») только дополняет текст: смысл — в словах.
]]

local CityForce = require("./CityForce")
local ClientState = require("./ClientState")
local Config = require("./Config")
local Strings = require("./Strings")

export type Facts = {
	people: number, -- люди дома
	percent: number, -- доля атаки
	home: number, -- сила войск дома
	onFront: number, -- сила войск в атаке на ничью землю
	need: number?, -- гарнизон, если цель — ничей город (nil — просто земля)
	steps: { number }, -- доли кнопок полосы
}

export type Tone = "good" | "bad" | "info"
export type Preview = { text: string, tone: Tone }

local OrderPreview = {}

local function int(n: number): string
	return Strings.formatInt(math.floor(n + 1e-6))
end

-- «человек / человека» (ru) и «person / people» (en) по числу.
function OrderPreview.peopleWord(n: number, lang: Strings.Lang): string
	local k = math.floor(math.abs(n) + 1e-6)
	if lang == "en" then
		return Strings.get(if k == 1 then "order.people.one" else "order.people.many", lang)
	end
	local tens, ones = k % 100, k % 10
	if tens >= 11 and tens <= 14 then
		return Strings.get("order.people.many", lang)
	elseif ones >= 2 and ones <= 4 then
		return Strings.get("order.people.few", lang)
	end
	return Strings.get("order.people.many", lang) -- 1, 21… — «человек» (как и 5+)
end

function OrderPreview.compute(f: Facts, lang: Strings.Lang): Preview
	local need = f.need
	if need == nil then
		local n = math.floor(f.people * f.percent + 1e-6)
		return {
			text = string.format(Strings.get("order.expand", lang), int(n), OrderPreview.peopleWord(n, lang)),
			tone = "info",
		}
	end
	local plan = CityForce.plan(f.home, f.onFront, f.percent, need, f.steps)
	if plan.enough then
		return {
			text = string.format(Strings.get("order.cityEnough", lang), int(plan.send), int(need)),
			tone = "good",
		}
	end
	local short = math.max(0, need - plan.send)
	return {
		text = string.format(
			Strings.get("order.cityShort", lang),
			int(plan.send),
			int(need),
			Strings.formatInt(math.ceil(short - 1e-6))
		),
		tone = "bad",
	}
end

-- Факты из состояния клиента: сила дома и в атаках на ничью землю (как в задаче «Взять город»).
function OrderPreview.fromClient(cs: ClientState.ClientState, people: number, percent: number, need: number?): Facts
	local home = 0
	if cs.myForces ~= nil then
		for _, k in cs.myForces.kinds do
			home += k.home
		end
	end
	local onFront = 0
	if cs.stats ~= nil then
		for _, a in cs.stats.attacks do
			if a.attacker == cs.myNation and a.target == 0 then
				onFront += math.max(0, a.power)
			end
		end
	end
	return {
		people = people,
		percent = percent,
		home = home,
		onFront = onFront,
		need = need,
		steps = Config.Render.CommandBar.Percents,
	}
end

return table.freeze(OrderPreview)
