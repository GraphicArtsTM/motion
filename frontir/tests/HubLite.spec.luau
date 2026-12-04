--!strict
local T = require("./lib/TestKit")
local Config = require("../src/shared/Config")
local HubLite = require("../src/shared/HubLite")

T.describe("Лёгкий фон хаба (§15ь Л13)", function()
	T.it(
		"выбор старта и начало игры — быстро, потом обычная скорость показа",
		function()
			T.expect(HubLite.demoSpeed("Pick", 0)).toBe(Config.Hub.WarmupSpeed)
			T.expect(HubLite.demoSpeed("Play", 0)).toBe(Config.Hub.WarmupSpeed)
			T.expect(HubLite.demoSpeed("Play", Config.Hub.WarmupSec - 1)).toBe(Config.Hub.WarmupSpeed)
			T.expect(HubLite.demoSpeed("Play", Config.Hub.WarmupSec)).toBe(Config.Hub.DemoSpeed)
			T.expect(HubLite.demoSpeed("Over", 0)).toBe(Config.Hub.DemoSpeed)
			T.expect(Config.Hub.WarmupSpeed > Config.Hub.DemoSpeed).toBe(true)
		end
	)

	T.it("подписи — по таймеру и сразу при смене зума", function()
		local sec = Config.Hub.PhoneLabelSec
		T.expect(HubLite.labelsDue(10, 10 - sec / 2, 2, 2)).toBe(false)
		T.expect(HubLite.labelsDue(10, 10 - sec, 2, 2)).toBe(true)
		T.expect(HubLite.labelsDue(10, 10, 2.5, 2)).toBe(true)
	end)
end)
