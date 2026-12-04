--!strict
local T = require("./lib/TestKit")
local Fixtures = require("./lib/Fixtures")
local CityForce = require("../src/shared/CityForce")
local Config = require("../src/shared/Config")
local FirstTarget = require("../src/shared/FirstTarget")
local Forces = require("../src/shared/Forces")
local Grid = require("../src/shared/Grid")
local MatchSim = require("../src/shared/MatchSim")
local PickInfo = require("../src/shared/PickInfo")
local StartPositions = require("../src/shared/StartPositions")

local DT = 1 / Config.Sim.TickRate
local INF = Forces.kindIndex("Infantry") :: number
local STEPS = Config.Render.CommandBar.Percents
local NEED = Config.Combat.NeutralCityGarrison

T.describe("Сила на город (§15ь Л6)", function()
	T.it("600 дома, 25%: уходит 150 из 300 — предлагаем 50%", function()
		local p = CityForce.plan(600, 0, 0.25, 300, STEPS)
		T.expect(p.send).toBe(150)
		T.expect(p.need).toBe(300)
		T.expect(p.enough).toBe(false)
		T.expect(p.suggest).toBe(0.5)
		T.expect(p.missing).toBe(0)
	end)

	T.it(
		"войска уже в атаке на ничью землю считаются; хватает — без предложения",
		function()
			local p = CityForce.plan(600, 100, 0.25, 300, STEPS)
			T.expect(p.send).toBe(250)
			T.expect(p.suggest).toBe(0.35) -- 210 + 100 ≥ 300
			local ok = CityForce.plan(600, 0, 0.5, 300, STEPS)
			T.expect(ok.enough).toBe(true)
			T.expect(ok.suggest).toBe(nil)
		end
	)

	T.it(
		"не хватает даже всеми войсками — сколько недостаёт; кнопки 75% мало — предлагаем 100%",
		function()
			local p = CityForce.plan(100, 0, 0.25, 300, STEPS)
			T.expect(p.enough).toBe(false)
			T.expect(p.suggest).toBe(nil)
			T.expect(p.missing).toBe(200)
			local full = CityForce.plan(320, 0, 0.25, 300, STEPS)
			T.expect(full.suggest).toBe(1)
		end
	)

	T.it(
		"на симуляции: 600 силы дома — 25% город не берёт, 50% (как советуем) берёт",
		function()
			local function run(percent: number): boolean
				local m = MatchSim.new(Fixtures.pangea, 81)
				m.victory = false
				local me = MatchSim.addPlayer(m, 1, "Игрок") :: number
				MatchSim.startPick(m)
				while m.phase ~= "Play" do
					MatchSim.step(m, DT)
				end
				for _, n in m.nations do
					m.botNextThink[n.id] = math.huge -- боты не мешают
				end
				local n = m.nations[me]
				local city = FirstTarget.find(
					m.grid,
					m.map,
					me,
					n.capital :: number,
					Config.Tutorial.Target.SearchCells
				) :: number
				T.expect(city ~= nil).toBe(true)
				Forces.add(n.home, INF, 600)
				n.people = 100000 -- людей хватает: проверяем только силу войск
				T.expect(
					(MatchSim.applyIntent(m, me, { kind = "attack", target = 0, percent = percent, focus = city }))
				)
					.toBe(true)
				for _ = 1, 90 * Config.Sim.TickRate do
					MatchSim.step(m, DT)
					if Grid.getOwner(m.grid, city) == me then
						return true
					end
				end
				return false
			end
			T.expect(run(0.25)).toBe(false)
			T.expect(run(CityForce.plan(600, 0, 0.25, NEED, STEPS).suggest :: number)).toBe(true)
		end
	)

	T.it(
		"§15ь Л11: не хватило силы на город — событие cityShort (сколько было, сколько нужно), не чаще CityShortSec",
		function()
			local m = MatchSim.new(Fixtures.pangea, 81)
			m.victory = false
			local me = MatchSim.addPlayer(m, 1, "Игрок") :: number
			MatchSim.startPick(m)
			while m.phase ~= "Play" do
				MatchSim.step(m, DT)
			end
			for _, n in m.nations do
				m.botNextThink[n.id] = math.huge
			end
			local n = m.nations[me]
			local city =
				FirstTarget.find(m.grid, m.map, me, n.capital :: number, Config.Tutorial.Target.SearchCells) :: number
			Forces.add(n.home, INF, 600)
			n.people = 100000
			MatchSim.applyIntent(m, me, { kind = "attack", target = 0, percent = 0.25, focus = city })
			local shorts: { any } = {}
			local first: number? = nil
			for _ = 1, 60 * Config.Sim.TickRate do
				table.clear(m.events)
				MatchSim.step(m, DT)
				for _, e in m.events do
					local ev: any = e
					if ev.kind == "cityShort" and ev.nation == me then
						table.insert(shorts, ev)
						first = first or m.simTime
					end
				end
			end
			T.expect(#shorts >= 1).toBe(true)
			for _, e in shorts do
				T.expect(e.cell).toBe(city) -- только город, куда целились (у focus), не все города на границе
			end
			T.expect(shorts[1].need).toBe(NEED)
			T.expect(shorts[1].have < NEED).toBe(true)
			-- Не чаще CityShortSec игровых секунд: за прошедшее время — не больше стольких раз.
			local span = m.simTime - (first :: number)
			T.expect(#shorts <= 1 + math.floor(span / Config.OrderFeedback.CityShortSec)).toBe(true)
		end
	)
end)

T.describe("Выбор столицы (§15ь Л6)", function()
	local W, H = 100, 100
	local function base(): PickInfo.Input
		return {
			width = W,
			height = H,
			cell = 50 * W + 50,
			capitals = {},
			chosen = 1,
			total = 24,
			cities = { 50 * W + 60, 10 * W + 10 },
			isLand = function(i: number): boolean
				return i % W < 80 -- справа от x = 80 — море
			end,
			isSea = function(i: number): boolean
				return i % W >= 80
			end,
			radius = 20,
			seaCells = 14,
			calmMax = 1,
			roomWide = 0.6,
			roomTight = 0.35,
		}
	end

	T.it(
		"один игрок и 23 бота: без «спокойного начала», говорим, сколько встанет после",
		function()
			local info = PickInfo.describe(base())
			T.expect(info.near).toBe(0)
			T.expect(info.pending).toBe(23)
			T.expect(info.verdict).toBe(nil)
			local all = base()
			all.chosen, all.total = 24, 24
			T.expect(PickInfo.describe(all).verdict).toBe("calm")
			all.capitals = { 50 * W + 55, 45 * W + 50 }
			T.expect(PickInfo.describe(all).verdict).toBe("crowded")
		end
	)

	T.it("ориентиры: ближайший город, море, суша вокруг", function()
		local info = PickInfo.describe(base())
		T.expect(info.city).toBe(50 * W + 60)
		T.expect(info.cityDist).toBe(10)
		T.expect(info.sea == nil).toBe(true) -- до моря 30 клеток, дальше 14
		T.expect(info.room).toBe("wide")
		local coast = base()
		coast.cell = 50 * W + 78
		local c = PickInfo.describe(coast)
		T.expect(c.sea).toBe(2)
		T.expect(c.room).toBe("mid") -- почти половина круга — море
		local cape = base()
		cape.cell = 50 * W + 79
		cape.isLand = function(i: number): boolean
			return i % W >= 70 and i % W < 80 and math.abs(i // W - 50) < 3
		end
		T.expect(PickInfo.describe(cape).room).toBe("tight")
	end)

	T.it(
		"«НАЧАТЬ»: только когда все люди выбрали — выбор кончается сразу",
		function()
			local m = MatchSim.new(Fixtures.pangea, 82)
			local a = MatchSim.addPlayer(m, 1, "А") :: number
			local b = MatchSim.addPlayer(m, 2, "Б") :: number
			MatchSim.startPick(m)
			T.expect((MatchSim.applyIntent(m, a, { kind = "pickDone" }))).toBe(false) -- никто не выбрал
			local first = StartPositions.autoPick(m.grid, {}, m.rng) :: number
			T.expect((MatchSim.applyIntent(m, a, { kind = "pick", cell = first }))).toBe(true)
			T.expect((MatchSim.applyIntent(m, a, { kind = "pickDone" }))).toBe(false) -- Б ещё выбирает
			local second = StartPositions.autoPick(m.grid, { first }, m.rng) :: number
			T.expect((MatchSim.applyIntent(m, b, { kind = "pick", cell = second }))).toBe(true)
			T.expect((MatchSim.applyIntent(m, b, { kind = "pickDone" }))).toBe(true)
			MatchSim.step(m, DT)
			T.expect(m.phase).toBe("Play")
			T.expect(#m.nations > 2).toBe(true) -- боты встали автоподбором
			T.expect((MatchSim.applyIntent(m, a, { kind = "pickDone" }))).toBe(false) -- уже играем
		end
	)
end)
