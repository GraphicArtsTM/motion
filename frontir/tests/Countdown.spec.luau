--!strict
-- Живой тест 04.12.2026: таймер заданий в хабе — от абсолютного времени, в последний час — минуты.
local T = require("./lib/TestKit")
local Countdown = require("../src/shared/Countdown")
local Profile = require("../src/shared/Profile")

T.describe("Живой отсчёт (Countdown)", function()
	T.it(
		"остаток считается от времени сейчас, а не от снимка профиля",
		function()
			local now = 1800000000
			local ends = Countdown.dayEndsAt(now)
			T.expect(Profile.dayOf(ends)).toBe(Profile.dayOf(now) + 1)
			T.expect(Profile.dayOf(ends - 1)).toBe(Profile.dayOf(now))
			-- Меню открыто 2 часа: остаток уменьшился на 2 часа.
			T.expect(Countdown.left(ends, now) - Countdown.left(ends, now + 7200)).toBe(7200)
			T.expect(Countdown.left(ends, ends + 50)).toBe(0)
		end
	)

	T.it("в последний час — минуты, а не «0 ч»", function()
		T.expect((Countdown.short(5 * 3600 + 59 * 60))).toBe("h")
		T.expect((select(2, Countdown.short(5 * 3600 + 59 * 60)))).toBe(5)
		T.expect((Countdown.short(3600))).toBe("h")
		T.expect((select(2, Countdown.short(3600)))).toBe(1)
		T.expect((Countdown.short(3599))).toBe("m")
		T.expect((select(2, Countdown.short(3599)))).toBe(60)
		T.expect((select(2, Countdown.short(61)))).toBe(2)
		T.expect((select(2, Countdown.short(1)))).toBe(1)
		T.expect((Countdown.short(0))).toBe("now")
	end)
end)
