--!strict
-- §15ь Л9: приказ у цели — что получится («Расширение · N человек», «X / Y силы · …»).
local T = require("./lib/TestKit")
local Config = require("../src/shared/Config")
local OrderPreview = require("../src/shared/OrderPreview")

local STEPS = Config.Render.CommandBar.Percents

local function facts(people: number, percent: number, home: number, onFront: number, need: number?): OrderPreview.Facts
	return { people = people, percent = percent, home = home, onFront = onFront, need = need, steps = STEPS }
end

T.describe("Приказ у цели (§15ь Л9)", function()
	T.it("«человек / человека» по правилам русского числа", function()
		local cases: { { number | string } } = {
			{ 1, "человек" },
			{ 2, "человека" },
			{ 4, "человека" },
			{ 5, "человек" },
			{ 11, "человек" },
			{ 12, "человек" },
			{ 21, "человек" },
			{ 22, "человека" },
			{ 122, "человека" },
			{ 112, "человек" },
		}
		for _, c in cases do
			T.expect(OrderPreview.peopleWord(c[1] :: number, "ru")).toBe(c[2])
		end
		T.expect(OrderPreview.peopleWord(1, "en")).toBe("person")
		T.expect(OrderPreview.peopleWord(122, "en")).toBe("people")
	end)

	T.it("ничья земля — «Расширение · 122 человека» (люди × доля)", function()
		local p = OrderPreview.compute(facts(488, 0.25, 0, 0, nil), "ru")
		T.expect(p.text).toBe("Расширение · 122 человека")
		T.expect(p.tone).toBe("info")
	end)

	T.it(
		"город: не хватает — сколько есть, сколько нужно и сколько не хватает (красный)",
		function()
			local p = OrderPreview.compute(facts(1000, 0.5, 300, 0, 300), "ru")
			T.expect(p.text).toBe("Отправишь 150 силы · нужно 300 — не хватает 150")
			T.expect(p.tone).toBe("bad")
		end
	)

	T.it(
		"город: хватает — с учётом уже идущей атаки на ничью землю (зелёный)",
		function()
			local p = OrderPreview.compute(facts(1000, 0.5, 300, 170, 300), "ru")
			T.expect(p.text).toBe("Отправишь 320 силы · нужно 300 — хватит")
			T.expect(p.tone).toBe("good")
		end
	)

	T.it("город повстанцев — гарнизон RebelGarrison", function()
		local need = Config.Stability.RebelGarrison
		local p = OrderPreview.compute(facts(1000, 1, need - 1, 0, need), "ru")
		T.expect(p.tone).toBe("bad")
		T.expect(string.find(p.text, "не хватает 1", 1, true) ~= nil).toBe(true)
	end)

	T.it(
		"§15ь Л11: город не взят — что сделать: нанять, поставить долю или послать ещё раз",
		function()
			T.expect(OrderPreview.fix(facts(0, 0.25, 100, 0, 300), "ru")).toBe("Наймите ещё 200 силы")
			T.expect(OrderPreview.fix(facts(0, 0.25, 600, 0, 300), "ru")).toBe("Пошлите 50% — хватит")
			-- 150 уже в атаке у города + 25% от 600 = 300 — хватит, если послать ещё раз.
			T.expect(OrderPreview.fix(facts(0, 0.25, 600, 150, 300), "ru"))
				.toBe("Пошлите ещё раз — хватит")
			T.expect(OrderPreview.failed(150, 300, "ru")).toBe("Не хватило: 150 / 300 силы")
		end
	)

	T.it(
		"§15ь Л11: откуда стрелка — своя клетка, ближайшая к цели",
		function()
			local W, H = 20, 10
			local function ownerAt(i: number): number
				return if i % W <= 4 then 1 else 0 -- своя земля — столбцы 0…4
			end
			T.expect(OrderPreview.source(W, H, 5 * W + 12, 1, 20, ownerAt)).toBe(5 * W + 4)
			T.expect(OrderPreview.source(W, H, 5 * W + 12, 1, 3, ownerAt)).toBe(nil) -- дальше предела
			T.expect(OrderPreview.source(W, H, 5 * W + 2, 1, 3, ownerAt)).toBe(5 * W + 2) -- цель своя
		end
	)
end)
