--!strict
-- §15ь Л15: места в «Ожидании игроков» заполняются по одному, к концу отсчёта — все.
local T = require("./lib/TestKit")
local Config = require("../src/shared/Config")
local LobbyFill = require("../src/shared/LobbyFill")

T.describe("Ожидание игроков: места по одному (LobbyFill)", function()
	T.it("в начале — только люди, к FillTo — все, число не убывает", function()
		local cfg = Config.Render.Lobby
		T.expect(cfg.FillFrom > 0 and cfg.FillTo < 1 and cfg.FillFrom < cfg.FillTo).toBe(true)
		for _, seed in { 1, 42, 9001 } do
			T.expect(LobbyFill.filled(1, 24, 0, seed)).toBe(1)
			T.expect(LobbyFill.filled(1, 24, cfg.FillTo, seed)).toBe(24)
			T.expect(LobbyFill.filled(1, 24, 1, seed)).toBe(24)
			local last = 0
			for step = 0, 100 do
				local n = LobbyFill.filled(1, 24, step / 100, seed)
				T.expect(n >= last).toBe(true)
				last = n
			end
		end
		T.expect(LobbyFill.filled(5, 4, 0.5, 1)).toBe(5)
	end)

	T.it(
		"по одному и неравно: за малый шаг — не больше пары мест, промежутки разные",
		function()
			local times: { number } = {}
			local prev = LobbyFill.filled(1, 24, 0, 7)
			for step = 1, 1000 do
				local n = LobbyFill.filled(1, 24, step / 1000, 7)
				T.expect(n - prev <= 2).toBe(true)
				if n > prev then
					table.insert(times, step)
				end
				prev = n
			end
			T.expect(#times >= 10).toBe(true)
			local gaps: { [number]: boolean } = {}
			local distinct = 0
			for k = 2, #times do
				local g = times[k] - times[k - 1]
				if not gaps[g] then
					gaps[g] = true
					distinct += 1
				end
			end
			T.expect(distinct >= 5).toBe(true)
			-- Разные матчи — разный порядок: хоть в одной точке отсчёта занято по-разному.
			local differs = false
			for step = 1, 100 do
				if LobbyFill.filled(1, 24, step / 100, 7) ~= LobbyFill.filled(1, 24, step / 100, 8) then
					differs = true
				end
			end
			T.expect(differs).toBe(true)
		end
	)
end)
