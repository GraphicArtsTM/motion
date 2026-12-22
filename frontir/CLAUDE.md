# Фронтир — правила для Claude Code

Источник истины по игре: [`docs/GDD.md`](docs/GDD.md). Читай его перед любой задачей.

## Где мы сейчас
Сделаны этапы **0–6**, **7а**, **7б-1** (флот), **7б-2** (авиация), доработки перед 7в, **7в-1** и **7в-2** — всё в `main` (PR #2–#8).
**7в-1** (технологии) и **7в-2** (генералы) смержены (PR #7, #8). **7г** и **8а** смержены (PR #9), разведка, **8б** и **8в** — PR #10. **8г** — PR #11. **9а** и **9б** — PR #12, **9в** и **9г** — PR #13.
Этап 10 смержен (PR #14–#15). **Сводная правка §15а** (4 части: самопроверка, баланс, мелкие решения, публикация — `docs/PUBLISH.md`, PolicyService) — PR #16 (смержен). **Правка §15б** (самолёты, Инженер, зрелищная война, «Первый удар») — PR #17. §15в–§15д — PR #17–#19 (смержены). **§15е–§15к** (идеи из OpenFront, ядерные удары, ЗРК, «судный день», док, экран лобби, флаг и карта в лобби) — PR #20.
**§15л части 1–11** (главное меню, звания, меню игры, итоги, интерфейс без наложений, командная полоса, док слева, хаб и матч — разные места, свой матч по коду, пиксельный вид, логотип, живой фон хаба, верх матча, Арсенал, миниатюры карт, матч только по «В БОЙ», картинки у окон, окна-витрины с карточками, Дипломатия, Совет и стройка карточками, порт, аэродром, здание, война и мир, итоги карточками) и **§15м** (живой фронт: скорость от перевеса, «Сверхдержава», зрелищный матч), **§15н ч.1** (прогноз фронта на плашке), **§15у** (два уровня союза, удар через союзника), **§15ф** (редизайн, Ф1 и Ф2), **§15х ч.1–6** (понятные удары и
защита, сирена, удары под рукой, панель «УДАРЫ», справочник механик, 10 зданий вместо 13) — ветка
`claude/vibrant-curie-ef1e6e`.
**§15ц Ц1** (масштаб интерфейса под экран), **Ц2** (матчи как серверы, выбор карты и режима), **Ц3** (экран
матча) и **Ц4** (окна механик: шаблон, одно окно за раз, Совет и Стабильность, Дипломатия и Технологии с главной
кнопкой, «Как играть» и справочник по группам), **Ц5а** (Магазин, Арсенал, Гардероб в одном виде) и **Ц5б** (Итоги
и «Обучение» под новый экран), **Ц5в** (телефон), **Ц5г** (самопроверка и чек-лист) — **§15ц сделан целиком**, ждёт
проверки в Studio. **§15ч Логистика:** Ч1 (железные дороги), Ч2 (поезда и грузы), Ч3а (умные боты у дорог), Ч3б (стык с союзником), Ч3в (война и логистика) Ч4 (реки — водные пути), Ч5а (стройка с лесами) и Ч5б (понятность) — **§15ч сделан целиком**, ждёт проверки в Studio.
**§15ш Экран по скриншоту:** Ш1 (быстрые правки: лидер словами, атака 25%, живая подсказка, имена провинций без
«-N» — `Provinces.shortName`, подсказки «клавиша N» — тест в `CommandBar.spec`) сделана; Ш2 сделана: тревога «нет войск» и «фронт проседает» (перевес ≥ `Render.Alarm.LosingRatio`) — `UI/AlarmBanner` + чистый `Alarm` (`state(перевесы, войска)`, `alertName` — цвет тревоги
не как своя держава), подсказка — в «AttackArea» над лентой (не в `TopCenter`), баннер войны одной строкой, узкие
плитки ударов — `StrikeMenu.missing`, причина замка на клетке — `bar.lockLevel` / `bar.lockTech`. Ш3: подсказка по касанию — `CameraInput.onPoint /
onPointEnd` → `pointAt` в `Main.client` (общий для мыши и пальца); окна из меню — тоже в `sheets` (`sheetOf`);
Совет — кнопка у мини-карты и F. Ш4: Угрозы и Метки — `MapButtons.new(..., tools)` (квадраты над зумом),
подсказка клетки полосы по касанию (`CommandBar.withTip`), подписи карты × `UiScale.factor`, GDD §10 — новый.
Ш5: иконки зданий и юнитов — PNG в `assets/icons` → `lune run tools/icon_pack` → `IconData` (не править руками);
чистый `IconArt.forKey / paint`, клиент `UI/IconImage` (EditableImage, кеш на сессию); стоят в `CommandBar` и `CardKit.art`. Ш7: значки интерфейса — `assets/icons/ui/<имя PixelIcons>.png` → тот же
`IconData`; `MenuKit.icon` рисует картинку (нет — пиксели), «strike.*» и «arsenal.*» — в `IconArt.forKey`.
Ш8: карточки ударов — гладкие, полный цвет (исключение из палитры): `assets/cards` → `lune run tools/card_pack` →
`CardData` (не править руками) → чистый `CardArt` → `IconImage.card`; в `CardKit.art` карточка главнее значка.
**§15щ Путь командира 2.0:** Щ1 — линейная кривая опыта (`Profile.XpStep`), награда за уровень `Profile.pathReward`
(`Config.Path`), забрать — намерение `pathClaim` → `Profile.pathClaim` (событие `pathClaimed`, `pathClaimed` в профиле);
Щ2 — погоны в `Ranks.icon` (превью `tools/epaulette_preview`); Щ3 — окно с лентой наград и анимациями.
**§15э:** Э1 — техника в блоке: `Config.Unlocks`, `Profile.unitUnlocked`, `MatchSim.unitAllowed` (`unitLocked` /
`siloLocked`; дуэль и боты — без ограничений), `ClientState.unitOpen`, вкладка «Техника» в магазине. Э1б — разведка в
блоке: ключ `Intel` в `Config.Unlocks` (ур. 12 / премиум 7), `MatchSim.spy` → `intelLocked`, пропуск «Разведуправление»
открывает её (`Profile.unlockedUnits(d, passes)` — оба вызова в `MatchService`), замок — `DiplomacyPanel`. 
**§15ю Единый путь** (заменил Э2–Э3 и сезон): уровни 2…100, бесплатная (`Profile.pathReward`) и премиум-дорога
(`Profile.premiumReward`, `Config.Path.Premium`, покупка `PathPremium`); `Profile.pathClaim` — обе дороги и бонусы после
100-го (`bonusEarned`); улучшения с дороги — `Profile.passesWith` (в `MatchService.passesOf`); эксклюзивная косметика —
`Cosmetics.pathSource`; окно — `UI/RanksPanel` (рамка `RanksBoard`), метки — `ClientState.rewardsPending`.
**§15я Магазин 2.0:** дубли на дороге — медалями (`Profile.pathClaim(d, owned)`, `PassRefund / UnitRefund`), новые
товары (`PathPremiumPlus`, `Levels5` → `Profile.addLevels`, `XpBoost*` → `xpBoostUntil`, `ParadeSet` →
`Cosmetics.packSource`), выгода — `Shop.partsPrice / saving`, метки — `Config.Shop.Tags`; витрина — `UI/ShopPanel`.
Новый товар — проверить, что он не спорит с Путём и другими товарами (GDD §15я Я1), и добавить в `Shop2.spec`.
**§15ё Телефон «от и до»** (части Ё1–Ё4, GDD §15ё): Ё1 (экран матча) сделана — телефон = узкий или низкий экран
(`PhoneLayout.phone`, клиент `UiScale.isPhone`), раскладка — чистая `PhoneLayout.hud` (числа `Render.Phone.Hud`,
тест без наложений), применяет `phoneLayout` в `Main.client`; `CommanderPanel / MapButtons / MatchHud / AttackPanel
.setCompact`, полоса — одна строка с ящиками ВОЙСКА / СТРОЙКА (`CommandBar`, `BarDrawer`). Studio: экран телефона на
мониторе — `Config.Dev.PhoneScreenW/H` + `PhoneLayout` (после — вернуть 0 / false). Новое окно у полосы на телефоне —
добавить в список нижних окон в `phoneLayout`. Ё2 (окна) сделана: `CardKit.window` на телефоне во весь экран
(`win.isPhone / pageHeight / onFit`, карточки — `CardKit.PhoneCardH`, две в ряд), нижние окна — `UiScale.fitSheet`
(новое нижнее окно — через него), подсказки без клавиш — `UiScale.touchText` (чистый `TouchText.strip`, тест).
`UITextSizeConstraint` ограничивает размер и без `TextScaled` — в настоящих пикселях. Ё3 (вокруг матча) сделана:
главное меню на телефоне — `MainMenu.setPhone`, «Играть одному» — прокрутка `Body` в `MatchSetup`, «Путь» и Итоги —
`UiScale.scrollHost` (большое окно постоянной раскладки: по ширине, вниз прокрутка), подсветка «Обучения» на
телефоне — `Config.Tutorial.PhoneFocus`. Ё4 сделана — **§15ё сделан целиком**, ждёт проверки геймдизайнером:
описание удара на телефоне — в строке прицела, отмена стройки — кнопка СТРОЙКА («ОТМЕНА»), блок «Телефон» в
`SelfCheck` (только при `UiScale.isPhone`; новая кнопка HUD телефона — в его списки). Новая клавиша — сразу и кнопка
на экране телефона (проверка «у каждой клавиши — кнопка»). Ё5 (по эмулятору устройств): верхний ряд телефона — в
полосе Roblox (`FrontirTopbar`, `DeviceSafeInsets` + `IgnoreGuiInset`; `UiScale.topbar`), карта — `ScreenInsets.None`,
планшет — `UiFit.scale(w, h, touch)`. В эмуляторе устройств Studio клики MCP до игры не доходят — там только замеры
и снимки; нажатия проверять на мониторе (`Dev.PhoneLayout` + `PhoneScreenW/H`). Ё6: в полосе Roblox — «⚙», время
и «Контроль суши» (`BandTop`, `MatchHud.setBandTop`), кнопки окон; удары — слева под полосой (`PhoneLayout.hud`:
`top`, `centerX`). Ё7: удары столбиком (`CommanderPanel.setVertical`), окна `CardKit.window` на телефоне — без ужатия
(`Phone.Hud.WindowCardScale`), во всю ширину и непрозрачные. Ё8: нижние окна HUD — `Render.SheetZIndex` (новое нижнее окно — в
список в `Main.client` перед `Layering.liftAll`).
**§15я Я4 карта картинками:** здания — `Render/BuildingLayer` (подложка `Plate` + `Picture`), юниты —
`Render/FrontLayer` (`Unit.image`, зеркало `IconImage.mirrored`), города — `UI/NationLabels` (`City1…5`, `CityCapital`,
иначе `City`), корабли — `Render/ShipLayer`, самолёты — `Render/AirLayer`; куда смотрит картинка — `IconArt.mirror`
(`FacesLeft`), анимация — `Config.Render.Battle.Anim / ShipAnim / PlaneAnim`; без картинки — пиксели.
Гладкие картинки: карточки — `assets/cards/<имя>.png` → `lune run tools/card_pack` → `CardData` + части `CardData1…N`
(не править руками), ключ → имя — `CardArt` (без записи — `tech.Army1` → `tech_army1`); погоны — `assets/ranks/rankN.png`
→ `lune run tools/rank_pack` → `RankData` → `RankArt` → `MenuKit.rankIcon`; шапки окон — `assets/banners/banner_<сцена>.png`
(полоса 8:1) → `lune run tools/card_pack banners` → `BannerData` (+ части) → `BannerArt` → `UI/SceneBanner`.
Промпты — `docs/ART_PROMPTS_*.md`.
**§15ы карта читается** (ждёт проверки геймдизайнером): размеры значков — чистый `MapIcons` (`Render.MapIcons`): здание —
квадрат с центром в клетке, сторона ≤ места до соседей (`sideAmong`; соседи — в `BuildingLayer.refresh`; не влез у
города — точка), город — жетон `citySideAmong` (уступает соседним значкам; кант + кольцо, ничей — `NeutralCity`,
соседи — `MapIcons.buildingsNear`), корабль — `shipSide`; `Build.MinGap` = 4. Новый значок на карте —
размер через `MapIcons`, проверка «не перекрываются» — `MapIcons.spec`. Подписи — чистый `LabelLayout`
(`ProvinceLabels` ← `CityLabels.boxes` + `BuildingLayer.boxes`). «Призрак»: `Buildings.blocker` → `GhostView.blocker`.
Ы4: города и корабли — гладкие картинки `MapArt` (`tools/map_art_pack`, список имён — в инструменте; `IconImage.mapArt`,
показ с `ResampleMode.Default`), нет картинки — прежняя `IconArt`. Новая картинка на карте — добавить имя в `SOURCES`.
- §15ц Ц5г: окно в списке самопроверки (`windows` в `Main.client`) — с `frame` (имя рамки: проверка «влезает в
  экран»); блок «Экран матча» в `SelfCheck` (заголовки полосы, кнопки у мини-карты, наложения, одно окно за раз) —
  новую рамку HUD снизу или справа добавить в его список наложений.
- §15ц Ц5в: узкий экран — чистый `PhoneLayout` (`narrow`, `bar`); в Studio — `Config.Dev.PhoneLayout` (проверка телефона
  на мониторе, после — вернуть false). Полоса: разделитель `rowBreak` во всю ширину = перенос строки; «АТАКИ» —
  `AttackPanel.setCollapsed`, кнопки у мини-карты — `MapButtons.setCompact` (применяет `applyNarrow` в `Main.client`).
- §15ц Ц5б: подсветка шага обучения — `TutorialPanel.update` (рамка `TutorialFocus` поверх рамки из
  `Config.Tutorial.Focus`, путь от FrontirHud); переименовали рамку из этого списка — поправить путь.
**10а** (обучение) готов и ждёт проверки в Studio; **10б** (звук и музыка) и **10в** (телефон, аналитика, отчёт баланса) — тоже
(см. «Статус» в начале GDD §15). Обновляй «Статус» в GDD и этот раздел в конце каждого этапа.

**§15й Живой матч** (план Й1–Й6 — GDD §15й): Й1 сделана — задачи матча: чистый `MatchTasks` (`options / choose /
reward / status / finish / skip`, `Config.Tasks`), в `MatchSim` — `taskFacts`, `stepTasks` (только люди, не
«Обучение»), `m.tasks`, поток `m.taskRng`, события `taskNew / taskDone / taskFailed`, намерение `taskSkip`, F4 —
`newTask / completeTask`; сеть — таблица `task` (`MatchStats.task` → `ClientState.applyTask / taskLeft`); клиент —
`UI/TaskCard` (в `TopCenter`, кольцо цели на canvas). Нажатие по жетону города — `MapIcons.inToken` (`cityUnderTap`).
Й2 сделана — трофеи: `stepTrophies` (`m.cityOwner`, город врага в активной войне → `trophy`, `MatchSim.trophyAmount`),
столица → «Триумф» (`m.triumphUntil`, `triumphMul` внутри `surgeMul`, поле `triumph` в `commander`), «Давид и Голиаф» —
`underdog(m, war, …)` по `War.powerA / powerB` (в `eliminate` и капитуляции); числа — `Config.Trophy`; клиент —
`WarFxLayer` (надписи, баннеры), `BattleFxLayer` `TriumphChip`, `MatchHud`; F4 — `DevTools.takeCapital`.
Й3 сделана — финал: чистый `Finale` (`state`, `nearAllowed`, `coalitionMul`; музыка — тоже через него), сервер —
`MatchSim.leaderBloc / stepFinale` (`m.finaleNear`, `m.finaleBloc`, множитель в `stepAttacks`, `m.finaleOff` для
замеров), клиент — `UI/FinalePanel` (баннер, `FinaleStrip` в `TopCenter`, рамка `PhaseBanner`) и
`MapHighlightLayer.setLeader`; F4 — `DevTools.finaleNear / finaleTime`.
Й4 сделана — отклик: чистый `FeedbackFx` + `Render/FeedbackLayer` (отсчёт старта и «В БОЙ!», «→ N» через `onSent` в
`send`, вспышки роста, «Готово!» по `built`, монеты к `CommandBar.moneyLabel`, «+N» у `armyLabel`), числа —
`Render.Feedback`.
Й5 сделана — поражение и итоги: `MatchSim.matchStats` (`m.citiesTaken`, `m.trophyMoney`, задачи, пик) → `stats` в
таблице `task`; намерение `endSolo` → `MatchSim.finishByTime`; клиент — `UI/DefeatScreen`, `UI/SpectatePanel` (чистый
`Spectate`, кнопка `SpectateChip` в `TopCenter`), строка «Ваш матч» в `ResultsPanel`; F4 — `DevTools.fall`.
Й6 сделана — **§15й сделан целиком**: предложения — карточка `DiplomacyOffer` в `TopRight` (чистый `OfferQueue`,
таймер, «ещё N»); «К фронту» и слежка — в центр свободной части (`FreeArea`, `CameraMath.showAt`, `freeCenter` в
`Main.client`). Рамка внутри столбика `TopRight` / `TopCenter` — ZIndex 1 (иначе содержимое под фоном).
Й7 — окно державы: чистый `NationCard` (`actions(facts)` — плитки по группам и причины «нельзя», `balance`), клиент
`UI/NationWindow` (рамка `DeclareWar`; `WarPanel.new(..., nationWindow)`, плитки зовут `DiplomacyPanel.openFor /
demand`). Телефон: `DiplomacyOffer` — первым в `TopCenter` (`phoneLayout`), столбик `TopCenter` ужимается и по
высоте, заставка `WarBanner` — атрибуты `PhoneY` / `PhoneBottom`. В `phoneLayout` `guiNamed` ищет только в корне
HUD — рамку из столбика искать `FindFirstChild(name, true)`.

## Порядок работы (договорённости с геймдизайнером)
- Каждый этап (или его часть) — **ветка от свежего `main` и отдельный PR в `main`**.
- **Кто мержит:** PR, где меняются **только документы или тесты**, Claude мержит сам после зелёного CI. PR с фичами
  (любой код игры, инструменты, Config) мержит **геймдизайнер** после проверки в Studio.
- **Замеры производительности:** только честные — `lune run tools/bench_ab ...`: `main` и ветка в одном запуске
  на одной машине, по 5 прогонов вперемешку, берём минимум. В отчётах только такие цифры.
- Большой этап делим на части (а/б/в…), после каждой — отчёт и «дальше».
- Сначала правила этапа в GDD (отдельный коммит), потом код. Решения геймдизайнера — сразу в GDD.
- Новые механики сразу добавлять в панель разработчика (F4) и в чек-лист README «Проверка этапа в Studio».
- Отчёты и общение — по-русски, коротко; числа — из замеров (тесты, `tools/bench`, превью), не на глаз.
- **Экономим лимиты** (решение геймдизайнера после 7в-2):
  - на PR не подписываться и проверки по расписанию не ставить — если CI упадёт, геймдизайнер напишет сам;
  - арену и долгие замеры (`bot_arena`, `bench_ab`) — только по просьбе или когда меняется баланс;
  - CI идёт на `pull_request` и на `push` только в `main` (без двойных прогонов);
  - отчёт короткий: что сделано, как проверить (до 5 пунктов), проблемы и вопросы к геймдизайнеру.

## Как работаем
- **Строго по этапам** из GDD §15, по одному. В конце этапа: commit + отчёт по GDD §16, потом ждать «дальше».
- **Логика отдельно от Roblox.** `src/shared/` — чистый Luau без Roblox API (можно `buffer`, `math`, `table`, `bit32`). Всё в нём покрывается Lune-тестами в `tests/`.
- **`--!strict` в каждом файле**, типы у всех публичных функций.
- **Сервер решает всё.** Клиент шлёт намерения (intents) и рисует. Каждое намерение сервер валидирует.
- **Все числа баланса — только в `src/shared/Config.luau`.** Никаких магических чисел. Изменения баланса — в `docs/BALANCE.md`.
- **Все строки UI — через ключи** в `src/shared/Strings.luau` (RU/EN), не хардкодом.
- **Плейсхолдеры вместо арта**: рисуем программно. Нужные спрайты и размеры — в `docs/ART_LIST.md`. Цвета — только из `docs/palette.md` (32 цвета палитры + 24 цвета держав из `NationColors`).
- **Не выдумывать API Roblox.** Сверяться с create.roblox.com/docs. Упёрлись в лимит — сказать и предложить замену.
- **Оригинальность** (уточнено геймдизайнером): механики жанра можно брать у других игр, если они делают игру интереснее. Не копируем только чужой код, арт, звуки, названия, логотипы и узнаваемый интерфейс один в один — это авторское право и правила Roblox.
- **Никаких реальных стран, флагов, лидеров**, любой текст игроков — через фильтр Roblox.
- **Монетизация** (решение геймдизайнера перед этапом 9, GDD §11.1): мягкий pay-to-win с потолком `Shop.MaxEdge`,
  у каждого платного буста — бесплатный путь (жетоны), один буст каждого вида за матч, в «Дуэли» — без бустов;
  никаких платных случайных наград и давящих таймеров.
- Изменения записывать в `docs/CHANGELOG.md`.
- **Превью партии** каждого этапа — в репозиторий: `lune run tools/match_preview <сек> <сид> docs/previews/stage-N.png`,
  ссылку на картинку — в отчёт.
- **Темп матча** крутится одним числом `Config.Match.Speed` (всё игровое время); новые механики со временем
  (армии, найм, перезарядки) обязаны идти через `simDt`/`simTime`, а не через реальное время.

## Отчёт по этапу (GDD §16) — всегда в конце
Коротко (с 7г): что сделано · как проверить в Studio (до 5 пунктов) · проблемы и вопросы к геймдизайнеру; ссылка на
`docs/previews/stage-N.png`. Подробный чек-лист — в README «Проверка этапа в Studio».

## Команды (из папки `frontir/`)
```bash
rokit install           # поставить инструменты из rokit.toml
lune run tests          # все тесты; `lune run tests Config` — только файлы с "Config" в имени
stylua --check src tests tools
selene src tests tools
rojo serve              # синхронизация со Studio
lune run tools/realmap all     # пересоздать реальные карты maps/*.luau (данные кешируются в build/geo/)
lune run tools/maps_preview    # лист всех карт → build/maps.png
lune run tools/map_thumbs      # миниатюры карт для хаба → src/shared/MapThumbs.luau
lune run tools/icon_pack       # иконки зданий и юнитов assets/icons → src/shared/IconData.luau (превью build/icons_pack.png)
lune run tools/card_pack       # карточки ударов assets/cards → src/shared/CardData.luau (превью build/cards_pack.png)
lune run tools/map_art_pack    # города и корабли гладко → src/shared/MapArtData.luau (+ части; потом stylua), превью build/map_art_pack.png
lune run tools/roblox_publish products|prices|sounds <UserId>|place [--saved] [--dry]  # товары, цены товаров на Roblox (как в Config), звуки и публикация места (Open Cloud, ключ FRONTIR_API_KEY)
lune run tools/soak 300 1 all all  # выносливость: матчи ботов на всех картах и режимах, ошибки тика и худший тик
lune run tools/bench World 60 180  # нагрузка: время тика и трафик на 60 ботах
lune run tools/genmap Pangea   # пересоздать тестовую maps/Pangea.luau (+ превью build/Pangea.bmp)
lune run tools/palette_preview # пересоздать docs/palette.png после правки цветов
lune run tools/match_preview 120 12345 build/match.png Europe 12 Teams  # партия ботов → картинка (секунды, сид, файл, карта, держав, режим)
lune run tools/bot_arena Europe 20  # «игрок» (Обычный бот) против трёх Новичков / Обычных / Генералов, 20 сидов, пороги
lune run tools/bench_ab World 60 180 5  # честный замер: main и ветка в одном запуске, 5 прогонов, минимум
rojo sourcemap default.project.json -o sourcemap.json   # для luau-lsp
lune setup              # типы Lune (алиас @lune в .luaurc)
luau-lsp analyze --platform=roblox --definitions:@roblox=types/globalTypes.d.luau --sourcemap=sourcemap.json --base-luaurc=.luaurc src tests tools
```
CI (`.github/workflows/ci.yml`) гоняет StyLua, Selene, luau-lsp analyze (strict) и тесты; любая ошибка роняет сборку.

## Типы в strict
- Singleton-юнионы (`"ru" | "en"`) расширяются до `string` на неаннотированных `local` и переменных цикла — аннотируй: `local lang: Strings.Lang = ...`.
- Наборы с известными ключами (юниты, здания) — record-типы (`Types.UnitTable`), а не словари с юнион-ключами.
- Для перебора перечислений держим отдельные списки (`Types.TerrainIds`).

## Раскладка в Roblox (default.project.json)
- `src/shared` → `ReplicatedStorage.Shared`
- `maps` → `ServerStorage.Maps` (сервер копирует выбранную карту в `ReplicatedStorage.Maps` — клиенты получают только её)
- `src/server` → `ServerScriptService.Server`
- `src/client` → `StarterPlayer.StarterPlayerScripts.Client`

## Карта и рендер
- Чистые модули карты в `src/shared`: `MapGen` (генератор), `MapFormat` (бинарный формат + base64 в ModuleScript),
  `MapPaint` (цвета клеток), `CameraMath`. Клиентская обвязка — `src/client/Render`, `src/client/Input`.
- EditableImage: максимум 1024×1024, на экране обновляется один EditableImage за кадр, бюджет памяти клиента
  (CreateEditableImage → nil), в опубликованной игре нужен флаг Allow Mesh / Image APIs.
- Pure-модули, которые нужны клиенту, кладём в `src/shared` (клиентская папка не видит shared по относительному пути).
- **Реальные карты (этап 4а):** `tools/realmap` + `tools/lib/Geo` (проекция, заливка многоугольников, реки, высоты,
  местность, фильтр имён `Geo.isNameAllowed` — без реальных стран). Параметры — `Config.RealMaps`,
  `Config.RealMapTerrain`. Имена провинций лежат в модуле карты (`provinceNames`), `Provinces.build` берёт их оттуда.
  Тест `RealMaps.spec` проверяет все карты: размер ≤ 1024, провинций 60–250, имена, места для старта.

## Матч (этап 2)
- Симуляция целиком в `src/shared/MatchSim.luau` (+ `Grid`, `Economy`, `Expansion`, `StartPositions`, `BotBrain`,
  `NameGen`, `Intents`, `RateLimiter`) — без Roblox API, тестируется в Lune. Сервер (`src/server/Match/MatchService`)
  только кормит её игроками, намерениями и временем и рассылает результат.
- Сеть: один RemoteEvent `Remotes.Match` (сервер → клиент, порядок сохраняется): buffer-сообщения `Net/Protocol`
  (снимок частями, дельты, статистика) и таблицы (`info`, `events`, `rejected`). Клиент → сервер: `Remotes.Intent`
  (kind, payload), сервер проверяет лимитом, `Intents.parse` и `MatchSim.applyIntent`.
- Клиент собирает состояние в `ClientState` (тест сверяет его с сеткой сервера побайтно).
- StyLua 2.6 падает на `//` внутри длинного конструктора таблицы — выноси вычисление в локальную переменную.

## Провинции, города и фронты (этапы 3а–3б)
- Провинции генерирует `MapGen.generateProvinces` (хранятся в слое province карты); всё остальное о них —
  `Provinces.build(map)` одинаково на сервере и клиенте (центры, соседи, имена, нейтральные города).
- Город — клетка с флагом `Grid.city`: ползущая граница людей (`Expansion`) города не берёт, берут только войска.
- **Модель «Фронты» (решение геймдизайнера, 3б):** отрядов на карте нет. Войска — пул державы по типам
  (`Types.Forces`, `Forces`): найм в очередь, гарнизон `nation.home`. Атака на державу — фронт: доля войск
  уходит в `attack.forces`; бой, перевес, потери, опыт и снабжение — `Fronts`; клетки двигает `Expansion.advanceFront`.
  Выбывание — когда пал последний город (`MatchSim`).
- Сеть: фронты и сила держав — в STATS (`Net/MatchStats`), свои войска — FORCES каждому игроку; сетка — дельтами.
  Трафик проверяет тест «60 держав» против `Config.Net.BudgetBytesPerSec`.
- Клиент: `Render/FrontLayer` сам находит линии фронтов в своей копии сетки и ставит юнитов (`UnitSprites` —
  общие спрайты с превью), `UI/ForcesPanel` — найм Z/X/C/V и панель войск.

## Война и мир, бой на фронте (этап 3в)
- `Wars` — чистое состояние войн: по умолчанию мир, `declare` → мобилизация → активная война, журнал взятой
  в войне земли (`record` из `Expansion.Hooks`), потери, предложения мира, запрет новой войны после мира, усталость.
  `MatchSim` решает правила: фронт против страны — только в активной войне, окружение не берёт куски стран без войны.
- `Expansion.selectCells`: идёт вся граница (вероятность клетки по скорости), focus — главное направление удара,
  щели и дыры берутся сразу. Фронт и (с правки §6) граница людей переходят узкую реку (`frontier` / `line` /
  `hasFrontier` с map), цена клетки ×RiverCrossCost; без map — только в тестах «по суше».
- `BattleLayout` — где стоят юниты в бою (общий для клиента и превью); `Render/FrontLayer` — анимация боя из пулов,
  пределы в `Config.Render.Battle`; `UI/WarPanel` — баннер войны и окна войны и мира.
- Карты в игре — только реальная география (этап 4); «Пангея» — для тестов и превью.

## Экономика и здания (этап 4б)
- `Economy` — доход, нефть, содержание, максимум людей; `Buildings` — правила стройки и что у кого есть
  (владелец здания = владелец его клетки); `Pockets` — котлы (заливка по меткам `Grid.stamp`, пересчёт только
  при изменении территории — `Grid.version`). `MatchSim.refreshOwned` раз в тик собирает здания по державам.
- Нефтяные поля — в `Provinces.build` (детерминированно, по сети не идут). Здания — в info и сообщением `buildings`,
  деньги и нефть игрока — в FORCES.
- Клиент: `UI/BuildPanel` (B, меню, режим стройки забирает нажатие на карту), `Render/BuildingLayer`
  (значки из `BuildingSprites`, общие с превью).
- Нагрузку проверять `lune run tools/bench Europe 12 300` и `tools/bench World 60 180`: тик в среднем ≤ 10 мс.
- **Экономика 2.0 (§15д ч.2):** роли — Завод (деньги `factoryIncome`), Казармы (`recruitLines`, `barracksLevel`
  открывает технику — `Units.*.requiresLevel`), Жилой квартал (`housingPeople`); без лимита зданий, цена
  `MatchSim.buildPrice` (`Buildings.levelsOf` + `Build.CostStep`), уровни (`Buildings.maxLevel`, своё здание того же
  типа ±1 клетка — улучшение), районы и содержание — в `Buildings.owned`, укрепления по провинциям —
  `set.forts` / `Buildings.fortMul`, снос — `MatchSim.demolish` (намерение `demolish`). Клиент: `UI/BuildingInfo`
  (нажатие на своё здание), уровни на значках — `Render/BuildingLayer`.
- **Удары и защита (§15д ч.3):** `MatchSim.strikeDamage` / `hitCell` (−1 уровень, `m.hitAt` — защита
  `Defense.ProtectSec`), перехват — `MatchSim.intercept` / `batteryCharges` (`m.aaSpent`, без случайности; в `bomb`
  и `missileImpact`), захват — `stepCaptures` (`m.buildingOwner`), восстание по таймеру — `ProvinceState.lowSince`,
  `st.warnings` → событие `revoltSoon`. Заряды — в таблице `world` (`batteries`), на карте —
  `BuildingLayer.charges`.
- **Города (§15д ч.4):** реальные — `tools/realcities` → `cities` в модуле карты (`MapData.cities`), раскладка
  и названия — `Provinces.build` (`set.cityNames`, `Provinces.cityName` / `foundedName`); основать — «Город» на
  своей земле (`Buildings.check`, `MatchSim.foundCity`, `m.founded`, цена `Buildings.foundPrice`); уровни до 5.
  Рисунок — `CitySprites` (общий с превью, `UI/NationLabels`), подписи — `UI/CityLabels`. Значки зданий 12×12 —
  `BuildingSprites.rgb`.
- **Интерфейс «как игра» (§15д ч.5):** `UI/ResourceBar` (значения — из `MatchHud.refresh`, анимация — `update`),
  `PixelIcons` (значки 8×8), подсказки — чистый `Hints.pick(facts, dismissed)` + `UI/HintPanel` (факты собирает
  из `cs`), тексты `hint.*`. Левый верхний столбик (ресурсы → `NationPanel` → `Abilities`) — в `Main.client`.

## Цикл матча и HUD (этап 4в)
- Фазы `Waiting → Lobby → Pick → Play → Over` в `MatchSim`; победа (`checkVictory`): доля суши, последняя держава,
  `Match.TimeLimitSec`. Итог (`m.result`: места, график долей) — в info. Сервер после `Over` создаёт новый матч
  на той же карте; клиент сбрасывает состояние по новому `matchId` (`ClientState.applyInfo` → colorsChanged).
- Флаг `m.victory = false` выключает проверку победы — для тестов на крошечных картах.
- Клиент: `UI/ResultsPanel` (итоги), `UI/Minimap` + `MinimapPaint` (своё EditableImage, перерисовка по таймеру
  и только при изменениях). Превью рисует мини-карту и график так же.

## Боты v2 (этап 5)
- `BotBrain` — решения бота по `BotView` (то, что видит игрок) и профилю: уровень (`Config.BotLevels`: Новичок,
  Обычный, Генерал) и личность (`Config.BotPersonalities`, множители). `MatchSim` хранит профили в `m.botProfiles`,
  уровень и личность — в `Nation.botLevel/personality` (уходят клиенту в info).
- Бюджет: `Bots.MaxThinksPerTick` раздумий за тик. Генералу +10% дохода — в `stepEconomy` (единственное послабление).
- `MatchSim.setBot(m, id, level, personality?)` — сделать державу ботом (арена, тесты). Автостарт —
  на крупном массиве суши (`StartPositions.landmasses`, `Start.MinLandmassShare`).
- Проверка силы уровней — `lune run tools/bot_arena Europe 20` (пороги `Config.Bots.Arena*`); тесты — `Bots.spec`.
- Для Studio: `Config.Dev.BotLevel` и `Config.Dev.Nations`.

## Договоры (этап 6а)
- `Diplomacy` — чистое состояние: пакты, союзы, разрыв (`startBreak` → `update`), «Предатель», вассалы, предложения
  и требования, история; `version` растёт при изменениях. `MatchSim` решает правила: `declareWar` (предательство,
  союзникам — событие), `offer`/`resolveOffer` (ответы игроков, ботов и по таймеру), уступка провинции, капитуляция
  в `makePeace(..., from)`, дань вассала в `stepEconomy`, снабжение `Fronts.supplied(..., friends)`, победа союза.
- Боты: `BotBrain.answerOffer` и дипломатия в `decide` (веса `alliance/betray/demand/loyalty` в личностях).
- Сеть: таблица `diplo` (`MatchStats.diplo`, `ClientState.applyDiplo`), сроки — «осталось секунд игрового времени».
  info и diplo — не чаще `Net.InfoMinSec` / `Net.DiploMinSec`. Клиент: `UI/DiplomacyPanel` (T, требование
  забирает нажатие на карту).

## Совет и торговля (этап 6б)
- Торговые соглашения и эмбарго — в `Diplomacy` (`trade`, `embargo`); переводы — `MatchSim.transfer` (налог, лимит
  за минуту `m.sent`); `Council` — созыв, голосование, действующие резолюции; эффекты — `MatchSim.applyResolution`,
  доход в `stepEconomy`, перемирие в `stepAttacks` и `declare`. Пинги — событие `ping` (только фразы из Strings).
- Сеть: всё в `diplo` (версия договоров + версия Совета). Клиент: `UI/CouncilPanel`, `UI/Pings` (G, метки на canvas),
  торговля в `UI/DiplomacyPanel`.

## Туман войны, стабильность и восстания (этап 7а)
- `Stability` — чистый модуль: хозяин провинции (город или больше половины клеток — счётчики `Grid.provinceCells`),
  целевая и текущая стабильность, итоги по державам (`summary`: средняя, клетки с половинным доходом), восстания и
  «Повстанцы». Что нужно о матче — через `Stability.Context` (`MatchSim.stabilityContext`). `MatchSim`: пересчёт
  раз в `Stability.UpdateSec` (`stepStability`), восстание — `MatchSim.revolt` (клетки ничьи, город повстанцев
  с гарнизоном `RebelGarrison` в `neutralCityTaker`), ничья земля повстанцев дороже (`Expansion.Hooks.costMul`),
  доход — в `stepEconomy`. Боты: `spots.unstable` / `unstableCity` и мир раньше (`BotBrain`).
- **С правки после 8а карта открыта:** туман на карте только в «Мгле» (`m.rules.fog`, `MatchStats.fogOn`,
  `cs.rules.fog`; тесты тумана — `Modes.withFog`). Скрыта чужая военная мощь (§6.11а): `MatchSim.knownSet` (друзья,
  разведка `m.intel`, радары `m.radarIntel`, соседи Разведчика, вспышка), `MatchStats.forViewer(..., known)` / `wars(m, known)` — «?»
  (−1) и грубая сила (`MatchStats.hidden`, клиент рисует юнитов по модулю). Разведка — `MatchSim.spy` (намерение
  `intel`), боты — `botIntel`.
- `Fog` — чистый модуль: обзор клиента (фаска 5/7 в прямоугольнике вокруг источников, два прохода), последний
  увиденный владелец (`known`), «видно всё» (`all`, так начинается матч и так у зрителя); грубый обзор сервера
  блоками (`visionBlocks`, `lineVisible` по выборке линии фронта `Attack.line`).
- Сеть: STATS у каждого игрока свой — `MatchStats.forViewer` (державы кодируются один раз: `Protocol.encodeStatsHead`),
  таблица `stability` раз в `Net.StabilityEverySec` (`MatchStats.stability`, `ClientState.applyStability`).
  Клиент: `ClientState.refreshFog` (раз в `Fog.RefreshSec`), дельта возвращает только клетки в обзоре;
  `TerritoryLayer` рисует `knownOwners` (туман — `TerritoryPaint.Extra`, вся карта — `MapRenderer.blit`),
  `UI/StabilityPanel` (N), строка стабильности в `MatchHud`.
- Замер: `lune run tools/bench World 60 180` в конце печатает время тумана у клиента и STATS для всех.

## Флот (этап 7б-1)
- `Naval` — море из карты (одинаково на сервере и клиенте; в `MatchSim.new` кешируется на карту): номер моря клетки,
  причалы провинций (`docks`), путь корабля — A* по блокам 8×8 (узлы — связные куски моря в блоке), потом A* по клеткам
  внутри коридора узлов (худшее на «Европе» ~15 мс; без коридора было до 280 мс). `coastReach` — берег в радиусе
  снабжения от причала (кеш).
- `Fleet` — корабли (точка в клетках, состояния docked/planning/moving/patrol), очередь путей (`Naval.PathsPerTick`
  за тик), движение, бой кораблей, блокада. Правила — в `MatchSim` (секция «Флот»): `navalIntent` (ship/land/patrol),
  `land` (плацдарм и фронт), `stepFleet` (найм, высадки, обстрел берега, блокада), снабжение по морю в `stepAttacks`
  (`seaSupplySets`, `Attack.seaSupplied`) и `pocketSeaSupplied` в котлах. Боты: `navyView` (цели — лениво, функциями)
  и `navyDecision` в `BotBrain` (личность `navy`).
- **Десант на другой берег (§15д):** атака с `focus` на суше другого массива (`Naval.landAt`, `MatchSim.overSea`)
  или на враге без общей границы (залив на своём материке; без `focus` — к столице) —
  `MatchSim.seaInvade`: десантный корабль (`ship.boat`, `Fleet.boats`, лимит `Naval.MaxBoats`) из ближайшей своей
  прибрежной провинции, высадка у ближайшего берега, потом исчезает. Земля за морем у берега — не котёл
  (`MatchSim.overseas`, фильтр в `stepPockets`).
- Сеть: SHIPS (`Protocol.encodeShips`, `MatchStats.ships` — по тому же обзору, что фронты, `MatchStats.vision`).
  Клиент: `Render/ShipLayer` (плавное движение, туман), `UI/NavalPanel` (меню порта, высадка, патруль),
  `ShipSprites` общие с превью.

## Авиация (этап 7б-2)
- `Air` — самолёты (точка в клетках, состояния based/flying/raiding/returning; летают по прямой), налёты по таймеру
  (событие `raid` с клеткой цели), перехват истребителями (круг вокруг точки прикрытия), батареи ПВО, ремонт
  выведенных из строя зданий (`disabled`: клетка → до когда), `aaReduction` (доля ПВО в войсках). Правила — в `MatchSim`
  (секция «Авиация»): `airIntent` (plane/raid/cover), `bomb` (фронты врага, его гарнизон у нашей линии, его здания,
  кроме города и батареи ПВО), `stepAir`; выведенные из строя здания не считаются в `Buildings.owned`, `ports`,
  укреплениях и радарах. Боты: `airView` (цель налёта — лениво, по линии фронта) и `airDecision` (личность `air`).
- Сеть: AIR (`Protocol.encodeAir`, `MatchStats.air` — тот же обзор, что фронты и корабли). Клиент: `Render/AirLayer`
  (самолёты с тенью, метки выведенных из строя зданий), `UI/AirPanel` (меню аэродрома, налёт, прикрытие),
  `PlaneSprites` общие с превью.

## Технологии и генералы (этапы 7в-1, 7в-2)
- `Tech` — уровни веток и исследования (`m.tech`); эффекты проверяет `MatchSim` через `Tech.has`, здания —
  `MatchSim.techAllows` (`Config.Tech.Unlocks`). Боты — `BotBrain.techChoice` / `techSavings` (копилка).
- `Commanders` — генерал игрока (в коде Commander, не путать с уровнем бота General): выбор, перезарядки, эффекты
  (`surgeUntil`, `revealUntil`, зоны `strikes` / `forts`), пассивки множителями. Правила — секция «Генералы» в
  `MatchSim`: `useAbility`, `abilityDefenseMul` (в бою), `surgeMul`, `revealing`, `landAt` (общий плацдарм), боты —
  `botAbility`. Цены: `MatchSim.unitCost`, `shipCost`, стройка. Туман: `Fog.Sources.visionMul / ports`,
  `Fog.visionBlocks(..., visionMul)`.
- Сеть: таблицы `tech` и `commander` раз в секунду (`MatchStats`, `ClientState.applyTech / applyCommander`).
  Клиент: `UI/TechPanel` (Y), `UI/CommanderPanel` (лобби, Q / E).
- Найм: линии `MatchSim.recruitLines` (1 + заводы + уровни городов / `CityLevelsPerLine`, до `MaxRecruitLines`).

## События и ракеты (этап 7г)
- `WorldEvents` — расписание, выбор по весам, шторм, урожай, аукцион (`m.world`, поток `m.worldRng`). Правила —
  секция «Случайные события и ракеты» в `MatchSim`: `worldEvent`, `bid` / `botsBid`, `launch`, `missileImpact`
  (сеть ПВО — `m.missileRng`), `stepWorld`, боты — `botMissile`. Шторм — `Fleet.move(..., blocked)`.
- Сеть: таблица `world` раз в секунду (`MatchStats.world`, `ClientState.applyWorld`). Клиент: `UI/WorldPanel`,
  `Render/MarkerLayer`, кнопка R в `UI/CommanderPanel`.

## Режимы (этап 8а)
- `Modes` — правила режима (`Rules`: доля суши, лимит, скорость, туман, шахта, команды, охота), варианты голосования
  (`options`, режим недели `weekly`), подсчёт (`tally`), команды по долготе (`assignTeams`). `MatchSim`: `m.rules`
  вместо `Config.Match.*` (победа, лимит, скорость), `openVote` / `setMode` (в конце лобби), намерения `modeVote`,
  `difficulty`, `solo`; команды — `MatchSim.teammates` (война, разрыв, договоры, налог), `checkTeamVictory`,
  охота — `huntWinner`. Пауза и ×2 — в `MatchService` (Heartbeat не шагает / шагает ×2).
- Сеть: `mode` в info (`ClientState.ModeInfo`), у держав `team`, `hunt`, `huntLeft`. Клиент: `UI/ModePanel`,
  время и таймеры — `ClientState.matchTime` / `simRate` (не `Config.Match.Speed`).

## Карты и дуэль (этап 8б)
- Голосование за карту — `m.mapOptions` / `m.mapVotes` (с §15к открывается в лобби — `openMapVote`),
  `MatchSim.mapWinner`; сервер в конце лобби зовёт `loadMap` (из `Main.server`) и начинает матч на новой карте. Дуэль — `rules.duel`
  (`targetNations` = игроки, 2×2 — `teamCount = 2`).
- **Клиент живёт сессиями:** `Main.client` → `runSession(mapId, resync)`. Любая подписка в клиенте — только
  `Session.connect(signal, fn)` (не `:Connect`), EditableImage и ScreenGui — `Session.track`; `teardown` снимает всё
  при смене карты (`MatchClient.onMapChange`), новая сессия шлёт `sync`.

## «Потоп» и регионы (этап 8в)
- `Flood` — высоты до воды (кеш на карту), `threshold`, `sinking`, `paint`; сервер — `MatchSim.floodStep`
  (`m.flood`, `Grid.sink`, `Buildings.remove`), клиент — `syncFlood` в `Main.client` (цвета карты, мини-карта).
  Новые карты — `Config.RealMaps.Scandinavia / Caribbean / Oceania`, в `MapVote.Pool`.

## Частные серверы (этап 8г)
- `ServerSettings` — настройки владельца (`parse`, `defaults`, `applyRules`, `maxNations`); `m.settings` в MatchSim
  (`setMode`, `finishPick`, `offer`, `finishMatch`). Сервер: `isPrivate`, `ownerId`, намерение `settings`,
  `startNewMatch(mapId)` (итоги и смена настроек в лобби). Клиент: `UI/ServerPanel` (O), `cs.server`.
- Studio: `Config.Dev.PrivateServer = true`.

## Профиль и магазин (этап 9а)
- `Profile` (данные, миграция, уровни, награда, генералы по уровням, `grantProduct` без повторов) и `Shop`
  (каталог, `productById`, `perks`) — чистые. MatchSim: `perksOf` / `setPerks`, `canBoost` / `useBoost`,
  `setUnlocked`, `rules.boosts`. Сервер: `Services/ProfileStore` (блокировка сессии), `Services/ShopService`
  (ProcessReceipt, пассы), в `MatchService` — `applyProfile`, `useBoost` (жетон / запас), `giveRewards`, `profile`.
  Клиент: `UI/ShopPanel` (M), `cs.profile`. Товары — id в `Config.Shop` (0 — не создан).
- Правка по аудиту (17.11.2026): сессии и блокировки — чистый `ProfileSessions` (`claim / write` — записи DataStore,
  менеджер `new(deps)` с подставным хранилищем, `wait`, `now`, `jobId`), `Services/ProfileStore` — тонкая обёртка.
  `save` / `grant` — успех только если запись ушла и блокировка наша (`lock.jobId`); потеряли блокировку —
  `saving = false`. Выход во время загрузки — загрузка снимает блокировку сама (`pending`, `releasing`). Покупка —
  `profiles.grant(userId, apply, allowMemory)` в `ShopService` (без записи — `NotProcessedYet`; память — только Studio).
  Тесты — `ProfileSessions.spec` (сопрограммы для гонок; `wait` уступает ход только по флагу теста).
  Живой тест 04.12.2026: снятие блокировки — `releaseOut` (`ReleaseRetries`, неснятые — `unreleased`, повтор в
  `autosave` / `closeAll`, тот же сервер — `carry` в `tryLock`); чужая блокировка без изменений `LockStealSec` —
  `claim(..., steal)` (`sameLock`). В фейке хранилища живая чужая сессия — `f.tick` (иначе её заберут). Буст после
  повтора чека — `Shop.delivery` (`granted` в `apply`, `confirm` после записи) в `ShopService`.
  Живой тест 2: автосохранение — пульс блокировки (`AutosaveSec` 10 < `LockStealSec` 35 / 3; инвариант в тесте).
  Предложение недели — свой товар на состав (`Packs.Weekly*`, `Shop.weeklyKey` / `isWeekly`, круг —
  `Shop.WeeklyOffers` без товаров с `id = 0`); `grantProduct` выдаёт `pack.stock`, неделю отмечает только для набора
  этой недели; ящики набора — через `paidReward` (PolicyService). Таймер заданий — `Countdown` (`dayEndsAt`,
  `weekly.endsAt`, клиент — `workspace:GetServerTimeNow()`), смена дня — цикл `Quests.DayCheckSec` в `MatchService`.
  Правка по аудиту 2: блокировка `{ jobId, token, at }` — токен (GUID, `deps.newToken`) на каждый захват, `write` /
  `isOurs(lock, jobId, token)`; `load(userId, isHere)` — проверка «игрок здесь» до регистрации сессии; в
  `MatchService` — номер входа `visits[userId]`. В Studio `jobId` — `studio-<GUID>` (пустой `JobId`).
- Перед закрытым тестом: кадр матча — `frame` в `xpcall` (ошибка — в лог с трассировкой, `Sim.TickErrorLimit` подряд —
  `startNewMatch`); `sync` — не чаще `Sim.SyncMinSec` (`syncAt`). Новое намерение — добавить вид в `KINDS` и поля в
  `IntentFuzz.spec` (плохие клетки и id не должны ронять матч).
- §15ъ выжженная земля: `MatchSim.scorch / scorchCells / scorchedBy`, `m.scorched`, запрет — `landCost` в `stepAttacks`
  (hooks.costMul и в фронтах, и в `captureEnclaves`); клиент — `ClientState.noteScorched / scorchedAt / scorchPreview`,
  `StrikeFx` вид `scorch`, раздувание на зуме — `Render.StrikeFx.StrikeMinRadiusPx`; тесты — `Scorch.spec`.
- §15ъ лобби и друзья: запись о сервере матча — режим `MatchSim.lobbyMode` (не `Modes.tally`), `users`, переписать —
  `publishDirty`; приглашение — `info.invite` → `cs.invite` → `inviteFriends` в `Main.client` (`LaunchData`), в хабе —
  `routeToFriend` (`Places.invite`, `Places.serverOf`, `FollowUserId`). После матча — `sentHome` (в хаб через
  `Places.ResultsToHubSec`), новый матч сам не начинается.
- §15ъ покупки: `ProcessReceipt` ждёт профиль и политику (`Shop.ReceiptWaitSec`), пропуска — `Shop.PassCheckTries`
  попыток; повтор того, что уже есть (премиум, техника, вещи набора), — медалями `Shop.robuxMedals` в
  `Profile.grantProduct` (тесты `Shop2.spec`). Новый «разовый» товар — решить, чем возвращать повтор.
- §15ъ стройка пальцем: `TouchBuild.confirms` (второе касание рядом с призраком, `Render.TouchConfirmPx`),
  `BuildPanel.tap(cell, zoom)`, кнопки `BuildConfirm` (ставит Main над полосой). Палец/мышь — по последнему вводу.
- §15ъ «экран не мешает»: карточки столбика `TopCenter` — в оболочках `Gate<имя>` (`stackGated`), видимость —
  чистый `HudFocus.pick` в `focusTick` (конец кадра): новая карточка сверху по центру — имя в `Config.Hud.Priority`
  (или `Always`) и в список `stackGated`. Колокольчик — `hud.bell` → `focusCycle`; «Судный день» — `DoomBar.badge`
  → `hud.setDoom`; ⚡ / 🏆 — `StatusBadges` (TopRight). Предложения — одной строкой в столбике (`DiplomacyOffer`,
  `PeaceOffer`). Телефон: веера `StrikesToggle` / `WindowsToggle`. Настройки — намерение `prefs` →
  `Profile.setPrefs` (`hudDensity`, `autoNo`) → `MatchSim.setAutoNo` / `autoRefuses`. Чистая карта — камера
  двинулась → `focusCleanUntil` (столбик и `AttackArea`). Тесты — `HudFocus.spec`, `HudSpace.spec` (порог свободной
  карты: новый постоянный элемент HUD — добавить рамку в тест), `AutoNo.spec`, `TouchBuild.spec`.
- §15ъ символы: на экране — только символы шрифта Montserrat или эмодзи; «✕ ✗ ▸ ▾ ▦ ≡ ◎ ↩ ★» — квадраты (тест
  `Glyphs.spec`; новый значок — `MenuKit.icon` с PNG в `assets/icons/ui`). Телефон: окна (`WindowsToggle`, вниз),
  инструменты у мини-карты (`ToolsToggle`, вверх), удары (`StrikesToggle`, вниз) — столбики не сдвигают раскладку
  (`MapButtons.count / toolCount` на телефоне = 1). «Магазин» — на полосе (решение геймдизайнера).
- §15ь Л1 боевой отчёт: `UI/DefeatScreen` (место — живые при выбывании + 1, `stats.warheads` ← `m.launched`);
  «Принять командование» — чистый `Command`, `MatchSim.takeCommand / commandCandidate` (`m.commandUsed`), намерение
  `command`; «Следующий матч» — намерение `nextMatch` → хаб с `TeleportData.quick` → быстрый вход. Тест `Command.spec`.
- §15ь Л3 отряд (хаб): чистый `Party`, намерения `partyInvite / partyReply / partyLeave`, `sendParty`, с лидером едет
  отряд (`companionsOf` в `travelToMatch`), уровень — атрибут `FrontirLevel`; приглашение друзей из хаба —
  `LaunchData { party }`. Клиент — `UI/PartyPanel` (в `mainMenu.side` и слое окон), `ClientState.applyParty`.
- §15ь лобби не тормозит: в кадре `Main.client` под главным меню — ранний выход: карта и её слои раз в
  `Render.Menu.BackgroundFps`, панели HUD раз в `Render.Menu.HiddenHudSec` (`bgMapAt / bgHudAt`). Новое, что должно
  работать и под меню каждый кадр, — ставить до этой проверки (как `mainMenu.update`, `partyPanel.update`).

## Платные части, пропуск, ящики (этап 9б)
- Бусты `Guards`, `Airstrike` (цель — `cell`, `MatchSim.strikeAt`), `Squadron`, `AirWing` — в `MatchSim.useBoost`.
  Профиль: `seasonReward` / `addSeasonXp` / `grantSeason`, `openCrate` (гарантия `pity`), `claimDaily`,
  первая победа дня в `applyMatch(..., now)`; `Shop.weeklyOffer` / `weekLeft`. Сервер: `daily`, `crate`, `openCrate`.
- Таймеры в магазине — только настоящие сроки; шансы ящиков — в окне до покупки (правило Roblox).

## Косметика и флаг (этап 9в)
- `Cosmetics` — каталог, `owns` / `buy` / `equip` / `setFlag`, `public`, `patternHit`; данные — в `Profile`
  (`cosmetics`, `equipped`, `flag`). Отрисовка — `TerritoryPaint.Extra.pattern / flashColor`, `NationLabels`,
  `UI/FlagView`; окно — `UI/WardrobePanel` (K). Сервер: `cosmeticOf` в info, намерения `buyCosmetic`, `equip`, `flag`.

## Задания, лидеры, рейтинг (этап 9г)
- `Quests` — задания дня (`forDay`, `sync`, `onMatch`) и Эло (`eloExpected`, `eloDelta`); данные — в `Profile`
  (`quests`, `questsBonus`, `elo`). Сервер: `giveRewards` (задания, победы недели, Эло дуэли), `Services/Leaders`
  (OrderedDataStore), сообщения `quests`, `leaders`. Клиент: `UI/QuestsPanel` (J).
- Тест `Strings.spec` ищет в `src` ключи `Strings.get("…")` и проверяет, что они есть.

## Обучение (этап 10а)
- Режим `Tutorial` (`rules.tutorial`, `rules.events = false`), шаги — `MatchSim.tutorialDone` / `stepTutorial`
  (`m.tutorialStep`, `m.tutorialStart`), награда — `Profile.finishTutorial` на сервере по событию `tutorialDone`.
  Клиент: `UI/TutorialPanel`, `cs.tutorialStep`.
- §15ь Л4 «Обучение 2.0»: 7 шагов (`Config.Tutorial.Steps`; «strike» — `m.commanders.ready[id] ~= nil`); в хабе —
  `Lobbies.request({ tutorial = true })` (свой сервер «одному», режим Tutorial; после перехода — `mode = "Tutorial",
  solo = true`), в Studio — `playTutorial`; кнопка в меню всегда (`startTutorial` в `Main.client`). Первый вход —
  `UI/TutorialWelcome` (слой окон, `welcome.update` — до раннего выхода под меню) → `prefs { tutorialAsked }`.
  `UI/TutorialPanel`: наставник (рамка `Tutorial`, фишка `TutorialChip`), прожектор `TutorialSpot` и рамка
  `TutorialFocus` (цели — `Tutorial.Focus` / `PhoneFocus`, первая часть пути — в глубину; на касании сначала
  телефонный список), окна `TutorialSkip` / `TutorialDone`. Новый шаг — строка в `Steps`, проверка в
  `MatchSim.tutorialDone`, цели в `Focus` и `PhoneFocus` (тест требует), ключи `tutorial.<шаг>` и `tutorial.hint.<шаг>`.
- §15ь Л5 первые 60 секунд: в обучении выбор столицы игроком → `m.phaseLeft = 0` (игра со следующего шага); кто
  выбрал сам — `m.manualPick`, автоподбор — событие `tutorial` с `auto` → `Analytics.autoPick` (`TutorialAutoPick`),
  в воронку не идёт. Первая цель — чистый `FirstTarget.find` (своя и ничья суша, реки можно), `MatchSim.findTarget` /
  `stepTargets` (`m.firstTarget`, событие `targetTaken`; обучение — до шага «city», иначе `Tutorial.Target.GuideSec`)
  → `firstTarget` в info (`cs.firstTarget`) → `UI/TargetGuide` (кольцо и подпись на canvas, новичку — рамка
  `TargetFocus` у `CommandBar.Attack` до первой атаки). Карта не создалась — `MapRenderer.fallback` (пустой холст,
  интерфейс строится) + плашка `FrontirMapError` с «ПОВТОРИТЬ» (`teardown` → `runSession(mapId, true)`).
- §15ь Л6: задача «Взять город» — чистый `CityForce.plan(дома, в атаке, доля, гарнизон, кнопки долей)` → строка
  `Force` и кнопки `SetPercent` / `GoTo` в `UI/TaskCard` (доля — `TaskCard.new(..., { percent, setPercent })` из
  `hud`); сервер берёт город с допуском 0.001 (`neutralCityTaker`). Выбор столицы — чистый `PickInfo.describe`
  (соседи только среди выбранных, `pending`, оценка — лишь когда все места известны, город, море `Start.SeaCells`,
  суша `RoomWide / RoomTight`) → `MapTooltip.pickInfo` (кеш на клетку); «НАЧАТЬ» — кнопка `PickStart` в баннере
  `MatchHud` → намерение `pickDone` (`MatchSim.allHumansPicked`).
- §15ь Л7 первый город — выбор (заменил одну цель Л5): `FirstTarget.options(..., isCoast, otherMul)` (у моря — причал
  провинции `m.sea.docks`), сервер — `MatchSim.findTarget` (варианты в `m.firstOptions`, выбранный — `m.firstTarget`,
  `m.firstDone`), `stepTargets` (с `ChoiceDelaySec`, `SearchPerTick` за тик; взят — `targetTaken` с `plan`),
  `firstOptionAt` (выбор: намерение `firstChoice`, атака в `SnapCells`) → `firstOptions` в info → `cs.firstOptions`.
  Шаг у города — чистый `NextStep.pick` / `nearOwn`; клиент — `UI/TargetGuide` (рамки `TargetA/B`, `TargetPlan` на
  canvas, кнопки шлют `firstChoice` + атака / найм / стройка через `deps` из `Main.client`). Тесты — `FirstChoice.spec`.
- §15ь Л8 экран старта и задача на город: пока есть `m.firstOptions`, задача — `MatchTasks.firstCity` (поле `first`,
  `m.firstTask`; город следует за выбором в `stepTasks`, взятый вариант — в `stepTargets`); ничьи города задач —
  `FirstTarget.reachable` (`Tasks.City.Reach`), `taskFacts` — только когда `simTime ≥ nextAt`. `targetTaken.next` →
  кольцо «Дальше» в `UI/TargetGuide`. Экран старта — чистый `Opening.active / frame` (`Config.Opening`), в
  `Main.client` — `openingTick` (`setFolded` у `CommanderPanel`, `MapButtons`; `hints.setMuted`;
  `HudFocus.pick(..., { opening })`; камера). Новая группа HUD, которая на старте мешает, — свернуть так же в
  `openingTick`; новая карточка, нужная на старте, — в `Config.Opening.Cards`.
- §15ь Л9 короткая полоса: `CommandBar` на ПК — People · Home · Money · Attack · Hire · кнопка `BuildTab` («СТРОИТЬ»);
  клетки зданий — ящиком `BarDrawer` и на ПК (ставит `aboveBar`); после живого теста 04.12 — Магазин и на ПК, все юниты
  найма видны (закрытые тусклые), Арсенал виден до конца матча (`deps.arsenal.aiming` — золотая рамка, лента — событие
  `arsenal` в `MatchHud`),
  размеры — `Render.CommandBar.CaptionPx / ValuePx`. Приказ у цели — чистый `OrderPreview` (`compute`, `fromClient`):
  первая строка `MapTooltip` на ничьей земле и надпись `FeedbackLayer.sent(..., order)` из `onSent` в `Main.client`.
- §15ь Л10: окно державы — компактная карточка сбоку (`NationWindow`, рамка `DeclareWar`, место — `aboveBar`,
  `Render.NationCard.Side*`), основные действия — `NationCard.split` (остальное под «Ещё»), подсветка — `target()` →
  `MapHighlightLayer.setFocus`. Верх: условие победы (`hud.winLand / winTeam`), своя доля — только `PlaceChip`.
  Активная цель — `Config.Hud.Goal` (`HudFocus.isGoal`: вне счёта, кроме `clean`, `phone`, «минимума»), `TaskCard` —
  сразу после `PhaseBanner` в `TopCenter`, кнопка «Показать на карте» у любой задачи.
- §15ь Л11: цепочка одного клика. `TaskCard`: у города кнопка `task.goto` «📍 К X» + вспышка кольца (`PingSec`),
  под кольцом прогноз `OrderPreview.compute` (мигает при смене `attack.percent()`). Приказ на город — `FeedbackLayer.sent`
  с `March` (заголовок `order.march`, стрелка от `OrderPreview.source`). Сервер: `neutralCityTaker` шлёт `cityShort`
  (только город у `focus`, `Config.OrderFeedback.CityShortSec`), клиент — `OrderPreview.failed` + `fix` у города и в ленте.
- §15ь Л12: одна цель — одно действие. `TaskAction.pick` (чистый) — главная кнопка `TaskCard` hire/hiring/goto/send;
  «Отправить» — разовый `attack` долей `TaskAction.share` (ползунок не трогаем, `setPercent` в карточке и TargetGuide
  не зовём), подтверждение `Render.Task.ConfirmSec`. «Сменить цель» — `TargetGuide.setChoosing`; метки A/B при
  задаче-городе — только на экране старта и в выборе. Плашка прогноза — не на телефоне. `MapTooltip` — ниже верхних
  панелей (`Render.Tooltip`). Карточка страны: ПК — `CommanderPanel.setTucked`, телефон — `CommandBar.setHidden` +
  ширина до `NationCard.PhoneMaxPx` (Main `nationSheetTick`).
- §15ь Л13: мобильный хаб (`Hub.PhoneLite`, Main `hubLite`/`setHubLite`): облёт — `camera.pan()` (только `onMoved`:
  `view.setView`), `refresh()` — по `HubLite.labelsDue`; FX-слои, облака, поезда и их `onEvents` не зовём, подписи
  провинций — `ProvinceLabels.setHidden`, блики — `stopSparkles`. Сервер: скорость демо — `HubLite.demoSpeed`.
  `MainMenu`: масштаб — через `setScale` (порог), `fit` по размеру карточек — склеен и с порогом 1 px.
- §15ь Л14: `TaskAction` — шаг `expand` (факты `near` / `attacking` / `percent`; `near` — `NextStep.nearOwn` раз в
  `Render.Task.NearSec`); у кольца задания — `TaskCityName`; `TaskCard.setFolded` / `onFlag` (флажок `TaskFlag`,
  Main `nationSheetTick` на телефоне, флажок → `nationWin.close`). `TargetGuide`: при задаче-городе метки — только
  в выборе (и на старте нет). `NationWindow`: фон непрозрачный (`FrontirStyled`), «Ещё» — `MoreScroll` на месте
  `Main` той же высоты (`NationCard.MoreMinPx`).
- §15ь Л15: «Ожидание игроков» — занятых мест `LobbyFill.filled(люди, всего, доля отсчёта, matchId)` (чистый,
  `Render.Lobby.FillFrom / FillTo`) в `LobbyScreen.update`; строка `lobby.seats` — «Мест занято», ники только людей.

## Звук и музыка (этап 10б)
- Файлы звуков генерирует `tools/sfx_gen` (`tools/lib/Synth`, `tools/lib/SoundBank`) в `assets/audio`; в игру —
  загрузкой в Roblox (id в `Config.Sounds` / `Config.Music`) или `Sound` в `SoundService/FrontirAudio`.
- `AudioCues` (чистый): события → звуки, выбор музыки, `allow` (частота). Клиент: `Audio` (play / music /
  setVolumes), звуки подключены в `Main.client` (onEvents, onDelta, onStats, клики кнопок HUD), `UI/SoundPanel`
  («♪», громкости в профиле: `Profile.setVolumes`, намерение `volume`).

- Правка звука (18.11.2026): музыка — `Menu / Match / War` (`assets/audio/music/*.mp3`, треки геймдизайнера),
  `AudioCues.music({ menu, atWar, … })`, `warHold`, `ducks`, `pitch`; клиент `Audio` — группы `FrontirSfx` /
  `FrontirMusic`, приглушение (`Audio.Duck`); нажатия — `uiSound` в `Main.client` (не глушится в хабе). Звук
  молчит, пока у него нет id в Config или `Sound` в `SoundService/FrontirAudio`.

## Телефон и аналитика (этап 10в)
- Аналитика: чистый `Analytics` (записи `MatchEnd`, `Commander`, `MatchResult` — генерал и место, `Leave`,
  `TutorialSkip`, воронка обучения; что смотреть в Creator Hub — `docs/LIVE_TEST.md`) →
  сервер `Services/Telemetry` (AnalyticsService в pcall); хуки — в `MatchService` (конец матча, начало игры,
  PlayerRemoving, события обучения).
- Телефон: `RenderBudget` (`isPhone`, `limit` из `Config.Render.Phone`) в `FrontLayer` и `WaterSparkles`; кнопка «⌂»
  в `Main.client`. Отчёт баланса — `tools/balance_report`.

## Самопроверка (сводная правка, часть 1)
- `src/client/SelfCheck.luau` — живёт над сессиями (`attach` из каждой `runSession`), запуск — F4 «Самопроверка».
  Действия — через `Remotes.Dev` с подтверждением `{ kind = "dev", ack, ok, reason }`; новые окна и меню добавлять
  в список `windows` в `Main.client` (нужны `toggle` / `isOpen`). Что видно только глазами — `docs/STUDIO_CHECK.md`.
- Проверки перед коммитом: смотреть **весь** вывод Selene и luau-lsp (`grep -i error` по всему выводу), а не
  последнюю строку — так в PR #15 ушли две ошибки CI.

## Зрелищная война (§15б)
- `WarFx` (чистый): общая граница (`borderSamples`), стрелки наступления (`frontArrows` — куски линии и направление),
  вспышки захвата (`captures`, память владельцев u8), яркость (`arrowStrength`). Клиент — `Render/WarFxLayer`
  (баннер и виньетка — в `hudGui`, искры, вспышки, шевроны — на canvas; события `warDeclared` / `warStarted`,
  `onSnapshot` / `onDelta`). Числа — `Config.Render.WarFx`, телефон — `Config.Render.Phone`. Превью рисует стрелки
  так же (`tools/match_preview`).
- «Первый удар» — `MatchSim.openingMul` (`Combat.OpeningSec` / `OpeningSpeedMul`) в `stepAttacks`.

## Идеи из OpenFront (§15е)
- Торговые суда: `Config.TradeShips`, вид `Merchant` в `Fleet` (`Fleet.merchants`, `ship.trade`; не в `Fleet.count`,
  не нанимается — `Types.ShipKind` только Transport / Destroyer), `MatchSim.canTrade` / `tradeValue` / `stepTrade`
  (раз в секунду, поток `m.tradeRng`, `m.tradeAt`), доставка и пиратство — в `stepFleet`, события `tradeDelivered`,
  `merchantSunk`. Клиент: `ShipSprites.Merchant`, «+$» — `WarFxLayer`, лента — `MatchHud`.
- Кольцо действий: чистый `ActionRing.actions(facts)`, клиент `UI/ActionRing` + `CameraInput.onContext`
  (ПКМ без сдвига, долгое касание `Render.LongPressSec`), обработчик — в `Main.client`.
- Столбик людей с зоной `Render.PeopleZone` — в `UI/ResourceBar`.

## Ядерные удары и эмодзи (§15ж)
- Боеголовки: `Types.Warhead`, `Config.Nukes`, `MatchSim.launch(m, n, cell, warhead)`, `nukeConfig` / `warheadRadius`,
  взрыв — `nukeImpact` (только враг в войне), перехват — `interceptCharges` (нужно `charges` зарядов, иначе не
  тратятся), заражение — `m.fallout` / `inFallout` (через `costMul` = `math.huge`, `Expansion` такие клетки пропускает),
  в `world` — `fallout` и `radius` ракет. Эмодзи — `Config.Emoji`, намерение `emoji`, `m.emojiAt`.
- Клиент: выбор боеголовки — R в `UI/CommanderPanel`; полёт и взрыв — `WarFxLayer` (`WarFx.arc`), круги заражения —
  `MarkerLayer`; второе кольцо (эмодзи) — `UI/ActionRing.choose`.

## Быстрая война, ЗРК, «судный день», док (§15з)
- ЗРК (с §15х ч.6 — ПВО ур. 3, `Buildings.owned.longRange`, `rangeOf(kind, w, level)`), заряды — `MatchSim.batteryCharges`;
  защитники клетки — `defenders(m, victim, cell, vsMissile)` (ближний круг всегда, дальний ур. 3 — только против ракет
  и бомб), `intercept` возвращает хозяина и клетку защитника (`missileShot.at` — перехватчик на клиенте). Боты —
  `spots.sam` (ПВО у столицы под улучшение до ур. 3).
- «Часы судного дня» — `Config.Doomsday`, `rules.doomsday`, `MatchSim.doomBar` / `sideShare` / `stepDoomsday`
  (`m.doomSince`), в `world` — `doom` (`ClientState.DoomInfo`); клиент — `UI/DoomBar`.
- Док — `UI/Dock` (кнопки окон: у каждого окна `button` + `toggle` + `isOpen`; прежние кнопки переезжают в
  отключённый ScreenGui `FrontirDockHidden`, док читает их `Visible` и `Text`). Новое окно — добавить в список дока
  в `Main.client`.

## Экран лобби (§15и)
- `UI/LobbyScreen` (ZIndex 0 — окна поверх): карточка «Следующий матч», места для `ModePanel.voteFrame` и
  `CommanderPanel.pickerFrame` (`attach` — на время Lobby/Waiting переезжают в экран, потом обратно), окно
  «Как играть» (`toggleHelp`, H, шаги — `Config.Render.Lobby.HelpSteps`, тексты `help.*`). Баннер `MatchHud` в лобби
  скрыт.
- §15к: голосование за карту — в лобби (`MatchSim.openMapVote` из `startLobby`; смена карты в конце лобби —
  `MatchService`, режим через `m.forcedMode`, генералы переносятся), рамка `ModePanel.mapVoteFrame` — третий аргумент
  `attach`; плашка игрока и редактор флага — в `LobbyScreen` (нужен `send`). Подсказка над картой — `UI/MapTooltip`
  (`InputChanged` в `Main.client`, окна отсекает `GetGuiObjectsAtPosition`), «Контроль суши» — в баннере `MatchHud`.

## Главное меню и слои (§15л)
- Слои ScreenGui: карта (0) → HUD `FrontirHud` (1) → главное меню `FrontirMenu` (2, IgnoreGuiInset) → окна
  `FrontirWindows` (3). Окна, которые открываются из меню (Shop, Wardrobe, Quests, Sound, ServerSettings,
  HowToPlay), `Main.client` переносит из HUD в слой окон по имени; новое такое окно — добавить в этот список.
- `UI/MainMenu` (меню выключает `hudGui.Enabled`; `menuWasOpen` переживает смену карты), `UI/GameMenu` («≡», Tab),
  `UI/RanksPanel`, детали вида — `UI/MenuKit`; звания — чистый `Ranks` (`Config.Ranks`, `rank.N`).
- §15л ч.2: снизу — `UI/CommandBar` (данные — `MatchHud.values/setPercent`, `ForcesPanel.hire/hireInfo`,
  `BuildPanel.pick/price/unlocked/selected`, значки — `BuildPanel.icon`); прежние ResourceBar и HireCards — в
  выключенном `FrontirStash`. Всё, что внизу экрана, ставит `aboveBar` в `Main.client` (по именам рамок) — новое
  нижнее окно добавить туда. Док — вертикально слева (`Config.Render.Dock.LeftPx/TopPx`). Меню стройки и фраз
  меток — прямо в HUD (внутри спрятанных доком кнопок их не видно).
- §15л ч.3: роль сервера — чистый `Places.role` по `game.PlaceId` (`Config.Places`; Studio и частный сервер —
  «combined», как раньше; в Studio — `Config.Dev.Role`), передаётся `MatchService.start(..., role)` и клиенту в info
  (`cs.place`). Хаб: игроки без держав, лобби не начинается, список матчей — `Services/ServerList` (MemoryStore) →
  сообщение `servers` (`cs.servers`), намерение `play` (быстрый вход — `Places.pick`, новый резервный сервер —
  `ShouldReserveServer`, его код — `ServerList.remember`). Матч: пишет о себе в ServerList, намерение `toHub`.
  Переходы — `travel` в `MatchService` (сначала `profiles.save`), состояние — сообщение `travel` (`cs.travel`).
- §15л ч.4: свой матч по коду — `Places.newCode / normalizeCode / privateRecord`, `ServerList.savePrivate /
  findPrivate`, намерения `privateCreate` / `privateJoin` (хаб), `checkPrivate` на сервере матча (`privateState`,
  код в `info.server.code`). Пиксельный вид — чистый `PixelSkin` (цвета фаски, превью `tools/ui_preview`), в игре —
  `Theme.decorate` (фаска — дочерние рамки `Px*`, не ставятся в рамки с раскладкой), `Polish` делает углы квадратными.
  Арт логотипа и фона меню — `Config.Art`.
- §15л ч.5: логотип — данные `LogoArt` (строки знаков → палитра), рисует `UI/Logo` (EditableImage). Хаб — показательный
  матч ботов (`startDemo` в `MatchService`, `Config.Hub`, время ×`DemoSpeed`, nationOf пуст), облёт камеры — `tour`
  в `Main.client`, звуки в хабе молчат (`sound`). Верх матча — `MatchTop` в баннере `MatchHud` (время | контроль
  суши), место — `PlaceChip` (первым в TopRight).
- §15л ч.6: Арсенал — чистый `Arsenal` (покупка, «в бой», загрузка), `Config.Arsenal`, в профиле `arsenal` / `loadout`;
  матч — `MatchSim.setArsenal` (из `applyProfile`) / `useArsenal`; клиент — `UI/ArsenalPanel` (окно `ArsenalWindow`
  в слое окон), плитка на `CommandBar` (`deps.arsenal`), цель — `arsenalTap` в `Main.client`. Миниатюры карт —
  `tools/map_thumbs` → `MapThumbs` (не править руками), `UI/MapThumb`.
- §15л ч.7: держава — только по «В БОЙ»: `joined` (сервер матча — при входе, «как раньше» — намерение `joinMatch`),
  `addToMatch` / `joinMatch` в `MatchService`, `startNewMatch` даёт державы только `joined`; без вступивших — показ
  `startDemo` (`demoRunning`, info `demo` → `cs.demo`). F4 и самопроверка в Studio — после «В БОЙ».
- §15л ч.8: картинки-шапки — чистый `SceneArt` (сцены из палитры и спрайтов, `paint(key)`), клиент `UI/SceneBanner`
  (`attach(window, key)` — над окном, `image(parent, key, h)` — в карточке). Новое окно — добавить имя и сцену в
  список шапок в `Main.client`; новая сцена — в `SceneArt.Keys`, превью `lune run tools/scene_preview`.
- §15л ч.9: витрины — `UI/CardKit` (`window` с вкладками, `card`, `row`, `art`, `chip`, `button`); картинки
  предметов — чистый `ItemArt` (ключи `shop.*`, `pattern.*`, `capture.*`, `title.*`, `quest.*`, `tech.*`,
  `arsenal.*`, `council.*`; динамически `building.<вид>`, `nation.<цвет>`; рисование — `PixelCanvas`, общее с
  `SceneArt`). Новый предмет — картинка в `ItemArt` (тест требует). Дипломатия, Совет, меню стройки — тоже карточками.
- Снизу по центру — одно окно за раз: список `sheets` в `Main.client` (`busy` / `cancel`; новое нижнее окно —
  добавить туда и в `aboveBar`).
- §15м: скорость фронта — `Fronts.speedOf` (кривая `Combat.SpeedCurve`), «Сверхдержава» — `Fronts.giant` /
  `MatchSim.giantOf` (`Combat.Giant`: скорость фронта, потери атаки — `Defense.giantAttacker`, фронты против неё).
  Эффекты — `Render/BattleFxLayer` (плашки перевеса, «ПРОРЫВ!», кольца городов, выбывание и салют, корона,
  `GiantChip`, тряска `viewport` — под ним `MapUnderlay`), полосы и тряска — чистые `WarFx.ratioBand` / `WarFx.shake`.
- §15н: прогноз фронта — чистый `FrontForecast` (состояние, причина `why` — номер в `FrontForecast.Whys`, «сколько
  нужно», «на сколько хватит», тренд, строки); сервер пишет `a.why / needAtk / needDef / burn` в `stepAttacks`
  (`Fronts.battle` → `burn`, `defStrength`), по сети — поля `why / need / burn` в STATS, только сторонам фронта
  (`MatchStats.forViewer`). Плашка — `Render/BattleFxLayer` (`forecast`). Числа — `Config.Forecast`.
- §15н ч.2: прогноз до атаки — чистый `AttackPreview.compute(source, enemy, cell, percent)` (данные клиента) →
  `FrontForecast.preview` (та же `Fronts.battle` без потерь) → строки `FrontForecast.previewLines`; подсказка —
  `UI/MapTooltip`. Тест сверяет прогноз с перевесом сервера после удара.
- §15т: лента — чистый `EventFeed` (`level(e, me, friends)`, `push` / `expire` / `textOf`, сроки `Config.Feed`);
  в `MatchHud` уровень строки — по событию (`eventLevel` в `onEvents`), вне событий `toast` — важное, `alert` —
  критичное. Подсказки флота и авиации — `Hints` («ship / landing / plane / raid / silo»), факты — `UI/HintPanel`.
- §15у: союз двух уровней — `Treaty.trust` (`Diplomacy.trusted / trustedOf / setTrust`, предложение `"trust"`,
  намерение `distrust`); удар через союзника — чистый `Passage` (`exitNear`, `entryNear`, `route`, `travelSec`),
  сервер — `MatchSim.passageRoute / startPassage`, отряды в пути `m.passages` (`stepPassages` → `landAt(..., via)`,
  событие `passageArrived`), коридор — `MatchSim.allyCorridor` в `stepPockets`; боты — `BotView.reach`
  (`Neighbour.via / canJoin / trust / trustReady`). F4 — `DevTools.trustAlly`. Числа — `Config.Alliance`.
  Доступы (§15у ч.2): снабжение, ПВО/ЗРК, порты, общий обзор, зоны «Авиаудара» — `Diplomacy.trustFriends`
  (клиент — `ClientState.trustFriendsOf`); сила войск, фронты, корабли и самолёты союзника — `Diplomacy.friends`.
  Стрелка отряда — `WarFxLayer` (`passageStarted.from` → `cell`).
- §15ф Ф1 (редизайн): вид — `Theme` (шрифт `Config.Render.UiFontFamily` Montserrat, `CornerPx`, без фаски; `Polish`
  скругляет всё в слое). Голосований нет (`Config.Match.LobbyVotes`, `m.lobbyVotes`): режим — `MatchSim.lobbyMode`
  (`m.rotationMode` из `startLobby`, без лобби — «Все против всех»), карта — `Modes.nextMap` в `MatchService`.
  «Ожидание игроков» — `UI/LobbyScreen` (`leave` → намерение `leaveMatch`), выбор старта — баннер `MatchHud` и
  подсказка `MapTooltip`; генерал — Арсенал (`prefCommander`, `Profile.commander`), «Обучение» — `playTutorial`.
  Главное меню — колонка слева (`UI/MainMenu`), под меню — облёт камеры (`tour` в `Main.client`). «Путь командира» —
  `Ranks` (`Config.Ranks.Tiers`, `group`, значок 16×16) и `UI/RanksPanel`. Док — строкой сверху (`Dock`, пункты
  с `hidden = true` — только в меню игры `GameMenu.extra`); панель державы — в `FrontirStash`.
- §15ф Ф2: дока на экране нет (все пункты `Dock` — `hidden`, окна — в `GameMenu` через `menuExtra: { GameMenu.MenuItem }`
  в `Main.client`). Атаки — `UI/AttackPanel` (панель `Attacks` в столбике `TopRight`, фишки `AttackChips` — в
  `aboveBar`, прячутся, пока занят любой из `sheets`), что показать — чистый `AttackList`. Лидеры — по нажатию на
  `PlaceChip`. Итоги — карточка 2×2, «побеждено» — `MatchResult.defeated` (`MatchSim.defeatedCounts`).
- §15х ч.7: удары на карте — план чистый `StrikeFx.plan(kind, x, y, {radius, seed, dirX, dirY, buildings})` (частицы:
  вид, задержка, жизнь, смещение, размер, цвет, слой), рисует `Render/StrikeFxLayer` по событиям `ability` /
  `boost` (Airstrike, `cell`), `arsenal` (Barrage), `raid`, `raidIntercepted`, `missileHit`, `nukeHit`, `missileShot`.
  Огненный шар, волна и «гриб» ракеты — по-прежнему `WarFxLayer`. Тряска — `BattleFxLayer.shake`.
- §15х ч.8: граница в 2 клетки — `TerritoryPaint.borderDepth` (`Render.BorderWidth`; `TerritoryLayer.markAround` —
  ромб того же радиуса). Подсветки — `Render/MapHighlightLayer` (граница с врагом — `WarFx.borderSamples`, контур под
  курсором — `setHover` из `InputChanged` в `Main.client`, котлы — `cs.world.pockets` ← `MatchStats.pockets`), контуры —
  чистый `MapOutline`. Значки зданий издалека — точки (`BuildingLayer`, `Render.BuildingDotZoom`). Строка о державе —
  `MapTooltip.nationLine`. Котлы: заливка `Pockets` шагает через узкую воду (`Combat.RiverMaxWidth`).
- §15х ч.9: зрелищность — план чистый `SpectacleFx` (wake, duels, salvo, sinking, capture, fallout, storm, order,
  fireworks, darkness), частицы рисует `StrikeFxLayer.spawn(parts, owner, delay, low)`, управляет `Render/SpectacleLayer`
  (корабли — `ShipLayer.visible`, город — `BattleFxLayer.setCityHook`, приказ — `onOrder` в `send` в `Main.client`,
  победа — камера в колбэке `SpectacleLayer.new`). Ночь — рамка `Night` (ZIndex 2) и огни городов на canvas.
  Числа — `Config.Render.Spectacle`, `Config.Render.DayNight`.
- §15х ч.6: 10 зданий. ЗРК → ПВО ур. 3 (`Buildings.AirDefense.longRangeLevel / longRadius / upgradeMul`, дальний круг
  не меньше ближнего; уровень открывает `Config.Tech.LevelUnlocks` → `MatchSim.levelAllows`, отказ `needLongRange`);
  Рынок → Завод ур. 3 (`Factory.bonusLevel / incomeBonus` → `Owned.incomeBonus`); Радар → Аэродром (`stepRadarIntel`,
  `MatchStats.radarsOf` и `ClientState` берут аэродромы). Формы `BuildingSprites.Radar / Market / AirDefenseLong` —
  только для картинок.
- §15х (понятные механики): прогноз удара — чистый `StrikeForecast` (правило как `MatchSim.defenders`), чем целимся —
  `CommanderPanel.aiming` / `AirPanel.aiming` → `MapTooltip.setAiming`; круги защиты у цели — `MarkerLayer.defenses`
  (каждый кадр в `Main.client`). Новая механика — по принципу §15х: где запустить, что видно, чем защититься, прогноз.
  Удары под рукой (ч.4): чистый `StrikeMenu` (готов ли удар и первая причина, ключи `strikeHow.*` / `strikeShort.*`),
  факты — `UI/StrikeStatus`; кольцо — действия `missile / raid / ability` (`ActionRing.open(..., decorate)`),
  панель «УДАРЫ» — `CommanderPanel` (плитки, слот `RAID`, `setRaid` ← `AirPanel.startRaid`; картинки — `ItemArt`
  «strike.<missile|raid|способность>», размеры — `Config.Render.Strikes`). Перепись зданий — `tools/building_census`.
  Наведение на здание — `MapTooltip` (`range.*`, `rangeAt`) + `MarkerLayer.range` (`Buildings.rangeOf`, город и порт —
  снабжение). «Сирена» — `UI/SirenPanel` (в столбике `TopCenter`), цвет летящих ударов — `MarkerLayer.strikeColor`.
- §15ц Ц1 (редизайн 2, план этапов Ц1–Ц5 — GDD §15ц): интерфейс растёт с экраном — чистый `UiFit.scale(w, h)`
  (`Config.Render.UiScale`), клиент `UI/UiScale`: `attach(gui)` ставит UIScale в слой (HUD, меню, окна — в
  `Main.client`), размеры в коде — **условные пиксели** (экран высотой 900). В окнах — не `gui.AbsoluteSize`, а
  `UiScale.size(gui)`; не `gui:GetPropertyChangedSignal("AbsoluteSize")`, а `UiScale.onResize(gui, fn)`; точку из
  настоящих пикселей (курсор, `AbsolutePosition` другого окна) перед `UDim2.fromOffset` делить на `UiScale.factor()`
  (`UiScale.units(px)`). Отношения пикселей (ползунок, мини-карта) и холст карты — без пересчёта.
- §15ц Ц2 матчи как серверы: плейлист `Config.Lobbies` («карта · режим»), строки списка — чистый `Lobbies.board`
  (сервер шлёт `servers` и в хабе, и «как раньше»: `rowsFor` / `hereEntry`, id "here" — свой сервер, "" — новое
  лобби), выбор — `Lobbies.request` (намерения `play` и `privateCreate` с `map` / `mode` / `solo` / `level`).
  Хаб: новый резервный сервер с данными перехода `{ lobby = ... }`; сервер матча берёт их у первого игрока
  (`startRequested`, `serverMap` / `serverMode` держатся до конца жизни сервера, «одному» — `soloSetup`,
  `privateState = "solo"`). Клиент: `UI/MainMenu` (центр — карточка «ИГРАТЬ»), окно выбора — `UI/MatchSetup`.
- §15ц Ц3 экран матча: полоса — группы с заголовками (`CommandBar`, «в армии N» ← `ForcesPanel.army`, подсказка —
  `ForcesPanel.summary`; панель «Войска» — в `FrontirStash`), клетки 56×56 (`Render.CommandBar.SlotW/SlotH`), цвета
  видов — `KindColors / UnitColors` (имена палитры), названия — `building.<вид>.short` / `unit.<юнит>.short`.
  Над мини-картой — `UI/MapButtons` (рамки `MapButtons` и `ZoomButtons` ставит `aboveBar`), пауза и ×2 — пункты
  меню игры (`GameMenu.MenuItem.text`, `ModePanel.togglePause / toggleFast`), рамка `Solo` — плашка «ПАУЗА».
  F3 закрыт при входе и в Studio.
- §15ц Ц4а окна механик: шаблон — `CardKit.window(..., footer = true)` → `win.footer` (`hint`, `main`, `set(text,
  enabled, hint)`), окно у здания — `CardKit.dock` (без найма — `hireKeys = {}`). Одно окно за раз — список `sheets` в
  `Main.client` (там и окна по центру; новое окно механики — добавить туда), `anyWindowOpen()`. Совет —
  `UI/CouncilPanel` (окно «Council», вкладки vote / active, созыв открывает окно через `canOpen`), Стабильность —
  `UI/StabilityPanel` (окно «StabilityWindow»; открыто ⇔ карта в цветах стабильности), список — чистый `StabilityList`.
  Esc в Roblox открывает системное меню — закрывать окна «×» и своей клавишей.
- §15ц Ц4б: группы ВОЙНА · ДЕРЖАВА · МИР — вкладки справочника (`Handbook.Tabs`, разделы — `Handbook.Sections`,
  `inSection`, строки `handbook.tab.*` / `handbook.section.*`) и «Как играть» (`UI/HowToPlay`, `Config.Render.Help`:
  вкладки, шаги `help.<шаг>`, клавиши `help.keys.<вкладка>`; на группе главная кнопка — справочник на ней же).
  Технологии — выбор уровня + главная кнопка «Изучить» (`TechPanel`), Дипломатия — главная кнопка по `DiploMain.pick`.
- Шаблоны строк для `string.format`: знак процента — только «%%» (тест `Strings.spec`).
- Studio MCP подключён в `.mcp.json` (`Roblox_Studio`): клик мышью — в координатах без верхнего отступа
  (`AbsolutePosition`, без `GuiInset`); кнопки с одинаковым именем — по `AbsolutePosition`, не по пути.
- Сверху по центру и справа — столбики `TopCenter` / `TopRight` (`stackInto` в `Main.client` по именам рамок):
  новое окно-баннер сверху — добавить имя в список, а не ставить Position числами.

## Панель разработчика (F4)
- Только в Studio: `MatchService` создаёт `Remotes.Dev` при `RunService:IsStudio()`; действия — чистый `DevTools`
  (grant, forceOffer, warNow, peaceNow, councilNow, endMatch, setStability, revoltNow, navy, botLanding, airForce,
  botRaid, researchAll, finishResearch, resetCooldowns, nextCommander, botAbility, eventNow, silo, botMissile, giant; «Режим» — в `MatchService`), ускорение ×5 — шагов
  симуляции за кадр в `MatchService`, «Туман выкл» — `devNoFog` в `MatchService` и `cs.fogOff` на клиенте.
  Клиент: `UI/DevPanel`. Новые механики — сразу добавлять в панель и в чек-лист README.
- С этапа 7 каждый этап — отдельный PR в `main` (кто мержит — см. «Порядок работы»).

## Производительность и случайность (правки перед 7в)
- Линии фронтов — `Expansion.FrontCache` (`m.frontCache`): живут между тиками, `Expansion.syncCache` применяет журнал
  смен владельца `Grid.ownerLog` (пары клетка, прежний владелец; `Grid.setCity` двигает `cityEpoch` — кеш строится
  заново), `Expansion.line` отдаёт линию, `pruneCache` убирает ненужные. Тест `FrontCache.spec` сверяет кеш со свежим
  `Expansion.frontier`. Шум границы — один раз на клетку (`borderNoise`). Горячие модули — `--!native`.
- Случайные числа по системам: `m.rng` — только расстановка; `m.councilRng`, `m.stabilityRng`; бой — `battleRng`
  (поток на пару атакующий → цель); боты — `botRngsOf` (think, main, navy, air, diplo, tech, ability, missile; в `BotBrain.decide` —
  параметр `streams`). Новой механике — свой поток, не общий.
- Замер: `tools/bench_ab` (git worktree `main` в `build/`), в отчётах — только его минимум.
- Снежный ком — `tools/snowball` (варианты `base / noGiant / noDoom / neither`, флаг матча `m.giantOff` — только
  для замеров и тестов); итоги — `docs/BALANCE.md` «Снежный ком».
- §15о: суша вассалов в победу — с весом `Diplomacy.VassalVictoryShare` (0.5) в `landOf` / `MatchSim.victoryLandOf`;
  клиент — `ClientState.victoryLand / blocLand / victoryLeader` (полоса «Контроль суши» в `MatchHud`).
- **HUD (`FrontirHud`) — ZIndex `Global`:** содержимое окна с ZIndex > 1 рисуется под его фоном, если его ZIndex
  меньше. `UI/Layering.liftAll(hudGui)` в `Main.client` поднимает содержимое окон (и добавленное позже) — новое
  окно в HUD ничего делать не должно; окно, созданное после `liftAll`, — `Layering.lift(окно)`.
- §15р: радиус бомб — `MatchSim.warheadRadius` от средней живой державы (`Nukes.*.area`, пределы `RadiusMinScale /
  RadiusMaxScale`), фиксируется при пуске (`Missile.radius`); ракета — постоянная `MissileSilo.strikeRadius`.
- §15с: выключатели «сначала фронт» (`Bots.FrontFirst`) и «найм в войне» (`BotLevels.*.warHireFillMul`), оба выключены.
  Крючок `m.onBotIntent(id, intent, ok, reason)` — решения ботов для `tools/bot_metrics` (в игре nil).
- Боеголовки — `tools/nuke_report` (удары по снимкам партии, матч не меняется), метрики ботов — `tools/bot_metrics`
  (7 метрик по уровням); итоги — `docs/BALANCE.md` «Боеголовки» и «Метрики ботов».
- Арена (`tools/bot_arena`) — инструмент для отчёта, **не проверка CI** (решение геймдизайнера): полоса против
  Генералов 2.0 < среднее место ≤ 3.5, против Новичков первый ≥ 80% партий. Партии хаотичны: погрешность среднего
  места на 20 сидах ≈ 0.17 (арена пишет «± …»); итог у порога в пределах двух погрешностей — решать по 60 сидам,
  сравнивать варианты — на одних и тех же сидах.

## Логистика (§15ч)
- Ч1 железные дороги: чистый `Rails` (`path` — A* со своими клетками и мостами, `build` — сеть с переиспользованием
  путей, `encode/decode` — путь строкой направлений), числа — `Config.Rail`, вид — `Config.Render.Rail`. В матче —
  `m.rails` (`MatchSim.stepRails`, `railStations`, `railContext`, `railConnected`, `railsMessage`): станции главной
  сети — в снабжение (`m.rails.supply` в `stepAttacks`), провинции — в стабильность (`Stability.Context.railConnected`).
  Клиент: сообщение `rails` → `ClientState.applyRails` → `TerritoryLayer.railsChanged` (рельсы — в картинке
  территории через `TerritoryPaint.Extra.rail`), подсказка — `MapTooltip`.
- Ч2 поезда: чистый `Trains` (`destinations`, `route` — BFS по дорогам, `plan` — остановки с платой, `advance`,
  `at` — точка на маршруте); в матче — `stepTrains` (`m.rails.trains`, `spawnAt`, `m.trainRng`), события
  `trainStarted` (маршрут строкой) / `trainStop` / `trainGone`; нефть вышек главной сети — `m.rails.rigBonus` в
  `stepEconomy`. Клиент: `Render/RailLayer` — линии дорог вдали (`Render.Rail.LineBelowZoom`) и поезда (сам двигает по
  маршруту, время — `ClientState.simRate`), «+$» — `WarFxLayer` по `trainStop`.
- Ч3а умные боты: `BotLevels.*.logistics` (Обычный, Генерал) → `MatchSim.railSpots` (свободная и нефтяная провинции
  ближе всего к станции главной сети, не дальше `Rail.BotRangeShare` × `Rails.range`) → `spots.railFree / railOilRig`;
  в `BotBrain.chooseBuild` завод и вышка берут их первыми, казармы и жильё — прежние места. Новичок — как раньше.
- Ч3б стык с союзником: `m.rails.junctions` (ключ "a:b", a < b) — `stepJunctions` из `stepRails` (полное доверие, без
  войны и эмбарго; неудача — `junctionFail`, повтор через `RetryFailedSec`), `MatchSim.junctionsOf(m, id)`; поезд —
  `Trains.planVia` (остановка `to` — кому платит), поля поезда `ally / junction`; в `railsMessage` у державы
  `junctions` (станция → союзник), путь стыка — в `links` меньшего номера; клиент — `ClientState.railJunction`,
  голубые вагоны — `RailLayer` (`ally` в `trainStarted`).
- Ч3в война: мосты рушит `MatchSim.hitBridges` (из `strikeDamage`) → `m.rails.damaged` (клетка → хозяин, ремонт);
  `railContext` не пускает через разрушенный мост и реку в `BridgeBlockCells` от него; ремонт — в `stepRails`
  (`m.rails.dirty` → пересборка с чистым `failed`); обрыв — событие `railCut` (`MatchSim.railCutCell`); поезд у
  фронта — `MatchSim.inWarZone` (сейчас и к следующей проверке); боты — `MatchSim.enemyBridge` / `botBridge`
  (Генерал, поток `logistics`). Клиент: `damaged` в сообщении `rails` → `cs.rails.damaged`, кресты — `RailLayer`,
  лента — `MatchHud` (`railCut`), F4 — `DevTools.bridgeHit`.
- Ч4 реки: `Rails.dock` / `Rails.waterPath` (нужен `ctx.bank` — свой берег; в `MatchSim.railContext` есть), в
  `Rails.build` — пара без пути по суше (или дальше дальности, до `WaterRangeMul` ×) и в разных сетях → `link.water`,
  клетки реки — вид 4; `Rails.intact` у водного пути проверяет берег. Сеть: `w` у связи в `railsMessage` →
  `ClientState` (`net.water`, `cs.rails.waterway`, на реке не рельсы), `RailLayer` (линии `Waterways` на любом
  зуме, баржа на клетке реки).
- Ч5а стройка: `m.sites` (клетка → `doneAt`, `total`) ставит намерение `build` для нового здания
  (`MatchSim.siteSec`); `MatchSim.isDisabled` включает стройки (в `refreshOwned`, `buildingsOf`, укреплениях, портах),
  `stepSites` — событие `built`; `MatchSim.finishSites` — F4 и тесты (тест, проверяющий действие здания, достраивает
  его). Боты: `BotView.building` (`hasSite`) — новую стройку не начинают. Клиент: `sites` в `world` →
  `ClientState.siteAt`, `BuildingLayer.sites(now)` каждый кадр, подсказки — `BuildPanel` / `MapTooltip`.
- Ч5б понятность: призрак дороги — `Rails.ghost` (в `BuildPanel.railGhost`, кеш по месту) → `BuildGhost` (`rail`);
  режим «Логистика» — `UI/LogisticsPanel` (клавиша I, рамка `LogisticsLegend` в `TopCenter`, квадрат в
  `MapButtons` tools, пункт меню игры, окно в самопроверке) + `RailLayer.setLogistics / setStations / trainsOf`,
  сводка — чистый `Logistics.summary`; справочник — раздел `logistics` в `Handbook`. Новый значок интерфейса —
  PNG в `assets/icons/ui` (прозрачный фон) и `lune run tools/icon_pack` (тест `IconArt.spec` требует картинку).
- Ч6 морские линии: `Rails.Context.isSea / seaOk / seaLink` (в `MatchSim.railContext`: `seaBlocked` — эсминец врага,
  `seaRoute` — суша + `Naval.path` клетками подряд + суша), в `Rails.build` — два порта до `SeaRangeMul` ×, `link.sea`,
  клетки моря — вид 5, новый путь проверяется `Rails.intact`; стык морем — `buildJunction` (`Junction.sea`); поезд на
  море тонет у эсминца (`danger` в `stepTrains`); пары без пути — повтор через `RetryFailedSec` (`retry` в
  `stepRails`). Клиент: `o` у связи → `net.sea`, `cs.rails.seaway` (`applyRails(..., isSea)`), пунктир — `RailLayer`.

## Require
Внутри `src/shared` модули подключают друг друга строкой: `require("./Types")` — так работает и в Roblox (`./` = `script.Parent`), и в Lune.
Сервер и клиент берут общие модули через `ReplicatedStorage.Shared`.
