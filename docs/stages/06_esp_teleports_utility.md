# Этап 06 — ESP, телепорты, движение и настройки

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: 07 — стабилизация и релиз v1.0

## Что сделано

### ESP (`src/48_esp.lua`, новая вкладка «ESP»)
- Метки через `Drawing.new("Text")` + `Camera:WorldToViewportPoint`, обновление в `RunService.RenderStepped`, пересборка списка целей раз в 0.4 с.
- Тумблеры: мобы (`workspace.Enemies`, живые), игроки (кроме себя, имя + HP), фрукты на земле (через `env.SKX.Fruits.GroundTools()`).
- Слайдер «Макс. дистанция» 100–5000 (шаг 50, дефолт 2500), параграф статуса (что включено / дистанция / меток на экране / Drawing OK или «нет Drawing»).
- `env.SKX.ESP = { State, Collect, DestroyAll, DrawingAvailable, StatusText }`; очистка всех меток и отключение RenderStepped в `SKXOnUnload` (и при выключении всех тумблеров).
- Поиск `Drawing`: глобал → `SKXGlobal("Drawing")` → `env.Drawing`; каждая property-присвайка в отдельном `pcall` (если экзекьютор не знает свойство — метка всё равно создаётся).

### Телепорты (`src/49_teleports.lua`, новая вкладка «Телепорты»)
- Источники: локации — `_WorldOrigin.Locations` (24 Part; дубликаты получают `#2`, `#3`, сортировка по позиции для стабильных подписей), NPC — `workspace.NPCs`, спавны мобов — `_WorldOrigin.EnemySpawns`, сгруппированные по имени (средняя позиция группы, сортировка по уровню из `[Lv. N]`).
- Кнопка «Обновить списки» + автосканирование при загрузке фрагмента.
- Телепорт: по умолчанию мгновенный (`root.CFrame = target`, скорости в ноль); тумблер «Плавный перелёт (Tween)» — `TweenService:Create(root, TweenInfo.new(dist/speed, Linear), { CFrame = target })` + `BodyVelocity` (`SKX_TP_FLOAT`, MaxForce 1e9) для удержания на месте; слайдер скорости 100–1000 (шаг 20, дефолт 280); смещение по Y +4 студа; отмена/прерывание через `Teleports.Stop()` (Cancel tween, удаление BodyVelocity), проверка смены персонажа/смерти в цикле ожидания.
- Кнопки: «Телепорт к локации», «Телепорт к NPC», «Телепорт к спавну», «К квест-гиверу» (берёт квест через `env.SKX.Farm.PickQuest(level)`, позицию — через `env.SKX.Farm.FindQuestGiver(entry)`; фолбэк — поиск NPC по именам `quest`/`giver`/`leader`/`recruiter` и префиксу квеста, с минусом для `dealer`/`boat`).
- Параграф статуса (позиция, количество локаций/NPC/спавнов, tween вкл/выкл, последняя цель), обновление раз в 0.5 с; уведомления WindUI при ошибках (нет персонажа, не выбрана цель, не найден гивер).
- `env.SKX.Teleports = { State, RefreshTargets, RefreshDropdowns, Go, GoLocation, GoNpc, GoSpawn, GoQuestGiver, FindQuestGiver, Stop, Locations, Npcs, Spawns }`. Таблицы Locations/Npcs/Spawns очищаются на месте (стабильные ссылки). `SKXOnUnload` — Stop + сброс тумблера.

### Движение (`src/40_movement.lua`, вкладка «Движение»)
- **Anti-AFK**: подключение `LP.Idled` (в `pcall`), при включённом тумблере — `VirtualUser:CaptureController()` + `VirtualUser:ClickButton2(Vector2.new())`; коннект отключается в `SKXOnUnload`.
- **Anti-Fall**: в RenderStepped/Heartbeat (кроме режима Fly) запоминает последний безопасный `CFrame` (на земле/в воде или Swimming); если падение ниже последней безопасной позиции больше 90 студов или `vel.Y < -320` — возвращает на `lastSafe + 3` по Y со сбросом скоростей; при выключении/выгрузке запомненная позиция сбрасывается.
- UI: тумблеры `Anti-AFK` (иконка shield) и `Anti-Fall` (иконка arrow-down), участие в `SKXBindText`; экспорт `Move.SetAntiAfk` / `Move.SetAntiFall`.

### Фарм и бой (`src/45_combat.lua`, `src/44_farm.lua`)
- **Fast Attack**: тумблер; при включении авто-атака идёт каждые 0.1 с (вместо 0.4 с), удар в `KillMob` — каждые 0.05 с (вместо 0.15 с).
- **Bring Mobs**: тумблер + функция `CombatBringMobs(info)` (через `sethiddenproperty` SimulationRadius, если доступна): во время фарма подтягивает одноимённых мобов в радиусе 250 студов к позиции цели (`CFrame = targetPos + (0,3,0)`, скорости в ноль, `CanCollide = false`). Вызывается из `KillMob` при включённом флаге.
- **Выбор оружия**: dropdown `Auto` / `Melee` / `Sword` / `Blox Fruit` / `Gun` (`CombatState.WeaponMode`); `CombatPickTool` при конкретном режиме ищет инструмент с подходящим `WeaponType`/`ToolTip` (в руках или в Backpack), если не нашёл — фолбэк на приоритет Auto (Sword → Melee → Blox Fruit → Gun); при Auto поведение прежнее (экипированное → приоритет по Backpack).
- Экспорт `Combat.BringMobs`/`BringMobsTo`/`SetFastAttack`/`SetBringMobs`/`SetWeaponMode`; `env.SKX.Farm.FindQuestGiver` теперь экспортирован (используется телепортами).
- Вкладка «Фарм» / секция Combat: новые тумблеры и dropdown с i18n-перепривязкой.

### Настройки (`src/50_utility.lua`, вкладка «Настройки»)
- Секция **«Производительность»**: тумблер FPS Boost (сохраняет прежние `settings().Rendering.QualityLevel` и `Lighting.GlobalShadows`, ставит `Level01` и `false`, поднимает лимит через `setfpscap`), слайдер лимита FPS 30–360 (шаг 10, дефолт 240; при выкл возвращается 60 и прежние качество/тени), параграф статуса (FPS Boost / качество / тени / setfpscap или «нет функции»). `settings` и `setfpscap` — через `SKXGlobal` + pcall.
- Секция **«Меню и сессия»**: `Keybind` для клавиши меню (значение по умолчанию `RightControl`); значение `.Value` опрашивается раз в 0.5 с (callback WindUI срабатывает на нажатие, а не на изменение), валидируется (`Enum.KeyCode[name]`, мышиные кнопки отклоняются) и применяется через `Window:SetToggleKey(keyCode)`, при отклонении поле сбрасывается на прежнюю клавишу; описание обновляется с текущей клавишей.
- Кнопка **Rejoin** (`TeleportService:Teleport(game.PlaceId, LP)` + уведомление), кнопка **Unload** (через `task.spawn` + `task.wait(0.15)` вызывает `env.SKXUnload` / `env.SKX.Unload`, чтобы не уничтожать UI изнутри его же callback).
- При выгрузке (`SKXOnUnload`) FPS Boost выключается (возвращает качество/тени/лимит 60).
- `env.SKX.Utility = { State, ApplyFpsBoost, SetFpsCap, ApplyMenuKey, Rejoin, Unload, StatusText }`.

### Общее
- `src/25_tabs.lua`: у вкладок ESP и Teleports убран placeholder `descKey` (теперь это полноценные вкладки, раздел «Скоро» не создаётся); комментарий про placeholder-вкладки обновлён.
- `src/10_i18n.lua`: добавлено 79 ключей RU + EN (combat_*, esp_*, tp_*, util_*, move_antiafk_*, move_antifall_*).
- `src/00_boot.lua`: шапка `v0.7 (dev) — stage 6`, `SKX_VERSION = "v0.7"`, `SKX_STAGE = 6`.
- Новые фрагменты 48/49/50 обёрнуты в функции (`if true then (function() ... end)() end`), чтобы их локальные имена не попадали в главный чанк: у Luau лимит 200 регистров на функцию, и главный чанк уже был близок к нему (при первой сборке `48_esp.lua` получилось `Out of local registers ... exceeded limit 200` в `SKX.lua`).

## Файлы

- `src/48_esp.lua` (новый)
- `src/49_teleports.lua` (новый)
- `src/50_utility.lua` (новый)
- `src/10_i18n.lua`
- `src/25_tabs.lua`
- `src/40_movement.lua`
- `src/44_farm.lua`
- `src/45_combat.lua`
- `src/00_boot.lua`
- `SKX.lua` (собран)
- `docs/stages/06_esp_teleports_utility.md`, `docs/STATE.md`, `docs/recon/game_map.md`, `README.md`

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (14 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (9621 lines, 329294 bytes)`.
- i18n: RU 327 / EN 327 ключей, расхождений нет; несовпадений плейсхолдеров `%s/%d` нет; все статические `L("...")` ключи (кроме динамических префиксов `tab_`/`theme_` в `25_tabs.lua`) присутствуют в обеих локалях.
- Headless (`luau.exe`, Temp-скрипты `skx_tp_test.lua`, `skx_esp_test.lua`, `skx_combat_test.lua`, `skx_util_test.lua`) — все PASS:
  - `49_teleports.lua`: 13/13 (сортировка/дедуп локаций `#2`, сортировка спавнов по уровню, средняя позиция, сортировка NPC, мгновенный телепорт с Y+4, ошибка `no_selection`, квест-гивер через Farm-хук и фолбэк по имени NPC, телепорт к спавну).
  - `48_esp.lua`: 9/9 (экспорт, Drawing, мобы только живые в пределах дистанции с подписью `Имя (дистанция)`, другие игроки с HP, фрукты через `GroundTools`, фильтр по дистанции, статус-текст).
  - `45_combat.lua`: 11/11 (Auto-приоритет Sword, режимы Melee/Blox Fruit/Gun/Sword, уважение экипированного, Bring Mobs переносит только одноимённых в радиусе 250 и не трогает дальних/других, флаги FastAttack/BringMobs).
  - `50_utility.lua`: 11/11 (FPS Boost ON/OFF с восстановлением качества, теней и лимита 60, живое применение лимита, клэмп 30–360, валидная клавиша меню, отказ для мышиных кнопок и пустой строки, Rejoin вызывает Teleport с PlaceId и LP, статус-текст).
- Синтаксис каждого фрагмента отдельно проверяется `tools/build.ps1` (`syntax: OK (14 fragments)`).

## Подтверждено в игре

- Этап 6 в Xeno ещё не проверялся (по договорённости сначала собираются все фичи, потом дебаг вместе).
- Используемые пути/данные уже подтверждены ранее: `_WorldOrigin.Locations` (24 Part), `workspace.NPCs`, `_WorldOrigin.EnemySpawns` (153 Part, имена `<Mob> [Lv. N]`) — `[VERIFIED: 2026-12-28, Xeno]` (дамп `SKX_diag_farm.txt`, этап 4); `Drawing` присутствует в окружении Xeno v1.4.0 — `[VERIFIED: 2026-12-28, Xeno]` (дамп `SKX_diag_executor.txt`, этап 1).

## Не подтверждено / открытые вопросы

- **Телепорты**: реальное поведение мгновенного `CFrame`-телепорта (не откидывает ли античит/не проваливается ли под карту, хватает ли смещения +4 по Y); tween через `TweenService` + `BodyVelocity` (не падает ли персонаж во время перелёта, доходит ли до цели, не ломает ли `BodyVelocity` физику после удаления); средняя точка группы спавнов может оказаться в воздухе/стене; NPC в `workspace.NPCs` видны только в прогруженной зоне; квест-гивер: `PickQuest` + `FindQuestGiver` (по именам `quest`/`giver` или мобам квеста) может не находить «Marine Leader»/«Pirate Recruiter» — в коде есть фолбэк по `leader`/`recruiter`, но его нужно проверить на разных островах.
- **ESP**: поддержка свойств `Center`/`Outline`/`OutlineColor` у `Drawing.new("Text")` в Xeno (сейчас каждая присваивается отдельно в pcall), корректность `WorldToViewportPoint` и производительность при большом числе меток, `ToolTip == "Blox Fruit"` для фруктов на земле.
- **Anti-AFK/Anti-Fall**: срабатывает ли `LP.Idled` в Xeno и достаточно ли `VirtualUser:CaptureController()+ClickButton2(Vector2.new())`; пороги Anti-Fall (90 студов / `vel.Y < -320`) и что `FloorMaterial`/`GetState()` доступны без задержек каждый кадр.
- **FPS Boost**: `settings()` и `setfpscap` в Xeno (есть ли `settings().Rendering.QualityLevel`, применяется ли `Lighting.GlobalShadows`, не вызывает ли `setfpscap` ошибок), возврат лимита 60 при выключении.
- **Клавиша меню**: сохранение новой клавиши через `Keybind` → `Window:SetToggleKey`, что WindUI не блокирует выбор и что после смены старая клавиша (RightControl) больше не открывает окно; мышиные кнопки отклоняются.
- **Rejoin/Unload**: `TeleportService:Teleport(game.PlaceId, LP)` из Xeno; кнопка Unload корректно гасит окно и функции (и не ломает текущий тред).
- **Фарм-дополнения**: Bring Mobs (перемещение мобов через `CFrame` — не мешает ли их ИИ и не лагает ли при большой пачке), Fast Attack (0.1 с / 0.05 с — достаточно ли для реального урона), выбор оружия (`WeaponType`/`ToolTip` у мечей/фруктов/пистолетов — совпадают ли строки `Melee`/`Sword`/`Blox Fruit`/`Gun`).
- **Вкладки**: в `25_tabs.lua` остались неиспользуемые i18n-ключи `tab_esp_soon`/`tab_teleports_soon`/`soon_title` и др. (не мешают, можно вычистить на этапе 7).

## Решения и почему

- **Мгновенный телепорт по умолчанию, tween — опцией** — быстрее и надёжнее для фарма; tween с `BodyVelocity` нужен, если мгновенный CFrame не понравится античиту или для «человечного» перелёта.
- **Сортировка дубликатов локаций по позиции** — `Skylands` ×3 / `Desert` ×2 / `Observatory` ×2 имеют одинаковые имена; порядок детей в папке не гарантирует стабильные `#2`/`#3`, поэтому сравнение по X→Z→Y даёт одинаковые подписи между обновлениями.
- **Спавны мобов — группировка по имени и средняя позиция** — 153 Part'а с повторами; пользователю нужен один пункт на моба, усреднение даёт центр зоны спавна.
- **Квест-гивер через `Farm.PickQuest` + `Farm.FindQuestGiver`, с фолбэком в телепортах** — в дампе NPC на старте нет NPC с «quest»/«giver» в имени, зато есть `Marine Leader` и `Pirate Recruiter`; двойной путь повышает шанс найти гивера без отдельного дампа.
- **ESP: `RenderStepped` + пересборка целей раз в 0.4 с** — меньше нагрузки, чем скан `workspace.Enemies` каждый кадр; метки не пересоздаются, пока цель жива.
- **Каждое свойство Drawing — отдельный pcall** — разные экзекьюторы поддерживают разный набор свойств; одна неподдерживаемая property не должна ломать весь ESP.
- **Опрос `Keybind.Value` в планировщике** — в WindUI 1.6.53 callback клавиши срабатывает на нажатие, а не на смену значения; опрос раз в 0.5 с — надёжный способ применить новую клавишу.
- **Явный отказ для `Mouse*` в `ApplyMenuKey`** — `Keybind` умеет вернуть `MouseLeftButton`/`MouseRightButton`, но `Window:SetToggleKey` ждёт `Enum.KeyCode`; проверка до `Enum.KeyCode[name]` даёт понятную причину в логе.
- **Unload через `task.spawn` + `task.wait(0.15)`** — кнопка находится внутри WindUI-окна, которое `SKXUnload` уничтожает; отложенный вызов позволяет callback завершиться.
- **Обёртка новых фрагментов в функцию** — обошли лимит Luau в 200 локальных регистров главного чанка (`Out of local registers ... EspStep: exceeded limit 200`); поведение и видимость общих `local` из `00_boot.lua` сохранены.
- **`FindQuestGiver` экспортирован из `44_farm.lua`** — телепортам нужна та же логика поиска NPC, дублировать её не стали.

## Следующий этап

07 — стабилизация и релиз v1.0: финальный аудит `pcall`/выгрузки/повторного запуска, сохранение настроек в конфиг (если нужно), версия `v1.0`/`SKX_STAGE = 7`, обновление README/Home, `docs/stages/07_release_v1.md`, сборка, коммит и пуш.
