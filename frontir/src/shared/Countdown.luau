--!strict
--[[
	Countdown — честный живой отсчёт до настоящей даты (живой тест 04.12.2026, §11.5). Чистый модуль.
	Сервер шлёт абсолютное время смены (unix, dayEndsAt / weekly.endsAt), клиент каждую перерисовку считает остаток от
	времени сервера (workspace:GetServerTimeNow) — открытое меню не устаревает.
	- left(endsAt, now): секунд осталось (не меньше 0);
	- short(sec): крупная единица — "h" (целые часы) или в последний час "m" (минуты вверх, 1…60), 0 — "now".
]]

local Countdown = {}

function Countdown.left(endsAt: number, now: number): number
	return math.max(0, endsAt - now)
end

function Countdown.short(sec: number): (string, number)
	if sec <= 0 then
		return "now", 0
	end
	if sec >= 3600 then
		return "h", sec // 3600
	end
	return "m", math.ceil(sec / 60)
end

-- Конец текущего дня UTC (как Profile.dayOf: день — unix // 86400).
function Countdown.dayEndsAt(unixTime: number): number
	return (unixTime // 86400 + 1) * 86400
end

return table.freeze(Countdown)
