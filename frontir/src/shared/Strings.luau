--!strict
--[[
	Strings — все тексты интерфейса по ключам (RU/EN), §10 «Локализация».
	Пока это чистая таблица; позже из неё будет собираться LocalizationTable.
	Никаких строк интерфейса хардкодом в UI — только Strings.get(key, lang).
]]

export type Lang = "ru" | "en"

-- Каждая запись обязана иметь оба языка: пропуск перевода — ошибка типов.
export type Entry = { ru: string, en: string }

local DEFAULT_LANG: Lang = "ru"
local LANGS: { Lang } = { "ru", "en" }

local TABLE: { [string]: Entry } = {
	["game.title"] = { ru = "World Conquer", en = "World Conquer" },
	["map.Pangea"] = { ru = "Пангея", en = "Pangaea" },

	["terrain.Water"] = { ru = "вода", en = "water" },
	["terrain.Plains"] = { ru = "равнина", en = "plains" },
	["terrain.Forest"] = { ru = "лес", en = "forest" },
	["terrain.Hills"] = { ru = "холмы", en = "hills" },
	["terrain.Mountains"] = { ru = "горы", en = "mountains" },
	["terrain.Desert"] = { ru = "пустыня", en = "desert" },
	["terrain.Tundra"] = { ru = "тундра", en = "tundra" },
	["terrain.River"] = { ru = "река", en = "river" },

	["debug.title"] = { ru = "Отладка (F3)", en = "Debug (F3)" },
	["debug.fps"] = { ru = "FPS: %d", en = "FPS: %d" },
	["debug.map"] = { ru = "Карта: %s %d×%d, сид %d", en = "Map: %s %d×%d, seed %d" },
	["debug.zoom"] = { ru = "Зум: ×%.2f (мин. ×%.2f)", en = "Zoom: ×%.2f (min ×%.2f)" },
	["debug.camera"] = { ru = "Камера: %.1f, %.1f", en = "Camera: %.1f, %.1f" },
	["debug.cell"] = { ru = "Клетка: %d, %d — %s", en = "Cell: %d, %d — %s" },
	["debug.cell.none"] = { ru = "Клетка: —", en = "Cell: —" },
	["debug.memory"] = { ru = "EditableImage: чанков %d, %.2f МБ", en = "EditableImage: %d chunks, %.2f MB" },

	["debug.server"] = {
		ru = "Сервер: тик %.2f мс, клеток за тик %d",
		en = "Server: tick %.2f ms, cells/tick %d",
	},
	["debug.ping"] = { ru = "Пинг: %d мс", en = "Ping: %d ms" },
	["debug.net"] = { ru = "Сеть: %.1f КБ/с", en = "Net: %.1f KB/s" },
	["debug.fronts"] = { ru = "Фронтов: %d, в бою %d", en = "Fronts: %d, fighting %d" },

	["hud.waiting"] = { ru = "Ожидание игроков…", en = "Waiting for players…" },
	["hud.pick"] = { ru = "Выберите точку старта: %d с", en = "Choose your start: %d s" },
	["hud.pick.hint"] = { ru = "Нажмите на свободную сушу", en = "Tap free land" },
	-- §15ф Ф1: экран выбора старта
	["tip.pickTaken"] = { ru = "Здесь уже чужая столица", en = "Someone already starts here" },
	["tip.pickCalm"] = {
		ru = "Соседей рядом: %d · спокойное начало",
		en = "Neighbours nearby: %d · calm start",
	},
	["tip.pickCrowded"] = {
		ru = "Соседей рядом: %d · тесно, трудное начало",
		en = "Neighbours nearby: %d · crowded, tough start",
	},
	-- §15ь Л6: честная подсказка выбора столицы и ориентиры точки
	["tip.pickNear"] = {
		ru = "Рядом выбранных столиц: %d (выбрали %d из %d держав)",
		en = "Chosen capitals nearby: %d (%d of %d nations placed)",
	},
	["tip.pickPending"] = {
		ru = "Ещё %d встанут после выбора — как можно дальше от выбранных",
		en = "%d more get placed after the pick — as far as possible from chosen ones",
	},
	["tip.pickCity"] = { ru = "Ближайший город: %s · %d кл.", en = "Nearest city: %s · %d cells" },
	["tip.pickSea"] = {
		ru = "Выход к морю: %d кл. — порт и флот",
		en = "Sea access: %d cells — port and fleet",
	},
	["tip.pickNoSea"] = {
		ru = "Моря рядом нет — порт и флот отсюда далеко",
		en = "No sea nearby — port and fleet are far from here",
	},
	["tip.pickRoom.wide"] = { ru = "Суши вокруг много: %d%%", en = "Plenty of land around: %d%%" },
	["tip.pickRoom.mid"] = { ru = "Суши вокруг: %d%%", en = "Land around: %d%%" },
	["tip.pickRoom.tight"] = {
		ru = "Суши вокруг мало: %d%% — расти будет тесно",
		en = "Little land around: %d%% — growth will be cramped",
	},
	["tip.pickHere"] = {
		ru = "Нажмите — здесь будет ваша столица",
		en = "Click to place your capital here",
	},
	-- §15х прогноз удара (подсказка при прицеливании ракетой, бомбой или налётом)
	-- §15х ч.2: что делает здание под курсором (круг его действия — на карте)
	["range.level"] = { ru = "ур. %d", en = "lv %d" },
	["range.charges"] = {
		ru = "Заряды: %d / %d (восстанавливаются сами)",
		en = "Charges: %d / %d (refill over time)",
	},
	["range.AirDefense"] = {
		ru = "сбивает бомбы налётов, ракеты и боеголовки в круге, бьёт по самолётам; ур. 3 — ракеты и боеголовки далеко",
		en = "shoots down raid bombs, missiles and warheads in the circle, fires at planes; lv 3 — missiles far away",
	},
	["range.AirDefenseLong"] = {
		ru = "дальняя ПВО: ракеты и боеголовки — во всём круге, бомбы налётов — рядом",
		en = "long-range AA: missiles and warheads in the whole circle, raid bombs — nearby",
	},
	["range.Airfield"] = {
		ru = "самолёты летают в этом круге; видит силу врага рядом",
		en = "planes fly within this circle; sees enemy strength nearby",
	},
	["range.Port"] = {
		ru = "корабли; снабжает фронты на берегу (по воде, круг примерный)",
		en = "ships; supplies fronts on the coast (by sea, circle is approximate)",
	},
	-- §15ч Ч1 Железные дороги
	["rail.connected"] = {
		ru = "🚂 Дорога до столицы есть: снабжает фронт, провинция спокойнее",
		en = "🚂 Rail to the capital: supplies fronts, the province is calmer",
	},
	["rail.notConnected"] = {
		ru = "Нет дороги до столицы: поставьте город, завод или порт ближе — дорога проложится сама",
		en = "No rail to the capital: put a city, factory or port closer — the rail builds itself",
	},
	["rail.junction"] = {
		ru = "🤝 Стык с союзником %s: часть поездов везёт товары к нему — конечная платит обоим",
		en = "🤝 Junction with ally %s: some trains carry goods to them — the last stop pays you both",
	},
	-- §15ч Ч3в Война и логистика
	["rail.bridgeBroken"] = {
		ru = "💥 Мост разрушен: дорога через реку оборвана, починят через %d с",
		en = "💥 Bridge destroyed: the line across the river is cut, repaired in %d s",
	},
	["event.railCut"] = {
		ru = "✂ Дорогу перерезали у %s — поезда и снабжение по ней встали",
		en = "✂ Railway cut near %s — trains and supply on it stopped",
	},
	["event.bridgeCut"] = {
		ru = "💥 Мост у %s разрушен — дорога через реку оборвана до ремонта",
		en = "💥 Bridge near %s destroyed — the line across the river is cut until repaired",
	},
	-- §15ч Ч5а Стройка с лесами
	["build.siteNear"] = {
		ru = "🏗 Стройка: %d с (у дороги — вдвое быстрее)",
		en = "🏗 Construction: %d s (by the railway — twice as fast)",
	},
	["build.siteFar"] = {
		ru = "🏗 Стройка: %d с (у дороги было бы вдвое быстрее)",
		en = "🏗 Construction: %d s (by a railway it would be twice as fast)",
	},
	-- §15ч Ч5б: «призрак» дороги
	["build.railOk"] = {
		ru = "🚂 Дорога к сети: %d клеток",
		en = "🚂 Rail to the network: %d cells",
	},
	["build.railFar"] = {
		ru = "Дороги не будет: станции сети дальше %d клеток (ближайшая — %d)",
		en = "No rail: network stations are farther than %d cells (nearest — %d)",
	},
	["build.railNoPath"] = {
		ru = "Дороги не будет: нет пути по своей земле до сети",
		en = "No rail: no path over your land to the network",
	},
	["build.siteLeft"] = { ru = "🏗 Строится: ещё %d с", en = "🏗 Under construction: %d s left" },
	["event.built"] = { ru = "🏗 Достроено: %s", en = "🏗 Completed: %s" },
	["dev.finishSites"] = { ru = "Достроить всё", en = "Finish construction" },
	["dev.taskNew"] = { ru = "Задача: новая", en = "Task: new" },
	["dev.fall"] = {
		ru = "Сдаться (проверка «Держава пала»)",
		en = "Fall (check the defeat screen)",
	},
	["dev.finaleNear"] = { ru = "Финал: я почти победил", en = "Final: I'm near victory" },
	["dev.finaleBot"] = { ru = "Финал: бот почти победил", en = "Final: bot near victory" },
	["dev.finaleTime"] = { ru = "Финал: 3 мин до конца", en = "Final: 3 min left" },
	["dev.takeCapital"] = { ru = "Взять столицу врага", en = "Take enemy capital" },
	["dev.taskDone"] = { ru = "Задача: выполнить", en = "Task: complete" },
	["rail.waterway"] = { ru = "Водный путь", en = "Waterway" },
	["rail.seaway"] = { ru = "Морская линия", en = "Sea line" },
	["rail.seawayHint"] = {
		ru = "грузы и снабжение за море; эсминец врага рядом закрывает её",
		en = "cargo and supply overseas; an enemy destroyer nearby closes it",
	},
	["rail.waterwayHint"] = {
		ru = "баржи и снабжение по реке; враг на берегу рвёт путь",
		en = "barges and supply along the river; an enemy on the bank cuts it",
	},
	["rail.track"] = { ru = "Железная дорога", en = "Railway" },
	["rail.bridge"] = { ru = "Мост", en = "Bridge" },
	["rail.trackHint"] = {
		ru = "соединяет станции; захват земли под ней рвёт дорогу",
		en = "links stations; losing the land under it cuts the line",
	},
	["range.City"] = {
		ru = "снабжает ваши фронты в круге",
		en = "supplies your fronts in the circle",
	},
	["range.Factory"] = {
		ru = "приносит деньги; ур. 3 — ещё +5% дохода",
		en = "earns money; lv 3 — +5% income too",
	},
	["range.Barracks"] = {
		ru = "линии найма; ур. 2–3 — техника",
		en = "recruit lines; lv 2–3 — vehicles",
	},
	["range.Housing"] = { ru = "больше людей", en = "more people" },
	["range.OilRig"] = { ru = "нефть", en = "oil" },
	["range.Fort"] = {
		ru = "провинция обороняется сильнее",
		en = "the province defends better",
	},
	["range.MissileSilo"] = {
		ru = "ракеты и бомбы по всей карте (R)",
		en = "missiles and bombs anywhere on the map (R)",
	},
	-- §15х ч.3 «Сирена»: удар летит по вам
	["siren.incoming"] = {
		ru = "%s летит по вашей земле — через %d с",
		en = "%s incoming on your land — %d s",
	},
	["siren.open"] = {
		ru = "Защиты у цели нет — дойдёт. ПВО рядом (или дальняя ПВО ур. 3) сбила бы её.",
		en = "No defense at the target — it gets through. AA nearby (or long-range AA lv 3) would stop it.",
	},
	["siren.covered"] = {
		ru = "Ваша защита: ПВО ×%d (дальних ×%d), зарядов %d (нужно %d) —",
		en = "Your defense: AA ×%d (long-range ×%d), charges %d (needs %d) —",
	},
	["siren.stopped"] = { ru = "собьём", en = "it will be shot down" },
	["siren.through"] = { ru = "зарядов мало, дойдёт", en = "not enough charges, it gets through" },
	["siren.more"] = { ru = "(ещё %d)", en = "(%d more)" },
	["siren.show"] = { ru = "Показать", en = "Show" },
	["strike.open"] = {
		ru = "Цель без защиты — удар дойдёт",
		en = "Target is undefended — the strike gets through",
	},
	["strike.covered"] = {
		ru = "Прикрыта: ПВО ×%d (дальних ×%d) · зарядов %d, нужно %d —",
		en = "Covered: AA ×%d (long-range ×%d) · charges %d, needs %d —",
	},
	["strike.stopped"] = { ru = "собьют", en = "will be shot down" },
	["strike.through"] = { ru = "зарядов мало — дойдёт", en = "not enough charges — gets through" },
	["strike.fighters"] = {
		ru = "У цели истребители врага: %d — самолёт могут сбить в пути",
		en = "Enemy fighters near the target: %d — the plane may be shot down",
	},
	["hud.pickTitle"] = { ru = "ВЫБЕРИТЕ МЕСТО СТАРТА", en = "CHOOSE YOUR STARTING LOCATION" },
	["hud.pickCount"] = { ru = "Выбрали: %d из %d  ·  %d с", en = "Placed: %d of %d  ·  %d s" },
	["hud.pickStart"] = { ru = "НАЧАТЬ", en = "START" }, -- §15ь Л6: все люди выбрали столицу
	["hud.pick.done"] = {
		ru = "Точка выбрана — можно перевыбрать",
		en = "Start chosen — you can change it",
	},
	["hud.spectator"] = {
		ru = "Матч уже идёт — вы зритель",
		en = "Match in progress — you are spectating",
	},
	["hud.defeated"] = {
		ru = "Ваша держава пала — вы зритель",
		en = "Your nation has fallen — spectating",
	},
	["hud.time"] = { ru = "%d:%02d", en = "%d:%02d" },
	["hud.timeLimit"] = { ru = "%d:%02d / %d:%02d", en = "%d:%02d / %d:%02d" },
	["hud.nations"] = { ru = "Державы %d/%d", en = "Nations %d/%d" },
	["hud.leaderGoal"] = { ru = "%s: %d%% из %d%%", en = "%s: %d%% of %d%%" },
	["hud.lobby"] = { ru = "Лобби · %s · старт через %d с", en = "Lobby · %s · starts in %d s" },
	["hud.lobby.players"] = {
		ru = "Игроков: %d · держав в матче: %d",
		en = "Players: %d · nations: %d",
	},
	["hud.over"] = { ru = "Матч окончен · новый через %d с", en = "Match over · next in %d s" },
	["map.World"] = { ru = "Мир", en = "World" },
	["map.Europe"] = { ru = "Европа", en = "Europe" },
	["map.Mediterranean"] = { ru = "Средиземноморье", en = "Mediterranean" },
	["map.Asia"] = { ru = "Азия", en = "Asia" },
	["map.Americas"] = { ru = "Америки", en = "Americas" },
	["map.Africa"] = { ru = "Африка", en = "Africa" },
	["map.Scandinavia"] = { ru = "Скандинавия", en = "Scandinavia" },
	["map.Caribbean"] = { ru = "Карибы", en = "Caribbean" },
	["map.Oceania"] = { ru = "Океания", en = "Oceania" },
	["result.title"] = { ru = "Победа: %s", en = "Victory: %s" },
	["result.land"] = { ru = "%d%% суши", en = "%d%% of the land" },
	["result.last"] = { ru = "последняя держава на карте", en = "the last nation standing" },
	["result.time"] = {
		ru = "время вышло — больше всех суши",
		en = "time is up — the most land",
	},
	["result.yourPlace"] = { ru = "Ваше место: %d из %d", en = "Your place: %d of %d" },
	["result.chart"] = { ru = "Доля суши за матч", en = "Land share over the match" },
	["result.share"] = { ru = "%d%% суши", en = "%d%% land" },
	["result.out"] = { ru = "выбыла", en = "eliminated" },
	["result.next"] = { ru = "Новый матч через %d с", en = "Next match in %d s" },
	["bot.level.Novice"] = { ru = "бот·Новичок", en = "bot·Novice" },
	["bot.level.Normal"] = { ru = "бот·Обычный", en = "bot·Normal" },
	["bot.level.General"] = { ru = "бот·Генерал", en = "bot·General" },
	["bot.personality.Peaceful"] = { ru = "Миролюбивый", en = "Peaceful" },
	["bot.personality.Aggressor"] = { ru = "Агрессор", en = "Aggressor" },
	["bot.personality.Trader"] = { ru = "Торговец", en = "Trader" },
	["bot.personality.Cunning"] = { ru = "Хитрец", en = "Cunning" },
	["bot.personality.Admiral"] = { ru = "Флотоводец", en = "Admiral" },
	["diplo.button"] = { ru = "Дипломатия (T)", en = "Diplomacy (T)" },
	["diplo.title"] = { ru = "Дипломатия", en = "Diplomacy" },
	["diplo.titleBig"] = { ru = "ДИПЛОМАТИЯ", en = "DIPLOMACY" },
	["diplo.subtitle"] = {
		ru = "Выберите державу: договоры, торговля, помощь, требования и война.",
		en = "Pick a nation: treaties, trade, aid, demands and war.",
	},
	["diplo.groupTreaty"] = { ru = "ДОГОВОРЫ И ТОРГОВЛЯ", en = "TREATIES & TRADE" },
	["diplo.groupHelp"] = { ru = "ПОМОЩЬ", en = "AID" },
	["diplo.groupWar"] = { ru = "ДАВЛЕНИЕ И ВОЙНА", en = "PRESSURE & WAR" },
	["diplo.close"] = { ru = "Закрыть", en = "Close" },
	["diplo.rel.peace"] = { ru = "мир", en = "peace" },
	["diplo.rel.war"] = { ru = "война", en = "war" },
	["diplo.rel.mobilizing"] = { ru = "мобилизация", en = "mobilizing" },
	["diplo.rel.pact"] = { ru = "пакт %s", en = "pact %s" },
	["diplo.rel.alliance"] = { ru = "союз", en = "alliance" },
	["diplo.rel.trust"] = { ru = "союз · полное доверие", en = "alliance · full trust" },
	["diplo.tag.alliance"] = { ru = "союз с %s", en = "allied with %s" },
	["diplo.tag.trust"] = { ru = "полное доверие с %s", en = "full trust with %s" },
	["diplo.rel.vassal"] = { ru = "ваш вассал", en = "your vassal" },
	["diplo.rel.overlord"] = { ru = "ваш сюзерен", en = "your overlord" },
	["diplo.rel.breaking"] = { ru = "разрыв через %d с", en = "breaks in %d s" },
	["diplo.traitor"] = { ru = "Предатель", en = "Traitor" },
	["diplo.ally"] = { ru = "союзник", en = "ally" },
	["diplo.power"] = { ru = "сила ≈ %s", en = "power ≈ %s" },
	["diplo.you"] = { ru = "Вы", en = "You" },
	["diplo.vassalOf"] = { ru = "вассал: %s", en = "vassal of %s" },
	["diplo.pick"] = { ru = "Выберите державу в списке", en = "Pick a nation in the list" },
	["diplo.act.pact3"] = { ru = "Пакт 3 мин", en = "Pact 3 min" },
	["diplo.act.pact5"] = { ru = "Пакт 5 мин", en = "Pact 5 min" },
	["diplo.act.alliance"] = { ru = "Союз", en = "Alliance" },
	["diplo.act.trust"] = { ru = "Полное доверие", en = "Full trust" },
	["diplo.act.distrust"] = { ru = "Снять доверие", en = "Remove trust" },
	["diplo.act.break"] = { ru = "Разорвать", en = "Break" },
	["diplo.act.demand"] = { ru = "Требование", en = "Demand" },
	["diplo.act.war"] = { ru = "Объявить войну", en = "Declare war" },
	["diplo.act.rebel"] = { ru = "Независимость", en = "Independence" },
	["diplo.act.hint"] = {
		ru = "Война союзнику или партнёру по пакту до конца договора — метка «Предатель» на 5 мин",
		en = "War on an ally or pact partner before the treaty ends marks you «Traitor» for 5 min",
	},
	["diplo.demandHint"] = {
		ru = "Нажмите провинцию державы %s у вашей границы",
		en = "Tap a province of %s on your border",
	},
	["diplo.history"] = { ru = "История договоров", en = "Treaty history" },
	["diplo.hist.pact"] = { ru = "%s и %s: пакт на %d мин", en = "%s and %s: pact for %d min" },
	["diplo.hist.alliance"] = { ru = "%s и %s: союз", en = "%s and %s: alliance" },
	["diplo.hist.trust"] = { ru = "%s и %s: полное доверие", en = "%s and %s: full trust" },
	["diplo.hist.distrust"] = { ru = "%s и %s: доверие снято", en = "%s and %s: trust removed" },
	["diplo.hist.broken"] = { ru = "%s разорвал договор с %s", en = "%s broke the treaty with %s" },
	["diplo.hist.expired"] = { ru = "%s и %s: пакт истёк", en = "%s and %s: pact expired" },
	["diplo.hist.betrayal"] = { ru = "%s предал %s", en = "%s betrayed %s" },
	["diplo.hist.vassal"] = { ru = "%s — вассал %s", en = "%s is a vassal of %s" },
	["diplo.hist.independence"] = { ru = "%s вышел из-под власти %s", en = "%s broke free from %s" },
	["diplo.hist.ceded"] = { ru = "%s отдал провинцию %s", en = "%s ceded a province to %s" },
	["diplo.hist.refused"] = { ru = "%s отказал %s — война", en = "%s refused %s — war" },
	["diplo.offer.pact3"] = {
		ru = "%s предлагает пакт о ненападении на 3 мин",
		en = "%s offers a non-aggression pact for 3 min",
	},
	["diplo.offer.pact5"] = {
		ru = "%s предлагает пакт о ненападении на 5 мин",
		en = "%s offers a non-aggression pact for 5 min",
	},
	["diplo.offer.alliance"] = { ru = "%s предлагает союз", en = "%s offers an alliance" },
	["diplo.offer.trust"] = {
		ru = "%s предлагает полное доверие: войска смогут идти через земли друг друга к врагу",
		en = "%s offers full trust: troops may march through each other's land to the enemy",
	},
	["diplo.offer.demand"] = {
		ru = "%s требует провинцию «%s» — или война",
		en = "%s demands the province «%s» — or war",
	},
	["diplo.offer.left"] = { ru = "ответ через %d с", en = "%d s to answer" },
	["diplo.accept"] = { ru = "Принять", en = "Accept" },
	["diplo.refuse"] = { ru = "Отказать", en = "Refuse" },
	["diplo.cede"] = { ru = "Отдать", en = "Cede" },
	["event.offerAccepted.pact"] = { ru = "%s и %s заключили пакт", en = "%s and %s signed a pact" },
	["event.offerAccepted.alliance"] = { ru = "%s и %s — союз", en = "%s and %s are allies" },
	["event.offerAccepted.trust"] = { ru = "%s и %s — полное доверие", en = "%s and %s — full trust" },
	-- §15у: удар через союзника
	["event.trustRemoved"] = {
		ru = "%s сняла полное доверие с %s",
		en = "%s removed full trust from %s",
	},
	["event.passageStarted"] = {
		ru = "Войска идут через землю %s к %s (~%d с)",
		en = "Troops march through %s toward %s (~%d s)",
	},
	["event.passageArrived"] = { ru = "%s вышла к %s через землю %s", en = "%s reached %s through %s" },
	["event.passageOnYou"] = { ru = "%s ударила через землю %s!", en = "%s struck you through %s!" },
	["event.passageReturned"] = {
		ru = "Войска не прошли через %s — вернулись домой",
		en = "Troops could not pass through %s — back home",
	},
	["tooltip.passage"] = {
		ru = "Удар через союзника %s (~%d с)",
		en = "Strike through ally %s (~%d s)",
	},
	["reject.needAlliance"] = { ru = "Сначала — союз", en = "Alliance first" },
	["reject.trustTooEarly"] = {
		ru = "Полное доверие — когда союз длится минуту",
		en = "Full trust — once the alliance lasts a minute",
	},
	["reject.noTrust"] = { ru = "Полного доверия нет", en = "No full trust" },
	["reject.noTask"] = { ru = "Задачи нет", en = "No task" },
	["reject.notNow"] = { ru = "Сейчас нельзя", en = "Not now" },
	-- §15й Й1: задачи матча
	["task.title"] = { ru = "ЗАДАЧА", en = "TASK" },
	["task.City"] = { ru = "Возьмите город %s", en = "Take the city of %s" },
	["task.City.hint"] = {
		ru = "Город берут только войска — главная кнопка ниже ведёт к нему шаг за шагом",
		en = "Only troops take cities — the main button below leads you there step by step",
	},
	-- §15ь Л6: сила на ничейный город и кнопки карточки задачи
	["task.City.force"] = {
		ru = "Сила: %s из %s нужной",
		en = "Strength: %s of %s needed",
	},
	["task.City.enough"] = { ru = "хватит ✔", en = "enough ✔" },
	["task.City.missing"] = {
		ru = "не хватает %s",
		en = "%s short",
	},
	-- §15ь Л12: главная кнопка карточки по ситуации и «Сменить цель»
	["task.act.hire"] = { ru = "Нанять пехоту", en = "Hire infantry" },
	["task.act.hiring"] = { ru = "Найм…", en = "Hiring…" },
	["task.act.send"] = { ru = "Отправить %s силы", en = "Send %s strength" },
	["task.act.confirm"] = {
		ru = "Уйдёт %s силы · %s %s — подтвердить",
		en = "%s strength · %s %s leave — confirm",
	},
	["task.changeTarget"] = { ru = "Сменить цель", en = "Change target" },
	["task.keepTarget"] = { ru = "Скрыть цели", en = "Hide targets" },
	["task.showOnMap"] = { ru = "📍 Показать на карте", en = "📍 Show on map" }, -- §15ь Л10
	["task.goto"] = { ru = "📍 К %s", en = "📍 To %s" }, -- §15ь Л11: город назван на кнопке
	["task.City.enemy"] = {
		ru = "Город врага — ведите фронт к нему",
		en = "Enemy city — push your front to it",
	},
	["task.Land"] = { ru = "Расширьтесь до %s%% суши", en = "Grow to %s%% of the land" },
	["task.Land.hint"] = {
		ru = "Нажимайте на ничью землю у границы",
		en = "Tap unclaimed land at your border",
	},
	["task.Build"] = { ru = "Постройте: %s", en = "Build: %s" },
	["task.Build.hint"] = {
		ru = "Место — на своей земле (клавиша %s)",
		en = "Pick a spot on your land (key %s)",
	},
	["task.Front"] = { ru = "Отбейте %s клеток у %s", en = "Take %s cells from %s" },
	["task.Front.hint"] = {
		ru = "Нажмите на врага — туда пойдёт главный удар",
		en = "Tap the enemy — your main push goes there",
	},
	["task.progress"] = { ru = "%s / %s", en = "%s / %s" },
	["task.reward"] = { ru = "+$%s", en = "+$%s" },
	["task.streak"] = { ru = "серия ×%s", en = "streak ×%s" },
	["task.done"] = { ru = "Выполнено! +$%s", en = "Done! +$%s" },
	["task.failed"] = { ru = "Не успели", en = "Time's up" },
	["task.skip"] = { ru = "Пропустить", en = "Skip" },
	["task.next"] = { ru = "Новая задача через %s с", en = "Next task in %s s" },
	["task.new"] = { ru = "Новая задача!", en = "New task!" },
	["reject.noBridge"] = {
		ru = "Мостов на ваших дорогах нет",
		en = "No bridges on your railways",
	},
	["reject.tooManyPassages"] = {
		ru = "Уже два отряда идут через союзника",
		en = "Two units are already marching through an ally",
	},
	["reject.noAllyBetween"] = {
		ru = "Нет соседа, за которым есть другая держава",
		en = "No neighbour with another nation behind it",
	},
	["event.offerAccepted.demand"] = { ru = "%s отдала провинцию %s", en = "%s ceded a province to %s" },
	["event.offerRefused"] = { ru = "%s отказала: %s", en = "%s refused: %s" },
	["event.betrayal"] = { ru = "%s предала %s!", en = "%s betrayed %s!" },
	["event.treatyBroken"] = { ru = "%s разорвала договор с %s", en = "%s broke the treaty with %s" },
	["event.breakAnnounced"] = {
		ru = "%s разорвёт договор с вами через 15 с",
		en = "%s will break the treaty with you in 15 s",
	},
	["event.treatyExpired"] = { ru = "%s и %s: пакт истёк", en = "%s and %s: pact expired" },
	["event.vassal"] = { ru = "%s стала вассалом %s", en = "%s became a vassal of %s" },
	["event.independence"] = {
		ru = "%s объявила независимость от %s",
		en = "%s declared independence from %s",
	},
	["event.allyAttacked"] = {
		ru = "%s напала на вашего союзника %s",
		en = "%s attacked your ally %s",
	},
	["reject.offerPending"] = {
		ru = "Предложение уже ждёт ответа",
		en = "An offer is already pending",
	},
	["reject.offerCooldown"] = {
		ru = "Слишком часто — подождите",
		en = "Too often — wait a bit",
	},
	["reject.already"] = { ru = "Такой договор уже есть", en = "This treaty already exists" },
	["reject.maxAllies"] = {
		ru = "Союзников уже два — больше нельзя",
		en = "Already two allies — no more",
	},
	["reject.vassal"] = { ru = "Вассалу это нельзя", en = "Vassals cannot do this" },
	["reject.treaty"] = { ru = "Между вами договор", en = "There is a treaty between you" },
	["reject.atWar"] = { ru = "Вы воюете", en = "You are at war" },
	["reject.noOffer"] = { ru = "Предложения нет", en = "No offer" },
	["reject.noTreaty"] = { ru = "Договора нет", en = "No treaty" },
	["reject.breaking"] = { ru = "Договор уже разрывается", en = "The treaty is already breaking" },
	["reject.notVassal"] = { ru = "Вы не вассал", en = "You are not a vassal" },
	["reject.tooEarly"] = {
		ru = "Независимость — через 5 минут вассалитета",
		en = "Independence only after 5 minutes",
	},
	["reject.vassalRebel"] = {
		ru = "Сюзерену — только «Независимость»",
		en = "Against your overlord — only «Independence»",
	},
	["reject.ownVassal"] = { ru = "Это ваш вассал", en = "This is your vassal" },
	["reject.notWeakEnough"] = {
		ru = "Капитуляция — только если войск меньше трети врага",
		en = "Capitulate only with under a third of the enemy's forces",
	},
	["reject.capital"] = {
		ru = "Провинцию со столицей требовать нельзя",
		en = "You cannot demand a capital province",
	},
	["reject.notBorder"] = {
		ru = "Провинция должна граничить с вашей землёй",
		en = "The province must border your land",
	},
	["reject.notTheirs"] = { ru = "Это не их провинция", en = "Not their province" },
	["reject.province"] = { ru = "Нет такой провинции", en = "No such province" },
	["diplo.act.trade"] = { ru = "Торговля +5%", en = "Trade +5%" },
	["diplo.act.embargo"] = { ru = "Эмбарго", en = "Embargo" },
	["diplo.act.unembargo"] = { ru = "Снять эмбарго", en = "Lift embargo" },
	["diplo.act.giveMoney"] = { ru = "+%s $", en = "+%s $" },
	["diplo.act.giveOil"] = { ru = "+%s нефти", en = "+%s oil" },
	["diplo.act.givePeople"] = { ru = "+%s людей", en = "+%s people" },
	["diplo.rel.trade"] = { ru = "торговля", en = "trade" },
	["diplo.rel.embargo"] = { ru = "эмбарго", en = "embargo" },
	["diplo.offer.trade"] = {
		ru = "%s предлагает торговое соглашение (+5%% дохода обоим)",
		en = "%s offers a trade agreement (+5%% income for both)",
	},
	["diplo.hist.trade"] = { ru = "%s и %s: торговое соглашение", en = "%s and %s: trade agreement" },
	["diplo.hist.embargo"] = { ru = "%s объявил эмбарго %s", en = "%s embargoed %s" },
	["diplo.taxHint"] = {
		ru = "Переводы: налог 10%, лимит в минуту",
		en = "Transfers: 10% tax, per-minute limit",
	},
	["council.voteBtn"] = { ru = "Голосовать", en = "Vote" },
	["council.myVote"] = { ru = "✔ Ваш голос", en = "✔ Your vote" },
	["council.title"] = { ru = "Совет держав", en = "Council of Nations" },
	["council.vote"] = { ru = "Голосование: %d с", en = "Voting: %d s" },
	["council.votes"] = { ru = "голосов: %d", en = "votes: %d" },
	["council.votesShare"] = { ru = "голосов: %d · %d%%", en = "votes: %d · %d%%" }, -- §15я
	["council.leading"] = { ru = "ЛИДИРУЕТ", en = "LEADING" },
	-- §15я: сводка дипломатии.
	["diplo.sum.allies"] = { ru = "союзники", en = "allies" },
	["diplo.sum.pacts"] = { ru = "пакты", en = "pacts" },
	["diplo.sum.wars"] = { ru = "войны", en = "wars" },
	["diplo.sum.trade"] = { ru = "торговля", en = "trade" },
	-- §15я: разделы меню игры.
	["sound.name.sfx"] = { ru = "Звуки боя и интерфейса", en = "Battle & UI sounds" }, -- §15я
	["sound.name.music"] = { ru = "Музыка", en = "Music" },
	["sound.test"] = { ru = "Проверить звук", en = "Test sound" },
	["sound.hint"] = {
		ru = "Громкость сохраняется в профиле и действует во всех матчах.",
		en = "Volume is saved to your profile and used in every match.",
	},
	["gamemenu.section.game"] = { ru = "ИГРА", en = "GAME" },
	["gamemenu.section.state"] = { ru = "ДЕРЖАВА", en = "NATION" },
	["gamemenu.section.profile"] = { ru = "ПРОФИЛЬ", en = "PROFILE" },
	["gamemenu.section.settings"] = { ru = "НАСТРОЙКИ", en = "SETTINGS" },
	["result.pathClaim"] = {
		ru = "Награды «Пути командира» ждут: %d — забрать",
		en = "Commander Path rewards waiting: %d — claim",
	},
	["council.leftTime"] = { ru = "Осталось %s", en = "%s left" },
	["council.voted"] = { ru = "Ваш голос учтён", en = "Your vote is counted" },
	["council.next"] = { ru = "Совет через %s", en = "Council in %s" },
	["council.res.sanctions"] = { ru = "Санкции против лидера", en = "Sanctions on the leader" },
	["council.res.sanctions.hint"] = {
		ru = "−25% дохода самой большой державе на 2 мин",
		en = "−25% income for the largest nation for 2 min",
	},
	["council.res.truce"] = { ru = "Всеобщее перемирие", en = "General truce" },
	["council.res.truce.hint"] = {
		ru = "60 с без новых войн, фронты стоят",
		en = "60 s without new wars, fronts stand still",
	},
	["council.res.aid"] = { ru = "Помощь слабым", en = "Aid to the weak" },
	["council.res.aid.hint"] = {
		ru = "деньги трём последним по суше",
		en = "money for the three smallest nations",
	},
	["council.res.freeTrade"] = { ru = "Свободная торговля", en = "Free trade" },
	["council.res.freeTrade.hint"] = {
		ru = "переводы без налога 3 мин",
		en = "tax-free transfers for 3 min",
	},
	["council.res.superweaponBan"] = { ru = "Запрет супероружия", en = "Superweapon ban" },
	["council.res.superweaponBan.hint"] = { ru = "3 мин без ракет", en = "no missiles for 3 min" },
	["council.active"] = { ru = "Действует: %s (%s)", en = "In force: %s (%s)" },
	-- §15ц Ц4б главная кнопка Дипломатии (DiploMain)
	["diplo.main.pick"] = { ru = "Выберите державу", en = "Pick a nation" },
	["diplo.main.pickHint"] = {
		ru = "Нажмите державу слева: договоры, помощь и война — в её карточке.",
		en = "Tap a nation on the left: treaties, aid and war are in its card.",
	},
	["diplo.main.war"] = {
		ru = "Идёт война. Мир предлагают в окне войны сверху («Мир»).",
		en = "You are at war. Offer peace in the war panel at the top (“Peace”).",
	},
	["diplo.main.allianceHint"] = {
		ru = "Союз: общее снабжение, союзник видит ваши войска. Остальное — в карточке державы.",
		en = "Alliance: shared supply, your ally sees your troops. Everything else is in the nation's card.",
	},
	["diplo.main.trustHint"] = {
		ru = "Полное доверие: можно наступать через землю союзника.",
		en = "Full trust: you can attack through your ally's land.",
	},
	-- §15ц Ц4б главная кнопка Технологий
	["tech.study"] = { ru = "Изучить: %s — $%s, %d с", en = "Research: %s — $%s, %d s" },
	["tech.busy"] = { ru = "Идёт исследование", en = "Researching" },
	["tech.allDone"] = {
		ru = "Все доступные технологии изучены.",
		en = "All available technologies are researched.",
	},
	["tech.needPrev"] = {
		ru = "Сначала — предыдущий уровень этой ветки.",
		en = "Research the previous level first.",
	},
	["tech.noMoney"] = { ru = "Не хватает $%s.", en = "Not enough money: $%s short." },
	["tech.pickHint"] = {
		ru = "Нажмите на уровень, чтобы выбрать; изучение идёт по одному за раз.",
		en = "Tap a level to pick it; one research at a time.",
	},
	-- §15ц Ц4а окно Совета
	["council.titleBig"] = { ru = "СОВЕТ ДЕРЖАВ", en = "COUNCIL OF NATIONS" },
	["council.subtitle"] = {
		ru = "Время от времени державы голосуют за одно правило для всех — на несколько минут.",
		en = "Now and then nations vote for one rule for everyone — for a few minutes.",
	},
	["council.tab.vote"] = { ru = "Голосование", en = "Vote" },
	["council.tab.active"] = { ru = "Действуют", en = "In force" },
	["council.pick"] = { ru = "Выберите резолюцию", en = "Pick a resolution" },
	["council.voteFor"] = { ru = "Голосовать: %s", en = "Vote: %s" },
	["council.timer"] = {
		ru = "Голосование: %s · голосов всего %d",
		en = "Voting: %s · %d votes in total",
	},
	["council.noVote"] = { ru = "Сейчас голосования нет.", en = "No vote right now." },
	["council.noneActive"] = {
		ru = "Сейчас ничего не действует.",
		en = "Nothing is in force right now.",
	},
	["council.activeRow"] = { ru = "<b>%s</b> — осталось %s", en = "<b>%s</b> — %s left" },
	["event.councilOpened"] = {
		ru = "Совет держав собрался — голосуйте!",
		en = "The Council of Nations is in session — vote!",
	},
	["event.councilNone"] = {
		ru = "Совет держав разошёлся без решения",
		en = "The Council adjourned without a decision",
	},
	["event.resolution"] = { ru = "Совет принял: %s", en = "The Council passed: %s" },
	["event.resolution.sanctions"] = {
		ru = "Совет: санкции против %s",
		en = "Council: sanctions on %s",
	},
	["event.transfer"] = { ru = "%s передала вам: %s", en = "%s sent you: %s" },
	["event.embargo"] = { ru = "%s объявила эмбарго %s", en = "%s embargoed %s" },
	["event.tradeEnded"] = {
		ru = "%s и %s: торговое соглашение разорвано",
		en = "%s and %s: trade agreement ended",
	},
	["event.ping"] = { ru = "%s: %s", en = "%s: %s" },
	["ping.button"] = { ru = "Пинг (G)", en = "Ping (G)" },
	["ping.hint"] = {
		ru = "Нажмите на карту — туда встанет метка",
		en = "Tap the map to place the marker",
	},
	["ping.help"] = { ru = "Помоги здесь!", en = "Help here!" },
	["ping.attack"] = { ru = "Атакую сюда!", en = "Attacking here!" },
	["ping.alliance"] = { ru = "Союз?", en = "Alliance?" },
	["ping.thanks"] = { ru = "Спасибо!", en = "Thanks!" },
	["ping.traitor"] = { ru = "Предатель!", en = "Traitor!" },
	["reject.embargo"] = { ru = "Между вами эмбарго", en = "There is an embargo between you" },
	["reject.maxTrade"] = {
		ru = "Торговых соглашений уже три",
		en = "Already three trade agreements",
	},
	["reject.tradeLimit"] = { ru = "Лимит переводов за минуту", en = "Per-minute transfer limit" },
	["reject.amount"] = { ru = "Неверная сумма", en = "Invalid amount" },
	["reject.truce"] = {
		ru = "Всеобщее перемирие — войны нельзя",
		en = "General truce — no wars",
	},
	["reject.noVote"] = { ru = "Совет сейчас не голосует", en = "The Council is not voting now" },
	["reject.badOption"] = { ru = "Нет такого варианта", en = "No such option" },
	["reject.pingCooldown"] = { ru = "Не так часто", en = "Not so often" },
	["dev.title"] = { ru = "Разработчик (F4)", en = "Developer (F4)" },
	["dev.grantForces"] = { ru = "+%s войск каждого типа", en = "+%s of each unit type" },
	["dev.grantPeople"] = { ru = "+%s людей", en = "+%s people" },
	["dev.grantMoney"] = { ru = "+%s $ и нефть", en = "+%s $ and oil" },
	["dev.speed"] = { ru = "Время ×%d", en = "Time ×%d" },
	["dev.speedOn"] = { ru = "Время ×%d — включено", en = "Time ×%d — on" },
	["dev.bot"] = { ru = "Бот: %s", en = "Bot: %s" },
	["dev.noBot"] = { ru = "Ботов нет", en = "No bots" },
	["dev.botAlliance"] = { ru = "Бот → союз", en = "Bot → alliance" },
	["dev.botPact"] = { ru = "Бот → пакт", en = "Bot → pact" },
	["dev.botTrade"] = { ru = "Бот → торговля", en = "Bot → trade" },
	["dev.botDemand"] = { ru = "Бот → требование", en = "Bot → demand" },
	["dev.botWar"] = { ru = "Бот объявляет войну", en = "Bot declares war" },
	["dev.war"] = { ru = "Война сейчас", en = "War now" },
	["dev.peace"] = { ru = "Мир сейчас", en = "Peace now" },
	["dev.council"] = { ru = "Совет сейчас", en = "Council now" },
	["dev.end"] = { ru = "К концу матча", en = "To match end" },
	["result.hide"] = { ru = "Смотреть карту", en = "View map" },
	["result.show"] = { ru = "Итоги", en = "Results" },
	["event.victory"] = { ru = "Победа: %s", en = "Victory: %s" },
	["hud.people"] = { ru = "Люди: %s / %s", en = "People: %s / %s" },
	["hud.growth"] = { ru = "Прирост: %s/с", en = "Growth: %s/s" },
	["hud.land"] = { ru = "Суша: %s%%", en = "Land: %s%%" },
	["hud.troops"] = { ru = "В атаках: %s", en = "Attacking: %s" },
	["hud.attack"] = { ru = "Атака %d%%", en = "Attack %d%%" },
	["hud.attack.hint"] = {
		ru = "Нажмите на ничью землю или страну",
		en = "Tap free land or a nation",
	},
	["hud.neutral"] = { ru = "ничья земля", en = "free land" },
	["hud.leaders"] = { ru = "Лидеры", en = "Leaders" },
	["hud.you"] = { ru = "вы", en = "you" },
	["event.eliminated"] = { ru = "Держава %s пала", en = "%s has fallen" },
	["event.capitalLost"] = { ru = "%s потеряла столицу", en = "%s lost its capital" },

	["unit.Infantry"] = { ru = "Пехота", en = "Infantry" },
	["unit.Tanks"] = { ru = "Танки", en = "Tanks" },
	["unit.Artillery"] = { ru = "Артиллерия", en = "Artillery" },
	["unit.AntiAir"] = { ru = "ПВО", en = "Anti-air" },
	["hire.cost"] = { ru = "%s людей · %d с", en = "%s people · %d s" },
	["forces.title"] = { ru = "Войска", en = "Troops" },
	["forces.total"] = { ru = "Дома %s · на фронтах %s", en = "Home %s · at fronts %s" },
	["forces.kind"] = { ru = "%s: %s · %s", en = "%s: %s · %s" },
	["forces.empty"] = { ru = "Войск нет — наймите (Z/X/C/V)", en = "No troops — recruit (Z/X/C/V)" },
	["forces.queue"] = { ru = "Найм: %s", en = "Recruiting: %s" },
	["forces.queueItem"] = { ru = "%s %d с", en = "%s %d s" },
	["forces.hint"] = { ru = "Z/X/C/V — найм", en = "Z/X/C/V — recruit" },
	["hud.front.power"] = { ru = "сила %s", en = "power %s" },
	["hud.front.people"] = { ru = "%s людей", en = "%s people" },
	["hud.front.ratio"] = { ru = "перевес ×%.1f", en = "odds ×%.1f" },
	["hud.front.open"] = { ru = "без обороны", en = "undefended" },
	["hud.front.stalled"] = { ru = "стоит", en = "stalled" },
	["hud.front.noSupply"] = { ru = "нет снабжения", en = "no supply" },

	["reject.TooClose"] = {
		ru = "Слишком близко к другой державе",
		en = "Too close to another nation",
	},
	["reject.NotLand"] = {
		ru = "Здесь нельзя: нужна свободная суша",
		en = "Not here: pick free land",
	},
	["reject.TooSmall"] = { ru = "Слишком мало суши вокруг", en = "Not enough land around" },
	["reject.OutOfMap"] = { ru = "Вне карты", en = "Outside the map" },
	["reject.notAdjacent"] = {
		ru = "Нет общей границы с целью",
		en = "No shared border with the target",
	},
	["reject.tooMany"] = { ru = "Слишком много атак сразу", en = "Too many attacks at once" },
	["reject.noTroops"] = { ru = "Не хватает людей", en = "Not enough people" },
	["reject.phase"] = { ru = "Сейчас нельзя", en = "Not now" },
	["reject.dead"] = { ru = "Ваша держава пала", en = "Your nation has fallen" },
	["reject.self"] = { ru = "Это ваша земля", en = "This is your land" },
	["reject.target"] = { ru = "Такой державы нет", en = "No such nation" },
	["reject.focus"] = { ru = "Неверная точка", en = "Invalid point" },
	["reject.noAttack"] = { ru = "Такой атаки нет", en = "No such attack" },
	["reject.noNation"] = { ru = "У вас нет державы", en = "You have no nation" },
	["reject.noCapital"] = {
		ru = "Нет столицы — нанимать негде",
		en = "No capital to recruit in",
	},
	["reject.noUnits"] = {
		ru = "Нужны войска: наймите юниты (Z/X/C/V)",
		en = "You need troops: recruit units (Z/X/C/V)",
	},
	["reject.queueFull"] = { ru = "Очередь найма полна", en = "Recruitment queue is full" },
	["reject.noLand"] = {
		ru = "Нет земли — сначала выберите старт",
		en = "No land — pick a start first",
	}, -- F4
	["reject.notAtWar"] = {
		ru = "С этой страной мир — сначала объявите войну",
		en = "You are at peace — declare war first",
	},
	["reject.mobilizing"] = {
		ru = "Идёт мобилизация — бои ещё не начались",
		en = "Mobilization — the fighting has not started yet",
	},
	["reject.alreadyAtWar"] = { ru = "Война уже объявлена", en = "War is already declared" },
	["reject.peaceCooldown"] = {
		ru = "Мир заключён недавно — война пока нельзя",
		en = "Peace was just signed — no war yet",
	},
	["reject.peacePending"] = {
		ru = "Предложение мира уже ждёт ответа",
		en = "A peace offer is already waiting",
	},
	["reject.noProposal"] = { ru = "Предложения мира нет", en = "No peace offer" },
	["reject.needFactory"] = { ru = "Нужен свой завод", en = "You need a factory" },
	["reject.noMoney"] = { ru = "Не хватает денег", en = "Not enough money" },
	["reject.noOil"] = { ru = "Не хватает нефти", en = "Not enough oil" },
	["reject.tooSoon"] = { ru = "Слишком часто — подождите", en = "Too often — wait a bit" },
	["reject.needCity"] = { ru = "Нажмите на свой город", en = "Tap your own city" },
	["reject.maxLevel"] = {
		ru = "Это уже самый высокий уровень",
		en = "Already at the top level",
	},
	["reject.occupied"] = {
		ru = "В провинции уже есть здание",
		en = "This province already has a building",
	},
	["reject.needOil"] = {
		ru = "Вышку ставят только на нефтяное поле",
		en = "Oil rigs go only on oil fields",
	},
	["reject.notOwner"] = {
		ru = "Стройте на своей земле",
		en = "Build on your own land",
	},
	["reject.tooClose"] = {
		ru = "Слишком близко к зданию или городу",
		en = "Too close to a building or city",
	},
	["reject.notYet"] = {
		ru = "Капитуляция появится вместе с дипломатией",
		en = "Capitulation comes with diplomacy",
	},

	["war.declare"] = { ru = "Объявить войну", en = "Declare war" },
	["war.declare.cooldown"] = { ru = "Мир: ещё %d с", en = "Peace: %d s left" },
	["war.cancel"] = { ru = "Отмена", en = "Cancel" },
	["war.banner"] = { ru = "ВОЙНА: %s — %s", en = "WAR: %s — %s" },
	["war.mobilizing"] = { ru = "МОБИЛИЗАЦИЯ: %s — %s · %d с", en = "MOBILIZATION: %s — %s · %d s" },
	["war.stats"] = { ru = "Земля: %s / %s · Потери: %s / %s", en = "Land: %s / %s · Losses: %s / %s" },
	["war.statsMine"] = { -- §15ш Ш2: счёт со стороны игрока
		ru = "Вы взяли %s, потеряли %s · враг: взял %s, потерял %s",
		en = "You took %s, lost %s · enemy: took %s, lost %s",
	},
	["war.bannerOf"] = { ru = "ВОЙНА %d/%d: %s — %s", en = "WAR %d/%d: %s — %s" },
	["war.toFront"] = { ru = "К фронту", en = "To front" },
	["war.peace"] = { ru = "Мир", en = "Peace" },
	["war.vs"] = { ru = "VS", en = "VS" },
	["peace.title"] = { ru = "Мир с %s", en = "Peace with %s" },
	["peace.white"] = { ru = "Белый мир", en = "White peace" },
	["peace.white.hint"] = {
		ru = "взятая в войне земля возвращается",
		en = "land taken in the war goes back",
	},
	["peace.keep"] = { ru = "Забрать захваченное", en = "Keep captured land" },
	["peace.keep.hint"] = {
		ru = "каждый оставляет то, что взял",
		en = "each side keeps what it took",
	},
	["peace.capitulate"] = { ru = "Капитуляция", en = "Capitulation" },
	["peace.capitulate.hint"] = {
		ru = "стать вассалом: войск меньше трети врага",
		en = "become a vassal: under a third of the enemy's forces",
	},
	["peace.offer"] = { ru = "%s предлагает мир: %s · %d с", en = "%s offers peace: %s · %d s" },
	["peace.accept"] = { ru = "Принять", en = "Accept" },
	["peace.propose"] = { ru = "Предложить", en = "Propose" },
	["peace.pick"] = {
		ru = "Выберите условия — враг ответит",
		en = "Pick the terms — the enemy will reply",
	},
	["peace.decline"] = { ru = "Отклонить", en = "Decline" },
	["peace.sent"] = { ru = "Предложение мира отправлено", en = "Peace offer sent" },
	["peace.terms.white"] = { ru = "белый мир", en = "white peace" },
	["peace.terms.keep"] = { ru = "забрать захваченное", en = "keep captured land" },
	["peace.terms.capitulate"] = { ru = "капитуляция", en = "capitulation" },
	["event.warDeclared"] = { ru = "%s объявила войну: %s", en = "%s declared war on %s" },
	["event.attacked"] = {
		ru = "На вас напала %s! Мобилизация %d с",
		en = "%s declared war on you! Mobilization %d s",
	},
	["event.warStarted"] = { ru = "Война %s — %s началась", en = "War %s — %s has begun" },
	["event.peace"] = { ru = "Мир: %s — %s (%s)", en = "Peace: %s — %s (%s)" },
	["event.peaceRejected"] = { ru = "%s отклонила мир", en = "%s rejected peace" },
	["event.peaceExpired"] = { ru = "%s не ответила на мир", en = "%s did not answer the peace offer" },
	["hud.money"] = { ru = "Деньги: %s (%s/с)", en = "Money: %s (%s/s)" },
	["hud.oil"] = { ru = "Нефть: %s (%s/с)", en = "Oil: %s (%s/s)" },
	["hire.money"] = { ru = "$%s", en = "$%s" },
	["hire.oil"] = { ru = "%s нефти", en = "%s oil" },
	["hire.needFactory"] = { ru = "нужен завод", en = "needs a factory" },
	["build.button"] = { ru = "Построить (B)", en = "Build (B)" },
	["build.cancel"] = { ru = "Отмена (Esc): %s", en = "Cancel (Esc): %s" },
	["build.pick"] = {
		ru = "%s: выберите место на своей земле",
		en = "%s: pick a spot on your land",
	},
	["build.ok"] = { ru = "Построить: %s", en = "Build: %s" },
	["build.tapAgain"] = {
		ru = "Нажмите рядом ещё раз или «Построить здесь»",
		en = "Tap near it again or «Build here»",
	},
	["build.confirm"] = { ru = "✓ Построить здесь", en = "✓ Build here" },
	["offer.never"] = { ru = "Всегда нет", en = "Always no" },
	["settings.density"] = { ru = "Интерфейс в бою", en = "Battle interface" },
	["settings.density.min"] = { ru = "Минимум", en = "Minimal" },
	["settings.density.normal"] = { ru = "Обычно", en = "Normal" },
	["settings.density.full"] = { ru = "Всё", en = "Everything" },
	["settings.densityHint"] = {
		ru = "Минимум — в центре только тревоги и предложения; Обычно — одна карточка; Всё — до трёх. Остальное — 🔔.",
		en = "Minimal — only alerts and offers in the centre; Normal — one card; Everything — up to three. The rest — 🔔.",
	},
	["settings.resetAutoNo"] = { ru = "Сбросить «всегда нет» (%d)", en = "Reset «always no» (%d)" },
	["offer.neverSet"] = {
		ru = "Такие предложения теперь отклоняются сами. Вернуть — меню игры → «Звук и настройки».",
		en = "Such offers are now refused automatically. Undo — game menu → «Sound & settings».",
	},
	["doom.badgeSoon"] = { ru = "☢ через %s", en = "☢ in %s" },
	["doom.badge"] = { ru = "☢ планка %.0f%% · волна %s", en = "☢ bar %.0f%% · wave %s" },
	["build.title"] = { ru = "СТРОЙКА", en = "BUILD" },
	["build.keys"] = {
		ru = "1–9 — выбрать · Shift+клик — ещё одно · Esc — отмена",
		en = "1–9 pick · Shift+click — one more · Esc cancel",
	},
	["build.pickCity"] = {
		ru = "%s: свой город — улучшить, своя земля — основать новый",
		en = "%s: your city — upgrade, your land — found a new one",
	},
	["building.City"] = { ru = "Город", en = "City" },
	["building.City.hint"] = {
		ru = "основать новый или улучшить свой (до ур. 5)",
		en = "found a new one or upgrade yours (up to lv 5)",
	},
	-- Подсказки «что делать дальше» (§15д ч.5)
	["hint.expand"] = {
		ru = "Расширяйтесь: нажмите на ничью землю рядом. Кнопки АТАКА внизу — сколько людей идёт.",
		en = "Expand: tap neutral land nearby. The ATTACK buttons below set how many people go.",
	},
	["hint.barracks"] = {
		ru = "Постройте Казармы (клавиша 2): больше линий найма — войска быстрее.",
		en = "Build Barracks (key 2): more hiring lines — troops faster.",
	},
	["hint.factory"] = {
		ru = "Постройте Завод (клавиша 3): +$15 в секунду. Рядом с городом — ещё больше.",
		en = "Build a Factory (key 3): +$15 per second. Next to a city — even more.",
	},
	["hint.hire"] = {
		ru = "Нанимайте войска: Z — пехота. Без войск страну не взять.",
		en = "Hire troops: Z — infantry. You can't take a country without troops.",
	},
	["hint.city"] = {
		ru = "Улучшите город (клавиша 1, нажмите на свой город): доход, люди и линия найма.",
		en = "Upgrade a city (key 1, tap your city): income, people and a hiring line.",
	},
	["hint.tanks"] = {
		ru = "Идёт война: улучшите Казармы до ур. 2 — откроются танки и пушки.",
		en = "You're at war: upgrade Barracks to lv 2 — unlocks tanks and guns.",
	},
	["hint.defense"] = {
		ru = "Вас бомбят: батарея ПВО рядом с целями ловит налёты и ракеты.",
		en = "You're being bombed: an AA battery near targets stops raids and missiles.",
	},
	["hint.stability"] = {
		ru = "Низкая стабильность — восстание! Укрепление или улучшение города в провинции (N — карта).",
		en = "Low stability — revolt! A fort or city upgrade in the province (N — map).",
	},
	["hint.war"] = {
		ru = "Войска готовы: нажмите на землю соседа — объявите войну и наступайте.",
		en = "Troops are ready: tap a neighbour's land — declare war and attack.",
	},
	-- §15т ч.2: флот, авиация и шахта по шагам
	["hint.ship"] = {
		ru = "Порт готов: нажмите на него и наймите транспорт — он повезёт войска через море.",
		en = "Your port is ready: tap it and hire a transport — it carries troops across the sea.",
	},
	["hint.landing"] = {
		ru = "Высадка: порт → «Высадка» → клетка берега. Эсминец защитит транспорт в пути.",
		en = "Landing: port → «Landing» → a coast cell. A destroyer guards the transport.",
	},
	["hint.plane"] = {
		ru = "Аэродром готов: нажмите на него. Истребитель прикрывает, бомбардировщик бьёт по фронту и зданиям.",
		en = "Your airfield is ready: tap it. Fighters cover, bombers hit fronts and buildings.",
	},
	["hint.raid"] = {
		ru = "Налёт: аэродром → «Налёт» → клетка у фронта врага. ПВО врага может сбить самолёт.",
		en = "Raid: airfield → «Air raid» → a cell at the enemy front. Enemy AA may shoot it down.",
	},
	["hint.silo"] = {
		ru = "Шахта готова: R — выбор боеголовки, нажмите на врага. Он увидит круг и может сбить ракету ПВО.",
		en = "Silo ready: R — pick a warhead, tap the enemy. They see the circle and may shoot it down.",
	},
	["hint.close"] = { ru = "Понятно", en = "Got it" },
	["res.army"] = { ru = "войска", en = "army" },
	["res.land"] = { ru = "суша", en = "land" },
	["res.perSec"] = { ru = "/с", en = "/s" },
	["build.found"] = { ru = "Основать город «%s»  $%s", en = "Found the city of %s  $%s" },
	-- §15ы: «призрак» стройки называет, кто мешает.
	["reject.tooCloseTo"] = {
		ru = "Слишком близко к «%s» — нужно %d кл. между зданиями",
		en = "Too close to %s — keep %d cells apart",
	},
	["reject.cityTooCloseTo"] = {
		ru = "Слишком близко к городу «%s» — нужно %d кл. между городами",
		en = "Too close to %s — keep %d cells apart",
	},
	["reject.cityTooClose"] = {
		ru = "Слишком близко к другому городу",
		en = "Too close to another city",
	},
	["event.cityFounded"] = { ru = "%s основала город %s", en = "%s founded the city of %s" },
	["building.OilRig"] = { ru = "Нефтяная вышка", en = "Oil rig" },
	["building.OilRig.hint"] = { ru = "только на нефтяном поле", en = "oil fields only" },
	["building.Factory"] = { ru = "Завод", en = "Factory" },
	["building.Factory.hint"] = {
		ru = "деньги: +$15/с за уровень; ур. 3 — ещё +5% дохода",
		en = "money: +$15/s per level; lv 3 — +5% income too",
	},
	-- Экономика 2.0 (§15д)
	["building.Barracks"] = { ru = "Казармы", en = "Barracks" },
	["building.Barracks.hint"] = {
		ru = "линия найма; ур. 2 — танки и пушки, ур. 3 — ПВО",
		en = "hiring line; lv 2 — tanks, guns; lv 3 — AA",
	},
	["building.Housing"] = { ru = "Жилой квартал", en = "Housing" },
	["building.Housing.hint"] = { ru = "+500 людей за уровень", en = "+500 people per level" },
	["build.upgrade"] = { ru = "Улучшить: %s ур. %d  $%s", en = "Upgrade: %s lv %d  $%s" },
	["build.district"] = { ru = "Район города: +%d%%", en = "City district: +%d%%" },
	["build.upkeep"] = { ru = "Содержание: $%s/с", en = "Upkeep: $%s/s" },
	["build.demolish"] = { ru = "Снести (+$%s)", en = "Demolish (+$%s)" },
	["build.upgradeButton"] = { ru = "Улучшить ($%s)", en = "Upgrade ($%s)" },
	["build.maxed"] = { ru = "Максимальный уровень", en = "Top level" },
	["info.level"] = { ru = "ур. %d из %d", en = "lv %d of %d" },
	["build.close"] = { ru = "Закрыть", en = "Close" },
	["reject.recentlyHit"] = {
		ru = "По зданию недавно ударили",
		en = "The building was hit recently",
	},
	["reject.nearFront"] = {
		ru = "Рядом фронт — сносить нельзя",
		en = "Front nearby — can't demolish",
	},
	["reject.needBarracks"] = {
		ru = "Нужны казармы выше уровнем",
		en = "You need higher-level barracks",
	},
	["hire.needBarracks"] = { ru = "нужны казармы ур. %d", en = "needs barracks lv %d" },
	["hire.lockPath"] = { -- §15э Э1
		ru = "Закрыто: откроется на ур. %d «Пути командира» или в магазине (вкладка «Техника»)",
		en = "Locked: unlocks at Commander Path level %d or in the shop («Vehicles» tab)",
	},
	["reject.intelLocked"] = {
		ru = "Разведка закрыта — откройте на «Пути командира» или в магазине",
		en = "Scouting is locked — unlock it on the Commander Path or in the shop",
	},
	["reject.unitLocked"] = {
		ru = "Техника закрыта — откройте на «Пути командира» или в магазине",
		en = "Locked — unlock on the Commander Path or in the shop",
	},
	["reject.siloLocked"] = {
		ru = "Ракетная шахта закрыта — откройте на «Пути командира» или в магазине",
		en = "Missile silo is locked — unlock it on the Commander Path or in the shop",
	},
	["building.Fort"] = { ru = "Укрепление", en = "Fortification" },
	["building.Fort.hint"] = { ru = "защита провинции ×1.5", en = "province defence ×1.5" },
	-- Этап 7а: стабильность, восстания, туман
	["hud.stability"] = { ru = "Стабильность: %s", en = "Stability: %s" },
	["hud.lowIncome"] = { ru = "(½ дохода: %s кл.)", en = "(½ income: %s cells)" },
	-- §15ц Ц4а окно «Стабильность»
	["stability.titleBig"] = { ru = "СТАБИЛЬНОСТЬ", en = "STABILITY" },
	["stability.subtitle"] = {
		ru = "Ниже %d — доход провинции вдвое меньше, ниже %d — восстание. Карта — в цветах стабильности.",
		en = "Below %d a province earns half, below %d it revolts. The map shows stability colours.",
	},
	["stability.summary"] = {
		ru = "Средняя: <b>%d</b>  ·  провинций: <b>%d</b>  ·  на грани восстания: <b>%d</b>  ·  с половинным доходом: <b>%d</b>",
		en = "Average: <b>%d</b>  ·  provinces: <b>%d</b>  ·  close to revolt: <b>%d</b>  ·  half income: <b>%d</b>",
	},
	["stability.tag.revolt"] = { ru = "ВОССТАНИЕ", en = "REVOLT" },
	-- §15я: окно стабильности.
	["stability.stat.avg"] = { ru = "средняя стабильность", en = "average stability" },
	["stability.stat.count"] = { ru = "ваших провинций", en = "your provinces" },
	["stability.stat.revolt"] = { ru = "на грани восстания", en = "close to revolt" },
	["stability.stat.low"] = { ru = "клеток с половинным доходом", en = "cells at half income" },
	["stability.up"] = {
		ru = "<b>▲ Поднимают:</b> город или укрепление в провинции, мир (+10 всем), технология «Порядок» (Y), железная дорога к столице.",
		en = "<b>▲ Raise it:</b> a city or fort in the province, peace (+10 to all), the Public order tech (Y), a railway to the capital.",
	},
	["stability.down"] = {
		ru = "<b>▼ Опускают:</b> даль от столицы, долгая война, свежий захват, метка «Предатель».",
		en = "<b>▼ Lower it:</b> distance from the capital, long wars, fresh conquest, the Traitor mark.",
	},
	["stability.listHead"] = {
		ru = "ПРОВИНЦИИ — от самой слабой",
		en = "PROVINCES — weakest first",
	},
	["stability.tag.low"] = { ru = "доход ×0.5", en = "income ×0.5" },
	["stability.tag.ok"] = { ru = "спокойно", en = "calm" },
	["stability.worst"] = { ru = "К самой слабой провинции", en = "To the weakest province" },
	["stability.hint"] = {
		ru = "Нажмите провинцию — камера к ней. Выше: мир, город или укрепление в провинции, технология «Порядок».",
		en = "Tap a province to move the camera. Higher: peace, a city or fort there, the Order technology.",
	},
	["stability.none"] = { ru = "Своих провинций пока нет.", en = "You have no provinces yet." },
	["stability.button"] = { ru = "Стабильность (N)", en = "Stability (N)" },
	["stability.buttonOn"] = { ru = "Стабильность (N) ✔", en = "Stability (N) ✔" },
	["event.revolt"] = { ru = "Восстание в провинции %s (%s)", en = "Revolt in province %s (%s)" },
	["reject.noProvince"] = { ru = "Нет своих провинций", en = "You have no provinces" },
	["dev.fogOn"] = { ru = "Туман: вкл", en = "Fog: on" },
	["dev.fogOff"] = { ru = "Туман: выкл", en = "Fog: off" },
	["dev.stabilityLow"] = { ru = "Стабильность %d", en = "Stability %d" },
	["dev.stabilityHigh"] = { ru = "Стабильность %d", en = "Stability %d" },
	["dev.revolt"] = { ru = "Восстание сейчас", en = "Revolt now" },
	["debug.fog"] = { ru = "Туман: %.1f мс", en = "Fog: %.1f ms" },
	-- Этап 7б-1: флот
	["building.Port"] = { ru = "Порт", en = "Port" },
	["building.Port.hint"] = {
		ru = "у моря: корабли и высадки",
		en = "on the coast: ships and landings",
	},
	["ship.Transport"] = { ru = "Транспорт", en = "Transport" },
	["ship.Destroyer"] = { ru = "Эсминец", en = "Destroyer" },
	["ship.Merchant"] = { ru = "Торговое судно", en = "Trade ship" },
	-- Кольцо действий (§15е).
	["ring.expand"] = { ru = "Расширяться", en = "Expand" },
	["ring.attack"] = { ru = "Атаковать", en = "Attack" },
	["ring.declare"] = { ru = "Объявить войну", en = "Declare war" },
	["ring.alliance"] = { ru = "Союз", en = "Alliance" },
	["ring.trade"] = { ru = "Торговля", en = "Trade" },
	["ring.intel"] = { ru = "Разведка", en = "Spy" },
	["ring.target"] = { ru = "Цель союзникам", en = "Mark target" },
	["ring.help"] = { ru = "Помогите", en = "Need help" },
	["ring.build"] = { ru = "Построить", en = "Build" },
	["ring.mark"] = { ru = "Метка", en = "Mark" },
	["res.peopleTip"] = {
		ru = "Люди прибывают быстрее всего около половины максимума (зелёная зона). Выше — рост замедляется: пора отправить излишек в атаку.",
		en = "People grow fastest around half of the maximum (green zone). Above it growth slows down: send the surplus to attack.",
	},
	-- Торговые суда (§15е).
	["event.tradeDelivered"] = { ru = "Торговое судно: +$%s (с %s)", en = "Trade ship: +$%s (with %s)" },
	["event.merchantLost"] = {
		ru = "Ваше торговое судно потопил %s",
		en = "%s sank your trade ship",
	},
	["event.merchantLoot"] = {
		ru = "Захвачен груз: +$%s (судно %s)",
		en = "Cargo seized: +$%s (%s's ship)",
	},
	["naval.title"] = { ru = "Порт", en = "Port" },
	["naval.land"] = { ru = "Высадка (свободных: %d)", en = "Landing (ready: %d)" },
	["dock.hire"] = { ru = "Нанять", en = "Hire" },
	["dock.price"] = { ru = "$%s · нефть %s", en = "$%s · oil %s" },
	-- §15я: окна порта и аэродрома — зачем каждый корабль и самолёт, как пользоваться.
	["dock.desc.Transport"] = {
		ru = "Везёт войска через море — для высадки",
		en = "Carries troops across the sea for landings",
	},
	["dock.desc.Destroyer"] = {
		ru = "Топит корабли врага, прикрывает берег и блокирует порты",
		en = "Sinks enemy ships, guards the coast, blockades ports",
	},
	["dock.desc.Fighter"] = {
		ru = "Сбивает чужие самолёты над точкой прикрытия",
		en = "Shoots down enemy planes over its cover point",
	},
	["dock.desc.Bomber"] = {
		ru = "Бомбит фронт и здания врага в налёте",
		en = "Bombs the enemy front and buildings in raids",
	},
	["naval.hint"] = {
		ru = "Высадка: нажмите берег — транспорты повезут долю войск (кнопки АТАКА). Эсминец: нажмите на него — «Патруль».",
		en = "Landing: tap a coast — transports carry a share of troops (ATTACK buttons). Destroyer: tap it to patrol.",
	},
	["air.hint"] = {
		ru = "Налёт: нажмите фронт или здание врага — полетят свободные бомбардировщики. Истребитель: нажмите на него — «Прикрытие».",
		en = "Raid: tap an enemy front or building — ready bombers fly. Fighter: tap it to set a cover point.",
	},
	["naval.status"] = {
		ru = "Транспортов %d · эсминцев %d · в очереди %d",
		en = "Transports %d · destroyers %d · queued %d",
	},
	["naval.blocked"] = { ru = "Порт заблокирован!", en = "Port is blockaded!" },
	["naval.pickCoast"] = {
		ru = "Высадка: нажмите берег (кнопки АТАКА внизу — сколько войск)",
		en = "Landing: tap a coast (the ATTACK buttons below set how many troops)",
	},
	["naval.pickSea"] = { ru = "Патруль: нажмите море", en = "Patrol: tap the sea" },
	["naval.cancel"] = { ru = "Отмена (Esc)", en = "Cancel (Esc)" },
	["event.shipBuilt"] = { ru = "Готов корабль: %s", en = "Ship ready: %s" },
	["event.boatLaunched"] = {
		ru = "Десант вышел в море — войска высадятся на том берегу",
		en = "Landing party at sea — troops will land on the far shore",
	},
	["reject.noCoast"] = {
		ru = "Нет своего берега у этого моря",
		en = "You have no coast on this sea",
	},
	["reject.tooManyBoats"] = {
		ru = "Все десантные корабли в море — дождитесь высадки",
		en = "All landing ships are at sea — wait for a landing",
	},
	["event.shipSunk"] = { ru = "%s: %s потоплен (%s)", en = "%s: %s sunk (%s)" },
	["event.shipSunkCargo"] = {
		ru = "%s: %s потоплен с войсками %s (%s)",
		en = "%s: %s sunk with %s troops (%s)",
	},
	["event.landed"] = { ru = "%s высаживается: %s", en = "%s lands: %s" },
	["event.landedOnYou"] = { ru = "%s высадилась на ваш берег!", en = "%s landed on your coast!" },
	["event.landedNeutral"] = { ru = "ничья земля", en = "neutral land" },
	["event.blockade"] = { ru = "Блокада порта: %s", en = "Port blockaded: %s" },
	["event.blockadeYou"] = { ru = "Ваш порт заблокирован!", en = "Your port is blockaded!" },
	["event.blockadeOff"] = { ru = "Блокада снята: %s", en = "Blockade lifted: %s" },
	["reject.needPort"] = { ru = "Нужен свой порт", en = "You need your own port" },
	["reject.needCoast"] = { ru = "Нужна провинция у моря", en = "You need a coastal province" },
	["reject.blockaded"] = { ru = "Порт заблокирован", en = "The port is blockaded" },
	["reject.maxShips"] = { ru = "Слишком много кораблей", en = "Too many ships" },
	["reject.noTransport"] = {
		ru = "Нет свободного транспорта в этом порту",
		en = "No free transport at this port",
	},
	["reject.notCoast"] = { ru = "Это не берег этого моря", en = "Not a coast of this sea" },
	["reject.noShip"] = { ru = "Корабля нет", en = "No such ship" },
	["reject.notDestroyer"] = { ru = "Патруль — только эсминцы", en = "Only destroyers patrol" },
	["reject.notSea"] = { ru = "Это не море этого корабля", en = "Not this ship's sea" },
	["hud.fleet"] = { ru = "Флот: %d трансп., %d эсм.", en = "Fleet: %d transp., %d destr." },
	["dev.navy"] = { ru = "Порт и флот", en = "Port and fleet" },
	["dev.giant"] = { ru = "Сверхдержава (земля)", en = "Superpower (land)" },
	["dev.trustAlly"] = {
		ru = "Союзник-доверие и враг за ним",
		en = "Trusted ally + enemy behind",
	},
	["dev.bridgeHit"] = { ru = "Разрушить свой мост", en = "Destroy own bridge" },
	["dev.botLanding"] = { ru = "Бот: десант на вас", en = "Bot: lands on you" },
	-- Этап 7б-2: авиация
	["building.Airfield"] = { ru = "Аэродром", en = "Airfield" },
	["building.Airfield.hint"] = {
		ru = "истребители и бомбардировщики; видит силу врага рядом",
		en = "fighters and bombers; sees enemy strength nearby",
	},
	["building.AirDefense"] = { ru = "ПВО", en = "Air defense" },
	["building.AirDefense.hint"] = {
		ru = "заряды: ловит налёты и ракеты рядом; ур. 3 — ракеты далеко",
		en = "charges: stops raids and missiles nearby; lv 3 — missiles far away",
	},
	["reject.needLongRange"] = {
		ru = "Нужна технология: ПВО ур. 3 открывает «Дальняя ПВО» (Y → Флот, ур. 3)",
		en = "Needs tech: AA lv 3 is unlocked by «Long-range AA» (Y → Fleet, lv 3)",
	},
	["plane.Fighter"] = { ru = "Истребитель", en = "Fighter" },
	["plane.Bomber"] = { ru = "Бомбардировщик", en = "Bomber" },
	["air.title"] = { ru = "Аэродром", en = "Airfield" },
	["air.raid"] = { ru = "Налёт (свободных: %d)", en = "Air raid (ready: %d)" },
	["air.status"] = {
		ru = "Истребителей %d · бомбардировщиков %d · в очереди %d",
		en = "Fighters %d · bombers %d · queued %d",
	},
	["air.disabled"] = { ru = "Аэродром выведен из строя!", en = "Airfield is knocked out!" },
	["air.pickTarget"] = {
		ru = "Налёт: нажмите линию фронта или здание врага",
		en = "Raid: tap an enemy front or building",
	},
	["air.pickCover"] = { ru = "Прикрытие: нажмите точку", en = "Cover: tap a point" },
	["event.planeBuilt"] = { ru = "Готов самолёт: %s", en = "Plane ready: %s" },
	["event.planeShot"] = { ru = "%s: %s сбит (%s)", en = "%s: %s shot down (%s)" },
	["event.raidOnYou"] = {
		ru = "Налёт %s! Потери %s, зданий выведено %d",
		en = "%s air raid! Lost %s, buildings hit %d",
	},
	["event.raid"] = {
		ru = "Налёт на %s: потери %s, зданий выведено %d",
		en = "Raid on %s: losses %s, buildings hit %d",
	},
	["reject.needAirfield"] = { ru = "Нужен свой аэродром", en = "You need your own airfield" },
	["reject.disabled"] = { ru = "Здание выведено из строя", en = "The building is knocked out" },
	["reject.maxAircraft"] = { ru = "Слишком много самолётов", en = "Too many planes" },
	["reject.outOfRange"] = {
		ru = "Слишком далеко от аэродрома",
		en = "Too far from your airfields",
	},
	["reject.noBomber"] = { ru = "Нет свободного бомбардировщика", en = "No free bomber" },
	["reject.noPlane"] = { ru = "Самолёта нет", en = "No such plane" },
	["reject.notFighter"] = {
		ru = "Прикрытие — только истребители",
		en = "Only fighters cover",
	},
	["hud.air"] = { ru = "Авиация: %d истр., %d бомб.", en = "Air: %d fight., %d bomb." },
	["dev.airForce"] = { ru = "Аэродром и авиация", en = "Airfield and planes" },
	["dev.botRaid"] = { ru = "Бот: налёт на вас", en = "Bot: air raid on you" },
	-- Технологии (§6.14, этап 7в-1)
	["tech.title"] = { ru = "Технологии", en = "Technologies" },
	["tech.button"] = { ru = "Технологии (Y)", en = "Tech (Y)" },
	["tech.branch.Army"] = { ru = "Войска", en = "Army" },
	["tech.branch.Economy"] = { ru = "Экономика", en = "Economy" },
	["tech.branch.Fleet"] = { ru = "Флот", en = "Fleet" },
	-- §15л ч.9
	["tech.titleBig"] = { ru = "ТЕХНОЛОГИИ", en = "TECHNOLOGY" },
	["tech.subtitle"] = {
		ru = "Три ветки по 4 уровня: изучайте по порядку, одно исследование за раз.",
		en = "Three branches of 4 levels: research in order, one at a time.",
	},
	["tech.branchLevel"] = { ru = "%s  %d/%d", en = "%s  %d/%d" },
	["tech.tagDone"] = { ru = "ИЗУЧЕНО", en = "DONE" },
	["tech.tagLocked"] = { ru = "ЗАКРЫТО", en = "LOCKED" },
	["tech.tagGoing"] = { ru = "ИДЁТ", en = "IN PROGRESS" }, -- §15я
	["tech.tagReady"] = { ru = "ДОСТУПНО", en = "AVAILABLE" },
	["tech.tagAfter"] = { ru = "ПОСЛЕ УР. %d", en = "AFTER LV %d" },
	["tech.Army.1"] = { ru = "Учебка", en = "Boot camp" },
	["tech.Army.2"] = { ru = "Снабжение", en = "Logistics" },
	["tech.Army.3"] = { ru = "Ракетная шахта", en = "Missile silo" },
	["tech.Army.4"] = { ru = "Тяжёлая броня", en = "Heavy armor" },
	["tech.Economy.1"] = { ru = "Налоги", en = "Taxes" },
	["tech.Economy.2"] = { ru = "Нефтедобыча", en = "Oil drilling" },
	["tech.Economy.3"] = { ru = "Торговые пути", en = "Trade routes" },
	["tech.Economy.4"] = { ru = "Порядок", en = "Public order" },
	["tech.Fleet.1"] = { ru = "Верфи", en = "Shipyards" },
	["tech.Fleet.2"] = { ru = "Авиация", en = "Aviation" },
	["tech.Fleet.3"] = { ru = "Дальняя ПВО", en = "Long-range AA" },
	["tech.Fleet.4"] = { ru = "Сеть ПВО", en = "Air defense grid" },
	["tech.desc.Army.1"] = { ru = "Новые юниты — сразу 1⭐", en = "New units start at 1⭐" },
	["tech.desc.Army.2"] = { ru = "Снабжение дальше ×%s", en = "Supply range ×%s" },
	["tech.desc.Army.3"] = { ru = "Открывает ракетную шахту", en = "Unlocks the missile silo" },
	["tech.desc.Army.4"] = { ru = "Танки в обороне ×%s", en = "Tanks on defense ×%s" },
	["tech.desc.Economy.1"] = { ru = "Доход +%d%%", en = "Income +%d%%" },
	["tech.desc.Economy.2"] = { ru = "Нефть +%d%%", en = "Oil +%d%%" },
	["tech.desc.Economy.3"] = { ru = "Торговля ×%s", en = "Trade ×%s" },
	["tech.desc.Economy.4"] = { ru = "Стабильность +%d", en = "Stability +%d" },
	["tech.desc.Fleet.1"] = { ru = "Корабли −%d%% цены", en = "Ships −%d%% cost" },
	["tech.desc.Fleet.2"] = { ru = "Открывает «Аэродром»", en = "Unlocks Airfield" },
	["tech.desc.Fleet.3"] = {
		ru = "ПВО ур. 3: ракеты и боеголовки сбивает далеко",
		en = "AA lv 3: shoots down missiles and warheads far away",
	},
	["tech.desc.Fleet.4"] = {
		ru = "+1 заряд каждой батарее ПВО",
		en = "+1 charge for every AA battery",
	},
	["tech.locked"] = { ru = "Закрыто", en = "Locked" },
	["tech.done"] = { ru = "Изучено", en = "Done" },
	["tech.cost"] = { ru = "$%s · %d с", en = "$%s · %d s" },
	["tech.progress"] = { ru = "%s: %d с", en = "%s: %d s" },
	["tech.idle"] = { ru = "Ничего не изучается", en = "Nothing is being researched" },
	["build.needTech"] = { ru = "Нужна технология «%s» (Y)", en = "Needs tech “%s” (Y)" },
	["event.researched"] = { ru = "Изучено: %s", en = "Researched: %s" },
	["reject.researching"] = { ru = "Уже идёт исследование", en = "Research already in progress" },
	["reject.techMaxed"] = { ru = "Ветка изучена", en = "Branch complete" },
	["reject.techLocked"] = { ru = "Закрыто", en = "Locked" },
	["reject.needTech"] = { ru = "Нужна технология", en = "Technology required" },
	["reject.noResearch"] = { ru = "Ничего не изучается", en = "Nothing is being researched" },
	["dev.researchAll"] = { ru = "Изучить все технологии", en = "Research all tech" },
	["dev.finishResearch"] = { ru = "Закончить исследование", en = "Finish research" },
	-- Генералы (§6.15, этап 7в-2)
	["commander.title"] = { ru = "Генерал", en = "Commander" },
	["commander.pick"] = {
		ru = "Выберите генерала (до начала игры)",
		en = "Choose a commander (before the game)",
	},
	["commander.chosen"] = { ru = "Выбран", en = "Chosen" },
	["commander.label"] = { ru = "Генерал: %s", en = "Commander: %s" },
	["commander.Marshal"] = { ru = "Маршал", en = "Marshal" },
	["commander.Admiral"] = { ru = "Адмирал", en = "Admiral" },
	["commander.Scout"] = { ru = "Разведчик", en = "Scout" },
	["commander.Engineer"] = { ru = "Инженер", en = "Engineer" },
	["commander.passive.Marshal"] = { ru = "Танки −%d%%", en = "Tanks −%d%%" },
	["commander.passive.Admiral"] = {
		ru = "Корабли −%d%%, обзор портов +%d",
		en = "Ships −%d%%, port vision +%d",
	},
	["commander.passive.Scout"] = {
		ru = "Сила соседей видна всегда",
		en = "Neighbours' power always visible",
	},
	["commander.passive.Engineer"] = { ru = "Здания −%d%%", en = "Buildings −%d%%" },
	["ability.Airstrike"] = { ru = "Авиаудар", en = "Airstrike" },
	["ability.Surge"] = { ru = "Прорыв", en = "Breakthrough" },
	["ability.SeaLanding"] = { ru = "Морской десант", en = "Sea landing" },
	["ability.Blockade"] = { ru = "Блокада", en = "Blockade" },
	["ability.Reveal"] = { ru = "Радарная вспышка", en = "Radar flash" },
	["ability.Propaganda"] = { ru = "Пропаганда", en = "Propaganda" },
	["ability.Fortify"] = { ru = "Укрепрайон", en = "Stronghold" },
	["ability.Airdrop"] = { ru = "Воздушный десант", en = "Airdrop" },
	["ability.desc.Airstrike"] = {
		ru = "Фронты врага в круге −25%%, оборона −30%%",
		en = "Enemy fronts in circle −25%%, defense −30%%",
	},
	["ability.desc.Surge"] = { ru = "Свои фронты ×1.5 на 15 с", en = "Your fronts ×1.5 for 15 s" },
	["ability.desc.SeaLanding"] = {
		ru = "Плацдарм на чужом берегу без кораблей",
		en = "Beachhead on a foreign coast, no ships",
	},
	["ability.desc.Blockade"] = {
		ru = "Порты врага в круге отключены 30 с",
		en = "Enemy ports in circle off for 30 s",
	},
	["ability.desc.Reveal"] = {
		ru = "20 с видна сила всех держав и фронтов",
		en = "All nations' power and fronts visible for 20 s",
	},
	["ability.desc.Propaganda"] = {
		ru = "Стабильность врага в круге −30",
		en = "Enemy stability in circle −30",
	},
	["ability.desc.Fortify"] = {
		ru = "Своя провинция: оборона ×1.7 на 30 с",
		en = "Own province: defense ×1.7 for 30 s",
	},
	["ability.desc.Airdrop"] = {
		ru = "До 20%% пехоты — плацдарм где угодно",
		en = "Up to 20%% infantry — beachhead anywhere",
	},
	["ability.ready"] = { ru = "%s — %s", en = "%s — %s" },
	["ability.cooldown"] = { ru = "%s — %d с", en = "%s — %d s" },
	["ability.target"] = {
		ru = "%s: нажмите цель на карте (Esc — отмена)",
		en = "%s: tap a target on the map (Esc — cancel)",
	},
	["ability.active"] = { ru = "%s: ещё %d с", en = "%s: %d s left" },
	["event.ability"] = { ru = "%s: «%s»", en = "%s: “%s”" },
	["event.abilityOnYou"] = { ru = "%s: «%s» по вам!", en = "%s: “%s” on you!" },
	["reject.cooldown"] = { ru = "Способность ещё не готова", en = "Ability is not ready yet" },
	["reject.noEnemy"] = {
		ru = "Рядом нет врага (нужна война)",
		en = "No enemy there (war needed)",
	},
	-- Случайные события и ракеты (§6.16, §6.9, этап 7г)
	["building.MissileSilo"] = { ru = "Ракетная шахта", en = "Missile silo" },
	["building.MissileSilo.hint"] = { ru = "ракетный удар (R)", en = "missile strike (R)" },
	["world.OilRush"] = {
		ru = "Нефтяная лихорадка: новое поле — %s",
		en = "Oil rush: new field — %s",
	},
	["world.Storm"] = {
		ru = "Шторм на море: корабли стоят 40 с",
		en = "Storm at sea: ships hold for 40 s",
	},
	["world.Harvest"] = {
		ru = "Урожай: прирост людей +20%% на 60 с",
		en = "Harvest: +20%% population growth for 60 s",
	},
	["world.Mercenaries"] = { ru = "Наёмники: аукцион 20 с!", en = "Mercenaries: 20 s auction!" },
	["world.Revolt"] = { ru = "Восстание у лидера: %s", en = "Revolt against the leader: %s" },
	["world.Defectors"] = { ru = "Перебежчики идут к %s", en = "Defectors join %s" },
	["world.mercsWon"] = { ru = "Наёмники ушли к %s за $%s", en = "Mercenaries hired by %s for $%s" },
	["world.mercsNone"] = { ru = "Наёмников никто не нанял", en = "Nobody hired the mercenaries" },
	["auction.title"] = {
		ru = "Наёмники: %d войск 2⭐ — %d с",
		en = "Mercenaries: %d troops 2⭐ — %d s",
	},
	["auction.top"] = { ru = "Ставка: $%s (%s)", en = "Top bid: $%s (%s)" },
	["auction.none"] = { ru = "Ставок нет", en = "No bids yet" },
	["auction.bid"] = { ru = "Ставка $%s", en = "Bid $%s" },
	["missile.button"] = { ru = "R Ракета — %s", en = "R Missile — %s" },
	["missile.ready"] = { ru = "готова", en = "ready" },
	["missile.cooldown"] = { ru = "%d с", en = "%d s" },
	["missile.target"] = {
		ru = "Ракета: нажмите цель — землю врага (Esc — отмена)",
		en = "Missile: tap an enemy target (Esc — cancel)",
	},
	-- §15ж: боеголовки и ядерные удары.
	["missile.targetWarhead"] = {
		ru = "%s: нажмите цель — землю врага (R — сменить боеголовку, Esc — отмена)",
		en = "%s: tap an enemy target (R — change warhead, Esc — cancel)",
	},
	["missile.targetNuke"] = {
		ru = "☢ %s ($%s, нефть %s): нажмите цель (R — сменить, Esc — отмена)",
		en = "☢ %s ($%s, oil %s): tap a target (R — change, Esc — cancel)",
	},
	["warhead.missile"] = { ru = "Ракета", en = "Missile" },
	["warhead.atom"] = { ru = "Атомная бомба", en = "Atom bomb" },
	["warhead.hydrogen"] = { ru = "Водородная бомба", en = "Hydrogen bomb" },
	["event.nukeLaunched"] = { ru = "☢ %s: %s → %s (%d с)", en = "☢ %s: %s → %s (%d s)" },
	["event.nukeOnYou"] = {
		ru = "☢ %s летит на вас (%s)! Батареи ПВО: нужно %d заряда",
		en = "☢ %s incoming from %s! AA needs %d charges",
	},
	["event.nukeHit"] = {
		ru = "☢ %s: %s ударил по %s — %s клеток",
		en = "☢ %s: %s hit %s — %s cells",
	},
	["ring.emoji"] = { ru = "Эмодзи", en = "Emoji" },
	-- §15х ч.4: удары под рукой — кольцо по врагу и панель «УДАРЫ»
	-- §15х ч.4б «Карта угроз»
	["dock.threat"] = { ru = "Угрозы", en = "Threats" },
	["threat.title"] = { ru = "КАРТА УГРОЗ", en = "THREAT MAP" },
	["threat.legend.myAA"] = { ru = "ваша ПВО", en = "your AA" },
	["threat.legend.myAALong"] = { ru = "ваша дальняя ПВО", en = "your long-range AA" },
	["threat.legend.enemyAA"] = { ru = "ПВО врага", en = "enemy AA" },
	["threat.legend.enemyAALong"] = { ru = "дальняя ПВО врага", en = "enemy long-range AA" },
	["threat.legend.enemyAir"] = { ru = "куда летает авиация врага", en = "enemy air range" },
	["threat.legend.hole"] = { ru = "дыра: ракета дойдёт", en = "hole: a missile gets through" },
	["threat.stats"] = {
		ru = "Шахт у врага: %d (ракеты — по всей карте) · аэродромов: %d · ПВО: %d\n"
			.. '<font color="#%s">Под защитой от ракет: %d из %d ваших городов и зданий</font>',
		en = "Enemy silos: %d (missiles reach anywhere) · airfields: %d · AA: %d\n"
			.. '<font color="#%s">Protected from missiles: %d of %d of your cities and buildings</font>',
	},
	["threat.showHole"] = { ru = "Показать дыру", en = "Show a hole" },
	-- §15ч Ч5б: режим карты «Логистика»
	["dock.logistics"] = { ru = "Логистика", en = "Logistics" },
	["logistics.title"] = { ru = "ЛОГИСТИКА", en = "LOGISTICS" },
	["logistics.legend.main"] = { ru = "дорога до столицы", en = "rail to the capital" },
	["logistics.legend.other"] = { ru = "оторванная дорога", en = "cut-off rail" },
	["logistics.legend.on"] = { ru = "станция в сети", en = "station on the network" },
	["logistics.legend.off"] = { ru = "станция без дороги", en = "station without a rail" },
	["logistics.legend.water"] = { ru = "водный путь", en = "waterway" },
	["logistics.legend.broken"] = { ru = "обрыв, разрушенный мост", en = "cut, destroyed bridge" },
	["logistics.stats"] = {
		ru = '<font color="#%s">Станций в сети: %d из %d</font>\n'
			.. "Водных путей: %d · морских линий: %d · стыков с союзниками: %d · мостов разрушено: %d · поездов в пути: %d",
		en = '<font color="#%s">Stations on the network: %d of %d</font>\n'
			.. "Waterways: %d · sea lines: %d · ally junctions: %d · bridges destroyed: %d · trains en route: %d",
	},
	["logistics.showOffline"] = {
		ru = "Показать станцию без дороги",
		en = "Show a station without a rail",
	},
	["logistics.close"] = { ru = "Закрыть (I)", en = "Close (I)" },
	["threat.close"] = { ru = "Закрыть (L)", en = "Close (L)" },
	["ring.missile"] = { ru = "Ракета", en = "Missile" },
	["ring.raid"] = { ru = "Налёт", en = "Air raid" },
	["ring.ability"] = { ru = "Удар генерала", en = "Commander strike" },
	["strikes.title"] = { ru = "УДАРЫ", en = "STRIKES" },
	["strikes.commander"] = { ru = "генерал: %s", en = "commander: %s" },
	["strikes.ready"] = { ru = "ГОТОВО", en = "READY" },
	["strikes.desc.missile"] = {
		ru = "Ракета из шахты по любой точке карты: здания в круге −1 ур., фронты слабее. Сбивает ПВО врага.",
		en = "Silo missile anywhere on the map: buildings in the circle −1 lv, fronts weaker. Enemy AA stops it.",
	},
	["strikes.desc.raid"] = {
		ru = "Бомбардировщик летит к цели: бьёт фронт, гарнизон у линии, здание −1 ур. Бомбу сбивает ПВО, самолёт — истребители.",
		en = "A bomber flies to the target: hits the front, troops near the line, a building −1 lv. AA stops the bomb, fighters the plane.",
	},
	["strikes.raidRow"] = { ru = "Налёт — %s", en = "Air raid — %s" },
	["strikes.raidReady"] = { ru = "готов (%d)", en = "ready (%d)" },
	["strikes.hint"] = {
		ru = "ПКМ по врагу (долгое касание) — все удары по нему",
		en = "Right-click an enemy (long press) — all strikes on it",
	},
	["strikeHow.notAtWar"] = {
		ru = "Удары — только по врагу в войне. ПКМ по соседу → «Объявить войну», потом дождитесь конца мобилизации.",
		en = "Strikes only hit an enemy at war. Right-click a neighbour → «Declare war», then wait for mobilization to end.",
	},
	["strikeHow.cooldown"] = { ru = "Перезарядка: ещё %d с.", en = "Reloading: %d s left." },
	["strikeHow.missile.needTech"] = {
		ru = "Ракета: изучите «Ракетная шахта» (технологии Y → Войска, ур. 3), потом постройте шахту (клавиша 0).",
		en = "Missile: research «Missile silo» (tech Y → Army, lv 3), then build a silo (key 0).",
	},
	["strikeHow.missile.needSilo"] = {
		ru = "Ракета: постройте ракетную шахту (клавиша 0) — ракеты долетают по всей карте.",
		en = "Missile: build a missile silo (key 0) — missiles reach anywhere on the map.",
	},
	["strikeHow.raid.needAirfieldTech"] = {
		ru = "Налёт: изучите «Авиация» (технологии Y → Флот, ур. 2), постройте аэродром (клавиша 8) и наймите бомбардировщик.",
		en = "Air raid: research «Aviation» (tech Y → Fleet, lv 2), build an airfield (key 8) and hire a bomber.",
	},
	["strikeHow.raid.needAirfield"] = {
		ru = "Налёт: постройте аэродром (клавиша 8), нажмите на него и наймите бомбардировщик.",
		en = "Air raid: build an airfield (key 8), tap it and hire a bomber.",
	},
	["strikeHow.raid.needBomber"] = {
		ru = "Налёт: нажмите на свой аэродром и наймите бомбардировщик.",
		en = "Air raid: tap your airfield and hire a bomber.",
	},
	["strikeHow.raid.bombersBusy"] = {
		ru = "Все бомбардировщики в полёте — дождитесь, пока вернутся на аэродром.",
		en = "All bombers are flying — wait until they return to base.",
	},
	["strikeHow.raid.outOfRange"] = {
		ru = "Цель дальше, чем летают ваши самолёты (круг вокруг аэродрома) — постройте аэродром ближе к фронту.",
		en = "The target is beyond your planes' range (circle around an airfield) — build an airfield closer to the front.",
	},
	["strikeHow.ability.noAbility"] = {
		ru = "У вашего генерала нет удара по врагу — другого генерала можно выбрать в Арсенале (до матча).",
		en = "Your commander has no strike on enemies — pick another commander in the Arsenal (before the match).",
	},
	["strikeShort.cooldown"] = { ru = "перезарядка", en = "reloading" },
	["strikeShort.ok"] = { ru = "готово", en = "ready" },
	["strikeShort.notAtWar"] = { ru = "нет войны", en = "no war" },
	["strikeShort.needTech"] = { ru = "нужна технология", en = "needs tech" },
	["strikeShort.needSilo"] = { ru = "нужна шахта", en = "needs a silo" },
	["strikeShort.needAirfieldTech"] = { ru = "нужна технология", en = "needs tech" },
	["strikeShort.needAirfield"] = { ru = "нужен аэродром", en = "needs an airfield" },
	["strikeShort.needBomber"] = { ru = "нет бомбардировщиков", en = "no bombers" },
	["strikeShort.bombersBusy"] = { ru = "все в полёте", en = "all flying" },
	["strikeShort.outOfRange"] = { ru = "далеко", en = "too far" },
	["strikeShort.noAbility"] = { ru = "нет", en = "none" },
	-- Экран лобби и «Как играть» (§15и).
	["lobby.title"] = { ru = "WORLD CONQUER", en = "WORLD CONQUER" }, -- §15л ч.5: название с логотипа
	["lobby.subtitle"] = {
		ru = "Захватите больше суши, чем соседи, — союзом, торговлей или войной",
		en = "Hold more land than your neighbours — by alliance, trade or war",
	},
	["lobby.next"] = { ru = "СЛЕДУЮЩИЙ МАТЧ", en = "NEXT MATCH" },
	-- §15ф Ф1: «Ожидание игроков»
	["lobby.waiting"] = { ru = "Ожидание игроков", en = "Waiting for players" },
	["lobby.seats"] = {
		ru = "Игроков: %d из %d — остальные места займут боты",
		en = "Players: %d of %d — bots take the rest",
	},
	["lobby.waitingMore"] = { ru = "ЖДЁМ ЕЩЁ ИГРОКОВ…", en = "WAITING FOR MORE PLAYERS…" },
	["lobby.startsIn"] = { ru = "СТАРТ ЧЕРЕЗ %d С", en = "STARTING IN %dS" },
	["lobby.difficulty"] = { ru = "Сложность ботов:", en = "Bot difficulty:" },
	["lobby.leave"] = { ru = "Выйти", en = "Leave" },
	["lobby.info"] = { ru = "Режим: %s  ·  игроков %d из %d", en = "Mode: %s  ·  players %d of %d" },
	["lobby.players"] = { ru = "В лобби:", en = "In lobby:" },
	-- §15л ч.5 верхняя панель матча
	["hud.matchTime"] = { ru = "ВРЕМЯ МАТЧА", en = "MATCH TIME" },
	["hud.incoming"] = { ru = "НА ВАС НАПАДАЮТ", en = "UNDER ATTACK" },
	-- §15ф Ф2: панель «АТАКИ» справа и фишки атак над полосой.
	["attacks.title"] = { ru = "АТАКИ", en = "ATTACKS" },
	["attacks.countOut"] = { ru = "ваших %d", en = "yours %d" }, -- §15ш Ш2: «на вас N» — отдельно, крупнее
	["attacks.countIn"] = { ru = "на вас %d", en = "on you %d" },
	["attacks.legend.hidden"] = { ru = "? — сила скрыта (туман)", en = "? — strength hidden (fog)" },
	["attacks.legend.recall"] = { ru = "← — отозвать", en = "← — recall" },
	["attacks.legend.focus"] = { ru = "◆ — к фронту", en = "◆ — go to front" },
	["alarm.noTroops"] = {
		ru = "НА ВАС АТАКУЮТ (%d) — НЕТ ВОЙСК!",
		en = "UNDER ATTACK (%d) — NO TROOPS!",
	},
	["alarm.losing"] = {
		ru = "ФРОНТ ПРОСЕДАЕТ: ВРАГ СИЛЬНЕЕ ВДВОЕ (%d)",
		en = "FRONT COLLAPSING: ENEMY TWICE AS STRONG (%d)",
	},
	["alarm.hintLosing"] = {
		ru = "Наймите войска — гарнизон сам держит оборону на всех границах.",
		en = "Hire troops — the garrison defends every border by itself.",
	},
	["alarm.hint"] = {
		ru = "Наймите войска — без них фронт не устоит.",
		en = "Hire troops — without them the front will fall.",
	},
	["attacks.more"] = { ru = "ещё %d", en = "%d more" },
	["hud.timeOf"] = { ru = "из %d:%02d", en = "of %d:%02d" },
	-- §15ь Л10: сверху — условие победы (доля суши блока: союзники и вассалы наполовину — §15о)
	["hud.winHead"] = { ru = "ПОБЕДА", en = "VICTORY" },
	["hud.winLand"] = { ru = "%d%% суши", en = "%d%% of land" },
	["hud.winTeam"] = { ru = "%d%% суши командой", en = "%d%% of land as a team" },
	["hud.place"] = { ru = "#%d · %.1f%%", en = "#%d · %.1f%%" },
	-- §15к подсказка при наведении на карту
	["tip.neutral"] = { ru = "Ничья земля", en = "Unclaimed land" },
	-- §15х ч.8: держава под курсором и котлы на карте.
	["tip.power"] = { ru = "Сила %s", en = "Strength %s" },
	["tip.land"] = { ru = "суша %.1f%%", en = "land %.1f%%" },
	["tip.rel.you"] = { ru = "это вы", en = "you" },
	["tip.rel.war"] = { ru = "война", en = "at war" },
	["tip.rel.mobilizing"] = { ru = "мобилизация", en = "mobilizing" },
	["tip.rel.ally"] = { ru = "союз", en = "ally" },
	["tip.rel.trust"] = { ru = "полное доверие", en = "full trust" },
	["tip.rel.peace"] = { ru = "мир", en = "peace" },
	["pocket.label"] = { ru = "КОТЁЛ", en = "POCKET" },
	["pocket.labelLeft"] = { ru = "КОТЁЛ · %d с", en = "POCKET · %d s" },
	["pocket.mine"] = { ru = "ВЫ В КОТЛЕ", en = "YOU ARE ENCIRCLED" },
	["pocket.mineLeft"] = { ru = "ВЫ В КОТЛЕ · %d с", en = "ENCIRCLED · %d s" },
	["tip.yours"] = { ru = "Ваша земля", en = "Your land" },
	["tip.expand"] = { ru = "Клик: расширение с %s людьми", en = "Click: expand with %s people" },
	-- §15ъ Выжженная земля (авиаудар).
	-- §15ъ Приглашение друзей в свой матч.
	["invite.friends"] = { ru = "Пригласить друзей", en = "Invite friends" },
	["invite.prompt"] = { ru = "Заходи ко мне в матч!", en = "Join my match!" },
	["tip.scorchAim"] = {
		ru = "Авиаудар выжжет %d клеток врага: %d с занять их сможете только вы",
		en = "The airstrike will scorch %d enemy cells: only you can claim them for %d s",
	},
	["tip.scorchNone"] = {
		ru = "Земли врага для выжигания здесь нет — только урон фронтам",
		en = "No enemy land to scorch here — front damage only",
	},
	["tip.scorchMine"] = {
		ru = "Выжжено вами: занимайте — враг не может ещё %d с",
		en = "Scorched by you: claim it — the enemy can't for %d s",
	},
	["tip.scorchOther"] = {
		ru = "Выжжено (%s): занять нельзя ещё %d с",
		en = "Scorched (%s): can't be claimed for %d s",
	},
	-- §15ъ: ничейный город — только войсками (гарнизон Combat.NeutralCityGarrison).
	["tip.cityTake"] = {
		ru = "Город: войска (%s силы) возьмут его, гарнизон %s",
		en = "City: your troops (%s strength) will take it, garrison %s",
	},
	["tip.cityNeedArmy"] = {
		ru = "Город люди не берут: нужно ≥%s силы войск в атаке (сейчас %s) — найми войска или подними %%",
		en = "People can't take a city: need ≥%s troop strength in the attack (now %s) — hire troops or raise %%",
	},
	["tip.attack"] = { ru = "Клик: атака (идёт война)", en = "Click: attack (at war)" },
	["tip.declare"] = { ru = "Клик: объявить войну", en = "Click: declare war" },
	["tip.mobilizing"] = { ru = "Мобилизация — бои скоро", en = "Mobilizing — fighting soon" },
	["tip.boat"] = { ru = "Клик: десант на корабле", en = "Click: send a landing ship" },
	-- §15к плашка игрока и флаг в лобби
	["lobby.level"] = { ru = "Уровень %d", en = "Level %d" },
	["lobby.editFlag"] = { ru = "Изменить флаг", en = "Edit flag" },
	["lobby.closeFlag"] = { ru = "Закрыть", en = "Close" },
	["lobby.flagPart"] = { ru = "🔒 в гардеробе за %d 🏅", en = "🔒 in wardrobe for %d 🏅" },
	["lobby.flagLocked"] = {
		ru = "Есть закрытые части — выберите открытые или купите их в гардеробе (K)",
		en = "Some parts are locked — pick unlocked ones or buy them in the wardrobe (K)",
	},
	["help.title"] = { ru = "Как играть", en = "How to play" },
	-- §15ё Ё8: заголовок окна — заглавными, как у остальных окон.
	["help.titleBig"] = { ru = "КАК ИГРАТЬ", en = "HOW TO PLAY" },
	["help.start"] = {
		ru = "<b>Старт.</b> Нажмите на сушу, где начнёте: там появится столица.",
		en = "<b>Start.</b> Tap the land where you begin: your capital appears there.",
	},
	["help.expand"] = {
		ru = "<b>Расширение.</b> Нажмите на ничью землю — люди идут туда. Людей больше всего прибывает около половины максимума.",
		en = "<b>Expand.</b> Tap empty land — your people move in. People grow fastest around half of the maximum.",
	},
	["help.war"] = {
		ru = "<b>Война.</b> Правая кнопка (или долгое нажатие) по соседу → «Объявить войну». Через 5 с — бой: нажмите на врага, доля людей — кнопки АТАКИ внизу. Найм — Z/X/C/V.",
		en = "<b>War.</b> Right-click (or long-press) a neighbour → “Declare war”. Fighting starts in 5 s: tap the enemy, the ATTACK buttons below set the share of people. Hire — Z/X/C/V.",
	},
	["help.build"] = {
		ru = "<b>Стройка (1–0).</b> Завод — деньги, Казармы — войска, Жилой квартал — люди, Порт — торговые суда, ПВО — защита от ударов.",
		en = "<b>Build (1–0).</b> Factory — money, Barracks — troops, Housing — people, Port — trade ships, AA — strike defence.",
	},
	["help.goal"] = {
		ru = "<b>Цель.</b> 60% суши (в «Командах» — 70%) или больше всех к концу лимита времени.",
		en = "<b>Goal.</b> 60% of the land (70% in Teams) or the most land when time runs out.",
	},
	["help.doom"] = {
		ru = "<b>Часы судного дня.</b> С 14-й минуты растёт обязательная доля суши: кто ниже — распадается через 30 с.",
		en = "<b>Doomsday clock.</b> From minute 14 the required land share rises: anyone below collapses in 30 s.",
	},
	-- §15ц Ц4б «Как играть» по группам
	["help.subtitle"] = {
		ru = "Начало — первые минуты матча; дальше три группы механик: Война, Держава, Мир.",
		en = "Start — the first minutes; then three groups of mechanics: War, Nation, World.",
	},
	["help.tab.start"] = { ru = "НАЧАЛО", en = "START" },
	["help.strikes"] = {
		ru = "<b>Удары.</b> Панель «УДАРЫ» слева: Q/E — способности генерала, R — ракета (нужна шахта и война), налёт — с аэродрома. Защита — ПВО.",
		en = "<b>Strikes.</b> The STRIKES panel on the left: Q/E — commander abilities, R — missile (needs a silo and a war), raids — from an airfield. Defence — air defence.",
	},
	["help.navy"] = {
		ru = "<b>Флот и авиация.</b> Нажмите на врага за морем — десант поплывёт с вашего берега. Порт — эсминцы, аэродром — истребители и бомбардировщики.",
		en = "<b>Navy & air.</b> Tap an enemy across the sea — a landing sails from your coast. Port — destroyers, airfield — fighters and bombers.",
	},
	["help.stability"] = {
		ru = "<b>Стабильность (N).</b> Ниже 30 — провинция даёт вдвое меньше, ниже 15 — восстаёт. Выше: мир, город или укрепление в провинции.",
		en = "<b>Stability (N).</b> Below 30 a province earns half, below 15 it revolts. Higher: peace, a city or fort in the province.",
	},
	["help.tech"] = {
		ru = "<b>Технологии (Y).</b> Три ветки: войска, экономика, флот. Открывают здания и уровни, дают доход и силу.",
		en = "<b>Technology (Y).</b> Three branches: army, economy, fleet. They unlock buildings and levels, add income and strength.",
	},
	["help.diplo"] = {
		ru = "<b>Дипломатия (T).</b> Пакт — нельзя напасть, союз — общее снабжение, полное доверие — удар через землю союзника.",
		en = "<b>Diplomacy (T).</b> A pact forbids attacks, an alliance shares supply, full trust lets you strike through an ally's land.",
	},
	["help.council"] = {
		ru = "<b>Совет держав.</b> Время от времени все голосуют за одно правило на несколько минут: перемирие, санкции, помощь слабым.",
		en = "<b>Council of Nations.</b> Now and then everyone votes for one rule for a few minutes: truce, sanctions, aid to the weak.",
	},
	["help.trade"] = {
		ru = "<b>Торговля.</b> Порты отправляют торговые суда — это доход; торговые соглашения и эмбарго — в Дипломатии.",
		en = "<b>Trade.</b> Ports send trade ships — that is income; trade deals and embargoes are in Diplomacy.",
	},
	["help.keys.start"] = {
		ru = "Space — к столице · колесо мыши или «+» «−» — масштаб · H — эта подсказка · P — пауза (одному)",
		en = "Space — to capital · mouse wheel or «+» «−» — zoom · H — this help · P — pause (solo)",
	},
	["help.keys.war"] = {
		ru = "Z X C V — найм · Q E — способности · R — ракеты · L — карта угроз",
		en = "Z X C V — hire · Q E — abilities · R — missiles · L — threat map",
	},
	["help.keys.nation"] = {
		ru = "1–0 — стройка · Y — технологии · N — стабильность",
		en = "1–0 — build · Y — technology · N — stability",
	},
	["help.keys.peace"] = {
		ru = "T — дипломатия · F — Совет держав · G — метки на карте · Tab — меню",
		en = "T — diplomacy · F — Council · G — map pings · Tab — menu",
	},
	["help.toHandbook"] = { ru = "Справочник: %s", en = "Handbook: %s" },
	["help.close"] = { ru = "Понятно!", en = "Got it!" },
	-- §15х ч.5 Справочник механик (Shared.Handbook, UI/HandbookPanel): «Что это · Как запустить · Чем защититься».
	["handbook.open"] = { ru = "Справочник механик", en = "Mechanics handbook" },
	["handbook.title"] = { ru = "СПРАВОЧНИК МЕХАНИК", en = "MECHANICS HANDBOOK" },
	["handbook.subtitle"] = {
		ru = "Каждая механика: что это, как запустить и чем от неё защититься",
		en = "Every mechanic: what it is, how to use it and how to defend against it",
	},
	-- §15ц Ц4б: три группы — вкладки, внутри — разделы.
	["handbook.tab.war"] = { ru = "ВОЙНА", en = "WAR" },
	["handbook.tab.nation"] = { ru = "ДЕРЖАВА", en = "NATION" },
	["handbook.tab.peace"] = { ru = "МИР", en = "WORLD" },
	["handbook.section.strikes"] = { ru = "Удары и защита", en = "Strikes & defence" },
	["handbook.section.army"] = { ru = "Войска и фронт", en = "Troops & front" },
	["handbook.section.build"] = { ru = "Стройка и экономика", en = "Building & economy" },
	["handbook.section.logistics"] = { ru = "Логистика", en = "Logistics" },
	["handbook.section.air"] = { ru = "Флот и авиация", en = "Navy & air" },
	["handbook.section.order"] = { ru = "Стабильность и победа", en = "Stability & victory" },
	["handbook.section.diplo"] = { ru = "Дипломатия", en = "Diplomacy" },
	["handbook.section.world"] = { ru = "Торговля и события", en = "Trade & events" },
	["handbook.what"] = { ru = "Что это", en = "What it is" },
	["handbook.how"] = { ru = "Как запустить", en = "How to use" },
	["handbook.defense"] = { ru = "Чем защититься", en = "How to defend" },
	["handbook.hinder"] = { ru = "Как помешать", en = "How to counter" },
	-- Удары и защита
	["handbook.missile.name"] = { ru = "Ракета", en = "Missile" },
	["handbook.missile.what"] = {
		ru = "Удар шахты по кругу на земле врага: здания в круге теряют уровень, фронты слабеют. До удара все видят дугу полёта и красный круг с отсчётом.",
		en = "A silo strike on an enemy area: buildings in the circle lose a level, fronts weaken. Before impact everyone sees the arc and a red countdown circle.",
	},
	["handbook.missile.how"] = {
		ru = "Технология «Ракетная шахта» (Y) → постройте шахту → R или ПКМ по врагу → «Ракета» → нажмите цель. Только по врагу в войне, есть перезарядка.",
		en = "Research “Missile silo” (Y) → build a silo → R or right-click an enemy → “Missile” → tap the target. Enemies at war only, has a cooldown.",
	},
	["handbook.missile.defense"] = {
		ru = "1 заряд ПВО, чей круг накрывает цель, сбивает ракету; ПВО ур. 3 ловит её и в дальнем круге. Прицел заранее пишет «собьют» или «дойдёт».",
		en = "One charge of AA covering the target shoots it down; level 3 AA also catches it in the long-range circle. The aim hint says “shot down” or “gets through”.",
	},
	["handbook.nukes.name"] = {
		ru = "Атомная и водородная бомбы",
		en = "Atomic and hydrogen bombs",
	},
	["handbook.nukes.what"] = {
		ru = "Боеголовки шахты: большой круг, земля врага в нём становится ничьей, здания разрушены, остаётся заражение. Своя земля и нейтралы не задеваются.",
		en = "Silo warheads: a big circle where enemy land becomes empty, buildings are destroyed and fallout remains. Your land and neutrals are spared.",
	},
	["handbook.nukes.how"] = {
		ru = "Шахта (для водородной — ещё «Тяжёлая броня») → повторное R переключает боеголовку → нажмите цель. Стоят денег и нефти; при «Запрете супероружия» пуска нет.",
		en = "A silo (hydrogen also needs “Heavy armor”) → press R again to switch warhead → tap the target. Cost money and oil; no launches under a “Superweapon ban”.",
	},
	["handbook.nukes.defense"] = {
		ru = "Нужно 2 (атомная) или 3 (водородная) заряда ПВО над целью вместе; не хватает — заряды не тратятся и бомба падает. В Совете голосуйте за запрет супероружия.",
		en = "It takes 2 (atomic) or 3 (hydrogen) AA charges over the target together; too few and none are spent — the bomb lands. Vote for a superweapon ban in the Council.",
	},
	["handbook.raid.name"] = { ru = "Налёт", en = "Air raid" },
	["handbook.raid.what"] = {
		ru = "Бомбардировщик с аэродрома бьёт по фронту, гарнизону у линии или зданию (−1 уровень). Самолёт виден в полёте, у цели — круг налёта.",
		en = "A bomber from an airfield hits a front, the garrison at the line or a building (−1 level). The plane is visible in flight, the target gets a raid circle.",
	},
	["handbook.raid.how"] = {
		ru = "Технология «Авиация» → аэродром → бомбардировщик в меню аэродрома → «Налёт» на панели «УДАРЫ» или ПКМ по врагу → цель в радиусе аэродрома.",
		en = "Research “Aviation” → airfield → a bomber from the airfield menu → “Raid” on the STRIKES panel or right-click an enemy → a target within airfield range.",
	},
	["handbook.raid.defense"] = {
		ru = "Бомбу сбивает заряд ПВО в её ближнем круге; самолёт в пути встречают ПВО и ваши истребители; урон по фронту режут зенитки (ПВО) в войсках.",
		en = "An AA charge in its short-range circle stops the bomb; on the way the plane meets AA and your fighters; anti-air troops cut damage to the front.",
	},
	["handbook.ability.name"] = {
		ru = "Удар генерала и Арсенал",
		en = "General's strike and Arsenal",
	},
	["handbook.ability.what"] = {
		ru = "Q и E — способности генерала: у Маршала «Авиаудар» по фронтам врага в круге, у Адмирала, Разведчика и Инженера — свои. «Артналёт» и «Глушилка» из Арсенала — тоже удары.",
		en = "Q and E are your general's abilities: the Marshal's “Airstrike” hits enemy fronts in a circle; the Admiral, Scout and Engineer have their own. Arsenal “Barrage” and “Jammer” are strikes too.",
	},
	["handbook.ability.how"] = {
		ru = "Генерала и предмет Арсенала выберите до боя (U). В матче — Q / E или плитка на панели «УДАРЫ», потом нажмите цель. Есть перезарядка.",
		en = "Pick a general and an Arsenal item before the match (U). In battle press Q / E or the STRIKES tile, then tap the target. Has a cooldown.",
	},
	["handbook.ability.defense"] = {
		ru = "Урон авиаудара и артналёта по фронту режут зенитки (ПВО) в войсках. Глушилка на 20 с выключает ПВО в круге — ставьте ПВО в разных местах.",
		en = "Anti-air troops cut airstrike and barrage damage to a front. The Jammer silences AA in a circle for 20 s — spread your AA out.",
	},
	["handbook.defense.name"] = { ru = "ПВО", en = "Air defence" },
	["handbook.defense.what"] = {
		ru = "Здание защиты от ударов. Ур. 1–2 — ближний круг: сбивает бомбы налётов, ракеты и боеголовки, стреляет по самолётам. Ур. 3 — ещё дальний круг против ракет.",
		en = "The strike defence building. Lv 1–2 — short range: stops raid bombs, missiles and warheads, fires at planes. Lv 3 adds a long-range circle against missiles.",
	},
	["handbook.defense.how"] = {
		ru = "Стройка: «ПВО» (клавиша 9) рядом с городами и шахтой. Заряды = уровень (+1 с «Сетью ПВО»), каждый восстанавливается 30 с. Ур. 3 — после технологии «Дальняя ПВО».",
		en = "Build: “AA” (key 9) next to cities and the silo. Charges = level (+1 with “Air defense grid”), each recharges in 30 s. Lv 3 needs “Long-range AA”.",
	},
	["handbook.defense.hinder"] = {
		ru = "Бейте залпом: удары сверх запаса зарядов проходят. Глушилка из Арсенала выключает ПВО в круге на 20 с.",
		en = "Strike in a salvo: hits beyond the charges get through. The Arsenal Jammer silences AA in a circle for 20 s.",
	},
	["handbook.threat.name"] = { ru = "Карта угроз и сирена", en = "Threat map and siren" },
	["handbook.threat.what"] = {
		ru = "Карта угроз показывает вашу ПВО и ПВО врага, куда летают его самолёты, его шахты и «дыры» — ваши здания без защиты от ракет. Сирена — строка с отсчётом, когда удар летит по вам.",
		en = "The threat map shows your AA and the enemy's, where his planes fly, his silos and “holes” — your buildings with no missile defence. The siren is a countdown line when a strike flies at you.",
	},
	["handbook.threat.how"] = {
		ru = "L или «Угрозы» в доке; «Показать дыру» ведёт камеру к каждой. Сирена включается сама, «показать» — камера к цели.",
		en = "L or “Threats” in the dock; “Show a hole” moves the camera to each one. The siren turns on by itself, “show” moves the camera to the target.",
	},
	["handbook.threat.defense"] = {
		ru = "Закройте дыры: ПВО ур. 3 у городов и важных зданий. Пока летит удар — постройте ПВО рядом с целью или уведите войска с её фронта.",
		en = "Close the holes: level 3 AA by cities and key buildings. While a strike is in flight, build AA near the target or pull troops off that front.",
	},
	-- Войска и фронт
	["handbook.hire.name"] = { ru = "Найм войск", en = "Hiring troops" },
	["handbook.hire.what"] = {
		ru = "Войска — общий запас державы: пехота, танки, артиллерия, ПВО. Найм идёт очередью по линиям; готовые встают в гарнизон.",
		en = "Troops are your nation's shared pool: infantry, tanks, artillery, anti-air. Hiring queues up on lines; ready troops join the garrison.",
	},
	["handbook.hire.how"] = {
		ru = "Z / X / C / V или кнопки в нижней полосе. Линии найма дают казармы и уровни городов; казармы ур. 2–3 открывают технику.",
		en = "Z / X / C / V or the bottom bar buttons. Barracks and city levels add hiring lines; barracks lv 2–3 unlock vehicles.",
	},
	["handbook.hire.hinder"] = {
		ru = "Бейте налётами и ракетами по казармам (−1 уровень — минус линия), берите города врага.",
		en = "Hit barracks with raids and missiles (−1 level means one line less), take enemy cities.",
	},
	["handbook.front.name"] = { ru = "Фронт и перевес", en = "Front and odds" },
	["handbook.front.what"] = {
		ru = "Атака на державу — фронт: доля войск идёт вперёд. Скорость — от перевеса: ×1 и меньше — стоит, ×2 — полная, от ×3 — «ПРОРЫВ». Плашка над стрелками показывает перевес и прогноз.",
		en = "Attacking a nation opens a front: a share of troops pushes forward. Speed depends on odds: ×1 or less — stalled, ×2 — full speed, ×3+ — “BREAKTHROUGH”. The badge over the arrows shows odds and forecast.",
	},
	["handbook.front.how"] = {
		ru = "В войне нажмите на врага; кнопки АТАКА внизу задают долю войск. Подсказка у курсора до атаки пишет перевес.",
		en = "At war, tap the enemy; the ATTACK buttons below set the troop share. The cursor hint shows the odds before you attack.",
	},
	["handbook.front.defense"] = {
		ru = "Держите гарнизон и стройте укрепления (×1.5 защиты в провинции); фронт, что долго стоит, ещё сильнее. Встречный фронт сбивает перевес.",
		en = "Keep a garrison and build forts (×1.5 defence in the province); a line that holds still gets stronger. A counter-front cuts the odds.",
	},
	["handbook.supply.name"] = { ru = "Снабжение", en = "Supply" },
	["handbook.supply.what"] = {
		ru = "Фронт снабжают города (свои и союзников) и порты по морю — в своём круге. Без снабжения фронт слабеет.",
		en = "Fronts are supplied by cities (yours and allies') and by ports over sea, within their circle. Without supply a front weakens.",
	},
	["handbook.supply.how"] = {
		ru = "Наведите на город или порт — виден круг снабжения. Новый город или порт у фронта тянет снабжение дальше; технология «Снабжение» — дальше в полтора раза.",
		en = "Hover a city or port to see its supply circle. A new city or port near the front reaches further; the “Logistics” tech extends range.",
	},
	["handbook.supply.hinder"] = {
		ru = "Берите города у фронта врага, блокируйте его порты эсминцем.",
		en = "Take cities behind the enemy front, blockade his ports with a destroyer.",
	},
	["handbook.pocket.name"] = { ru = "Котёл", en = "Pocket" },
	["handbook.pocket.what"] = {
		ru = "Земля, не связанная со столицей: гарнизон её не защищает, фронты оттуда без снабжения. Котёл без своего города со временем сдаётся врагу.",
		en = "Land cut off from your capital: the garrison does not defend it, its fronts have no supply. A pocket without a city surrenders to the enemy over time.",
	},
	["handbook.pocket.how"] = {
		ru = "Окружите кусок врага фронтами или отрежьте его от столицы — котёл сдастся сам.",
		en = "Encircle part of an enemy with fronts or cut it off from his capital — the pocket gives up on its own.",
	},
	["handbook.pocket.defense"] = {
		ru = "Пробейте коридор к своей земле, держите в котле город или порт со снабжением по морю; земля у союзника с полным доверием — не котёл.",
		en = "Break a corridor back to your land, keep a city or a sea-supplied port in the pocket; land touching a full-trust ally is not a pocket.",
	},
	["handbook.giant.name"] = { ru = "Сверхдержава", en = "Superpower" },
	["handbook.giant.what"] = {
		ru = "Держава от 10% суши получает бонус, полный к 35%: её фронты быстрее и теряют меньше. Над названием — корона.",
		en = "A nation holding 10%+ of the land gets a bonus, full at 35%: its fronts move faster and lose less. A crown sits over its name.",
	},
	["handbook.giant.how"] = {
		ru = "Включается сама, когда вы растёте; плашка «Сверхдержава» в верхней полосе показывает бонус.",
		en = "Turns on by itself as you grow; the “Superpower” badge in the top bar shows the bonus.",
	},
	["handbook.giant.defense"] = {
		ru = "Против сверхдержавы чужие фронты идут быстрее — её граница растянута. Бейте вместе с союзниками; Совет может ввести санкции против лидера.",
		en = "Fronts against a superpower move faster — its border is stretched. Attack together with allies; the Council can sanction the leader.",
	},
	-- Стройка и экономика
	["handbook.buildings.name"] = { ru = "Здания", en = "Buildings" },
	["handbook.buildings.what"] = {
		ru = "10 зданий, у каждого своя роль: Завод — деньги, Казармы — найм, Жилой квартал — люди, Город — снабжение и стабильность, ещё Нефтевышка, Укрепление, Порт, Аэродром, ПВО, Шахта.",
		en = "10 buildings, each with one role: Factory — money, Barracks — hiring, Housing — people, City — supply and stability, plus Oil rig, Fort, Port, Airfield, AA, Silo.",
	},
	["handbook.buildings.how"] = {
		ru = "Нажмите «СТРОИТЬ» внизу и выберите здание (клавиши 1–9, 0) → нажмите свою землю. То же здание рядом со своим — улучшение; нажмите своё здание — что оно делает и снос.",
		en = "Pick a building in BUILD below (keys 1–9, 0) → tap your land. The same building next to your own upgrades it; tap your building to see what it does or demolish it.",
	},
	["handbook.buildings.defense"] = {
		ru = "Ракеты и налёты снимают уровень здания — прикройте ПВО. Город и здания на захваченной земле переходят врагу.",
		en = "Missiles and raids remove a building level — cover it with AA. Cities and buildings on captured land go to the enemy.",
	},
	["handbook.district.name"] = { ru = "Район города", en = "City district" },
	["handbook.district.what"] = {
		ru = "Здание не дальше 6 клеток от своего города работает сильнее: +10% за каждый уровень города.",
		en = "A building within 6 cells of your city works better: +10% per city level.",
	},
	["handbook.district.how"] = {
		ru = "Ставьте заводы, казармы и жилые кварталы вокруг города и улучшайте сам город (до ур. 5).",
		en = "Place factories, barracks and housing around a city and upgrade the city itself (up to lv 5).",
	},
	["handbook.district.hinder"] = {
		ru = "Ракета по городу снимает его уровень — весь район слабеет. Взятый город забирает район целиком.",
		en = "A missile on a city removes its level — the whole district weakens. Taking the city takes the district.",
	},
	-- §15ч Ч5б: справочник — логистика
	["handbook.rails.name"] = { ru = "Железные дороги", en = "Railways" },
	["handbook.rails.what"] = {
		ru = "Свои города, заводы, порты и вышки соединяются дорогами сами. Сеть со столицей снабжает фронт и успокаивает дальние провинции.",
		en = "Your cities, factories, ports and rigs link up by rail on their own. The network with the capital supplies fronts and calms far provinces.",
	},
	["handbook.rails.how"] = {
		ru = "Ставьте станции не дальше дальности связи от сети — при выборе места видно пунктир будущей дороги. Режим «Логистика» (I) показывает станции без дороги.",
		en = "Place stations within link range of the network — the dashed future rail shows while choosing a spot. The Logistics view (I) shows stations without a rail.",
	},
	["handbook.rails.defense"] = {
		ru = "Дорогу рвёт захват земли под ней: держите фронт подальше от путей, а мосты прикрывайте ПВО.",
		en = "Losing the land under a rail cuts it: keep fronts away from lines and cover bridges with AA.",
	},
	["handbook.trains.name"] = { ru = "Поезда и грузы", en = "Trains and cargo" },
	["handbook.trains.what"] = {
		ru = "Завод на дороге отправляет поезда к своим городам и портам: каждая остановка платит «+$». Вышка в сети даёт больше нефти.",
		en = "A factory on the rail sends trains to your cities and ports: every stop pays “+$”. A rig on the network gives more oil.",
	},
	["handbook.trains.how"] = {
		ru = "Ставьте заводы у дорог, а города — по пути: чем больше уровень города, тем больше плата.",
		en = "Put factories by the rails and cities along the way: the higher the city level, the bigger the pay.",
	},
	["handbook.trains.hinder"] = {
		ru = "Поезд гибнет у фронта и пропадает, если путь впереди перерезан: возьмите землю под дорогой врага.",
		en = "A train dies near the front and vanishes if the line ahead is cut: take the land under the enemy rail.",
	},
	["handbook.junction.name"] = { ru = "Стык с союзником", en = "Ally junction" },
	["handbook.junction.what"] = {
		ru = "При полном доверии ваша сеть и сеть союзника соединяются стыком: часть поездов едет к нему, конечная платит обоим.",
		en = "With full trust your network and your ally's link by a junction: some trains go to them, the last stop pays you both.",
	},
	["handbook.junction.how"] = {
		ru = "Дипломатия (T): союз, затем «Полное доверие». Нужны станции обеих сетей не дальше дальности связи.",
		en = "Diplomacy (T): alliance, then “Full trust”. Stations of both networks must be within link range.",
	},
	["handbook.junction.defense"] = {
		ru = "Стык рвут война, эмбарго, снятое доверие и захват земли под ним.",
		en = "War, embargo, removed trust and land taken under it cut the junction.",
	},
	["handbook.railWar.name"] = { ru = "Война на дорогах", en = "War on the rails" },
	["handbook.railWar.what"] = {
		ru = "Мост — уязвимое место: ракета или налёт рушат его на время, и дорога через реку рвётся. Выведенная из строя станция выпадает из сети.",
		en = "A bridge is the weak spot: a missile or raid destroys it for a while and the line across the river is cut. A disabled station drops out of the network.",
	},
	["handbook.railWar.how"] = {
		ru = "Обрыв видно: строка в ленте и красный крест на карте; разрушенный мост чинится сам.",
		en = "A cut is visible: a feed line and a red cross on the map; a destroyed bridge repairs itself.",
	},
	["handbook.railWar.hinder"] = {
		ru = "Бейте ракетой или налётом по мосту врага — его фронт за рекой останется без снабжения.",
		en = "Hit an enemy bridge with a missile or raid — their front across the river loses supply.",
	},
	["handbook.rivers.name"] = { ru = "Реки — водные пути", en = "Rivers — waterways" },
	["handbook.rivers.what"] = {
		ru = "Станция у реки — пристань. Две пристани на одной реке без дороги по суше соединяются водным путём: баржи и снабжение по реке.",
		en = "A station by a river is a pier. Two piers on one river with no land rail link by a waterway: barges and supply along the river.",
	},
	["handbook.rivers.how"] = {
		ru = "Ставьте города и заводы у одной реки — дальше дальности связи по суше тоже можно.",
		en = "Place cities and factories by the same river — even beyond the land link range.",
	},
	["handbook.rivers.defense"] = {
		ru = "Водный путь рвётся, если враг занял берег или рядом разрушен мост.",
		en = "A waterway is cut if the enemy takes the bank or a bridge nearby is destroyed.",
	},
	["handbook.sites.name"] = { ru = "Стройка", en = "Construction" },
	["handbook.sites.what"] = {
		ru = "Новое здание строится несколько секунд — пока стоят леса, оно не работает. Улучшение — сразу.",
		en = "A new building takes a few seconds — while scaffolding stands, it does not work. Upgrades are instant.",
	},
	["handbook.sites.how"] = {
		ru = "У дороги (станция сети или столица рядом) стройка вдвое быстрее — это видно в подсказке при выборе места.",
		en = "By the rail (a network station or the capital nearby) construction is twice as fast — the hint shows it while choosing a spot.",
	},
	["handbook.sites.defense"] = {
		ru = "Не ставьте стройку у фронта: захваченные леса достаются врагу.",
		en = "Do not build near the front: captured scaffolding goes to the enemy.",
	},
	["handbook.oil.name"] = { ru = "Нефть", en = "Oil" },
	["handbook.oil.what"] = {
		ru = "Нефть нужна технике, кораблям, самолётам и бомбам. Её дают вышки на нефтяных полях.",
		en = "Oil fuels vehicles, ships, planes and bombs. Oil rigs on oil fields produce it.",
	},
	["handbook.oil.how"] = {
		ru = "Стройка: «Нефтевышка» (клавиша 5) в провинции с нефтяным полем. «Нефтедобыча» (Y) даёт +30%; событие «Нефтяная лихорадка» открывает новое поле.",
		en = "Build: “Oil rig” (key 5) in a province with an oil field. “Oil drilling” (Y) gives +30%; the “Oil rush” event opens a new field.",
	},
	["handbook.oil.defense"] = {
		ru = "Вышки — частая цель налётов: прикройте их ПВО и держите поля подальше от фронта.",
		en = "Rigs are a common raid target: cover them with AA and keep fields away from the front.",
	},
	["handbook.tech.name"] = { ru = "Технологии", en = "Technology" },
	["handbook.tech.what"] = {
		ru = "Три ветки по четыре уровня: Войска, Экономика, Флот. Открывают шахту, аэродром, дальнюю ПВО и дают бонусы.",
		en = "Three branches of four levels: Army, Economy, Fleet. They unlock the silo, airfield, long-range AA and give bonuses.",
	},
	["handbook.tech.how"] = {
		ru = "Y → нажмите доступный уровень: деньги сразу, исследование идёт время. Одновременно — одно.",
		en = "Y → tap an available level: you pay at once, research takes time. One at a time.",
	},
	["handbook.tech.hinder"] = {
		ru = "Исследования стоят денег: берите заводы врага, бомбите их; санкции Совета режут лидеру доход.",
		en = "Research costs money: take and bomb enemy factories; Council sanctions cut the leader's income.",
	},
	-- Флот и авиация
	["handbook.landing.name"] = { ru = "Десант", en = "Naval landing" },
	["handbook.landing.what"] = {
		ru = "Транспорт везёт войска по морю и высаживает их: круг у берега становится вашим, войска сразу открывают фронт. Плацдарм — котёл, пока не взят город.",
		en = "A transport carries troops by sea and lands them: a circle on the shore becomes yours and the troops open a front. The beachhead is a pocket until a city falls.",
	},
	["handbook.landing.how"] = {
		ru = "Порт → «Транспорт» → «Высадка» → нажмите берег врага в войне или ничей. Можно и просто атаковать врага за морем — десант пойдёт сам.",
		en = "Port → “Transport” → “Landing” → tap an enemy (at war) or empty shore. You can also just attack an enemy across the sea — a landing goes by itself.",
	},
	["handbook.landing.defense"] = {
		ru = "Эсминец в патруле топит транспорты вместе с войсками. Держите город у берега и гарнизон — плацдарм без города сдастся.",
		en = "A patrolling destroyer sinks transports with troops aboard. Keep a coastal city and a garrison — a beachhead without a city surrenders.",
	},
	["handbook.destroyer.name"] = { ru = "Эсминец и блокада", en = "Destroyer and blockade" },
	["handbook.destroyer.what"] = {
		ru = "Эсминец топит корабли врага рядом, обстреливает его фронты у берега и блокирует порт: тот не строит флот и не снабжает по морю.",
		en = "A destroyer sinks nearby enemy ships, shells his coastal fronts and blockades a port: it builds no ships and gives no sea supply.",
	},
	["handbook.destroyer.how"] = {
		ru = "Порт → «Эсминец». Нажмите свой эсминец → «Патруль» → точка моря; у вражеского порта — блокада.",
		en = "Port → “Destroyer”. Tap your destroyer → “Patrol” → a sea point; next to an enemy port it blockades it.",
	},
	["handbook.destroyer.defense"] = {
		ru = "Свои эсминцы в патруле у своих портов; налёт по порту врага выводит его из строя.",
		en = "Your own destroyers patrolling by your ports; a raid on the enemy port knocks it out.",
	},
	["handbook.fighter.name"] = { ru = "Истребители", en = "Fighters" },
	["handbook.fighter.what"] = {
		ru = "Истребитель стоит на аэродроме и прикрывает круг вокруг точки прикрытия: перехватывает бомбардировщики врага.",
		en = "A fighter sits at an airfield and guards a circle around its cover point: it intercepts enemy bombers.",
	},
	["handbook.fighter.how"] = {
		ru = "Аэродром → «Истребитель»; «Прикрытие» → нажмите точку в радиусе аэродрома.",
		en = "Airfield → “Fighter”; “Cover” → tap a point within airfield range.",
	},
	["handbook.fighter.hinder"] = {
		ru = "Прогноз налёта пишет «у цели истребители врага: N». Сначала выбейте аэродром ракетой или бейте туда, где истребителей нет.",
		en = "The raid forecast says “enemy fighters at the target: N”. Knock out the airfield with a missile first or strike where there are none.",
	},
	["handbook.trade.name"] = { ru = "Торговые суда", en = "Trade ships" },
	["handbook.trade.what"] = {
		ru = "Каждый ваш порт сам отправляет суда в порты других держав у того же моря (без войны и эмбарго). Доплыло — деньги обоим.",
		en = "Each port of yours sends ships to other nations' ports on the same sea (no war, no embargo). On arrival both get money.",
	},
	["handbook.trade.how"] = {
		ru = "Постройте порт — дальше само. Торговое соглашение (T) даёт ×1.5, технология «Торговые пути» — ещё больше.",
		en = "Build a port — the rest is automatic. A trade deal (T) gives ×1.5, the “Trade routes” tech even more.",
	},
	["handbook.trade.defense"] = {
		ru = "Эсминец врага в войне топит ваше судно и забирает половину груза — держите эсминцы на торговых путях.",
		en = "An enemy destroyer at war sinks your ship and takes half the cargo — keep destroyers on your trade routes.",
	},
	-- Дипломатия
	["handbook.war.name"] = { ru = "Война и мир", en = "War and peace" },
	["handbook.war.what"] = {
		ru = "По умолчанию со всеми мир. Объявленная война сначала — мобилизация, потом бой. Долгая война утомляет: падают прирост людей и стабильность.",
		en = "You start at peace with everyone. A declared war begins with mobilization, then fighting. A long war tires you: population growth and stability drop.",
	},
	["handbook.war.how"] = {
		ru = "ПКМ по соседу → «Объявить войну» (или T). Мир — в окне войны: предложите или примите условия.",
		en = "Right-click a neighbour → “Declare war” (or T). Peace — in the war window: offer or accept terms.",
	},
	["handbook.war.defense"] = {
		ru = "Мобилизация — время на найм и укрепления. Союзники могут вступить за вас; можно предложить мир или уступить провинцию.",
		en = "Mobilization is time to hire and fortify. Allies may join you; you can offer peace or cede a province.",
	},
	["handbook.alliance.name"] = { ru = "Союз и полное доверие", en = "Alliance and full trust" },
	["handbook.alliance.what"] = {
		ru = "Союз: города союзника снабжают ваши фронты, победа общая. Полное доверие — второй уровень: ваши войска идут на врага через землю друга.",
		en = "Alliance: your ally's cities supply your fronts, victory is shared. Full trust is the second level: your troops march at the enemy through your friend's land.",
	},
	["handbook.alliance.how"] = {
		ru = "T → держава → «Союз»; через минуту союза — «Полное доверие». Удар через союзника — обычная атака по врагу за его землёй.",
		en = "T → nation → “Alliance”; after a minute of alliance — “Full trust”. Striking through an ally is a normal attack on the enemy beyond his land.",
	},
	["handbook.alliance.defense"] = {
		ru = "Разрыв союза — с предупреждением за 15 с; удар раньше — метка «Предатель» (−20 стабильности). Доверие можно снять в любой момент — отряды в пути вернутся.",
		en = "Breaking an alliance gives a 15 s warning; striking earlier brands you a “Traitor” (−20 stability). Trust can be withdrawn any time — troops on the way turn back.",
	},
	["handbook.passage.name"] = { ru = "Удар через союзника", en = "Strike through an ally" },
	["handbook.passage.what"] = {
		ru = "Отряд идёт по земле союзника с полным доверием, выходит на землю врага у его границы, берёт плацдарм и открывает фронт. В пути враг его не видит.",
		en = "A detachment marches through a full-trust ally, exits onto enemy land at the border, takes a beachhead and opens a front. The enemy cannot see it on the way.",
	},
	["handbook.passage.how"] = {
		ru = "Война с врагом, у которого общая граница с вашим союзником → нажмите на врага. Стрелка показывает путь отряда.",
		en = "At war with an enemy who borders your ally → tap the enemy. An arrow shows the detachment's route.",
	},
	["handbook.passage.defense"] = {
		ru = "Держите гарнизон и укрепления на границе с союзниками врага; мир с врагом или конец доверия возвращают отряд домой.",
		en = "Keep a garrison and forts on the border with the enemy's allies; peace or the end of trust sends the detachment home.",
	},
	["handbook.council.name"] = { ru = "Совет держав", en = "Council of Nations" },
	["handbook.council.what"] = {
		ru = "Каждые 6 минут голосование за одну из трёх резолюций: санкции против лидера, запрет супероружия, перемирие, помощь слабым, свободная торговля.",
		en = "Every 6 minutes a vote on one of three resolutions: sanctions on the leader, superweapon ban, truce, aid to the weak, free trade.",
	},
	["handbook.council.how"] = {
		ru = "Окно Совета открывается само на голосование; один голос на державу, побеждает большинство.",
		en = "The Council window opens by itself for the vote; one vote per nation, majority wins.",
	},
	["handbook.council.defense"] = {
		ru = "Против санкций — союзники, которые проголосуют иначе; лидеру выгодно не злить слабых.",
		en = "Against sanctions — allies who vote the other way; a leader is wise not to anger the weak.",
	},
	-- Мир и события
	["handbook.stability.name"] = {
		ru = "Стабильность и восстания",
		en = "Stability and revolts",
	},
	["handbook.stability.what"] = {
		ru = "У провинции стабильность 0–100. Ниже 30 — вдвое меньше дохода, ниже 15 — может восстать: земля становится ничьей.",
		en = "Each province has stability 0–100. Below 30 it gives half income, below 15 it may revolt and its land becomes empty.",
	},
	["handbook.stability.how"] = {
		ru = "N — окно стабильности. Поднимают: города, укрепления, мир, «Порядок» (Y); опускают: даль от столицы, война, свежий захват, «Предатель».",
		en = "N — stability window. Raised by cities, forts, peace, “Public order” (Y); lowered by distance from the capital, war, fresh conquest, “Traitor”.",
	},
	["handbook.stability.defense"] = {
		ru = "Стройте города в новых землях, не тяните войну, мир — +10 всем провинциям.",
		en = "Build cities in new lands, don't drag wars out; peace gives +10 to every province.",
	},
	["handbook.events.name"] = { ru = "Случайные события", en = "Random events" },
	["handbook.events.what"] = {
		ru = "Раз в 3–4 минуты: шторм (море в круге непроходимо), урожай (+20% людей), нефтяная лихорадка, наёмники с аукциона, восстание у лидера.",
		en = "Every 3–4 minutes: storm (sea in a circle is blocked), harvest (+20% people), oil rush, mercenaries at auction, a revolt at the leader's.",
	},
	["handbook.events.how"] = {
		ru = "Приходят сами — баннер сверху и строка в ленте. На аукционе наёмников ставьте деньги, пока идёт отсчёт.",
		en = "They come by themselves — a banner on top and a feed line. Bid money at the mercenary auction while the timer runs.",
	},
	["handbook.events.defense"] = {
		ru = "В шторм корабли ждут у края круга — не планируйте десант через него. Восстание бьёт по самой нестабильной провинции лидера — подтягивайте слабые.",
		en = "Ships wait at the edge of a storm — don't plan a landing through it. The revolt hits the leader's least stable province — shore up the weak ones.",
	},
	["handbook.doomsday.name"] = { ru = "Часы судного дня", en = "Doomsday clock" },
	["handbook.doomsday.what"] = {
		ru = "С 14-й минуты каждые 90 с растёт обязательная доля суши (2% → 16%). Кто ниже планки, получает череп и через 30 с распадается.",
		en = "From minute 14, every 90 s the required land share rises (2% → 16%). Anyone below gets a skull and collapses in 30 s.",
	},
	["handbook.doomsday.how"] = {
		ru = "Включаются сами (кроме «Обучения» и «Дуэли»); строка сверху: планка, у вас сколько, когда следующая волна.",
		en = "Turns on by itself (not in Tutorial or Duel); the top line shows the bar, your share and the next wave.",
	},
	["handbook.doomsday.defense"] = {
		ru = "Расширяйтесь заранее: берите ничью землю и слабых соседей. В «Командах» считается вся команда.",
		en = "Expand early: take empty land and weak neighbours. In Teams the whole team counts.",
	},
	-- §15л Звания (Shared.Ranks)
	-- §15ф Путь командира: ступени «какой частью командуете» (Ranks, Config.Ranks.Tiers)
	["rank.1"] = { ru = "Новобранец", en = "Recruit" },
	["rank.troops.1"] = { ru = "один в строю", en = "one soldier" },
	["rank.2"] = { ru = "Командир отделения", en = "Squad leader" },
	["rank.troops.2"] = { ru = "~10 бойцов", en = "~10 soldiers" },
	["rank.3"] = { ru = "Командир взвода", en = "Platoon leader" },
	["rank.troops.3"] = { ru = "~30 бойцов", en = "~30 soldiers" },
	["rank.4"] = { ru = "Командир роты", en = "Company commander" },
	["rank.troops.4"] = { ru = "~150 бойцов", en = "~150 soldiers" },
	["rank.5"] = { ru = "Командир батальона", en = "Battalion commander" },
	["rank.troops.5"] = { ru = "~600 бойцов", en = "~600 soldiers" },
	["rank.6"] = { ru = "Командир полка", en = "Regiment commander" },
	["rank.troops.6"] = { ru = "~2 000 бойцов", en = "~2,000 soldiers" },
	["rank.7"] = { ru = "Командир бригады", en = "Brigade commander" },
	["rank.troops.7"] = { ru = "~4 000 бойцов", en = "~4,000 soldiers" },
	["rank.8"] = { ru = "Командир дивизии", en = "Division commander" },
	["rank.troops.8"] = { ru = "~12 000 бойцов", en = "~12,000 soldiers" },
	["rank.9"] = { ru = "Командир корпуса", en = "Corps commander" },
	["rank.troops.9"] = { ru = "~40 000 бойцов", en = "~40,000 soldiers" },
	["rank.10"] = { ru = "Командующий армией", en = "Army commander" },
	["rank.troops.10"] = { ru = "~100 000 бойцов", en = "~100,000 soldiers" },
	["rank.11"] = { ru = "Командующий фронтом", en = "Front commander" },
	["rank.troops.11"] = { ru = "несколько армий", en = "several armies" },

	-- §15ф Путь командира (окно RanksPanel)
	["ranks.title"] = { ru = "ПУТЬ КОМАНДИРА", en = "COMMANDER PATH" },
	-- §15щ Щ3: «Путь командира» 2.0 — награда за каждый уровень.
	["path.subtitle"] = {
		ru = "Каждый уровень — награда. Звание растёт с опытом, забирайте призы.",
		en = "Every level brings a reward. Your rank grows with XP — claim your prizes.",
	},
	["path.claim"] = { ru = "ЗАБРАТЬ", en = "CLAIM" },
	["path.claimAll"] = { ru = "ЗАБРАТЬ ВСЁ (%d)", en = "CLAIM ALL (%d)" },
	["path.nothing"] = { ru = "Новых наград нет", en = "No new rewards" },
	["path.claimed"] = { ru = "получено", en = "claimed" },
	["path.crates"] = { ru = "+%d ящ.", en = "+%d crate" },
	["path.medals"] = { ru = "+%s медалей", en = "+%s medals" },
	["path.tokens"] = { ru = "+%d жет.", en = "+%d token" },
	["path.general"] = { ru = "Генерал: %s", en = "Commander: %s" },
	["path.cosmetic.pattern"] = { ru = "Узор", en = "Pattern" },
	["path.cosmetic.capture"] = { ru = "Вспышка", en = "Capture flash" },
	["path.newRank"] = { ru = "НОВОЕ ЗВАНИЕ", en = "NEW RANK" },
	-- §15ю Ю6–Ю7: окно «Путь командира» — две дороги.
	["path.windowTitle"] = { ru = "ПУТЬ КОМАНДИРА", en = "COMMANDER PATH" },
	["ranks.levelLeft"] = { ru = "ур. %d · ещё %d", en = "lv %d · %d to go" },
	["path.free"] = { ru = "БЕСПЛАТНО", en = "FREE" },
	["path.premium"] = { ru = "ПРЕМИУМ", en = "PREMIUM" },
	["path.laneWaiting"] = { ru = "ждут: %d", en = "waiting: %d" },
	["path.laneLocked"] = {
		ru = "🔒 откройте — награды пройденных уровней ваши",
		en = "🔒 unlock — rewards of reached levels are yours",
	},
	["path.locked"] = { ru = "🔒 премиум", en = "🔒 premium" },
	["path.ahead"] = { ru = "ВПЕРЕДИ", en = "AHEAD" },
	["path.opensUnit"] = { ru = "Открывает: %s", en = "Unlocks: %s" },
	["path.rankAt"] = { ru = "Звание: %s", en = "Rank: %s" },
	["path.titleItem"] = { ru = "Титул «%s»", en = "Title «%s»" },
	["path.passItem"] = { ru = "Навсегда: %s", en = "Forever: %s" },
	["path.cosmetic.title"] = { ru = "Титул", en = "Title" },
	["path.done"] = { ru = "пройдено %d%%", en = "%d%% complete" },
	["path.grand"] = { ru = "ГЛАВНЫЙ ПРИЗ · УР. %d", en = "GRAND PRIZE · LV %d" },
	["path.grandFree"] = { ru = "Бесплатно: %s", en = "Free: %s" },
	["path.grandPremium"] = { ru = "Премиум: титул «%s» и %s", en = "Premium: title «%s» and %s" },
	["path.premiumGives"] = { ru = "ПРЕМИУМ-ДОРОГА ДАЁТ", en = "THE PREMIUM TRACK GIVES" },
	["path.totals"] = {
		ru = "%s медалей · %d ящиков · %d жетонов · %d бустов",
		en = "%s medals · %d crates · %d tokens · %d boosts",
	},
	["path.extras"] = {
		ru = "технику раньше · улучшения навсегда: %d · эксклюзивная косметика: %d",
		en = "vehicles earlier · %d permanent upgrades · %d exclusive cosmetics",
	},
	["path.premiumOn"] = { ru = "ПРЕМИУМ-ДОРОГА ВАША ✔", en = "PREMIUM TRACK OWNED ✔" },
	["path.buy"] = { ru = "ОТКРЫТЬ ПРЕМИУМ — R$ %d", en = "UNLOCK PREMIUM — R$ %d" },
	["path.bonus"] = { ru = "БОНУС ∞", en = "BONUS ∞" },
	["path.bonusLine"] = { ru = "Бонус: %s / %s опыта", en = "Bonus: %s / %s XP" },
	["path.bonusName"] = { ru = "Сундук ветерана", en = "Veteran chest" },
	["path.rarity.common"] = { ru = "ОБЫЧНАЯ", en = "COMMON" },
	["path.rarity.rare"] = { ru = "РЕДКАЯ", en = "RARE" },
	["path.rarity.epic"] = { ru = "ЭПИК", en = "EPIC" },
	["path.rarity.legendary"] = { ru = "ЛЕГЕНДА", en = "LEGENDARY" },
	["path.reveal.unit"] = { ru = "НОВАЯ ТЕХНИКА", en = "NEW VEHICLE" },
	["path.reveal.pass"] = { ru = "УЛУЧШЕНИЕ НАВСЕГДА", en = "PERMANENT UPGRADE" },
	["path.reveal.title"] = { ru = "НОВЫЙ ТИТУЛ", en = "NEW TITLE" },
	["path.reveal.cosmetic"] = { ru = "НОВАЯ КОСМЕТИКА", en = "NEW COSMETIC" },
	["path.reveal.premium"] = { ru = "ПРЕМИУМ-ДОРОГА ОТКРЫТА", en = "PREMIUM TRACK UNLOCKED" },
	["path.reveal.premiumDesc"] = {
		ru = "Золотые награды всех пройденных уровней ждут — «ЗАБРАТЬ ВСЁ»!",
		en = "Gold rewards of every reached level are waiting — «CLAIM ALL»!",
	},
	["path.reveal.tap"] = { ru = "нажмите, чтобы продолжить", en = "tap to continue" },
	["path.detail"] = { ru = "Ур. %d · %s · %s", en = "Lv %d · %s · %s" },
	["path.detailWhen"] = { ru = " — откроется на ур. %d", en = " — unlocks at lv %d" },
	["path.detailNeedPremium"] = {
		ru = " — нужна премиум-дорога",
		en = " — needs the premium track",
	},
	["path.how"] = {
		ru = "Опыт — за матчи и задания дня. Награды ждут на дороге — забирайте, когда удобно. Нажмите карточку — что в ней.",
		en = "XP comes from matches and daily quests. Rewards wait on the track — claim any time. Tap a card to see it.",
	},
	["path.pending"] = { ru = "%s  ·  наград: %d", en = "%s  ·  rewards: %d" },
	["ranks.subtitle"] = {
		ru = "Ваш уровень — это часть, которой вы командуете. Растёт с каждым матчем.",
		en = "Your level is the unit you command. It grows with every match.",
	},
	["ranks.now"] = { ru = "СЕЙЧАС", en = "NOW" },
	["ranks.next"] = { ru = "ДАЛЬШЕ", en = "NEXT" },
	["ranks.you"] = { ru = "ВЫ", en = "YOU" },
	["ranks.level"] = { ru = "ур. %d", en = "lv %d" },
	["ranks.levelLine"] = { ru = "Уровень %d  ·  %s", en = "Level %d  ·  %s" },
	["ranks.xp"] = { ru = "Опыт %d / %d до уровня %d", en = "XP %d / %d to level %d" },
	["ranks.nextWhen"] = { ru = "с уровня %d — ещё %d", en = "from level %d — %d to go" },
	["ranks.how"] = {
		ru = "Опыт дают все матчи — за место, захваченную землю и задания дня; победа — больше всего.",
		en = "Every match gives XP — for your place, land taken and daily quests; a win gives the most.",
	},

	-- §15л Главное меню
	["menu.level"] = { ru = "Уровень %d", en = "Level %d" },
	["menu.xp"] = { ru = "%d / %d опыта", en = "%d / %d XP" },
	["menu.maxLevel"] = { ru = "Высший уровень", en = "Max level" },
	["menu.medals"] = { ru = "🏅 %s", en = "🏅 %s" },
	["menu.tokens"] = { ru = "🎫 %d", en = "🎫 %d" },
	["menu.quests"] = { ru = "ЗАДАНИЯ ДНЯ", en = "DAILY QUESTS" },
	["menu.questsNew"] = { ru = "НОВЫЕ ЧЕРЕЗ %d Ч", en = "NEW IN %d H" },
	-- Живой тест 04.12.2026: в последний час — минуты; день сменился — новые уже пришли (сервер шлёт профиль).
	["menu.questsNewMin"] = { ru = "НОВЫЕ ЧЕРЕЗ %d МИН", en = "NEW IN %d MIN" },
	["menu.questsNewNow"] = { ru = "НОВЫЕ ЗАДАНИЯ — СЕЙЧАС", en = "NEW QUESTS — NOW" },
	["countdown.h"] = { ru = "через %d ч", en = "in %d h" },
	["countdown.m"] = { ru = "через %d мин", en = "in %d min" },
	["countdown.now"] = { ru = "сейчас", en = "now" },
	["menu.questReward"] = { ru = "+%d 🏅", en = "+%d 🏅" },
	["menu.questsBonus"] = { ru = "Все три — ещё +%d 🎫", en = "All three — another +%d 🎫" },
	["menu.questsBonusDone"] = {
		ru = "Все задания дня выполнены ✔",
		en = "All daily quests done ✔",
	},
	["menu.questsEmpty"] = { ru = "Задания загружаются…", en = "Loading quests…" },
	["menu.server"] = { ru = "СЕЙЧАС НА СЕРВЕРЕ", en = "ON THIS SERVER" },
	-- §15л ч.3 хаб: список матчей и переходы
	["menu.matches"] = { ru = "ОПЕРАЦИИ", en = "OPERATIONS" },
	["menu.matchesCount"] = { ru = "серверов: %d", en = "servers: %d" },
	["menu.row.join"] = { ru = "Войти", en = "Join" },
	["menu.row.watch"] = { ru = "Смотреть", en = "Watch" },
	["menu.row.full"] = { ru = "Полон", en = "Full" },
	-- §15ц Ц2 матчи как серверы: строки плейлиста, «одному», «свой матч»
	["menu.row.teams"] = { ru = "В команду", en = "Join team" },
	["menu.row.new"] = { ru = "Войти", en = "Join" },
	["menu.row.busy"] = { ru = "Занят", en = "Busy" },
	["menu.row.back"] = { ru = "Вернуться", en = "Back" },
	["menu.status.New"] = { ru = "Новое лобби — начнёте вы", en = "New lobby — you start it" },
	["menu.nations"] = { ru = "до %d держав", en = "up to %d nations" },
	["menu.matchesHead"] = { ru = "открыто %d  ·  идёт %d", en = "%d open  ·  %d live" },
	["menu.solo"] = { ru = "Играть одному", en = "Play solo" },
	["menu.own"] = { ru = "Свой матч", en = "Own match" },
	["menu.busy"] = {
		ru = "На этом сервере уже идёт матч других игроков — войдите в его строку.",
		en = "Other players are already in a match on this server — join its row.",
	},
	["menu.tile.sound"] = { ru = "ЗВУК", en = "SOUND" },
	["setup.map"] = { ru = "КАРТА", en = "MAP" },
	["setup.mode"] = { ru = "РЕЖИМ", en = "MODE" },
	["setup.bots"] = { ru = "СИЛА БОТОВ", en = "BOT STRENGTH" },
	["setup.title.solo"] = { ru = "Играть одному", en = "Play solo" },
	["setup.title.own"] = { ru = "Свой матч", en = "Own match" },
	["setup.sub.solo"] = {
		ru = "Вы против ботов: выберите карту, режим и силу ботов.",
		en = "You versus bots: pick a map, a mode and bot strength.",
	},
	["setup.sub.own"] = {
		ru = "Матч для вас и друзей: выберите карту и режим.",
		en = "A match for you and your friends: pick a map and a mode.",
	},
	["setup.play"] = { ru = "ИГРАТЬ", en = "PLAY" },
	["setup.create"] = { ru = "СОЗДАТЬ МАТЧ", en = "CREATE MATCH" },
	["setup.here"] = { ru = "НАЧАТЬ МАТЧ", en = "START MATCH" },
	["setup.code"] = { ru = "Есть код от друга?", en = "Got a code from a friend?" },
	["setup.note.solo"] = {
		ru = "Сервер только для вас; пауза и ×2 — в меню игры.",
		en = "A server just for you; pause and ×2 are in the game menu.",
	},
	["setup.note.own"] = {
		ru = "Вы получите код — отправьте его друзьям, они войдут по нему.",
		en = "You will get a code — send it to friends, they join with it.",
	},
	["setup.note.here"] = {
		ru = "Здесь один сервер: матч начнётся на нём с этой картой и режимом.",
		en = "There is one server here: the match starts on it with this map and mode.",
	},
	["menu.matchesEmpty"] = {
		ru = "Открытых матчей пока нет — «В БОЙ» создаст новый.",
		en = "No open matches yet — «TO BATTLE» starts a new one.",
	},
	["menu.quickHint"] = {
		ru = "Быстрый вход: лобби с игроками, а если его нет — новый матч. Или выберите матч ниже.",
		en = "Quick join: a lobby with players, or a new match if there is none. Or pick a match below.",
	},
	["menu.connecting"] = { ru = "Подключение…", en = "Connecting…" },
	["menu.connectingHint"] = {
		ru = "Переносим на сервер матча…",
		en = "Moving you to the match server…",
	},
	["menu.travelFailed"] = {
		ru = "Не удалось подключиться — попробуйте ещё раз.",
		en = "Could not connect — please try again.",
	},
	["menu.toHub"] = { ru = "Переход в главное меню…", en = "Going to the main menu…" },
	-- §15л ч.7 матч по «В БОЙ», приглашение
	["menu.demo"] = { ru = "ПОКАЗ", en = "SHOWCASE" },
	["menu.status.demo"] = { ru = "Показательный бой ботов", en = "Bot showcase battle" },
	["menu.demoPlayers"] = {
		ru = "Матч начнётся, когда вы нажмёте «В БОЙ»",
		en = "The match starts when you press «TO BATTLE»",
	},
	["menu.demoHint"] = {
		ru = "Ждём игроков несколько секунд, потом выбираете место старта.",
		en = "A few seconds of waiting for players, then you pick your start.",
	},
	["menu.tutorial"] = { ru = "Обучение · 5 минут", en = "Tutorial · 5 minutes" },
	["menu.tile.invite"] = { ru = "ПРИГЛАСИТЬ", en = "INVITE" },
	["menu.inviteNo"] = {
		ru = "Приглашения сейчас недоступны",
		en = "Invites are not available right now",
	},
	-- §15л ч.4 свой матч по коду
	["menu.friends"] = { ru = "С ДРУЗЬЯМИ", en = "WITH FRIENDS" },
	-- §15ф главное меню: штабная колонка
	["menu.tagline"] = {
		ru = "Захватите больше земли, чем соседи, — союзом, торговлей или войной",
		en = "Hold more land than your neighbours — by alliance, trade or war",
	},
	["menu.hubLine"] = { ru = "Открытых матчей: %d", en = "Open matches: %d" },
	["menu.nav.arsenal"] = { ru = "Арсенал", en = "Arsenal" },
	["menu.navSub.arsenal"] = {
		ru = "особое оружие и генерал в бой",
		en = "special weapons and your general",
	},
	["menu.nav.shop"] = { ru = "Магазин", en = "Shop" },
	["menu.navSub.shop"] = {
		ru = "премиум-дорога, техника, бусты, наборы",
		en = "premium track, vehicles, boosts, bundles",
	},
	["menu.nav.wardrobe"] = { ru = "Гардероб", en = "Wardrobe" },
	["menu.navSub.wardrobe"] = { ru = "флаг, узор земли, титул", en = "flag, land pattern, title" },
	["menu.nav.ranks"] = { ru = "Путь командира", en = "Commander path" },
	["menu.navSub.ranks"] = {
		ru = "награды за каждый уровень: бесплатно и премиум",
		en = "rewards on every level: free and premium",
	},
	["menu.nav.help"] = { ru = "Как играть", en = "How to play" },
	["menu.navSub.help"] = { ru = "шесть шагов за минуту", en = "six steps in a minute" },
	["menu.nav.invite"] = { ru = "Пригласить друзей", en = "Invite friends" },
	["menu.navSub.invite"] = {
		ru = "играть вместе на этом сервере",
		en = "play together on this server",
	},
	["menu.nav.sound"] = { ru = "Звук", en = "Sound" },
	["menu.navSub.sound"] = { ru = "громкость звуков и музыки", en = "effects and music volume" },
	["menu.nav.server"] = { ru = "Настройки сервера", en = "Server settings" },
	["menu.navSub.server"] = {
		ru = "только владелец частного сервера",
		en = "private server owner only",
	},
	["menu.privateCreate"] = { ru = "Свой матч", en = "Own match" },
	["menu.codePlaceholder"] = { ru = "КОД", en = "CODE" },
	["menu.codeJoin"] = { ru = "Войти", en = "Join" },
	["menu.badCode"] = {
		ru = "Матч с таким кодом не найден — проверьте код.",
		en = "No match with this code — check the code.",
	},
	["lobby.code"] = {
		ru = "Код матча: %s — скажите друзьям: «Войти по коду» в главном меню",
		en = "Match code: %s — tell friends: «Join» with the code in the main menu",
	},
	["gamemenu.noteLeave"] = {
		ru = "«Главное меню» — выход из матча: ваша держава останется без вас.",
		en = "«Main menu» leaves the match: your nation stays without you.",
	},
	["menu.mode"] = { ru = "Режим: %s", en = "Mode: %s" },
	["menu.players"] = { ru = "Игроков %d из %d", en = "Players %d of %d" },
	["menu.status.Waiting"] = { ru = "Ждём игроков", en = "Waiting for players" },
	["menu.status.Lobby"] = { ru = "Старт через %d с", en = "Starts in %d s" },
	["menu.status.Pick"] = { ru = "Выбор старта · %d с", en = "Picking start · %d s" },
	["menu.status.Play"] = { ru = "Идёт матч · %s", en = "Match in progress · %s" },
	["menu.status.Over"] = {
		ru = "Итоги · новый матч через %d с",
		en = "Results · next match in %d s",
	},
	["menu.live"] = { ru = "ИДЁТ", en = "LIVE" },
	["menu.play"] = { ru = "В БОЙ", en = "TO BATTLE" },
	["menu.watch"] = { ru = "СМОТРЕТЬ", en = "WATCH" },
	["menu.playHint"] = {
		ru = "Ждём игроков, потом выбираете место старта",
		en = "Waiting for players, then you pick your start",
	},
	["menu.watchHint"] = {
		ru = "Вы в этом матче не играете — можно смотреть, следующий начнётся сам",
		en = "You are not in this match — watch it, the next one starts by itself",
	},
	["menu.shop"] = { ru = "МАГАЗИН", en = "SHOP" },
	["menu.weekly"] = { ru = "Предложение недели", en = "Weekly offer" },
	["menu.weeklyLeft"] = { ru = "сменится через %s", en = "changes in %s" },
	["menu.daily"] = { ru = "Награда за вход", en = "Login reward" },
	["menu.dailyStreak"] = { ru = "серия: %d дн.", en = "streak: %d d" },
	["menu.crates"] = { ru = "Ящиков: %d", en = "Crates: %d" },
	["menu.open"] = { ru = "ОТКРЫТЬ", en = "OPEN" },
	["menu.tile.shop"] = { ru = "МАГАЗИН", en = "SHOP" },
	["menu.tile.wardrobe"] = { ru = "ГАРДЕРОБ", en = "WARDROBE" },
	["menu.tile.quests"] = { ru = "ЛИДЕРЫ", en = "LEADERS" },
	["menu.tile.ranks"] = { ru = "ЗВАНИЯ", en = "RANKS" },
	["menu.tile.help"] = { ru = "КАК ИГРАТЬ", en = "HOW TO PLAY" },
	["menu.tile.server"] = { ru = "СЕРВЕР", en = "SERVER" },
	["menu.sound"] = { ru = "Звук", en = "Sound" },
	["menu.help"] = { ru = "Как играть", en = "How to play" },

	-- §15л ч.2 Командная полоса матча
	["bar.people"] = { ru = "ЛЮДИ", en = "PEOPLE" },
	["bar.attack"] = { ru = "АТАКА", en = "ATTACK" },
	["bar.money"] = { ru = "ДЕНЬГИ", en = "MONEY" },
	["bar.oil"] = { ru = "нефть %s", en = "oil %s" },
	["bar.hire"] = { ru = "НАЙМ", en = "RECRUIT" },
	["bar.build"] = { ru = "СТРОЙКА", en = "BUILD" },
	["bar.cancelBuild"] = { ru = "ОТМЕНА", en = "CANCEL" }, -- §15ё: телефон — выбрано здание, кнопка СТРОЙКА отменяет
	["bar.shop"] = { ru = "МАГАЗИН", en = "SHOP" },
	-- §15ь Л9 короткая полоса: войска дома, «в атаках», кнопка «Строить» (здания — ящиком над полосой)
	["bar.home"] = { ru = "ВОЙСКА ДОМА", en = "TROOPS HOME" },
	["bar.inAttacks"] = { ru = "в атаках %s", en = "attacking %s" },
	["bar.homeFront"] = { ru = "дома %s · в атаках %s", en = "home %s · attacking %s" }, -- телефон: ящик ВОЙСКА
	["bar.buildButton"] = { ru = "СТРОИТЬ", en = "BUILD" },
	["bar.queued"] = { ru = "+%d", en = "+%d" },
	["build.locked"] = { ru = "Нужна технология (Y)", en = "Needs a technology (Y)" },
	["bar.attackTip"] = {
		ru = "Доля людей, которая уйдёт в атаку по клику на карту",
		en = "Share of people sent when you click the map",
	},
	["bar.peopleTip"] = {
		ru = "Люди растут быстрее всего в зелёной зоне. Выше неё — пора в атаку.",
		en = "People grow fastest in the green zone. Above it — time to attack.",
	},

	-- §15ц Ц3 Экран матча: группы полосы, короткие названия, кнопки у мини-карты, пауза
	["bar.forces"] = { ru = "ВОЙСКА", en = "TROOPS" },
	["bar.army"] = { ru = "в армии %s", en = "army %s" },
	["bar.noArmy"] = { ru = "нет войск", en = "no troops" },
	["bar.lockLevel"] = { ru = "🔒каз.%d", en = "🔒bar.%d" }, -- §15ш Ш2: нужны Казармы ур. N
	["bar.lockTech"] = { ru = "🔒тех.", en = "🔒tech" }, -- §15ш Ш2: нужна технология
	["bar.lockPath"] = { ru = "🔒ур.%d", en = "🔒lv%d" }, -- §15э Э1: закрыто в профиле до уровня «Пути»
	["building.City.short"] = { ru = "Город", en = "City" },
	["building.Barracks.short"] = { ru = "Казармы", en = "Barracks" },
	["building.Factory.short"] = { ru = "Завод", en = "Factory" },
	["building.Housing.short"] = { ru = "Жильё", en = "Housing" },
	["building.OilRig.short"] = { ru = "Вышка", en = "Oil rig" },
	["building.Fort.short"] = { ru = "Форт", en = "Fort" },
	["building.Port.short"] = { ru = "Порт", en = "Port" },
	["building.Airfield.short"] = { ru = "Аэродром", en = "Airfield" },
	["building.AirDefense.short"] = { ru = "ПВО", en = "Air def." },
	["building.MissileSilo.short"] = { ru = "Шахта", en = "Silo" },
	["unit.Infantry.short"] = { ru = "Пехота", en = "Infantry" },
	["unit.Tanks.short"] = { ru = "Танки", en = "Tanks" },
	["unit.Artillery.short"] = { ru = "Артиллерия", en = "Artillery" },
	["unit.AntiAir.short"] = { ru = "ПВО", en = "Anti-air" },
	["mapbtn.menu"] = { ru = "Меню", en = "Menu" },
	["solo.paused"] = { ru = "ПАУЗА · P — продолжить", en = "PAUSED · P — resume" },

	-- §15л Меню игры (≡)
	["gamemenu.title"] = { ru = "МЕНЮ", en = "MENU" },
	["gamemenu.button"] = { ru = "Меню (Tab)", en = "Menu (Tab)" },
	["gamemenu.resume"] = { ru = "Продолжить", en = "Resume" },
	["gamemenu.help"] = { ru = "Как играть", en = "How to play" },
	["gamemenu.sound"] = { ru = "Звук", en = "Sound" },
	["gamemenu.shop"] = { ru = "Магазин", en = "Shop" },
	["gamemenu.main"] = { ru = "Главное меню", en = "Main menu" },
	["gamemenu.note"] = {
		ru = "Матч идёт дальше — в меню ваша держава не стоит на паузе.",
		en = "The match goes on — your nation is not paused while in the menu.",
	},

	-- §15л Итоги по-новому
	["result.victory"] = { ru = "ПОБЕДА", en = "VICTORY" },
	["result.defeat"] = { ru = "ПОРАЖЕНИЕ", en = "DEFEAT" },
	["result.over"] = { ru = "ИТОГИ", en = "RESULTS" },
	["result.winner"] = { ru = "Победитель: %s", en = "Winner: %s" },
	["result.tile.place"] = { ru = "МЕСТО", en = "PLACE" },
	["result.tile.placeOf"] = { ru = "%d из %d", en = "%d of %d" },
	["result.tile.peak"] = { ru = "ПИК СУШИ", en = "PEAK LAND" },
	["result.tile.time"] = { ru = "ВРЕМЯ МАТЧА", en = "MATCH TIME" },
	["result.tile.defeated"] = { ru = "ПОБЕЖДЕНО ВАМИ", en = "DEFEATED BY YOU" },
	["result.more"] = { ru = "Подробнее", en = "Details" },
	["result.less"] = { ru = "Свернуть", en = "Less" },
	["result.reward"] = { ru = "+%d опыта · +%d 🏅", en = "+%d XP · +%d 🏅" },
	["result.levelUp"] = { ru = "НОВЫЙ УРОВЕНЬ: %d!", en = "LEVEL UP: %d!" },
	["result.menu"] = { ru = "В меню", en = "Main menu" },
	["result.nextMatch"] = { ru = "СЛЕДУЮЩИЙ МАТЧ", en = "NEXT MATCH" },
	["dock.help"] = { ru = "Как играть", en = "How to play" },
	-- Док (§15з).
	["dock.build"] = { ru = "Стройка", en = "Build" },
	["dock.tech"] = { ru = "Технологии", en = "Technology" },
	["dock.diplomacy"] = { ru = "Дипломатия", en = "Diplomacy" },
	["dock.stability"] = { ru = "Стабильность", en = "Stability" },
	["dock.ping"] = { ru = "Метки", en = "Pings" },
	["dock.shop"] = { ru = "Магазин", en = "Shop" },
	["dock.quests"] = { ru = "Задания", en = "Quests" },
	["dock.wardrobe"] = { ru = "Гардероб", en = "Wardrobe" },
	["dock.server"] = { ru = "Настройки сервера", en = "Server settings" },
	["dock.sound"] = { ru = "Звук", en = "Sound" },
	-- «Часы судного дня» (§15з).
	["doom.soon"] = { ru = "☠ Часы судного дня через %s", en = "☠ Doomsday clock in %s" },
	["doom.bar"] = {
		ru = "☠ Держите ≥ %.0f%% суши (у вас %.1f%%)",
		en = "☠ Hold ≥ %.0f%% of land (you: %.1f%%)",
	},
	["doom.next"] = { ru = " · дальше %.0f%% через %s", en = " · next %.0f%% in %s" },
	["doom.you"] = {
		ru = "Вы ниже планки! Распад через %s",
		en = "You are below the bar! Collapse in %s",
	},
	["event.doomWarning"] = {
		ru = "☠ %s ниже планки судного дня",
		en = "☠ %s is below the doomsday bar",
	},
	["event.doomCollapse"] = {
		ru = "☠ %s распалась (ниже планки %.0f%%)",
		en = "☠ %s collapsed (below %.0f%%)",
	},
	["event.missileLaunched"] = {
		ru = "Ракета летит: %s → %s (%d с)",
		en = "Missile incoming: %s → %s (%d s)",
	},
	["event.missileOnYou"] = { ru = "Ракета летит на вас (%s)!", en = "Missile incoming from %s!" },
	["event.missileHit"] = {
		ru = "Удар ракеты %s: %d клеток ничьи",
		en = "%s missile strike: %d cells lost",
	},
	["event.raidIntercepted"] = {
		ru = "ПВО %s перехватила налёт %s",
		en = "%s air defense stopped a raid by %s",
	},
	["event.revoltSoon"] = {
		ru = "Провинция %s восстанет через %d с — поднимите стабильность!",
		en = "Province %s will revolt in %d s — raise stability!",
	},
	["event.missileShot"] = {
		ru = "Ракета %s сбита сетью ПВО (%s)",
		en = "%s missile shot down by %s",
	},
	["reject.needSilo"] = {
		ru = "Нужна своя ракетная шахта",
		en = "You need your own missile silo",
	},
	["reject.banned"] = { ru = "Запрет супероружия (Совет)", en = "Superweapon ban (Council)" },
	["reject.noAuction"] = { ru = "Аукциона нет", en = "No auction" },
	["reject.lowBid"] = { ru = "Ставка мала", en = "Bid too low" },
	["dev.eventNow"] = { ru = "Событие сейчас", en = "Event now" },
	["dev.silo"] = { ru = "Ракетная шахта", en = "Missile silo" },
	["dev.tradeNow"] = { ru = "Торговое судно сейчас", en = "Trade ship now" },
	["dev.botMissile"] = { ru = "Бот: ракета по вам", en = "Bot: missile on you" },
	["dev.botNuke"] = { ru = "Бот: атомная бомба по вам", en = "Bot: atom bomb on you" },
	-- Звук и музыка (§13, этап 10б)
	["sound.title"] = { ru = "Звук и настройки", en = "Sound & settings" },
	["sound.sfx"] = { ru = "Звуки: %d%%", en = "Effects: %d%%" },
	["sound.music"] = { ru = "Музыка: %d%%", en = "Music: %d%%" },
	["sound.mute"] = { ru = "Без звука", en = "Mute all" },
	["sound.unmute"] = { ru = "Вернуть звук", en = "Unmute" },
	["dev.nextSound"] = { ru = "Звуки по очереди", en = "Sounds one by one" },
	["dev.soundName"] = { ru = "Звук: %s", en = "Sound: %s" },
	["dev.nextMusic"] = { ru = "Музыка: следующая", en = "Music: next" },
	["dev.musicName"] = { ru = "Музыка: %s", en = "Music: %s" },
	["dev.selfCheck"] = { ru = "Самопроверка (итог в Output)", en = "Self-check (results in Output)" },
	["dev.resetCooldowns"] = { ru = "Способности готовы", en = "Abilities ready" },
	["dev.nextCommander"] = { ru = "Следующий генерал", en = "Next commander" },
	["dev.botAbility"] = { ru = "Бот: способности по вам", en = "Bot: abilities on you" },
	["dev.mode"] = { ru = "Режим: %s", en = "Mode: %s" },
	-- Разведка (§6.11а)
	["diplo.act.intel"] = { ru = "Разведка $%s (%d с)", en = "Scout $%s (%d s)" },
	-- §15э Э1б: разведка в блоке
	["diplo.act.intelWait"] = { ru = "⏳ Разведка через %d с", en = "⏳ Scouting in %d s" },
	["diplo.intelWait"] = {
		ru = "Разведка ещё не готова: следующая — через %d с (одна цель за раз)",
		en = "Scouting is not ready: the next one in %d s (one target at a time)",
	},
	["reject.intelCooldown"] = {
		ru = "Разведка ещё не готова — одна цель за раз",
		en = "Scouting is not ready yet — one target at a time",
	},
	["diplo.act.intelLocked"] = {
		ru = "🔒 Разведка — ур. %d «Пути»",
		en = "🔒 Scouting — Path level %d",
	},
	["diplo.intelLocked"] = {
		ru = "Разведка закрыта: откроется на ур. %d «Пути командира» или в магазине (вкладка «Техника»)",
		en = "Scouting is locked: it opens at Commander Path level %d or in the shop (Units tab)",
	},
	["unit.Intel"] = { ru = "Разведка", en = "Scouting" },
	["event.intelOnYou"] = {
		ru = "%s провела разведку против вас: ваши силы видны ей",
		en = "%s scouted you: your forces are visible to them",
	},
	["event.intelDone"] = {
		ru = "Разведка: силы %s видны %d с",
		en = "Intel: %s forces visible for %d s",
	},

	-- Режимы (§5.1, этап 8а)
	["mode.Ffa"] = { ru = "Каждый сам за себя", en = "Free for all" },
	["mode.Teams"] = { ru = "Команды", en = "Teams" },
	["mode.Blitz"] = { ru = "Блиц", en = "Blitz" },
	["mode.Mist"] = { ru = "Мгла", en = "Mist" },
	["mode.Superweapon"] = { ru = "Супероружие", en = "Superweapon" },
	["mode.CapitalHunt"] = { ru = "Охота на столицы", en = "Capital hunt" },
	["mode.desc.Ffa"] = { ru = "60% суши, до 2 союзников", en = "60% of the land, up to 2 allies" },
	["mode.desc.Teams"] = {
		ru = "Команды по месту старта, 70% суши",
		en = "Teams by start position, 70% of the land",
	},
	["mode.desc.Blitz"] = { ru = "Всё ×2 быстрее, 8 минут", en = "Everything ×2 faster, 8 minutes" },
	["mode.desc.Mist"] = {
		ru = "Малый обзор, чужие границы скрыты",
		en = "Short vision, foreign borders hidden",
	},
	["mode.desc.Superweapon"] = {
		ru = "Ракетные шахты — с начала",
		en = "Missile silos from the start",
	},
	["mode.desc.CapitalHunt"] = {
		ru = "Держи 3 столицы врагов 60 с",
		en = "Hold 3 enemy capitals for 60 s",
	},
	["mode.vote.title"] = { ru = "Голосование за режим", en = "Vote for the mode" },
	["mode.Duel"] = { ru = "Дуэль", en = "Duel" },
	["mode.desc.Duel"] = {
		ru = "1×1 или 2×2 без ботов, 45% суши, 12 минут",
		en = "1v1 or 2v2 without bots, 45% of the land, 12 minutes",
	},
	["mode.Flood"] = { ru = "Потоп", en = "Flood" },
	["mode.desc.Flood"] = {
		ru = "Каждые 2 минуты берег уходит под воду",
		en = "Every 2 minutes the coast sinks",
	},
	["hud.flood"] = { ru = "Потоп через %d с · ступень %d/%d", en = "Flood in %d s · step %d/%d" },
	["event.flood"] = {
		ru = "Вода поднялась: под водой %d клеток",
		en = "The water rose: %d cells sank",
	},
	["dev.flood"] = { ru = "Потоп: ступень сейчас", en = "Flood: step now" },
	-- Частный сервер (§5.4)
	["server.title"] = { ru = "Настройки сервера", en = "Server settings" },
	["server.open"] = { ru = "Настройки сервера (O)", en = "Server settings (O)" },
	["server.map"] = { ru = "Карта", en = "Map" },
	["server.mode"] = { ru = "Режим", en = "Mode" },
	["server.nations"] = { ru = "Держав", en = "Nations" },
	["server.bots"] = { ru = "Боты", en = "Bots" },
	["server.speed"] = { ru = "Скорость", en = "Speed" },
	["server.money"] = { ru = "Деньги", en = "Money" },
	["server.fog"] = { ru = "Туман", en = "Fog" },
	["server.diplomacy"] = { ru = "Дипломатия", en = "Diplomacy" },
	["dev.tokens"] = { ru = "+%d жетона", en = "+%d tokens" },
	["dev.xp"] = { ru = "+%d опыта", en = "+%d XP" },
	["dev.medals"] = { ru = "+%d медалей", en = "+%d medals" },
	["server.boosts"] = { ru = "Бусты", en = "Boosts" },
	["server.vote"] = { ru = "голосование", en = "vote" },
	["server.on"] = { ru = "вкл", en = "on" },
	["server.off"] = { ru = "выкл", en = "off" },
	["server.apply"] = { ru = "Применить", en = "Apply" },
	["server.close"] = { ru = "Закрыть", en = "Close" },
	["server.summary"] = {
		ru = "Частный сервер · %s · %s · держав %d · боты: %s · ×%s · $%s · туман %s · дипломатия %s",
		en = "Private server · %s · %s · %d nations · bots: %s · ×%s · $%s · fog %s · diplomacy %s",
	},
	["reject.diplomacyOff"] = {
		ru = "Дипломатия на этом сервере выключена",
		en = "Diplomacy is off on this server",
	},
	-- Профиль и магазин (§11.1, §11.2)
	["shop.open"] = { ru = "Магазин (M)", en = "Shop (M)" },
	["shop.strip"] = {
		ru = "Ур. %d · %d/%d опыта · медали %s · жетоны %d",
		en = "Lv %d · %d/%d XP · medals %s · tokens %d",
	},
	["shop.note"] = {
		ru = "Бусты — по одному каждого вида за матч: за жетон штаба (жетоны — награды «Пути командира») или за Robux. В дуэли бустов нет.",
		en = "Boosts: one of each kind per match, for a HQ token (Commander Path rewards) or Robux. No boosts in duels.",
	},
	["shop.boosts"] = { ru = "Бусты в матче", en = "Match boosts" },
	-- §15л ч.9 витрины
	["shop.title"] = { ru = "МАГАЗИН", en = "SHOP" },
	["shop.tabSeason"] = { ru = "Премиум и ящики", en = "Premium & crates" },
	-- §15я Магазин 2.0.
	["shop.tabMain"] = { ru = "Главное", en = "Featured" },
	["shop.tabPath"] = { ru = "Путь", en = "Path" },
	["shop.tag.hit"] = { ru = "ХИТ", en = "BEST SELLER" },
	["shop.tag.new"] = { ru = "НОВОЕ", en = "NEW" },
	["shop.tag.newbie"] = { ru = "НОВИЧКАМ", en = "FOR NEWCOMERS" },
	["shop.tag.saving"] = { ru = "ВЫГОДНО −%d%%", en = "SAVE %d%%" },
	["shop.toPath"] = { ru = "Открыть «Путь командира»", en = "Open Commander Path" },
	["shop.buyPremium"] = { ru = "Открыть премиум — R$ %d", en = "Unlock premium — R$ %d" },
	["shop.buyPremiumPlus"] = {
		ru = "Премиум + %d уровней — R$ %d",
		en = "Premium + %d levels — R$ %d",
	},
	["shop.premiumGives"] = {
		ru = "• Техника раньше: %s\n• Улучшения навсегда: %d · эксклюзивная косметика: %d\n• Медали: %s · ящики: %d · бусты в запас: %d",
		en = "• Vehicles earlier: %s\n• Permanent upgrades: %d · exclusive cosmetics: %d\n• Medals: %s · crates: %d · stocked boosts: %d",
	},
	["shop.premiumUnit"] = { ru = "%s ур. %d (вместо %d)", en = "%s lv %d (not %d)" },
	["shop.premiumOwned"] = { ru = "Премиум-дорога ваша ✔", en = "Premium track owned ✔" },
	["shop.weeklyLeft"] = { ru = "Сменится через %s", en = "Changes in %s" },
	["shop.hoursMinutes"] = { ru = "%d ч %d мин", en = "%dh %dm" },
	["shop.xpBoostTitle"] = { ru = "Ускоритель опыта", en = "XP booster" },
	["shop.xpBoostDesc"] = {
		ru = "×%d опыта за матчи — быстрее по «Пути командира». С VIP перемножается, повторная покупка продлевает срок.",
		en = "×%d match XP — climb the Commander Path faster. Stacks with VIP; buying again extends the time.",
	},
	["shop.xpBoostOn"] = {
		ru = "Активен ×%d · ещё %s (купите ещё — срок продлится)",
		en = "Active ×%d · %s left (buy more to extend)",
	},
	["shop.xpBoostBuy"] = { ru = "%s — R$ %d", en = "%s — R$ %d" },
	["shop.hours24"] = { ru = "24 часа", en = "24 hours" },
	["shop.days7"] = { ru = "7 дней", en = "7 days" },
	["shop.buyCrates"] = { ru = "%d шт. — R$ %d", en = "×%d — R$ %d" },
	["shop.ownedPath"] = { ru = "Есть ✔ — с «Пути»", en = "Owned ✔ — from the Path" },
	["shop.passOnPath"] = {
		ru = "навсегда · или бесплатно на премиум-дороге, ур. %d (купили — там будет +%d медалей)",
		en = "forever · or free on the premium track, lv %d (bought — you get +%d medals there)",
	},
	["shop.unlockDesc2"] = {
		ru = "«Путь»: бесплатно ур. %d, с премиумом ур. %d. Купили сейчас — на дороге вместо неё +%d медалей.",
		en = "Path: free at lv %d, premium at lv %d. Buy now — the track gives +%d medals instead.",
	},
	["shop.unlockAllPartly"] = {
		ru = "часть уже открыта — докупите остальное по одной",
		en = "partly unlocked — buy the rest one by one",
	},
	["shop.levelsToBonus"] = {
		ru = "после 100-го — в бонусные сундуки",
		en = "after lv 100 — into bonus chests",
	},
	["shop.PathPremiumPlus"] = { ru = "Премиум + 10 уровней", en = "Premium + 10 levels" },
	["shop.Levels5"] = { ru = "+5 уровней «Пути»", en = "+5 Path levels" },
	["shop.XpBoost1"] = { ru = "Ускоритель опыта, 24 ч", en = "XP booster, 24 h" },
	["shop.XpBoost7"] = { ru = "Ускоритель опыта, 7 дней", en = "XP booster, 7 days" },
	["shop.ParadeSet"] = { ru = "Парадный набор", en = "Parade set" },
	["shop.desc.PathPremiumPlus"] = {
		ru = "премиум-дорога навсегда и сразу +%d уровней — награды обеих дорог ждут",
		en = "the premium track forever plus %d levels now — rewards of both tracks wait",
	},
	["shop.desc.Levels5"] = {
		ru = "сразу +%d уровней «Пути командира» и их награды; после 100-го — бонусы",
		en = "+%d Commander Path levels now with their rewards; after lv 100 — bonuses",
	},
	["shop.desc.XpBoost1"] = {
		ru = "×%d опыта за матчи, %d ч; продлевается",
		en = "×%d match XP for %d h; extends",
	},
	["shop.desc.XpBoost7"] = {
		ru = "×%d опыта за матчи, %d ч; продлевается",
		en = "×%d match XP for %d h; extends",
	},
	["shop.desc.ParadeSet"] = {
		ru = "Эксклюзив магазина: узор «Звёзды», вспышка «Снег», титул «Генералиссимус». Только вид.",
		en = "Shop exclusive: «Stars» pattern, «Snow» flash, «Generalissimo» title. Cosmetic only.",
	},
	-- §15э Э1: закрытая техника.
	["shop.tabUnits"] = { ru = "Техника", en = "Vehicles" },
	["shop.unlockAll"] = { ru = "Вся техника", en = "All vehicles" },
	["shop.unlockDesc"] = {
		ru = "Бесплатно откроется на ур. %d «Пути командира». Или откройте сразу — навсегда.",
		en = "Unlocks free at Commander Path level %d. Or unlock it now — forever.",
	},
	["shop.unlockAllDesc"] = {
		ru = "Танки, артиллерия, ПВО и ракетная шахта — сразу и навсегда. Дешевле, чем по отдельности.",
		en = "Tanks, artillery, anti-air and the missile silo — now and forever. Cheaper than one by one.",
	},
	["shop.unlockAt"] = {
		ru = "откроется на ур. %d · у вас ур. %d",
		en = "unlocks at lv %d · you are lv %d",
	},
	["shop.unlockOpen"] = {
		ru = "Открыто ✔ — можно нанимать в матче",
		en = "Unlocked ✔ — available in matches",
	},
	["shop.tagOpen"] = { ru = "ОТКРЫТО ✔", en = "UNLOCKED ✔" },
	["shop.stockBtn"] = { ru = "×%d", en = "×%d" },
	["shop.stockHave"] = { ru = "в запасе %d · жетонов %d", en = "in stock %d · tokens %d" },
	["shop.tagUsed"] = { ru = "ВЗЯТ", en = "USED" },
	["shop.tagOwned"] = { ru = "ЕСТЬ ✔", en = "OWNED ✔" },
	["shop.tagBought"] = { ru = "ВЗЯТО", en = "CLAIMED" },
	["shop.forever"] = { ru = "навсегда", en = "forever" },
	["shop.passes"] = { ru = "Навсегда", en = "Permanent" },
	["shop.packs"] = { ru = "Наборы", en = "Bundles" },
	["shop.robux"] = { ru = "R$ %d", en = "R$ %d" },
	["shop.useToken"] = { ru = "Жетон", en = "Token" },
	["shop.useStock"] = { ru = "Запас: %d", en = "Stock: %d" },
	["shop.used"] = { ru = "взят в этом матче", en = "used this match" },
	["shop.onlyMatch"] = {
		ru = "только в матче (купленный — в запас)",
		en = "in a match only (bought goes to stock)",
	},
	["shop.noBoosts"] = { ru = "в этом режиме бустов нет", en = "no boosts in this mode" },
	["shop.owned"] = { ru = "Куплено ✔", en = "Owned ✔" },
	["shop.bought"] = { ru = "Уже взят", en = "Claimed" },
	["shop.soon"] = { ru = "Этот товар скоро появится", en = "Coming soon" },
	["shop.reward"] = { ru = "За матч: +%d опыта, +%d медалей", en = "Match: +%d XP, +%d medals" },
	["shop.levelUp"] = { ru = "новый уровень %d!", en = "level %d!" },
	["shop.hintRecruit"] = {
		ru = "В магазине (M) есть «Набор новобранца» — один раз, до 10-го уровня",
		en = "The Shop (M) has a one-time Recruit Bundle until level 10",
	},
	["shop.Mobilize"] = { ru = "Мобилизация", en = "Mobilization" },
	["shop.Loan"] = { ru = "Военный заём", en = "War loan" },
	["shop.Research"] = { ru = "Срочное исследование", en = "Rush research" },
	["shop.Reserve"] = { ru = "Резерв генерала", en = "Commander reserve" },
	["shop.HQ"] = { ru = "Штаб", en = "Headquarters" },
	["shop.Intel"] = { ru = "Разведуправление", en = "Intelligence bureau" },
	["shop.Vip"] = { ru = "VIP", en = "VIP" },
	["shop.AllCommanders"] = { ru = "Все генералы", en = "All commanders" },
	["shop.Recruit"] = { ru = "Набор новобранца", en = "Recruit bundle" },
	["shop.Medals"] = { ru = "Медали", en = "Medals" },
	["shop.Tokens"] = { ru = "Жетоны штаба", en = "HQ tokens" },
	["shop.desc.Mobilize"] = {
		ru = "+%d%% войск в гарнизоне сразу",
		en = "+%d%% garrison troops now",
	},
	["shop.desc.Loan"] = { ru = "+$%s сразу", en = "+$%s now" },
	["shop.desc.Research"] = {
		ru = "текущее исследование — сразу",
		en = "finish the current research",
	},
	["shop.desc.Reserve"] = {
		ru = "способности генерала — снова готовы",
		en = "commander abilities ready again",
	},
	["shop.desc.HQ"] = { ru = "+%d линия найма, +%d%% дохода", en = "+%d recruit line, +%d%% income" },
	["shop.desc.Intel"] = { ru = "разведка −%d%%, видно %d с", en = "intel −%d%%, lasts %d s" },
	["shop.desc.Vip"] = {
		ru = "×%s опыта и медалей",
		en = "×%s XP and medals",
	},
	["shop.desc.AllCommanders"] = {
		ru = "все генералы сразу, без уровней",
		en = "all commanders now, no levels",
	},
	["shop.desc.Recruit"] = { ru = "%d жетона и %s медалей", en = "%d tokens and %s medals" },
	["shop.desc.Medals"] = { ru = "%d жетонов и %s медалей", en = "%d tokens and %s medals" },
	["shop.desc.Tokens"] = { ru = "%d жетона и %s медалей", en = "%d tokens and %s medals" },
	-- Этап 9б (§11.3)
	["shop.Guards"] = { ru = "Гвардия", en = "Guards" },
	["shop.Airstrike"] = { ru = "Авиаудар", en = "Airstrike" },
	["shop.Squadron"] = { ru = "Эскадра", en = "Squadron" },
	["shop.AirWing"] = { ru = "Авиакрыло", en = "Air wing" },
	["shop.desc.Guards"] = {
		ru = "танки 2⭐: %d%% силы державы (не меньше %d)",
		en = "2⭐ tanks: %d%% of your power (at least %d)",
	},
	["shop.desc.Airstrike"] = {
		ru = "по клетке: фронты врага там −%d%%",
		en = "on a cell: enemy fronts there −%d%%",
	},
	["shop.desc.Squadron"] = {
		ru = "эсминец и транспорт у вашего порта",
		en = "a destroyer and a transport at your port",
	},
	["shop.desc.AirWing"] = {
		ru = "истребитель и бомбардировщик у аэродрома",
		en = "a fighter and a bomber at your airfield",
	},
	["shop.Crate1"] = { ru = "Ящик снабжения", en = "Supply crate" },
	["shop.Crate5"] = { ru = "5 ящиков снабжения", en = "5 supply crates" },
	["shop.PathPremium"] = {
		ru = "Премиум-дорога «Пути командира»",
		en = "Commander Path premium track",
	},
	["shop.Weekly"] = { ru = "Предложение недели", en = "Weekly offer" },
	["shop.Weekly2"] = { ru = "Предложение недели", en = "Weekly offer" },
	["shop.Weekly3"] = { ru = "Предложение недели", en = "Weekly offer" },
	["shop.Weekly4"] = { ru = "Предложение недели", en = "Weekly offer" },
	["shop.desc.Crate1"] = { ru = "%d ящик — шансы ниже", en = "%d crate — odds below" },
	["shop.desc.Crate5"] = { ru = "%d ящиков — шансы ниже", en = "%d crates — odds below" },
	["shop.desc.PathPremium"] = { -- §15ю Ю1
		ru = "навсегда: техника раньше, улучшения, 19 эксклюзивных косметик, бусты и ящики на каждом уровне",
		en = "forever: vehicles earlier, upgrades, 19 exclusive cosmetics, boosts and crates on every level",
	},
	["shop.weeklyDesc"] = { ru = "%s · сменится через %s", en = "%s · changes in %s" },
	-- §15ю Ю1: премиум-дорога в магазине.
	["shop.premiumWaits"] = {
		ru = "Купите — и сразу заберёте премиум-награды всех пройденных уровней (%d), а дальше — на каждом новом.",
		en = "Buy it and instantly claim premium rewards for all levels you reached (%d), then one on every new level.",
	},
	["shop.premiumOn"] = {
		ru = "Премиум-дорога ваша навсегда ✔ · ждут наград: %d (окно «Путь командира»)",
		en = "The premium track is yours forever ✔ · rewards waiting: %d (Commander Path window)",
	},
	["shop.seasonNext"] = {
		ru = "Уровень %d: бесплатно — %s; премиум — %s",
		en = "Level %d: free — %s; premium — %s",
	},
	["shop.crates"] = { ru = "Ящики снабжения", en = "Supply crates" },
	["shop.crateLine"] = {
		ru = "Ящиков: %d · джекпот гарантирован не позже чем через %d",
		en = "Crates: %d · jackpot guaranteed within %d",
	},
	["shop.openCrate"] = { ru = "Открыть", en = "Open" },
	["shop.odds"] = { ru = "Шансы:", en = "Odds:" },
	["shop.odds.medalsS"] = { ru = "300 медалей", en = "300 medals" },
	["shop.odds.medalsM"] = { ru = "800 медалей", en = "800 medals" },
	["shop.odds.token"] = { ru = "жетон", en = "token" },
	["shop.odds.unit"] = { ru = "платная часть", en = "a paid unit" },
	["shop.odds.jackpot"] = {
		ru = "джекпот (5 жетонов, 2000 медалей)",
		en = "jackpot (5 tokens, 2000 medals)",
	},
	["shop.pity"] = {
		ru = "Гарантия: %d-й ящик подряд без джекпота — джекпот. Ящики дают и бесплатно: «Путь командира», награда за вход.",
		en = "Guarantee: the %dth crate in a row without a jackpot is a jackpot. Crates are also free: Commander Path, login reward.",
	},
	["shop.daysHours"] = { ru = "%d дн. %d ч", en = "%dd %dh" },
	["shop.r.medals"] = { ru = "+%s медалей", en = "+%s medals" },
	["shop.r.tokens"] = { ru = "+%d жетон.", en = "+%d tokens" },
	["shop.r.crates"] = { ru = "+%d ящ.", en = "+%d crates" },
	-- Зрелищная война (§15б).
	["warfx.war"] = { ru = "⚔ ВОЙНА ⚔", en = "⚔ WAR ⚔" },
	["warfx.offensive"] = { ru = "НАСТУПЛЕНИЕ!", en = "OFFENSIVE!" },
	["warfx.vs"] = { ru = "%s → %s", en = "%s → %s" },
	["fx.built"] = { ru = "Готово!", en = "Done!" },
	["fx.go"] = { ru = "В БОЙ!", en = "FIGHT!" },
	["defeat.title"] = { ru = "ДЕРЖАВА ПАЛА", en = "YOUR NATION HAS FALLEN" },
	["defeat.report"] = { ru = "БОЕВОЙ ОТЧЁТ", en = "BATTLE REPORT" },
	["party.kicker"] = { ru = "ЗВЕНО", en = "SQUAD" },
	["party.title"] = { ru = "ОТРЯД", en = "PARTY" },
	["party.hint"] = {
		ru = "Соберите друзей: в матч отряд едет вместе, ведёт лидер.",
		en = "Gather friends: the party goes to a match together, led by the leader.",
	},
	["party.invite"] = { ru = "ПРИГЛАСИТЬ", en = "INVITE" },
	["party.leave"] = { ru = "ВЫЙТИ", en = "LEAVE" },
	["party.member"] = { ru = "%s · ур. %d", en = "%s · lv %d" },
	["party.leader"] = { ru = "лидер", en = "leader" },
	["party.inviteKicker"] = { ru = "ОТРЯД", en = "PARTY" },
	["party.inviteTitle"] = { ru = "ПРИГЛАСИТЬ", en = "INVITE" },
	["party.here"] = { ru = "НА ЭТОМ СЕРВЕРЕ", en = "ON THIS SERVER" },
	["party.search"] = { ru = "Поиск по имени", en = "Search by name" },
	["party.empty"] = {
		ru = "Здесь пока никого — позовите друзей.",
		en = "Nobody here yet — invite friends.",
	},
	["party.friends"] = { ru = "ПРИГЛАСИТЬ ДРУЗЕЙ", en = "INVITE FRIENDS" },
	["party.inviteOne"] = { ru = "ПРИГЛАСИТЬ", en = "INVITE" },
	["party.sent"] = { ru = "ОТПРАВЛЕНО", en = "SENT" },
	["party.level"] = { ru = "УР. %d", en = "LV %d" },
	["party.invited"] = {
		ru = "<b>%s</b> зовёт вас в отряд · %d с",
		en = "<b>%s</b> invites you to a party · %d s",
	},
	["party.accept"] = { ru = "ПРИНЯТЬ", en = "ACCEPT" },
	["party.decline"] = { ru = "НЕТ", en = "NO" },
	["reject.partyLeaderOnly"] = {
		ru = "В отряде звать и вести в матч может только лидер",
		en = "Only the party leader can invite and start a match",
	},
	["reject.partyTaken"] = { ru = "Игрок уже в отряде", en = "That player is already in a party" },
	["reject.partyFull"] = { ru = "Отряд полон", en = "The party is full" },
	["reject.partyExpired"] = { ru = "Приглашение устарело", en = "The invite has expired" },
	["defeat.place"] = { ru = "МЕСТО", en = "RANK" },
	["defeat.warheads"] = { ru = "РАКЕТЫ", en = "MISSILES" },
	["defeat.level"] = { ru = "УРОВЕНЬ %d", en = "LEVEL %d" },
	["defeat.command"] = { ru = "ПРИНЯТЬ КОМАНДОВАНИЕ", en = "TAKE COMMAND" },
	["defeat.commandOf"] = {
		ru = '<font color="%s">■</font> %s · №%d из %d',
		en = '<font color="%s">■</font> %s · #%d of %d',
	},
	["defeat.next"] = { ru = "СЛЕДУЮЩИЙ МАТЧ", en = "NEXT MATCH" },
	["defeat.nextSub"] = { ru = "быстрый вход", en = "quick join" },
	["defeat.nextSolo"] = { ru = "заново против ботов", en = "again vs bots" },
	["reject.commandMode"] = {
		ru = "В этом режиме державу не взять",
		en = "Not available in this mode",
	},
	["reject.commandAlive"] = { ru = "Ваша держава ещё жива", en = "Your nation is still alive" },
	["reject.commandUsed"] = {
		ru = "Командование уже принимали в этом матче",
		en = "You already took command this match",
	},
	["reject.commandLate"] = { ru = "Матч почти кончился", en = "The match is almost over" },
	["reject.commandNoBot"] = { ru = "Нет свободных держав ботов", en = "No bot nations left" },
	["defeat.by"] = {
		ru = "Вас добил %s · продержались %s",
		en = "Finished off by %s · lasted %s",
	},
	["defeat.nobody"] = {
		ru = "Восстание или вода · продержались %s",
		en = "Revolt or flood · lasted %s",
	},
	["defeat.peak"] = { ru = "ПИК СУШИ", en = "PEAK LAND" },
	["defeat.cities"] = { ru = "ВЗЯТО ГОРОДОВ", en = "CITIES TAKEN" },
	["defeat.tasks"] = { ru = "ЗАДАЧ ВЫПОЛНЕНО", en = "TASKS DONE" },
	["defeat.trophies"] = { ru = "ТРОФЕИ", en = "LOOT" },
	["defeat.watch"] = { ru = "Смотреть", en = "Watch" },
	["defeat.again"] = { ru = "Новый матч", en = "New match" },
	["defeat.menu"] = { ru = "В меню", en = "Menu" },
	["spectate.off"] = { ru = "Следить за лидером", en = "Follow the leader" },
	["spectate.on"] = { ru = "Слежу за лидером ✓", en = "Following the leader ✓" },
	["result.mine"] = {
		ru = "Ваш матч: взято городов %s · задач %s · трофеи $%s",
		en = "Your match: cities taken %s · tasks %s · loot $%s",
	},
	["diplo.offer.more"] = { ru = "ещё предложений: %d", en = "%d more offers" },
	-- §15й Й7: окно державы
	["nation.player"] = { ru = "игрок", en = "player" },
	["nation.group.war"] = { ru = "ВОЙНА", en = "WAR" },
	["nation.group.diplo"] = { ru = "ДИПЛОМАТИЯ", en = "DIPLOMACY" },
	["nation.group.intel"] = { ru = "РАЗВЕДКА", en = "INTELLIGENCE" },
	["nation.group.more"] = { ru = "ЕЩЁ", en = "MORE" },
	["nation.act.declare"] = { ru = "Объявить войну", en = "Declare war" },
	["nation.act.front"] = { ru = "К фронту", en = "To the front" },
	["nation.act.peace"] = { ru = "Предложить мир", en = "Offer peace" },
	["nation.act.demand"] = { ru = "Требование", en = "Demand land" },
	["nation.act.alliance"] = { ru = "Союз", en = "Alliance" },
	["nation.act.pact"] = { ru = "Пакт", en = "Pact" },
	["nation.act.trade"] = { ru = "Торговля", en = "Trade" },
	["nation.act.trust"] = { ru = "Полное доверие", en = "Full trust" },
	["nation.act.gift"] = { ru = "Подарок", en = "Gift" },
	["nation.act.intel"] = { ru = "Разведка", en = "Intelligence" },
	["nation.act.capital"] = { ru = "К столице", en = "To the capital" },
	["nation.act.diplomacy"] = { ru = "Вся дипломатия", en = "All diplomacy" },
	["nation.more"] = { ru = "Ещё (%d)", en = "More (%d)" }, -- §15ь Л10: подарок, договоры, разведка, история
	["nation.less"] = { ru = "Скрыть", en = "Hide" },
	["nation.hint.declare"] = {
		ru = "Мобилизация %d с, потом фронт",
		en = "Mobilization %d s, then the front",
	},
	["nation.hint.front"] = { ru = "Камера к линии фронта", en = "Camera to the front line" },
	["nation.hint.peace"] = {
		ru = "Белый мир, уступка или капитуляция",
		en = "White peace, concession or surrender",
	},
	["nation.hint.demand"] = {
		ru = "Отдать провинцию у границы — или война",
		en = "Hand over a border province — or war",
	},
	["nation.hint.alliance"] = {
		ru = "Общее снабжение, побеждаете вместе",
		en = "Shared supply, win together",
	},
	["nation.hint.pact"] = { ru = "Ненападение %d мин", en = "No attacks for %d min" },
	["nation.hint.trade"] = { ru = "+%d%% дохода обоим", en = "+%d%% income for both" },
	["nation.hint.trust"] = {
		ru = "Удар через союзника, общий обзор",
		en = "Strike through the ally, shared vision",
	},
	["nation.hint.gift"] = { ru = "Передать $%s", en = "Send $%s" },
	["nation.hint.intel"] = { ru = "$%s · сила видна %d с", en = "$%s · strength visible %d s" },
	["nation.hint.capital"] = { ru = "Камера к столице", en = "Camera to the capital" },
	["nation.hint.diplomacy"] = {
		ru = "Переводы, эмбарго, история",
		en = "Transfers, embargo, history",
	},
	["nation.warn.betray"] = {
		ru = "Договор порвётся — метка «Предатель»",
		en = "Breaks the treaty — «Traitor» mark",
	},
	["nation.why.cooldown"] = { ru = "Мир ещё %d с", en = "Peace for %d more s" },
	["nation.why.mobilizing"] = { ru = "Идёт мобилизация", en = "Mobilizing" },
	["nation.why.breaking"] = { ru = "Договор рвётся", en = "Treaty is breaking" },
	["nation.why.trustWait"] = { ru = "Через %s", en = "In %s" },
	["nation.why.money"] = { ru = "Не хватает денег", en = "Not enough money" },
	["nation.why.locked"] = { ru = "Откроется на ур. %d", en = "Unlocks at level %d" },
	["nation.why.known"] = { ru = "Сила уже видна", en = "Strength already visible" },
	["nation.why.intelWait"] = { ru = "Через %d с", en = "In %d s" },
	["nation.rel.peace"] = { ru = "МИР", en = "PEACE" },
	["nation.rel.pact"] = { ru = "ПАКТ", en = "PACT" },
	["nation.rel.alliance"] = { ru = "СОЮЗ", en = "ALLIANCE" },
	["nation.rel.trust"] = { ru = "ПОЛНОЕ ДОВЕРИЕ", en = "FULL TRUST" },
	["nation.rel.war"] = { ru = "ВОЙНА", en = "WAR" },
	["nation.rel.mobilizing"] = { ru = "МОБИЛИЗАЦИЯ", en = "MOBILIZING" },
	["nation.rel.traitor"] = { ru = "ПРЕДАТЕЛЬ", en = "TRAITOR" },
	["nation.cmp.land"] = { ru = "СУША", en = "LAND" },
	["nation.cmp.power"] = { ru = "СИЛА", en = "STRENGTH" },
	["nation.cmp.cities"] = { ru = "ГОРОДА", en = "CITIES" },
	["nation.cmp.you"] = { ru = "у вас: %s", en = "you: %s" },
	["nation.bal.mine"] = { ru = "Перевес у вас ×%s", en = "You are ×%s stronger" },
	["nation.bal.theirs"] = { ru = "Перевес у них ×%s", en = "They are ×%s stronger" },
	["nation.bal.even"] = { ru = "Силы примерно равны", en = "Roughly equal strength" },
	["nation.bal.hidden"] = {
		ru = "Сила скрыта — нужна разведка",
		en = "Strength hidden — use intelligence",
	},
	["nation.sent"] = { ru = "Отправлено: %s → %s", en = "Sent: %s → %s" },
	["nation.gifted"] = { ru = "Подарок $%s → %s", en = "Gift $%s → %s" },
	["nation.intelSent"] = { ru = "Разведка: %s", en = "Intelligence: %s" },
	["finale.title"] = { ru = "ФИНАЛ", en = "FINAL" },
	["finale.near"] = {
		ru = "%s — %s%% из %s%%: все против лидера, фронты против него +%d%%",
		en = "%s — %s%% of %s%%: everyone vs the leader, fronts against them +%d%%",
	},
	["finale.nearMe"] = {
		ru = "Вы — %s%% из %s%%: держитесь, против вас все",
		en = "You — %s%% of %s%%: hold on, everyone is against you",
	},
	["finale.time"] = {
		ru = "До конца %s — побеждает тот, у кого больше суши",
		en = "%s left — the biggest land wins",
	},
	["finale.stripNear"] = {
		ru = "%s · %s%% / %s%% · против лидера фронты +%d%%",
		en = "%s · %s%% / %s%% · fronts vs the leader +%d%%",
	},
	["finale.stripNearMe"] = {
		ru = "Вы лидер · %s%% / %s%% · против вас фронты +%d%%",
		en = "You lead · %s%% / %s%% · fronts against you +%d%%",
	},
	["finale.nearOurs"] = {
		ru = "Ваш союз (%s) — %s%% из %s%%: держитесь, против вас все",
		en = "Your alliance (%s) — %s%% of %s%%: hold on, everyone is against you",
	},
	["finale.stripNearOurs"] = {
		ru = "Ваш союз (%s) · %s%% / %s%% · против вас фронты +%d%%",
		en = "Your alliance (%s) · %s%% / %s%% · fronts against you +%d%%",
	},
	["finale.stripTime"] = { ru = "до конца %s · лидер %s %s%%", en = "%s left · leader %s %s%%" },
	["warfx.triumph"] = { ru = "⭐ ТРИУМФ ⭐", en = "⭐ TRIUMPH ⭐" },
	["warfx.underdog"] = { ru = "ДАВИД И ГОЛИАФ", en = "DAVID AND GOLIATH" },
	["fx.trophy"] = { ru = "+$%s трофей", en = "+$%s loot" },
	["fx.triumph"] = { ru = "ТРИУМФ · фронты +%d%% · %d с", en = "TRIUMPH · fronts +%d%% · %d s" },
	["event.trophy"] = { ru = "Трофей: +$%s за город %s", en = "Loot: +$%s for the city of %s" },
	["event.trophyLost"] = { ru = "%s взял ваш город %s: −$%s", en = "%s took your city of %s: −$%s" },
	["event.triumph"] = {
		ru = "ТРИУМФ: столица %s взята, +$%s — фронты +%d%% на %d с",
		en = "TRIUMPH: %s's capital taken, +$%s — fronts +%d%% for %d s",
	},
	["event.scorched"] = {
		ru = "Авиаудар %s: выжжено %d клеток %s — %d с занять их может только он",
		en = "%s's airstrike scorched %d cells of %s — only they can claim them for %d s",
	},
	["event.underdog"] = {
		ru = "«Давид и Голиаф»: %s победил %s, который был сильнее ×%s (+$%s)",
		en = "David and Goliath: %s beat %s, who was ×%s stronger (+$%s)",
	},
	-- §15м: живой фронт и зрелищный матч.
	["fx.breakthrough"] = { ru = "ПРОРЫВ ×%s", en = "BREAKTHROUGH ×%s" },
	["fx.breakthroughPop"] = { ru = "ПРОРЫВ!", en = "BREAKTHROUGH!" },
	-- §15н Прогноз фронта (FrontForecast.lines)
	["forecast.state.free"] = { ru = "Свободно", en = "Unopposed" },
	["forecast.state.stalled"] = { ru = "Стоит", en = "Stalled" },
	["forecast.state.slow"] = { ru = "Медленно", en = "Slow" },
	["forecast.state.advance"] = { ru = "Наступает", en = "Advancing" },
	["forecast.state.breakthrough"] = { ru = "Прорыв", en = "Breakthrough" },
	["forecast.enemy.free"] = { ru = "Обороны нет", en = "No defense" },
	["forecast.enemy.stalled"] = { ru = "Держитесь", en = "Holding" },
	["forecast.enemy.slow"] = { ru = "Враг ползёт", en = "Enemy creeping" },
	["forecast.enemy.advance"] = { ru = "Отступаем", en = "Falling back" },
	["forecast.enemy.breakthrough"] = { ru = "Прорыв врага", en = "Enemy breakthrough" },
	["forecast.why.supply"] = { ru = "нет снабжения", en = "no supply" },
	["forecast.why.fortLine"] = { ru = "укреплённая линия", en = "fortified line" },
	["forecast.why.forts"] = { ru = "укрепления", en = "forts" },
	["forecast.why.river"] = { ru = "река", en = "river" },
	["forecast.why.terrain"] = { ru = "местность", en = "terrain" },
	["forecast.why.ability"] = { ru = "способность генерала", en = "general's ability" },
	["forecast.why.garrison"] = { ru = "мало войск", en = "outnumbered" },
	["forecast.need"] = { ru = "+%s до ×%s", en = "+%s for ×%s" },
	["forecast.needDef"] = { ru = "+%s обороны остановят", en = "+%s defense stops it" },
	["forecast.lasts"] = { ru = "войск на ~%d с", en = "troops last ~%ds" },
	["forecast.retreat"] = { ru = "Лучше отступить", en = "Better retreat" },
	-- §15н ч.2: прогноз до атаки (подсказка над картой)
	["forecast.preview"] = { ru = "Атака сейчас: %s", en = "Attack now: %s" },
	["forecast.previewReinforce"] = { ru = "Подкрепление: %s → %s", en = "Reinforce: %s → %s" },
	["forecast.previewDeclare"] = { ru = "Если начать войну: %s", en = "If you go to war: %s" },
	["forecast.previewGuess"] = {
		ru = "оценка: силы врага скрыты",
		en = "estimate: enemy strength hidden",
	},
	["fx.cityTaken"] = { ru = "+ Город", en = "+ City" },
	["fx.cityLost"] = { ru = "− Город", en = "− City" },
	["fx.eliminated"] = { ru = "%s выбывает!", en = "%s is out!" },
	["fx.giant"] = {
		ru = "СВЕРХДЕРЖАВА · фронт +%d%% · потери −%d%%",
		en = "SUPERPOWER · front +%d%% · losses −%d%%",
	},
	["shop.crateFreeOnly"] = { -- живой тест 04.12.2026: к релизу ящики не продаются
		ru = "Ящики не продаются — только бесплатно.",
		en = "Crates are not sold — free only.",
	},
	["shop.crateRestricted"] = {
		ru = "Недоступно в вашем регионе (правила Roblox о платных случайных наградах)",
		en = "Not available in your region (Roblox rules on paid random items)",
	},
	["shop.pickTarget"] = {
		ru = "Авиаудар: нажмите на землю врага",
		en = "Airstrike: tap enemy land",
	},
	["shop.daily"] = { ru = "Награда за вход, день %d: %s", en = "Login reward, day %d: %s" },
	["shop.crateOpened"] = { ru = "Ящик: %s", en = "Crate: %s" },
	["shop.jackpot"] = { ru = "ДЖЕКПОТ!", en = "JACKPOT!" },
	["reject.noCrates"] = { ru = "Ящиков нет", en = "No crates" },
	["reject.nothingToClaim"] = {
		ru = "Наград пока нет — наберите опыт",
		en = "No rewards yet — earn more XP",
	}, -- §15щ Щ1
	["reject.noPort"] = { ru = "Нужен свой порт", en = "You need a port" },
	["reject.noAirfield"] = { ru = "Нужен свой аэродром", en = "You need an airfield" },
	-- Гардероб и косметика (§11.4)
	["wardrobe.open"] = { ru = "Гардероб (K)", en = "Wardrobe (K)" },
	["wardrobe.patterns"] = { ru = "Узор территории", en = "Territory pattern" },
	["wardrobe.captures"] = { ru = "Вспышка захвата", en = "Capture flash" },
	["wardrobe.titles"] = { ru = "Титул", en = "Title" },
	["wardrobe.flag"] = { ru = "Флаг державы", en = "Nation flag" },
	["wardrobe.equip"] = { ru = "Надеть", en = "Wear" },
	["wardrobe.unequip"] = { ru = "Снять", en = "Remove" },
	["wardrobe.buy"] = { ru = "Купить %d 🏅", en = "Buy %d 🏅" },
	["wardrobe.level"] = { ru = "🔒 ур. %d", en = "🔒 lv %d" },
	["wardrobe.pass"] = { ru = "🔒 «Путь командира»", en = "🔒 Commander Path" },
	["wardrobe.pathPremium"] = { ru = "🔒 премиум-дорога, ур. %d", en = "🔒 premium track, lv %d" }, -- §15ю Ю4
	["wardrobe.pathFree"] = { ru = "🔒 «Путь», ур. %d", en = "🔒 Path, lv %d" },
	["wardrobe.shopSet"] = { ru = "🔒 магазин: %s", en = "🔒 shop: %s" }, -- §15я Я2
	-- §15я: откуда вещь и что надето.
	["wardrobe.src.medals"] = { ru = "ЗА МЕДАЛИ", en = "FOR MEDALS" },
	["wardrobe.src.level"] = { ru = "УР. %d", en = "LV %d" },
	["wardrobe.src.path"] = { ru = "ПУТЬ · УР. %d", en = "PATH · LV %d" },
	["wardrobe.src.premium"] = { ru = "⭐ ПРЕМИУМ · УР. %d", en = "⭐ PREMIUM · LV %d" },
	["wardrobe.src.shop"] = { ru = "НАБОР МАГАЗИНА", en = "SHOP BUNDLE" },
	["wardrobe.src.path0"] = { ru = "ПУТЬ", en = "PATH" },
	["wardrobe.none"] = { ru = "нет", en = "none" },
	["wardrobe.wearing"] = {
		ru = "<b>Надето:</b> узор — %s · вспышка — %s · титул — %s",
		en = "<b>Wearing:</b> pattern — %s · flash — %s · title — %s",
	},
	["wardrobe.saveFlag"] = { ru = "Сохранить флаг", en = "Save flag" },
	-- §15л ч.9
	["wardrobe.title"] = { ru = "ГАРДЕРОБ", en = "WARDROBE" },
	["wardrobe.subtitle"] = {
		ru = "Вид вашей державы: узор земли, вспышка захвата, титул и флаг. Только вид — на силу не влияет.",
		en = "Your nation's look: land pattern, capture flash, title and flag. Looks only — no power.",
	},
	["wardrobe.desc.pattern"] = {
		ru = "Узор на вашей земле — видят все",
		en = "A pattern on your land — everyone sees it",
	},
	["wardrobe.desc.capture"] = {
		ru = "Цвет вспышки, когда вы берёте клетку",
		en = "Flash colour when you take a cell",
	},
	["wardrobe.desc.title"] = {
		ru = "Подпись у названия державы",
		en = "A tag next to your nation's name",
	},
	["wardrobe.tagWorn"] = { ru = "НАДЕТО", en = "WORN" },
	["wardrobe.tagOwned"] = { ru = "ЕСТЬ", en = "OWNED" },
	["wardrobe.flag.bg"] = { ru = "Фон", en = "Background" },
	["wardrobe.flag.layout"] = { ru = "Раскладка", en = "Layout" },
	["wardrobe.flag.layoutColor"] = { ru = "Её цвет", en = "Its colour" },
	["wardrobe.flag.emblem"] = { ru = "Эмблема", en = "Emblem" },
	["wardrobe.flag.emblemColor"] = { ru = "Её цвет", en = "Its colour" },
	["pattern.Stripes"] = { ru = "Полосы", en = "Stripes" },
	["pattern.Checker"] = { ru = "Клетка", en = "Checker" },
	["pattern.Dots"] = { ru = "Точки", en = "Dots" },
	["pattern.Grid"] = { ru = "Сетка", en = "Grid" },
	["pattern.Waves"] = { ru = "Волны", en = "Waves" },
	["capture.Gold"] = { ru = "Золото", en = "Gold" },
	["capture.Sky"] = { ru = "Небо", en = "Sky" },
	["capture.Red"] = { ru = "Алый", en = "Scarlet" },
	["capture.Lime"] = { ru = "Лайм", en = "Lime" },
	["capture.Violet"] = { ru = "Фиалка", en = "Violet" },
	["title.Strategist"] = { ru = "Стратег", en = "Strategist" },
	["title.Diplomat"] = { ru = "Дипломат", en = "Diplomat" },
	["title.Seawolf"] = { ru = "Морской волк", en = "Sea wolf" },
	["title.Veteran"] = { ru = "Ветеран", en = "Veteran" },
	["title.Conqueror"] = { ru = "Завоеватель", en = "Conqueror" },
	["title.Legend"] = { ru = "Легенда", en = "Legend" },
	-- §15ю Ю4: эксклюзив премиум-дороги «Пути командира».
	["pattern.Diamonds"] = { ru = "Ромбы", en = "Diamonds" },
	["pattern.Chevron"] = { ru = "Шевроны", en = "Chevrons" },
	["pattern.Camo"] = { ru = "Камуфляж", en = "Camo" },
	["pattern.Cross"] = { ru = "Кресты", en = "Crosses" },
	["pattern.Bricks"] = { ru = "Кирпичи", en = "Bricks" },
	["capture.Orange"] = { ru = "Пламя", en = "Flame" },
	["capture.Teal"] = { ru = "Бирюза", en = "Teal" },
	["capture.Rose"] = { ru = "Роза", en = "Rose" },
	["capture.Sea"] = { ru = "Море", en = "Sea" },
	["capture.Plum"] = { ru = "Слива", en = "Plum" },
	["title.Vanguard"] = { ru = "Авангард", en = "Vanguard" },
	["title.Tactician"] = { ru = "Тактик", en = "Tactician" },
	["title.Ironclad"] = { ru = "Броненосец", en = "Ironclad" },
	["title.Eagle"] = { ru = "Орёл", en = "Eagle" },
	["title.Warlord"] = { ru = "Полководец", en = "Warlord" },
	["title.Unbreakable"] = { ru = "Несокрушимый", en = "Unbreakable" },
	["title.Hero"] = { ru = "Герой", en = "Hero" },
	["title.Emperor"] = { ru = "Император", en = "Emperor" },
	-- §15я Я2: «Парадный набор».
	["pattern.Stars"] = { ru = "Звёзды", en = "Stars" },
	["capture.Snow"] = { ru = "Снег", en = "Snow" },
	["title.Generalissimo"] = { ru = "Генералиссимус", en = "Generalissimo" },
	["flag.Plain"] = { ru = "без полос", en = "plain" },
	["flag.HStripe"] = { ru = "гориз. полоса", en = "h. stripe" },
	["flag.VStripe"] = { ru = "верт. полоса", en = "v. stripe" },
	["flag.Cross"] = { ru = "крест", en = "cross" },
	["flag.Diagonal"] = { ru = "диагональ", en = "diagonal" },
	["flag.Border"] = { ru = "кайма", en = "border" },
	["flag.None"] = { ru = "нет", en = "none" },
	["flag.Circle"] = { ru = "круг", en = "circle" },
	["flag.Diamond"] = { ru = "ромб", en = "diamond" },
	["flag.Square"] = { ru = "квадрат", en = "square" },
	["flag.Ring"] = { ru = "кольцо", en = "ring" },
	["color.Red"] = { ru = "красный", en = "red" },
	["color.Gold"] = { ru = "золотой", en = "gold" },
	["color.White"] = { ru = "белый", en = "white" },
	["color.Sky"] = { ru = "голубой", en = "sky" },
	["color.Forest"] = { ru = "зелёный", en = "green" },
	["color.Ink"] = { ru = "чёрный", en = "black" },
	["color.Violet"] = { ru = "фиолетовый", en = "violet" },
	["color.Orange"] = { ru = "оранжевый", en = "orange" },
	["color.Teal"] = { ru = "бирюзовый", en = "teal" },
	["color.Rose"] = { ru = "розовый", en = "rose" },
	["color.Sea"] = { ru = "синий", en = "blue" },
	["color.Lime"] = { ru = "салатовый", en = "lime" },
	["reject.noMedals"] = { ru = "Не хватает медалей", en = "Not enough medals" },
	-- Задания и лидеры (§11.5)
	["quests.open"] = { ru = "Задания и лидеры (J)", en = "Quests & leaders (J)" },
	["quests.title"] = { ru = "Задания дня", en = "Daily quests" },
	["quests.titleBig"] = { ru = "ЗАДАНИЯ И ЛИДЕРЫ", en = "QUESTS & LEADERS" },
	["quests.subtitle"] = {
		ru = "Три задания каждый день — медали и опыт «Пути командира»; за все три — жетон.",
		en = "Three quests every day — medals and Commander Path XP; all three give a token.",
	},
	["quests.reward"] = { ru = "+%d 🏅  ·  +%d опыта", en = "+%d 🏅  ·  +%d XP" },
	["quests.passXp"] = { ru = "опыта «Пути»", en = "Path XP" },
	-- §15я: окно заданий.
	["quests.today"] = { ru = "Сегодня выполнено %d из %d", en = "Done today: %d of %d" },
	["quests.stateDone"] = { ru = "ВЫПОЛНЕНО ✔", en = "DONE ✔" },
	["quests.statePct"] = { ru = "%d%%", en = "%d%%" },
	["quests.rewardLine"] = {
		ru = "Награда: +%d 🏅 · +%d опыта",
		en = "Reward: +%d 🏅 · +%d XP",
	},
	["quests.bonus"] = {
		ru = "Все три — +%d жетон штаба · новые задания %s",
		en = "All three — +%d HQ token · new quests %s",
	},
	["quests.bonusDone"] = {
		ru = "Жетон за все три получен (+%d) · новые задания %s",
		en = "All-three token claimed (+%d) · new quests %s",
	},
	["quests.done"] = { ru = "Задание выполнено: %s (+%d 🏅)", en = "Quest done: %s (+%d 🏅)" },
	["quests.allDone"] = {
		ru = "Все задания дня выполнены: +%d жетон штаба",
		en = "All daily quests done: +%d HQ token",
	},
	["quest.play"] = { ru = "Сыграть матчей: %d", en = "Play matches: %d" },
	["quest.win"] = { ru = "Победить: %d", en = "Win: %d" },
	["quest.top3"] = { ru = "Попасть в тройку: %d", en = "Finish top 3: %d" },
	["quest.cities"] = {
		ru = "Городов к концу матча: %d",
		en = "Hold cities at the end: %d",
	},
	["quest.land"] = {
		ru = "Суши к концу матча: %d%%",
		en = "Hold land at the end: %d%%",
	},
	["leaders.weekly"] = { ru = "Победы за неделю", en = "Wins this week" },
	["leaders.duel"] = { ru = "Рейтинг дуэлей", en = "Duel rating" },
	["leaders.empty"] = { ru = "пока пусто", en = "empty so far" },
	["leaders.myElo"] = { ru = "Ваш рейтинг дуэлей: %d", en = "Your duel rating: %d" },
	-- Обучение (§5.5)
	["mode.Tutorial"] = { ru = "Обучение", en = "Tutorial" },
	["mode.desc.Tutorial"] = {
		ru = "6 шагов с подсказками, награда",
		en = "6 guided steps, reward",
	},
	["tutorial.title"] = { ru = "Обучение", en = "Tutorial" },
	["tutorial.start"] = { ru = "Старт", en = "Start" },
	["tutorial.expand"] = { ru = "Расширение", en = "Expand" },
	["tutorial.hire"] = { ru = "Войска", en = "Troops" },
	["tutorial.city"] = { ru = "Взять город", en = "Take a city" },
	["tutorial.build"] = { ru = "Здание", en = "Building" },
	["tutorial.alliance"] = { ru = "Союз", en = "Alliance" },
	["tutorial.strike"] = { ru = "Удар генерала", en = "General's strike" },
	["tutorial.hint.start"] = {
		ru = "Нажмите на свободную сушу — там встанет ваша столица. Лучше подальше от соседей.",
		en = "Tap free land — your capital goes there. Better away from neighbours.",
	},
	["tutorial.hint.expand"] = {
		ru = "Внизу в АТАКЕ выберите долю, затем нажмите на серую ничью землю — лучше в сторону одного из 🎯 городов в золотых кольцах. Нужно втрое больше земли.",
		en = "Pick a share in ATTACK below, then tap grey neutral land — best towards one of the 🎯 cities in gold rings. Triple your land.",
	},
	["tutorial.hint.hire"] = {
		ru = "Наймите пехоту: клетка «Пехота» в группе НАЙМ внизу (клавиша Z). Войска нужны для атак и обороны.",
		en = "Hire infantry: the Infantry slot in the RECRUIT group below (key Z). Troops attack and defend.",
	},
	["tutorial.hint.build"] = {
		ru = "Нажмите «СТРОИТЬ» внизу и выберите здание (клавиши 1–0), потом нажмите на свою землю: зелёный значок — можно. С телефона — ещё касание или «✔ Строить».",
		en = "Press BUILD below and pick a building (keys 1–0), then tap your land: green means OK. On a phone — tap again or «✔ Build».",
	},
	["tutorial.hint.city"] = {
		ru = "Выберите первый город 🎯: у моря — путь к порту, в глубине — снабжение фронтов. Кнопка под ним подскажет шаг. Город берут только войска.",
		en = "Choose your first city 🎯: by the sea — a way to a port, inland — supply for fronts. The button under it shows the next step. Only troops take cities.",
	},
	["target.taken"] = { ru = "✔ Взят: %s", en = "✔ Taken: %s" },
	-- §15ь Л7: первый город — выбор из двух и план партии.
	["target.choose"] = { ru = "Выбрать", en = "Choose" }, -- §15ь Л12: «Сменить цель»
	["target.coast"] = { ru = "🎯 %s · у моря → порт", en = "🎯 %s · coast → port" },
	["target.inland"] = {
		ru = "🎯 %s · в глубине → снабжение",
		en = "🎯 %s · inland → supply",
	},
	["target.step.expand"] = { ru = "Расшириться к городу", en = "Expand towards it" },
	["target.step.hire"] = {
		ru = "Нанять пехоту (нужно ещё %s)",
		en = "Hire infantry (%s more needed)",
	},
	["target.step.send"] = { ru = "Отправить %d%% — хватит", en = "Send %d%% — enough" },
	["target.plan.coast"] = {
		ru = "ПЛАН: МОРЕ\nпостройте порт: флот, десант, торговля",
		en = "PLAN: SEA\nbuild a port: fleet, landings, trade",
	},
	["target.plan.inland"] = {
		ru = "ПЛАН: СУША\nгород снабжает фронты в %d клетках: отсюда следующий фронт",
		en = "PLAN: LAND\nthe city supplies fronts within %d cells: your next front starts here",
	},
	-- §15ь Л9: приказ у цели.
	["order.expand"] = { ru = "Расширение · %s %s", en = "Expansion · %s %s" },
	["order.people.one"] = { ru = "человек", en = "person" },
	["order.people.few"] = { ru = "человека", en = "people" },
	["order.people.many"] = { ru = "человек", en = "people" },
	-- §15ь Л11: «Отправишь 150 силы · нужно 300 — не хватает 150»
	["order.cityShort"] = {
		ru = "Отправишь %s силы · нужно %s — не хватает %s",
		en = "Sending %s strength · need %s — %s short",
	},
	["order.cityEnough"] = {
		ru = "Отправишь %s силы · нужно %s — хватит",
		en = "Sending %s strength · need %s — enough",
	},
	["order.march"] = { ru = "Войска идут к %s", en = "Troops march on %s" },
	["order.failed"] = { ru = "Не хватило: %s / %s силы", en = "Not enough: %s / %s strength" },
	["order.fix.hire"] = { ru = "Наймите ещё %s силы", en = "Hire %s more strength" },
	["order.fix.percent"] = { ru = "Пошлите %d%% — хватит", en = "Send %d%% — enough" },
	["order.fix.again"] = { ru = "Пошлите ещё раз — хватит", en = "Send again — enough" },
	["target.capital"] = { ru = "⭐ Ваша столица", en = "⭐ Your capital" }, -- §15ь Л8
	["target.next"] = { ru = "→ Дальше: %s", en = "→ Next: %s" },
	["target.plan.port"] = { ru = "⚓ Построить порт", en = "⚓ Build a port" },
	["target.plan.barracks"] = { ru = "🪖 Построить казармы", en = "🪖 Build barracks" },
	["tutorial.hint.strike"] = {
		ru = "Примените удар генерала: плитка в панели УДАРЫ (клавиши Q / E), на телефоне — кнопка 💥. Удар с целью — затем нажмите на карту.",
		en = "Use your general's strike: a tile in the STRIKES panel (keys Q / E), on a phone — the 💥 button. A targeted strike — then tap the map.",
	},
	["tutorial.hint.alliance"] = {
		ru = "Откройте «Дипломатию» у мини-карты (T), выберите второго соседа и нажмите главную кнопку «Союз». В обучении он согласится.",
		en = "Open Diplomacy by the minimap (T), pick the other neighbour and press the main Alliance button. In the tutorial they agree.",
	},
	["tutorial.head"] = { ru = "ОБУЧЕНИЕ · шаг %d из %d", en = "TUTORIAL · step %d of %d" },
	["tutorial.stepDone"] = { ru = "Шаг пройден: %s", en = "Step done: %s" },
	["tutorial.finished"] = {
		ru = "Обучение пройдено! Играйте дальше или вернитесь в лобби.",
		en = "Tutorial complete! Keep playing or return to the lobby.",
	},
	["tutorial.reward"] = {
		ru = "Обучение пройдено: +%d жетона штаба, +%d медалей",
		en = "Tutorial complete: +%d HQ tokens, +%d medals",
	},
	-- §15ь Л4: «Обучение 2.0».
	["tutorial.brand"] = { ru = "🎓 ОБУЧЕНИЕ", en = "🎓 TUTORIAL" },
	["tutorial.stepOf"] = { ru = "ШАГ %d / %d", en = "STEP %d / %d" },
	["tutorial.chip"] = { ru = "🎓 %d / %d", en = "🎓 %d / %d" },
	["tutorial.great"] = { ru = "✔ Отлично!", en = "✔ Well done!" },
	["tutorial.skip"] = { ru = "Пропустить", en = "Skip" },
	["tutorial.hide"] = { ru = "Свернуть", en = "Hide" },
	["tutorial.skipTitle"] = { ru = "Выйти из обучения?", en = "Leave the tutorial?" },
	["tutorial.skipText"] = {
		ru = "Награду можно получить позже — кнопка «Обучение» в главном меню.",
		en = "You can earn the reward later — the Tutorial button in the main menu.",
	},
	["tutorial.skipYes"] = { ru = "Выйти", en = "Leave" },
	["tutorial.skipNo"] = { ru = "Продолжить", en = "Continue" },
	["tutorial.doneTitle"] = { ru = "🎉 ОБУЧЕНИЕ ПРОЙДЕНО", en = "🎉 TUTORIAL COMPLETE" },
	["tutorial.doneText"] = {
		ru = "Вы умеете расширяться, нанимать, строить, брать города, бить генералом и заключать союзы. Пора в настоящий бой!",
		en = "You can expand, hire, build, take cities, strike with your general and make alliances. Time for a real battle!",
	},
	["tutorial.doneReward"] = {
		ru = "Награда: +%d жетона штаба · +%d медалей",
		en = "Reward: +%d HQ tokens · +%d medals",
	},
	["tutorial.playReal"] = { ru = "▶  ИГРАТЬ ПО-НАСТОЯЩЕМУ", en = "▶  PLAY FOR REAL" },
	["tutorial.stay"] = { ru = "Остаться в матче", en = "Stay in this match" },
	["tutorial.welcomeTitle"] = {
		ru = "Добро пожаловать, командир!",
		en = "Welcome, commander!",
	},
	["tutorial.welcomeText"] = {
		ru = "Расширяйте державу, стройте, воюйте и заключайте союзы — победит тот, кто возьмёт больше суши. Пройти короткое обучение?",
		en = "Grow your nation, build, fight and make alliances — whoever holds the most land wins. Take a short tutorial?",
	},
	["tutorial.welcomeMeta"] = { ru = "≈ 5 минут · %d шагов", en = "≈ 5 minutes · %d steps" },
	["tutorial.welcomeYes"] = { ru = "▶  ПРОЙТИ ОБУЧЕНИЕ", en = "▶  START TUTORIAL" },
	["tutorial.welcomeNo"] = {
		ru = "Пропустить — я умею играть",
		en = "Skip — I know how to play",
	},
	["menu.tutorialDone"] = { ru = "✔ Обучение", en = "✔ Tutorial" },
	["commander.locked"] = { ru = "🔒 ур. %d", en = "🔒 lv %d" },
	["reject.noStock"] = { ru = "Такого буста нет в запасе", en = "No such boost in stock" },
	["reject.noTokens"] = { ru = "Нет жетонов штаба", en = "No HQ tokens" },
	["reject.boostUsed"] = {
		ru = "Этот буст уже взят в этом матче",
		en = "This boost was already used this match",
	},
	["reject.noBoosts"] = { ru = "В этом режиме бустов нет", en = "No boosts in this mode" },
	-- §15л ч.6 Арсенал
	["arsenal.title"] = { ru = "АРСЕНАЛ", en = "ARSENAL" },
	["arsenal.subtitle"] = {
		ru = "Открываете навсегда за медали из матчей. В бой берёте одно, раз за матч.",
		en = "Unlock forever with medals from matches. Take one into battle, once per match.",
	},
	["arsenal.medals"] = { ru = "🏅 %s", en = "🏅 %s" },
	["arsenal.tagTarget"] = { ru = "ПО КЛЕТКЕ", en = "TARGETED" },
	["arsenal.tagInstant"] = { ru = "СРАЗУ", en = "INSTANT" },
	-- §15я: что взято в бой и как применить.
	["arsenal.tagInBattle"] = { ru = "В БОЮ ✔", en = "IN BATTLE ✔" },
	["arsenal.loadoutHint"] = {
		ru = "<b>В бою: %s.</b> %s Предмет — раз за матч; сменить — «Взять в бой» на другом.",
		en = "<b>In battle: %s.</b> %s Once per match; to swap, press «Take into battle» on another.",
	},
	["arsenal.howTarget"] = {
		ru = "В матче — плитка «Арсенал» на нижней полосе, потом нажмите клетку на карте.",
		en = "In a match — the «Arsenal» tile on the bottom bar, then tap a cell on the map.",
	},
	["arsenal.howInstant"] = {
		ru = "В матче — плитка «Арсенал» на нижней полосе, действует сразу.",
		en = "In a match — the «Arsenal» tile on the bottom bar, works at once.",
	},
	["arsenal.progress"] = { ru = "🏅 %s / %s", en = "🏅 %s / %s" },
	["arsenal.buy"] = { ru = "Купить за 🏅 %s", en = "Buy for 🏅 %s" },
	["arsenal.lockLevel"] = { ru = "🔒 ур. %d", en = "🔒 lvl %d" },
	["arsenal.equip"] = { ru = "Взять в бой", en = "Take into battle" },
	["arsenal.inBattle"] = { ru = "в бою ✔", en = "in battle ✔" },
	["arsenal.inBattleBtn"] = { ru = "В бою ✔ (снять)", en = "In battle ✔ (remove)" },
	["arsenal.owned"] = { ru = "открыто", en = "unlocked" },
	-- §15ц Ц5а: Арсенал — витрина шаблона
	["arsenal.tab.items"] = { ru = "Оружие", en = "Weapons" },
	["arsenal.tab.generals"] = { ru = "Генералы", en = "Generals" },
	["arsenal.hint"] = {
		ru = "Медали — за матчи, задания дня и звания. Предмет — навсегда, в бой — один, раз за матч.",
		en = "Medals come from matches, daily quests and ranks. Items are forever; take one into battle, once per match.",
	},
	["arsenal.generalsHint"] = {
		ru = "Выбранный генерал будет в каждом матче. Новые генералы открываются с уровнем.",
		en = "Your chosen general joins every match. New generals unlock as you level up.",
	},
	["arsenal.generalPick"] = { ru = "Генерал в бой", en = "Take into battle" },
	["arsenal.generalOn"] = { ru = "В бою ✔", en = "In battle ✔" },
	["shop.hint"] = {
		ru = "Медали — за матчи и задания, жетоны штаба — награды уровней на «Пути командира». Robux — по желанию: у каждого буста есть бесплатный путь.",
		en = "Medals come from matches and quests, HQ tokens from Commander Path level rewards. Robux is optional: every boost has a free path.",
	},
	["wardrobe.hint"] = {
		ru = "Медали — за матчи и задания дня. Вид не влияет на силу державы.",
		en = "Medals come from matches and daily quests. Looks never change your nation's power.",
	},
	["arsenal.item.Reinforce"] = { ru = "Подкрепление", en = "Reinforcements" },
	["arsenal.item.Convoy"] = { ru = "Конвой", en = "Convoy" },
	["arsenal.item.HqReserve"] = { ru = "Резерв штаба", en = "HQ Reserve" },
	["arsenal.item.Barrage"] = { ru = "Артналёт", en = "Barrage" },
	["arsenal.item.Jammer"] = { ru = "Глушилка", en = "Jammer" },
	["arsenal.desc.Reinforce"] = {
		ru = "Пехота 1⭐ сразу в гарнизон: 10% силы вашей державы (не меньше 300).",
		en = "1⭐ infantry straight into your garrison: 10% of your power (at least 300).",
	},
	["arsenal.desc.Convoy"] = {
		ru = "Колонна снабжения: сразу $2500 и 150 нефти.",
		en = "A supply column: $2500 and 150 oil at once.",
	},
	["arsenal.desc.HqReserve"] = {
		ru = "Способности генерала сразу готовы — без ожидания перезарядки.",
		en = "Your general's abilities are ready at once — no cooldown wait.",
	},
	["arsenal.desc.Barrage"] = {
		ru = "Нажмите на клетку врага, с которым идёт война: его войска фронта в круге теряют 12%.",
		en = "Tap an enemy cell (at war): their front troops in the circle lose 12%.",
	},
	["arsenal.desc.Jammer"] = {
		ru = "Нажмите на клетку: ПВО врага в радиусе 12 клеток молчат 20 секунд — время для ракет и налётов.",
		en = "Tap a cell: enemy AA within 12 tiles goes silent for 20 seconds — time for missiles and raids.",
	},
	["arsenal.pickTarget"] = {
		ru = "Арсенал: нажмите на цель на карте",
		en = "Arsenal: tap a target on the map",
	},
	["arsenal.used"] = { ru = "Арсенал: применено", en = "Arsenal: used" },
	["menu.tile.arsenal"] = { ru = "АРСЕНАЛ", en = "ARSENAL" },
	["arsenal.generals"] = {
		ru = "ГЕНЕРАЛ В БОЙ — выберите, он будет в каждом матче",
		en = "GENERAL — pick one, they join every match",
	},
	["dock.arsenal"] = { ru = "Арсенал", en = "Arsenal" },
	["bar.arsenal"] = { ru = "АРСЕНАЛ", en = "ARSENAL" },
	["reject.medals"] = { ru = "Не хватает медалей", en = "Not enough medals" },
	["reject.level"] = { ru = "Нужен уровень выше", en = "A higher level is needed" },
	["reject.owned"] = { ru = "Уже открыто", en = "Already unlocked" },
	["reject.noArsenal"] = {
		ru = "Предмет Арсенала не взят в бой",
		en = "No Arsenal item taken into battle",
	},
	["reject.arsenalUsed"] = {
		ru = "Арсенал уже применён в этом матче",
		en = "Arsenal already used this match",
	},
	["reject.noTarget"] = { ru = "Рядом нет целей врага", en = "No enemy targets nearby" },
	["reject.locked"] = { ru = "Генерал ещё не открыт", en = "Commander not unlocked yet" },
	["event.boost"] = { ru = "%s: буст «%s»", en = "%s: boost “%s”" },
	-- Живой тест 04.12.2026: Арсенал применён — что дал.
	["event.arsenal"] = { ru = "Арсенал: %s — %s", en = "Arsenal: %s — %s" },
	["arsenal.done.Reinforce"] = { ru = "+%s силы дома", en = "+%s strength at home" },
	["arsenal.done.Convoy"] = { ru = "+$%s и +%s нефти", en = "+$%s and +%s oil" },
	["arsenal.done.HqReserve"] = {
		ru = "способности генерала готовы",
		en = "general abilities ready",
	},
	["arsenal.done.Barrage"] = { ru = "удар по фронту врага", en = "strike on the enemy front" },
	["arsenal.done.Jammer"] = { ru = "ПВО врага молчит %d с", en = "enemy air defense silent %d s" },
	["arsenal.cancel"] = { ru = "Цель Арсенала отменена", en = "Arsenal target cancelled" },
	["mapVote.title"] = { ru = "Карта следующего матча", en = "Map of the next match" },
	["mapVote.current"] = { ru = "текущая", en = "current" },
	["dev.map"] = { ru = "Карта: %s", en = "Map: %s" },
	["mode.vote.weekly"] = { ru = "режим недели", en = "mode of the week" },
	["mode.vote.count"] = { ru = "голосов: %d", en = "votes: %d" },
	["mode.difficulty"] = { ru = "Против ботов — сложность:", en = "Versus bots — difficulty:" },
	["mode.level.Novice"] = { ru = "Новичок", en = "Novice" },
	["mode.level.Normal"] = { ru = "Обычный", en = "Normal" },
	["mode.level.General"] = { ru = "Генерал", en = "General" },
	["mode.level.Mix"] = { ru = "Смесь", en = "Mixed" },
	["solo.pause"] = { ru = "Пауза (P)", en = "Pause (P)" },
	["solo.resume"] = { ru = "Дальше (P)", en = "Resume (P)" },
	["solo.fast"] = { ru = "Скорость ×2", en = "Speed ×2" },
	["solo.normal"] = { ru = "Скорость ×1", en = "Speed ×1" },
	["hud.mode"] = { ru = "Режим: %s", en = "Mode: %s" },
	["hud.team"] = { ru = "Команда %d", en = "Team %d" },
	["hud.paused"] = { ru = "ПАУЗА", en = "PAUSED" },
	["hud.hunt"] = { ru = "Столицы врагов %d/%d", en = "Enemy capitals %d/%d" },
	["hud.huntHold"] = { ru = "победа через %d с", en = "victory in %d s" },
	["hud.huntLeader"] = { ru = "%s держит %d столицы: %d с", en = "%s holds %d capitals: %d s" },
	["result.capitals"] = {
		ru = "удержал три столицы врагов",
		en = "held three enemy capitals",
	},
	["result.team"] = { ru = "Команда %d · %s", en = "Team %d · %s" },
	["result.mode"] = { ru = "Режим: %s", en = "Mode: %s" },
	["reject.team"] = { ru = "Со своей командой так нельзя", en = "Not with your own team" },
	["reject.mode"] = { ru = "Такого варианта нет", en = "No such option" },
	["reject.solo"] = {
		ru = "Только когда вы один на сервере",
		en = "Only when you are alone on the server",
	},
	["event.pocketSurrendered"] = { ru = "Котёл сдался: %s → %s", en = "Pocket surrendered: %s → %s" },
	["hud.weariness"] = {
		ru = "Усталость от войны: −%d%% прироста",
		en = "War weariness: −%d%% growth",
	},

	["error.editable.disabled"] = {
		ru = "Не удалось создать EditableImage. В опубликованной игре включите Allow Mesh / Image APIs (Experience Settings → Security).",
		en = "Could not create EditableImage. For a published game enable Allow Mesh / Image APIs (Experience Settings → Security).",
	},
	["error.map.title"] = { ru = "Карта не загрузилась", en = "The map did not load" },
	["error.map.retry"] = { ru = "ПОВТОРИТЬ", en = "RETRY" },
	["error.editable.budget"] = {
		ru = "Не хватает памяти устройства, чтобы показать карту (лимит EditableImage).",
		en = "Not enough device memory to show the map (EditableImage budget).",
	},
}

-- Перевод записи на язык.
local function pick(entry: Entry, lang: Lang): string
	if lang == "en" then
		return entry.en
	end
	return entry.ru
end

-- Приводит код локали Roblox ("ru-ru", "en-us") к поддерживаемому языку.
local function langFromLocale(localeId: string): Lang
	local prefix = string.lower(string.sub(localeId, 1, 2))
	if prefix == "ru" then
		return "ru"
	end
	return "en"
end

-- Возвращает строку по ключу; пустой перевод заменяется русским; нет ключа — сам ключ.
local function get(key: string, lang: Lang?): string
	local entry = TABLE[key]
	if entry == nil then
		return key
	end
	local text = pick(entry, lang or DEFAULT_LANG)
	if text == "" then
		return pick(entry, DEFAULT_LANG)
	end
	return text
end

for _, entry in TABLE do
	table.freeze(entry)
end

-- Целое с разделителем тысяч (узкий неразрывный пробел): 1234567 → «1 234 567».
local function formatInt(n: number): string
	local negative = n < 0
	local digits = tostring(math.floor(math.abs(n) + 0.5))
	local groups: { string } = {}
	while #digits > 3 do
		table.insert(groups, 1, string.sub(digits, -3))
		digits = string.sub(digits, 1, -4)
	end
	table.insert(groups, 1, digits)
	return (if negative then "-" else "") .. table.concat(groups, "\u{202F}")
end

export type StringsModule = {
	DefaultLang: Lang,
	Langs: { Lang },
	Table: { [string]: Entry },
	pick: (entry: Entry, lang: Lang) -> string,
	langFromLocale: (localeId: string) -> Lang,
	get: (key: string, lang: Lang?) -> string,
	formatInt: (n: number) -> string,
}

local Strings: StringsModule = {
	DefaultLang = DEFAULT_LANG,
	Langs = table.freeze(LANGS),
	Table = table.freeze(TABLE),
	pick = pick,
	langFromLocale = langFromLocale,
	get = get,
	formatInt = formatInt,
}

return table.freeze(Strings)
