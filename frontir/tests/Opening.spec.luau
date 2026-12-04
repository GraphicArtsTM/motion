--!strict
-- §15ь Л8: экран старта обычного матча — когда идёт, что сверху по центру, куда смотрит камера.
local T = require("./lib/TestKit")
local Config = require("../src/shared/Config")
local HudFocus = require("../src/shared/HudFocus")
local Opening = require("../src/shared/Opening")

local function facts(): Opening.Facts
	return { phase = "Play", alive = true, demo = false, tutorial = false, time = 1, hasOptions = false }
end

T.describe("Экран старта (§15ь Л8)", function()
	T.it(
		"идёт с начала игры, пока ищутся или показаны варианты первого города",
		function()
			T.expect(Opening.active(facts())).toBe(true)
			local f = facts()
			f.time = Config.Tutorial.Target.ChoiceDelaySec + Config.Opening.GraceSec + 1
			T.expect(Opening.active(f)).toBe(false) -- вариантов не пришло (городов рядом нет)
			f.hasOptions = true
			T.expect(Opening.active(f)).toBe(true)
		end
	)

	T.it(
		"не в «Обучении», не в показе, не вне игры и не после выбывания",
		function()
			for _, change in
				{
					function(f: Opening.Facts)
						f.tutorial = true
					end,
					function(f: Opening.Facts)
						f.demo = true
					end,
					function(f: Opening.Facts)
						f.phase = "Pick"
					end,
					function(f: Opening.Facts)
						f.alive = false
					end,
				}
			do
				local f = facts()
				f.hasOptions = true
				change(f)
				T.expect(Opening.active(f)).toBe(false)
			end
		end
	)

	T.it(
		"сверху по центру — только задача и тревоги; колокольчик всё равно показывает",
		function()
			local wanted = { TaskCard = true, DiplomacyOffer = true, Resolutions = true, Alarm = true }
			local shown, waiting = HudFocus.pick(wanted, { opening = true })
			T.expect(shown.TaskCard).toBe(true)
			T.expect(shown.DiplomacyOffer == true).toBe(false)
			T.expect(shown.Resolutions == true).toBe(false)
			T.expect(#waiting).toBe(2)
			if HudFocus.isAlways("Alarm") then
				T.expect(shown.Alarm).toBe(true)
			end
			local held = HudFocus.pick(wanted, { opening = true, hold = "DiplomacyOffer" })
			T.expect(held.DiplomacyOffer).toBe(true)
		end
	)

	T.it(
		"камера: столица и варианты помещаются в долю экрана, не ближе FrameMaxZoom",
		function()
			local W = 1000
			local cells = { 100 * W + 100, 100 * W + 160, 140 * W + 120 }
			local cx, cy, z = Opening.frame(cells, W, 1600, 900, 0.5)
			T.expect(cx).toBe((100 + 161) / 2)
			T.expect(cy).toBe((100 + 141) / 2)
			local m = Config.Opening.FrameMargin
			T.expect((161 - 100 + 2 * m) * z <= 1600 * Config.Opening.FrameShare + 1e-6).toBe(true)
			T.expect((141 - 100 + 2 * m) * z <= 900 * Config.Opening.FrameShare + 1e-6).toBe(true)
			local _, _, close = Opening.frame({ 5 * W + 5 }, W, 1600, 900, 0.5)
			T.expect(close).toBe(Config.Opening.FrameMaxZoom)
			local _, _, far = Opening.frame({ 0, 999 * W + 999 }, W, 1600, 900, 1)
			T.expect(far).toBe(1) -- не дальше минимума карты
		end
	)
end)
