--!strict
--[[
	Shop — каталог магазина (GDD §11.1, этап 9а). Чистый модуль: ключи товаров, поиск по id продукта Roblox,
	перки геймпассов для матча. Цены и эффекты — Config.Shop; начисление — сервер (ProcessReceipt), эффекты в
	матче — MatchSim.useBoost / setPerks.
]]

local Config = require("./Config")

export type PassKey = "HQ" | "Intel" | "Vip" | "AllCommanders"
export type BoostKey = "Mobilize" | "Loan" | "Research" | "Reserve" | "Guards" | "Airstrike" | "Squadron" | "AirWing"
export type PackKey =
	"Recruit"
	| "Medals"
	| "Tokens"
	| "Crate1"
	| "Crate5"
	| "PathPremium"
	| "Weekly"
	| "Weekly2"
	| "Weekly3"
	| "Weekly4"
	| "PathPremiumPlus"
	| "Levels5"
	| "XpBoost1"
	| "XpBoost7"
	| "ParadeSet"

-- Перки геймпассов в матче (§11.1).
export type Perks = {
	recruitLines: number, -- + линий найма
	incomeMul: number,
	intelCostMul: number,
	intelDurationSec: number?,
	xpMul: number, -- опыт и медали после матча
}

local Shop = {}

Shop.PassKeys = table.freeze({ "HQ", "Intel", "Vip", "AllCommanders" } :: { PassKey })
Shop.BoostKeys = table.freeze(
	{ "Mobilize", "Loan", "Research", "Reserve", "Guards", "Airstrike", "Squadron", "AirWing" } :: { BoostKey }
)
-- Платные части (§11.3) — их дают ящики и пропуск.
Shop.UnitKeys = table.freeze({ "Guards", "Airstrike", "Squadron", "AirWing" } :: { BoostKey })
Shop.PackKeys = table.freeze({
	"Recruit",
	"Medals",
	"Tokens",
	"Crate1",
	"Crate5",
	"PathPremium",
	"Weekly",
	"Weekly2",
	"Weekly3",
	"Weekly4",
	"PathPremiumPlus",
	"Levels5",
	"XpBoost1",
	"XpBoost7",
	"ParadeSet",
} :: { PackKey })

-- Номер недели UTC (с понедельника) — для предложения недели.
function Shop.week(unixTime: number): number
	return math.floor((unixTime - Config.Modes.WeekStartUnix) / (7 * 86400))
end

export type WeeklyOffer = { key: string, stock: { [string]: number }, crates: number, tokens: number, medals: number }

-- Ключ набора недели (по кругу Config.Shop.WeeklyOffers; набор без id продукта пропускается — его ещё нельзя купить).
-- Живой тест 04.12.2026: чек начисляет состав своего товара, а не «текущей недели» на момент обработки.
function Shop.weeklyKey(unixTime: number): string
	local packs = Config.Shop.Packs :: any
	local list: { string } = {}
	for _, key in Config.Shop.WeeklyOffers do
		if packs[key] ~= nil and packs[key].id ~= 0 then
			table.insert(list, key)
		end
	end
	if #list == 0 then
		return Config.Shop.WeeklyOffers[1]
	end
	return list[Shop.week(unixTime) % #list + 1]
end

function Shop.isWeekly(key: string): boolean
	local pack = (Config.Shop.Packs :: any)[key]
	return pack ~= nil and pack.weekly == true
end

-- Предложение недели: ключ набора и его состав.
function Shop.weeklyOffer(unixTime: number): WeeklyOffer
	local key = Shop.weeklyKey(unixTime)
	local pack = (Config.Shop.Packs :: any)[key]
	return {
		key = key,
		stock = pack.stock or {},
		crates = pack.crates or 0,
		tokens = pack.tokens or 0,
		medals = pack.medals or 0,
	}
end

-- Секунд до смены недели (честный отсчёт, §11.3).
function Shop.weekLeft(unixTime: number): number
	return Config.Modes.WeekStartUnix + (Shop.week(unixTime) + 1) * 7 * 86400 - unixTime
end

function Shop.isBoost(key: any): boolean
	return table.find(Shop.BoostKeys, key) ~= nil
end

function Shop.isPass(key: any): boolean
	return table.find(Shop.PassKeys, key) ~= nil
end

-- Продукт разработчика по id Roblox: ("boost" | "pack", ключ) или nil.
function Shop.productById(id: number): (string?, string?)
	if id == 0 then
		return nil, nil
	end
	for key, b in (Config.Shop.Boosts :: any) :: { [string]: { id: number } } do
		if b.id == id then
			return "boost", key
		end
	end
	for key, p in (Config.Shop.Packs :: any) :: { [string]: { id: number } } do
		if p.id == id then
			return "pack", key
		end
	end
	-- §15э Э1: техника навсегда.
	for key, u in Config.Unlocks.Items do
		if u.id == id then
			return "unlock", key
		end
	end
	if Config.Unlocks.All.id == id then
		return "unlock", "All"
	end
	return nil, nil
end

-- §15ъ: Robux → медали по цене пакета «Медали» (возврат за повтор того, что уже есть).
function Shop.robuxMedals(robux: number): number
	local m = Config.Shop.Packs.Medals
	return math.floor(robux * m.medals / m.price)
end

-- §15я Я3: выгода набора в процентах от цены частей (0 — не выгоднее). Части — в Robux.
function Shop.saving(price: number, partsPrice: number): number
	if partsPrice <= price or partsPrice <= 0 then
		return 0
	end
	return math.floor((1 - price / partsPrice) * 100 + 0.5)
end

-- Цена частей набора в Robux (для «ВЫГОДНО −N%»); nil — сравнивать не с чем. Жетон — по набору «Жетоны».
function Shop.partsPrice(key: string, _unixTime: number): number?
	local packs = Config.Shop.Packs :: any
	local boosts = Config.Shop.Boosts :: any
	local tokenPrice = packs.Tokens.price / packs.Tokens.tokens
	if key == "Crate5" then
		return packs.Crate1.price * packs.Crate5.crates
	elseif key == "XpBoost7" then
		return packs.XpBoost1.price * (packs.XpBoost7.xpBoostHours / packs.XpBoost1.xpBoostHours)
	elseif key == "PathPremiumPlus" then
		return packs.PathPremium.price + packs.Levels5.price * (packs.PathPremiumPlus.levels / packs.Levels5.levels)
	elseif key == "UnlockAll" then
		local sum = 0
		for _, item in Config.Unlocks.Items do
			sum += item.price
		end
		return sum
	elseif Shop.isWeekly(key) then
		local pack = packs[key]
		local medalPrice = packs.Medals.price / packs.Medals.medals
		local sum = (pack.crates or 0) * packs.Crate1.price
			+ (pack.tokens or 0) * tokenPrice
			+ (pack.medals or 0) * medalPrice
		for k, n in pack.stock or {} do
			sum += boosts[k].price * n
		end
		return sum
	end
	return nil
end

function Shop.noPerks(): Perks
	return { recruitLines = 0, incomeMul = 1, intelCostMul = 1, intelDurationSec = nil, xpMul = 1 }
end

-- Перки по купленным геймпассам.
function Shop.perks(owned: { [string]: boolean }): Perks
	local p = Shop.noPerks()
	local cfg = Config.Shop.Passes
	if owned.HQ then
		p.recruitLines = cfg.HQ.recruitLines
		p.incomeMul = cfg.HQ.incomeMul
	end
	if owned.Intel then
		p.intelCostMul = cfg.Intel.intelCostMul
		p.intelDurationSec = cfg.Intel.intelDurationSec
	end
	if owned.Vip then
		p.xpMul = cfg.Vip.xpMul
	end
	return p
end

-- Живой тест 04.12.2026: буст начислен в профиль, но запись не прошла — повтор того же PurchaseId уже не «свежий».
-- Delivery помнит такие покупки (на сервер): `granted(id, fresh)` — после начисления (свежее — запомнить),
-- `confirm(id)` — когда запись подтверждена: true — применить буст сейчас (один раз на id).
export type Delivery = {
	granted: (purchaseId: string, fresh: boolean) -> (),
	confirm: (purchaseId: string) -> boolean,
}

function Shop.delivery(): Delivery
	local waiting: { [string]: boolean } = {}
	return {
		granted = function(purchaseId: string, fresh: boolean)
			if fresh then
				waiting[purchaseId] = true
			end
		end,
		confirm = function(purchaseId: string): boolean
			local was = waiting[purchaseId] == true
			waiting[purchaseId] = nil
			return was
		end,
	}
end

return table.freeze(Shop)
