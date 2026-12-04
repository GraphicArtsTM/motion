--!strict
local T = require("./lib/TestKit")
local CityForce = require("../src/shared/CityForce")
local Config = require("../src/shared/Config")
local TaskAction = require("../src/shared/TaskAction")

local function facts(home: number, onFront: number, hiring: boolean, inView: boolean): TaskAction.Facts
	return { home = home, onFront = onFront, need = 300, people = 400, hiring = hiring, inView = inView }
end

T.describe("Главная кнопка задачи-города (§15ь Л12)", function()
	T.it("цепочка: нанять → найм… → к городу → отправить", function()
		T.expect(TaskAction.pick(facts(100, 0, false, true)).kind).toBe("hire")
		T.expect(TaskAction.pick(facts(100, 0, true, true)).kind).toBe("hiring")
		T.expect(TaskAction.pick(facts(600, 0, false, false)).kind).toBe("goto")
		T.expect(TaskAction.pick(facts(600, 0, false, true)).kind).toBe("send")
		-- найм в очереди, но силы уже хватает — не ждём
		T.expect(TaskAction.pick(facts(600, 0, true, true)).kind).toBe("send")
	end)

	T.it("не хватает — сколько силы нанять", function()
		local a = TaskAction.pick(facts(120, 30, false, true))
		T.expect(a.missing).toBe(150)
		T.expect(a.percent).toBe(0)
		T.expect(a.force).toBe(0)
	end)

	T.it(
		"разовый приказ — наименьшая достаточная доля, люди и войска по ней",
		function()
			local a = TaskAction.pick(facts(600, 0, false, true))
			T.expect(a.percent).toBe(0.5)
			T.expect(a.force).toBe(300)
			T.expect(a.people).toBe(200)
			-- доля приказа берёт город (та же проверка, что в карточке)
			T.expect(CityForce.plan(600, 0, a.percent, 300, Config.Render.CommandBar.Percents).enough).toBe(true)
		end
	)

	T.it(
		"уже идущая атака уменьшает долю; доля — вверх до целого процента",
		function()
			local a = TaskAction.pick(facts(700, 100, false, true))
			T.expect(a.percent).toBe(0.29) -- 200 / 700 = 0.2857…
			T.expect(CityForce.plan(700, 100, a.percent, 300, Config.Render.CommandBar.Percents).enough).toBe(true)
		end
	)

	T.it(
		"атаки уже хватает — приказ наименьшей долей (навести на город)",
		function()
			local a = TaskAction.pick(facts(500, 350, false, true))
			T.expect(a.percent).toBe(Config.Expansion.MinPercent)
		end
	)

	T.it("ровно хватает всеми войсками — доля 100%", function()
		local a = TaskAction.pick(facts(300, 0, false, true))
		T.expect(a.kind).toBe("send")
		T.expect(a.percent).toBe(1)
		T.expect(a.force).toBe(300)
	end)

	T.it("доля float не завышается: 600 × 0.35 = 210", function()
		T.expect(TaskAction.share(600, 90, 300)).toBe(0.35)
	end)

	T.it(
		"далеко от своей земли и не атакуем — сначала «Расшириться» текущей долей (§15ь Л14)",
		function()
			local f = facts(0, 0, false, true)
			f.near, f.attacking, f.percent = false, false, 0.25
			local a = TaskAction.pick(f)
			T.expect(a.kind).toBe("expand")
			T.expect(a.percent).toBe(0.25)
			T.expect(a.people).toBe(100)
			T.expect(a.missing).toBe(300)
			-- атака уже идёт — следующий шаг (найм)
			f.attacking = true
			T.expect(TaskAction.pick(f).kind).toBe("hire")
			-- рядом — тоже следующий шаг
			f.attacking, f.near = false, true
			T.expect(TaskAction.pick(f).kind).toBe("hire")
		end
	)
end)
