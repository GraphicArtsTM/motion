--!strict
--[[
	HubLite — показательный матч хаба (GDD §15ь Л13), чистые решения без Roblox API.
	- demoSpeed: выбор старта и первые Hub.WarmupSec игры — в Hub.WarmupSpeed раз быстрее (показ начинается с уже
	  расширившихся держав), дальше — Hub.DemoSpeed.
	- labelsDue: мобильный хаб — подписи карты пересчитываются раз в Hub.PhoneLabelSec и сразу при смене зума
	  (облёт между ними только сдвигает слой карты).
]]

local Config = require("./Config")

local HubLite = {}

-- phase — фаза матча, playSec — секунд игры с начала фазы Play (игровое время).
function HubLite.demoSpeed(phase: string, playSec: number): number
	local cfg = Config.Hub
	if phase == "Pick" or (phase == "Play" and playSec < cfg.WarmupSec) then
		return cfg.WarmupSpeed
	end
	return cfg.DemoSpeed
end

function HubLite.labelsDue(now: number, lastAt: number, zoom: number, lastZoom: number): boolean
	return math.abs(zoom - lastZoom) > 1e-6 or now - lastAt >= Config.Hub.PhoneLabelSec
end

return table.freeze(HubLite)
