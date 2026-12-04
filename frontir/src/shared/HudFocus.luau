--!strict
--[[
	HudFocus — §15ъ «экран не мешает играть», без Roblox API: какие карточки столбика сверху по центру показать.
	wanted — карточка хочет показаться (её окно само решило, что ему есть что сказать); показываем по порядку
	Config.Hud.Priority не больше MaxCards[density], «Always» — всегда и вне счёта. hold — карточка, вызванная
	колокольчиком (первой, если хочет показаться). clean — карту двигают: только «Always» (тревога, пауза…).
	opening — экран старта (§15ь Л8): из остальных — только Config.Opening.Cards.
	§15ь Л10: активная цель (Config.Hud.Goal — карточка задачи) — всегда, вне счёта, кроме «чистой карты» и плотности
	«минимум»; на телефоне (phone) места на две нет — цель в очереди сразу после предложений.
	Возвращает, что показать, и сколько хотящих ждёт (число на колокольчике), по порядку важности.
]]

local Config = require("./Config")

export type Density = "min" | "normal" | "full"
export type Options = { density: Density?, hold: string?, clean: boolean?, opening: boolean?, phone: boolean? }

local HudFocus = {}

-- Карточка в столбике, но не в списках Config.Hud — тоже ждёт, после всех из Priority.
local function rank(name: string): number
	if table.find(Config.Hud.Goal, name) ~= nil then
		return (table.find(Config.Hud.Priority, "DiplomacyOffer") or 0) + 0.5 -- §15ь Л10: цель в очереди
	end
	return table.find(Config.Hud.Priority, name) or (#Config.Hud.Priority + 1)
end

function HudFocus.isAlways(name: string): boolean
	return table.find(Config.Hud.Always, name) ~= nil
end

-- §15ь Л10: активная цель — под таймером, вне счёта карточек.
function HudFocus.isGoal(name: string): boolean
	return table.find(Config.Hud.Goal, name) ~= nil
end

function HudFocus.pick(wanted: { [string]: boolean }, opts: Options): ({ [string]: boolean }, { string })
	local density: Density = opts.density or "normal"
	local max = (Config.Hud.MaxCards :: any)[density] or 1
	local shown: { [string]: boolean } = {}
	local queue: { string } = {}
	for name, want in wanted do
		if want then
			-- §15ь Л10: цель — вне счёта, как «всегда» (кроме чистой карты, телефона и «минимума»).
			local goal = HudFocus.isGoal(name) and not opts.clean and not opts.phone and density ~= "min"
			if HudFocus.isAlways(name) or goal then
				shown[name] = true
			else
				table.insert(queue, name)
			end
		end
	end
	table.sort(queue, function(a: string, b: string): boolean
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		return a < b
	end)
	local hold = opts.hold
	if hold ~= nil then
		local at = table.find(queue, hold)
		if at ~= nil then
			table.remove(queue, at)
			table.insert(queue, 1, hold)
		end
	end
	local waiting: { string } = {}
	local count = 0
	for _, name in queue do
		local allowed = density ~= "min" or table.find(Config.Hud.MinOnly, name) ~= nil or name == hold
		-- §15ь Л8: экран старта — только Opening.Cards (вызванное колокольчиком — тоже).
		if opts.opening and name ~= hold and table.find(Config.Opening.Cards, name) == nil then
			allowed = false
		end
		if not opts.clean and allowed and count < max then
			shown[name] = true
			count += 1
		else
			table.insert(waiting, name)
		end
	end
	return shown, waiting
end

-- Колокольчик: какую карточку показать по нажатию — следующую после той, что держится сейчас (по кругу).
function HudFocus.nextHold(waiting: { string }, current: string?): string?
	if #waiting == 0 then
		return nil
	end
	if current == nil then
		return waiting[1]
	end
	for k, name in waiting do
		if rank(name) > rank(current) then
			return waiting[k]
		end
	end
	return waiting[1]
end

return table.freeze(HudFocus)
