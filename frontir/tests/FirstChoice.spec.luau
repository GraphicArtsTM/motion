--!strict
-- §15ь Л7: первый город — выбор из двух целей (прибрежный и в глубине суши), шаг у города и план партии.
local T = require("./lib/TestKit")
local Fixtures = require("./lib/Fixtures")
local Config = require("../src/shared/Config")
local FirstTarget = require("../src/shared/FirstTarget")
local Grid = require("../src/shared/Grid")
local Intents = require("../src/shared/Intents")
local MatchSim = require("../src/shared/MatchSim")
local NextStep = require("../src/shared/NextStep")

local DT = 1 / Config.Sim.TickRate
local TG = Config.Tutorial.Target
local STEPS = Config.Render.CommandBar.Percents
local NEED = Config.Combat.NeutralCityGarrison

-- Матч с одним человеком: игра началась, боты не думают, прошло ChoiceDelaySec.
local function playing(seed: number): (MatchSim.Match, number)
	local m = MatchSim.new(Fixtures.pangea, seed)
	m.victory = false
	local me = MatchSim.addPlayer(m, 1, "Игрок") :: number
	MatchSim.startPick(m)
	while m.phase ~= "Play" do
		MatchSim.step(m, DT)
	end
	for _, n in m.nations do
		m.botNextThink[n.id] = math.huge -- боты не мешают
	end
	return m, me
end

local function untilChoice(m: MatchSim.Match)
	while m.time < TG.ChoiceDelaySec do
		MatchSim.step(m, DT)
	end
	MatchSim.step(m, DT)
end

T.describe("Первый город — выбор (§15ь Л7)", function()
	T.it(
		"FirstTarget.options: прибрежный и в глубине; нет вида — следующий любой",
		function()
			local map = Fixtures.pangea
			local g = Grid.new(map)
			local from: number? = nil
			for i = 0, g.size - 1 do
				local x, y = i % g.width, i // g.width
				if x > 20 and y > 20 and x < g.width - 30 then
					local ok = true
					for dx = 0, 20 do
						if not Grid.isCapturable(g, i + dx) then
							ok = false
						end
					end
					if ok then
						from = i
						break
					end
				end
			end
			local start = from :: number
			Grid.setOwner(g, start, 1)
			Grid.setCity(g, start + 4, true)
			Grid.setCity(g, start + 10, true)
			Grid.setCity(g, start + 16, true)
			local function coastAt(c: number): (number) -> boolean
				return function(cell: number): boolean
					return cell == c
				end
			end
			-- Прибрежный дальше ближнего: оба вида, ближний первым.
			local o = FirstTarget.options(g, map, 1, start, 50000, coastAt(start + 16), 10)
			T.expect(#o).toBe(2)
			T.expect(o[1].cell).toBe(start + 4)
			T.expect(o[1].kind).toBe("inland")
			T.expect(o[2].cell).toBe(start + 16)
			T.expect(o[2].kind).toBe("coast")
			-- Прибрежных нет: два ближайших в глубине.
			local none = FirstTarget.options(g, map, 1, start, 50000, function(_: number): boolean
				return false
			end, 10)
			T.expect(#none).toBe(2)
			T.expect(none[1].cell).toBe(start + 4)
			T.expect(none[2].cell).toBe(start + 10)
			-- Все прибрежные: тоже два ближайших.
			local all = FirstTarget.options(g, map, 1, start, 50000, function(_: number): boolean
				return true
			end, 10)
			T.expect(all[1].kind).toBe("coast")
			T.expect(all[2].cell).toBe(start + 10)
			-- Прибрежный дальше OtherKindMul × пути до ближнего: вместо него — следующий любой.
			local far = FirstTarget.options(g, map, 1, start, 50000, coastAt(start + 16), 2)
			T.expect(far[1].cell).toBe(start + 4)
			T.expect(far[2].cell).toBe(start + 10)
			T.expect(far[2].kind).toBe("inland")
			-- Предел поиска: до городов не дошли — вариантов нет.
			T.expect(#FirstTarget.options(g, map, 1, start, 3, coastAt(-1), 10)).toBe(0)
		end
	)

	T.it(
		"варианты — через ChoiceDelaySec и только людям; ничейные города",
		function()
			local m, me = playing(91)
			T.expect(m.firstOptions[me]).toBe(nil) -- сразу после старта — ещё нет
			untilChoice(m)
			local opts = m.firstOptions[me]
			T.expect(opts ~= nil and #opts >= 1).toBe(true)
			for _, o in opts :: { FirstTarget.Option } do
				T.expect(Grid.isCity(m.grid, o.cell) and Grid.getOwner(m.grid, o.cell) == 0).toBe(true)
				T.expect(o.kind == "coast" or o.kind == "inland").toBe(true)
			end
			for _, n in m.nations do
				if n.isBot then
					T.expect(m.firstOptions[n.id]).toBe(nil)
				end
			end
			T.expect(m.firstTarget[me]).toBe(nil) -- выбора ещё нет
		end
	)

	T.it(
		"firstChoice: только из вариантов; передумать можно; взял другой — новые варианты",
		function()
			local m, me = playing(92)
			untilChoice(m)
			local opts = m.firstOptions[me] :: { FirstTarget.Option }
			local a = opts[1].cell
			T.expect((MatchSim.applyIntent(m, me, { kind = "firstChoice", cell = a }))).toBe(true)
			T.expect(m.firstTarget[me]).toBe(a)
			T.expect((MatchSim.applyIntent(m, me, { kind = "firstChoice", cell = a + 1 }))).toBe(false)
			if #opts >= 2 then
				local b = opts[2].cell
				T.expect((MatchSim.applyIntent(m, me, { kind = "firstChoice", cell = b }))).toBe(true)
				T.expect(m.firstTarget[me]).toBe(b)
			end
			-- Выбранный взял бот: выбор снят, варианты новые, взятого среди них нет.
			local chosen = m.firstTarget[me] :: number
			local bot = if me == 1 then 2 else 1
			Grid.setOwner(m.grid, chosen, bot)
			MatchSim.step(m, DT)
			T.expect(m.firstTarget[me]).toBe(nil)
			for _, o in (m.firstOptions[me] or {}) :: { FirstTarget.Option } do
				T.expect(o.cell ~= chosen).toBe(true)
			end
			-- Разбор намерения: клетка обязательна.
			T.expect((Intents.parse("firstChoice", {}))).toBe(nil)
			T.expect((Intents.parse("firstChoice", { cell = 5 }) :: any).cell).toBe(5)
		end
	)

	T.it("атака рядом с вариантом — это выбор", function()
		local m, me = playing(93)
		untilChoice(m)
		local o = (m.firstOptions[me] :: { FirstTarget.Option })[1]
		m.nations[me].people = 100000
		local ok = MatchSim.applyIntent(m, me, { kind = "attack", target = 0, percent = 0.25, focus = o.cell + 1 })
		T.expect(ok).toBe(true)
		T.expect(m.firstTarget[me]).toBe(o.cell)
	end)

	T.it(
		"взял сам любой из двух — targetTaken с планом, варианты сняты",
		function()
			local m, me = playing(94)
			untilChoice(m)
			local opts = m.firstOptions[me] :: { FirstTarget.Option }
			local o = opts[#opts] -- не выбирали: взятие — тоже выбор
			MatchSim.takeEvents(m)
			Grid.setOwner(m.grid, o.cell, me)
			MatchSim.step(m, DT)
			local plan: string? = nil
			for _, e in MatchSim.takeEvents(m) do
				if e.kind == "targetTaken" and (e :: any).nation == me and (e :: any).cell == o.cell then
					plan = (e :: any).plan
				end
			end
			T.expect(plan).toBe(o.kind)
			T.expect(m.firstOptions[me]).toBe(nil)
			T.expect(m.firstTarget[me]).toBe(nil)
			for _ = 1, 3 do
				MatchSim.step(m, DT)
			end
			T.expect(m.firstOptions[me]).toBe(nil) -- больше не ищем
		end
	)

	T.it("обычный матч: варианты снимаются через Target.GuideSec", function()
		local m, me = playing(95)
		untilChoice(m)
		T.expect(m.firstOptions[me] ~= nil).toBe(true)
		m.time = TG.GuideSec
		MatchSim.step(m, DT)
		T.expect(m.firstOptions[me]).toBe(nil)
	end)
end)

T.describe("Задача на город = первый город (§15ь Л8)", function()
	local function runSec(m: MatchSim.Match, sec: number): { any }
		local out: { any } = {}
		for _ = 1, math.ceil(sec / m.speed * Config.Sim.TickRate) do
			MatchSim.step(m, DT)
			for _, e in MatchSim.takeEvents(m) do
				table.insert(out, e)
			end
		end
		return out
	end

	T.it(
		"задача выдаётся с вариантами, на ближайший; сменил выбор — город задачи тот же, что выбран",
		function()
			local m, me = playing(96)
			untilChoice(m)
			runSec(m, Config.Tasks.CheckSec + 0.5)
			local opts = m.firstOptions[me] :: { FirstTarget.Option }
			local task = m.tasks[me].task :: any
			T.expect(task ~= nil and task.kind == "City" and task.first == true).toBe(true)
			T.expect(task.cell).toBe(opts[1].cell)
			T.expect(m.simTime < Config.Tasks.FirstSec).toBe(true) -- не ждали FirstSec
			if #opts >= 2 then
				T.expect((MatchSim.applyIntent(m, me, { kind = "firstChoice", cell = opts[2].cell }))).toBe(true)
				runSec(m, Config.Tasks.CheckSec + 0.5)
				T.expect((m.tasks[me].task :: any).cell).toBe(opts[2].cell)
			end
		end
	)

	T.it(
		"взял другой из двух — задача выполнена на нём; «дальше» — следующий ничей город",
		function()
			local m, me = playing(97)
			untilChoice(m)
			runSec(m, Config.Tasks.CheckSec + 0.5)
			local opts = m.firstOptions[me] :: { FirstTarget.Option }
			local other = opts[#opts].cell
			if #opts >= 2 then
				MatchSim.applyIntent(m, me, { kind = "firstChoice", cell = opts[1].cell })
			end
			Grid.setOwner(m.grid, other, me)
			local events = runSec(m, Config.Tasks.CheckSec + 0.5)
			local done, taken = nil, nil
			for _, e in events do
				if e.kind == "taskDone" and e.nation == me then
					done = e
				elseif e.kind == "targetTaken" and e.nation == me then
					taken = e
				end
			end
			T.expect(done ~= nil and done.cell == other).toBe(true)
			T.expect(taken ~= nil and taken.next ~= nil).toBe(true)
			local nextCell = taken.next :: number
			T.expect(nextCell ~= other and Grid.isCity(m.grid, nextCell) and Grid.getOwner(m.grid, nextCell) == 0)
				.toBe(true)
			-- Задача на первый город — один раз: следующая — обычная, через GapSec.
			T.expect(m.tasks[me].task).toBe(nil)
			T.expect(m.firstTask[me]).toBe(true)
		end
	)
end)

T.describe("Шаг у города (§15ь Л7)", function()
	local function facts(): NextStep.Facts
		return {
			near = true,
			attacking = false,
			home = 600,
			onFront = 0,
			percent = 0.25,
			need = NEED,
			steps = STEPS,
		}
	end

	T.it(
		"далеко и нет атаки — «Расшириться»; атака уже идёт — дальше по силе",
		function()
			local f = facts()
			f.near = false
			T.expect(NextStep.pick(f).kind).toBe("expand")
			f.attacking = true
			T.expect(NextStep.pick(f).kind).toBe("send")
		end
	)

	T.it("войск мало — «Нанять пехоту» и сколько не хватает", function()
		local f = facts()
		f.home = 100
		local s = NextStep.pick(f)
		T.expect(s.kind).toBe("hire")
		T.expect(s.missing).toBe(NEED - 100)
	end)

	T.it(
		"силы хватает — «Отправить N%»: наименьшая достаточная доля",
		function()
			local s = NextStep.pick(facts())
			T.expect(s.kind).toBe("send")
			T.expect(s.percent).toBe(0.5) -- 600 × 50% = 300
			local f = facts()
			f.percent = 0.75
			T.expect(NextStep.pick(f).percent).toBe(0.75) -- уже хватает — доля прежняя
		end
	)

	T.it("nearOwn: своя клетка в квадрате радиуса", function()
		local W, H = 50, 50
		local own = 10 * W + 10
		local function ownerAt(i: number): number
			return if i == own then 1 else 0
		end
		T.expect(NextStep.nearOwn(W, H, 10 * W + 15, 6, 1, ownerAt)).toBe(true)
		T.expect(NextStep.nearOwn(W, H, 10 * W + 30, 6, 1, ownerAt)).toBe(false)
		T.expect(NextStep.nearOwn(W, H, 10 * W + 15, 6, 2, ownerAt)).toBe(false)
	end)
end)
