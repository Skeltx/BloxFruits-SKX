# Этап 09 — фиксы по тесту v1.1: авто-статы, пометка «РЯДОМ», анти-фол на лоу HP, полная выгрузка, выбор кода

- Дата: 2026-12-29
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: — (отладка v1.2 в Xeno по чек-листу из `docs/STATE.md`)

## Что сделано

### 1. Авто-статы (`src/44_farm.lua`) — найдена и исправлена основная причина
- **Корневая причина:** `SkxFarm.Invoke(label, ...)` использовал первый аргумент только как подпись для лога и отправлял в `CommF_:InvokeServer(unpack(args))` лишь остальные аргументы. То есть вместо `("AddPoint", "Melee", 7)` на сервер уходило `("Melee", 7)` — сервер молча игнорировал вызов, очки не списывались. Это же ломало `StartQuest`, `AbandonQuest`, `BuyHaki`, `SetTeam`.
- **Исправление:** `SkxFarm.Invoke(command, ...)` теперь формирует `args = { command, ... }`, лог `callText` — из всех аргументов (`AddPoint Melee 7`). Все вызовы `Invoke` в фарме автоматически починены.
- **Надёжность:** добавлен `SkxFarm.ValueNode(name)` — поиск `ValueBase` по путям `player.Data.<name>`, `player.PlayerStats.<name>`, `player.leaderstats.<name>`, `player.<name>`, затем `Data:GetDescendants()`; `DataValue` дополнительно читает атрибут `player:GetAttribute(name)`. Если `Points` в `Data` отсутствует или равен 0 — статус/дамп покажут `points node: MISSING`.
- **Повторы и watchdog:** `StatsBusyAt` — если прошлый поток завис/умер, через 6 с `StatsBusy` сбрасывается; неудачная попытка ставит `StatsRetryAt = now + 2`; при успехе — `StatsRetryAt = 0`.
- **Алиасы стата:** для `Demon Fruit` при отсутствии списания пробуются `Devil Fruit`, `Blox Fruit`, `Fruit` (`FARM_STAT_ALIASES`).
- **Мгновенный старт:** при включении тумблера авто-статов и смене стата в dropdown `StatsTick()` вызывается сразу (сброс `StatsRetryAt`).
- **Диагностика:** `State.StatsLastCall` (`"AddPoint Melee x7"`), `State.StatsLastReply` (ответ сервера или `error: ...`); статус-параграф — `farm_stats_status_tpl` с 4-м аргументом «последний вызов → ответ»; в дамп `SKX_diag_farm.txt` добавлены строки `points node: ...` и `auto stats: ... | last: ...`.

### 2. Пометка «РЯДОМ» над мобами (`src/44_farm.lua`)
- `FARM_NEARBY_RADIUS = 150`; `State.NearbyMarks = true` (тумблер «Пометка «РЯДОМ»» в AutoSection), `State.NearbyCount`.
- `SkxFarm.NearbyMobs(rootPos, mobName)` — живые мобы из `workspace.Enemies` с именем текущей цели (`NameMatches`) в радиусе; `Enemies`/`EnemyInfo`/`NameMatches` переиспользуются.
- `SkxFarm.UpdateNearbyMarkers()` (в планировщике каждые 0.25 с): создаёт `Drawing.new("Text")` с текстом `L("farm_nearby_mark")` («РЯДОМ»/«NEARBY»), цвет жёлтый, `Center`/`Outline`, проекция `Camera:WorldToViewportPoint(root.Position + (0,3,0))`; за камерой — `Visible = false`; лишние маркеры удаляются (сначала `Remove()`, фолбэк `Destroy()`). Работает только при `Auto and Mode == "Mobs" and NearbyMarks and MobName ~= ""`; иначе всё чистится.
- `ClearNearbyMarkers()` вызывается при смене режима/моба, выключении Auto, выключении тумблера и выгрузке.
- В дампе: `nearby marks: ... | nearby count: ... | radius: 150 | auto codes choice: ...`.

### 3. «Телепорт в воздух» на лоу HP (`src/44_farm.lua`, `src/40_movement.lua`)
- **Фарм (`KillMob`):** высота зависания якорится на Y моба — `anchorY` инициализируется `mobPos.Y`, опускается вместе с мобом, поднимается не более чем на 10 студов от якоря (склоны/лестницы), но не следует за подброшенным вверх мобом; `hoverPos = Vector3.new(mobPos.X, anchorY + hover, mobPos.Z)`.
- **Anti-Fall (`MoveAntiFallCheck`):**
  - не трогает персонажа при HP < 35% от `MaxHealth` (`MOVE_ANTIFALL_MIN_HP_FRAC = 0.35`) и сбрасывает сохранённую точку;
  - пропускает проверку, если включён Auto Farm (`env.SKX.Farm.State.Auto`) или на `HumanoidRootPart` есть `SKX_FarmFloat`;
  - сохраняет безопасную точку только на земле/в воде и при `|vel.Y| < 80` (не в полёте/нокапе);
  - восстанавливает только если персонаж ниже сохранённой точки (`lastPos.Y > pos.Y`), без старого смещения `+3` (не телепортирует вверх).
- Экспорт для тестов: `SKX.Move.AntiFallCheck`, `SKX.Move.LastSafeCFrame`.
- Описание тумблера `move_antifall_desc` обновлено (RU/EN).

### 4. Полное выключение при закрытии окна / выгрузке (`src/20_home.lua`, `src/44_farm.lua`)
- В `20_home.lua`: `Window:OnDestroy(function() ... end)` — при настоящем закрытии окна WindUI (крестик → подтверждение → `Destroy()`) вызывается `env.SKXUnload()` (фолбэк `env.SKX.Unload`). Сворачивание по клавише меню вызывает только `Close()`, не `Destroy()`, поэтому окно не выгружается.
- Защита от рекурсии: `SKXUnload` в `00_boot.lua` первым делом проверяет `env.SKXToken ~= token` и обнуляет токен; `Window:Destroy()` внутри unload повторно `OnDestroy` не запускает unload.
- `44_farm.lua` unload дополнительно сбрасывает: `StatsBusy/StatsBusyAt/StatsRetryAt`, `TeamBusy`, `CodesRunning`, `AbilityWanted` (все в `false`), `AbilitiesBusy`, чистит маркеры (`ClearNearbyMarkers`), как и раньше — `Unfloat()` и отключение `QuestUpdate`.
- Остальные фрагменты уже имели свои `SKXOnUnload` (движение, Fly GUI, бой, фрукты, ESP, телепорты, FPS Boost) — теперь они гарантированно вызываются при закрытии окна.

### 5. Выпадающий список кодов + ручной ввод (`src/44_farm.lua`)
- `State.CodesChoice = "ALL"`; `CodesValues()` — `{ {Title="Все коды", Value="ALL"}, <каждый код> }`; `CodesCandidates()` возвращает либо весь список, либо один выбранный код.
- `RedeemCodes(candidates, opts)` — общий ввод (`opts.auto` останавливается при выключении `AutoCodes`; `opts.force` переотправляет уже отправленный код); `CodesStep()` автоматически вводит только ещё не отправленные коды из выбранного набора; `RedeemSelected()` — ручная кнопка «Ввести выбранный код» (работает и с выключенным авто-кодами; для «Все коды» отправляет неотправленные, для конкретного — именно его).
- UI: dropdown «Какой код использовать» (`Icon="list"`, `MenuWidth=240`) и кнопка «Ввести выбранный код» (`Icon="gift"`) в секции Auto Codes; пересборка значений/подписей в `SKXBindText` (с `Refresh`/`Select` в `pcall`).
- `CodesStatusText()` показывает отправлено/всего для выбранного набора, последний ответ, строку «Выбор: ...», ожидание уровня и «все коды отправлены».
- Новые ключи RU/EN: `farm_codes_dropdown`, `farm_codes_dropdown_desc`, `farm_codes_all`, `farm_codes_redeem_btn`, `farm_codes_redeem_btn_desc`, `farm_codes_status_choice_tpl`, `farm_codes_busy`; также `farm_nearby_toggle`, `farm_nearby_toggle_desc`, `farm_nearby_mark`, `farm_stats_last_none`, обновлён `farm_stats_status_tpl` (4-й аргумент), `farm_stats_toggle_desc`, `move_antifall_desc`, `home_build_desc` (v1.2).

### i18n, версия, обход лимита локальных
- `src/00_boot.lua`: шапка v1.2, `SKX_VERSION = "v1.2"`, `SKX_STAGE = 9`.
- `src/44_farm.lua` обёрнут в `if true then (function() ... end)() end` — после добавления хелперов монолит перестал компилироваться в Luau (`Out of local registers ... exceeded limit 200`); теперь фрагмент самодостаточен и локальные не текут в остальные фрагменты.
- `src/10_i18n.lua`: RU 354 / EN 354 ключей, расхождений и плейсхолдеров нет.

## Файлы
- `src/44_farm.lua` — фикс `Invoke`, `ValueNode`/`DataValue`, watchdog/алиасы статов, маркеры «РЯДОМ», якорь высоты в `KillMob`, коды (dropdown/`RedeemCodes`/`RedeemSelected`), UI, дамп, unload, экспорты, IIFE-обёртка.
- `src/40_movement.lua` — Anti-Fall: лоу HP, пропуск при фарме/флоате, сохранение только на земле, без `+3`/вверх; экспорт `AntiFallCheck`/`LastSafeCFrame`.
- `src/20_home.lua` — `Window:OnDestroy` → `env.SKXUnload()`.
- `src/10_i18n.lua` — новые ключи RU/EN и обновлённые описания.
- `src/00_boot.lua` — v1.2 / stage 9.
- `SKX.lua` — собран.
- `docs/STATE.md`, `docs/recon/game_map.md`, `docs/recon/references.md`, `README.md`, `docs/stages/09_fixes_stats_markers_unload_codes.md`.
- Headless-тесты в Temp: `skx_farm_test.lua` (обновлён), новый `skx_move_test.lua`.

## Проверки (команда → результат)
- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (14 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (11023 lines, 380780 bytes)`.
- i18n-паритет (скрипт): `RU 354 EN 354 missing EN [] missing RU [] placeholder mismatch [] missing used keys []`.
- Headless-тесты (`luau.exe` из Temp):
  - `skx_farm_test.lua` — 57 PASS / 0 FAIL (старые 43 + 14 новых: `ValueNode`/`Points`, `AddPoint` с командой на сервер и списанием очков, повтор после отказа, `StatsAdded`/`StatsLastCall`/`StatsLastReply`, dropdown кодов, ручной ввод выбранного кода, авто-ввод всего списка, статус с выбором, маркеры «РЯДОМ» для живых мобов в радиусе, очистка при выключении/вне фарма);
  - `skx_move_test.lua` — 9 PASS / 0 FAIL (сохранение точки на земле, возврат при падении >90 без `+3`, лоу HP не телепортирует, farm Auto/`SKX_FarmFloat` пропускаются, в воздухе точка не сохраняется, вверх не телепортирует);
  - `skx_combat_test.lua` — 22 PASS / 0 FAIL;
  - `skx_esp_test.lua` — 19 PASS / 0 FAIL;
  - `skx_tp_test.lua` — 13 PASS / 0 FAIL;
  - `skx_util_test.lua` — 11 PASS / 0 FAIL;
  - итого 131 PASS / 0 FAIL.
- Headless-проверка ранее ошибочно падала на `attempt to call a nil value` — не хватало экспортов (`NameMatches`, `MatchTask`, `AllTasksDone`, `ValueNode`, `Points`, `CodesStatusText`), добавлены.

## Подтверждено в игре
- Без изменений с прошлых этапов (этапы 0–3 подтверждены; этап 4 — частично по дампу).
- Новое в v1.2 в Xeno ещё не проверялось.

## Не подтверждено / открытые вопросы
- Авто-статы: реально ли `CommF_:InvokeServer("AddPoint", stat, n)` списывает очки и повышает стат; принимает ли сервер `Demon Fruit` или нужен алиас; приходят ли очки (`Points` > 0) в `player.Data.Points` без перезахода. Если снова не списывает — прислать `[SKX]` лог и `SKX_diag_farm.txt` (строки `points node:`, `auto stats:`, `remotes:`).
- Пометка «РЯДОМ»: видимость `Drawing.new("Text")` в Xeno v1.4.0 и проекция `WorldToViewportPoint`; попадают ли мобы `workspace.Enemies` под `NameMatches` цели; не мешает ли частая перерисовка (0.25 с).
- Анти-фол / высота фарма: исчез ли «телепорт в воздух» на лоу HP; не мешает ли пропуск Anti-Fall при Auto Farm обычным падениям (только на время фарма); якорь Y в `KillMob` на мобах, которых кнокбэкает вверх.
- Закрытие окна: реально ли крестик WindUI вызывает `Destroy()` → `OnDestroyCallback` → полный unload; сворачивание по клавише меню не должно выгружать; после закрытия не остаётся ли активных функций/маркеров/окна Fly GUI/ESP.
- Коды: принимает ли `Remotes.Redeem` один выбранный код и повторную отправку вручную; нет ли проблем с `Refresh/Select` dropdown при смене языка.

## Решения и почему
- **Команда в `Invoke`** — серверный вызов должен начинаться с имени команды; старая сигнатура `label, ...` была ошибочной. Изменение в одном месте починило все вызовы `CommF_` в фарме, а не только `AddPoint`.
- **`ValueNode` с несколькими путями** — дампы разных версий показывали `Data`, а старый дамп — `Points = 0`; фолбэк на `leaderstats`/атрибут и `GetDescendants` страхует от смены пути и делает проблему видимой в дампе.
- **Отдельная система маркеров на `Drawing`** — проще и легче ESP: только `Text`, без моделей/боксов, свой список `FarmMarkers` с очисткой; `44_farm.lua` загружается раньше `48_esp.lua`, поэтому свои `FarmGetDrawing`/удаление.
- **Якорь Y в `KillMob` + правки Anti-Fall** — две независимые причины «телепорта в воздух»: фарм летел за подброшенным мобом, а Anti-Fall восстанавливал точку `+3` над последней и на лоу HP. Оба исправлены раздельно.
- **`Window:OnDestroy` вместо `OnClose`** — `OnClose` срабатывает и при скрытии по клавише меню; полный unload нужен только при реальном `Destroy()` (крестик с подтверждением). Защита от рекурсии — существующий токен в `SKXUnload`.
- **IIFE для `44_farm.lua`** — Luau-лимит 200 локальных в чанке; фрагмент обёрнут, как уже сделано для 48/49/50.
- **Отдельный `RedeemCodes` для авто и ручного ввода** — авто не повторяет уже отправленные коды и слушает выключение `AutoCodes`, ручной ввод конкретного кода принудительно отправляет его (полезно, если код не сработал с первого раза).

## Следующий этап
Отладка v1.2 в Xeno: авто-статы (списание очков/рост стата), пометка «РЯДОМ» в режиме «Мобы», отсутствие «телепорта в воздух» на лоу HP, полное выключение при закрытии окна крестиком, dropdown кодов + ручной ввод выбранного кода; затем чек-лист v1.1/v1.0 из `docs/STATE.md`.
