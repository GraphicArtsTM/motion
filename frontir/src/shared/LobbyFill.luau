--!strict
--[[
	LobbyFill — сколько мест показать занятыми в «Ожидании игроков» (§15ь Л15). Чистый модуль.
	Свободные места занимаются по одному через неравные промежутки отсчёта: место k — в доле отсчёта между
	Render.Lobby.FillFrom и FillTo (случайно, но одинаково для одного матча — от seed). К FillTo заняты все.
	- filled(humans, total, progress, seed): занятых мест (progress — доля прошедшего отсчёта 0…1).
]]

local Config = require("./Config")

local LobbyFill = {}

-- Доля 0…1 для места k (детерминированно от seed).
local function share(seed: number, k: number): number
	local x = (seed * 7919 + k * 104729 + 12345) % 2147483647
	for _ = 1, 3 do
		x = (x * 48271) % 2147483647
	end
	return x / 2147483647
end

function LobbyFill.filled(humans: number, total: number, progress: number, seed: number): number
	if humans >= total then
		return humans
	end
	local cfg = Config.Render.Lobby
	local from, to = cfg.FillFrom, cfg.FillTo
	local n = humans
	for k = 1, total - humans do
		if progress >= from + (to - from) * share(seed, k) then
			n += 1
		end
	end
	return n
end

return table.freeze(LobbyFill)
