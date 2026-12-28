# Этап 08 — фиксы по тесту v1.0: ESP боксы/трейлы, удар с кликом, режимы Auto Farm

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: — (отладка v1.1 в Xeno по чек-листу из `docs/STATE.md`)

## Что сделано

### ESP: боксы и трейлы (`src/48_esp.lua`)
- В `EspState` добавлены флаги `Boxes` и `Tracers` (по умолчанию выкл), в UI вкладки ESP — тумблеры «Боксы вокруг целей» (`Icon="square"`) и «Трейлы к целям» (`Icon="move-up-right"`) после тумблера фруктов; привязки `SKXBindText` для RU/EN.
- Для каждой цели (`Esp.Collect`) хранится запись `rec = { Drawing, Box, Tracer, Kind, Label, Color }`:
  - `Drawing.new("Square")` (`EspNewSquare`): `Color`, `Thickness=2`, `Filled=false`, `Transparency=1`, `Visible=false` — прямоугольник по bounding box модели (`Model:GetBoundingBox()` → 8 углов через `cf:PointToWorldSpace` + `Camera:WorldToViewportPoint`, `EspProjectBox`; фолбэк `Vector2(sp.X-30, sp.Y-45)`, `Vector2(60,80)`, если углы не спроецировались; при цели за камерой бокс скрывается);
  - `Drawing.new("Line")` (`EspNewLine`): `Color`, `Thickness=1`, `Transparency=1`, `From = Vector2(vp.X*0.5, tp.Y)` (низ-центр экрана, фолбэк `1280x720`), `To = Vector2(sp.X, sp.Y)`.
- `EspStep()` лениво создаёт/удаляет `Box`/`Tracer` под текущие тумблеры, прячет их при `sp.Z <= 0` (за камерой/вне экрана); текстовая метка при включённом боксе рисуется над боксом (`bp.Y - 8`), иначе — в точке цели.
- `EspRemoveObj`/`EspRemoveDrawing`: `Visible=false` + `:Remove()` с фолбэком `:Destroy()`; выгрузка (`SKXOnUnload`) сбрасывает `Boxes/Tracers` и удаляет все Drawing.
- `Esp.StatusText()` перечисляет `esp_boxes_toggle`/`esp_tracers_toggle`, когда включены; `EspState.Count` считает видимые текстовые метки.
- Экспорт: `SKX.ESP.Step = EspStep` (добавлен для headless-тестов).

### Бой / автоудары: клик VirtualUser (`src/45_combat.lua`)
- Причина нерабочих ударов: `CombatAttackTool` вызывал только `tool:Activate()`; в рабочем референсе `kaitun_src_20_safety_move.lua` (`killMob`, стр. 147–168) после `tool:Activate()` идёт клик `VirtualUser:Button1Down(Vector2.new(1280,672)); Button1Up(...)`.
- `CombatGetVirtualUser()` — берёт `VirtualUser` (локал из `00_boot.lua:22`) или `pcall(game:GetService, "VirtualUser")`.
- `CombatClick()` — центр вьюпорта из `workspace.CurrentCamera.ViewportSize` (фолбэк `Vector2(640,360)`), опционально `vu:CaptureController()`, `vu:Button1Down(pos)` + `vu:Button1Up(pos)`; фолбэк `vu:ClickButton1(pos)`; возвращает `ok, err`; ошибки не роняют удар, пишутся в `CombatState.LastClickError`.
- `CombatAttackTool`: после `hum:EquipTool(tool)` ждёт `task.wait(0.05)` (в `pcall`), затем `tool:Activate()` и `CombatClick()` (в `pcall`). Неудачный клик не считается ошибкой атаки.
- Экспорт: `SKX.Combat.Click = CombatClick`.
- Farm (`KillMob`) и `CombatAutoAttack` используют `CombatAttackTool`, поэтому клик применяется и в Auto Farm, и в тумблере боя.

### Auto Farm: режим «Квесты» / «Мобы» (`src/44_farm.lua`)
- В `State`: `Mode = "Quests"` (`"Quests"` | `"Mobs"`), `MobChoice = "Auto"` (`"Auto"` | базовое имя моба), `MobName` — текущая цель в режиме «Мобы».
- `SkxFarm.ParseSpawnName(name)` — разбор имени спавна `"Name [Lv. N]"` (+ `"[Boss]"`) → `base, level, boss`; формат подтверждён дампом `SKX_diag_farm.txt` (`[VERIFIED: 2026-12-28, Xeno]`).
- `SkxFarm.MobList(force)` — уникальные мобы из `workspace._WorldOrigin.EnemySpawns` (`{ Name, Level, Boss, Count }`), сортировка по уровню и имени, кэш 5 с.
- `SkxFarm.ScanMobEnemies(mobName, rootPos)` — кол-во живых мобов в `workspace.Enemies` с подходящим именем и ближайший; `NearestMobSpawn` — ближайшая точка спавна; `PickMobAuto(level, rootPos)` — для «Авто»: живой моб не-босс с `Level <= level + 5` (сначала высший уровень, при равенстве — ближе), иначе лучший спавн не-босс `Level <= level + 5` (то же правило); если список спавнов пуст — ближайший живой моб.
- `SkxFarm.Tick()` при `Mode == "Mobs"` уходит в `TickMobs(root)`: цель из `PickMobAuto` или `MobChoice`; если рядом есть живой моб — `KillMob(nil, nearest)` с псевдо-задачей `{ Mob = targetName, Count = 0 }` (счётчик убийств — `State.Killed`, ключи — `State.Kills[mobName]`); если живых нет — движение к ближайшему спавну (`MoveTo`, статусы «идёт к спавну» / «ждёт мобов» / «нет спавна»); квест-ремоуты в режиме «Мобы» не вызываются.
- `SetMode(mode)` (валидация, сброс `Entry`/`Kills`/`Killed`/`MobName`/`MobsNear`, статус `farm_st_idle`/`farm_st_off`), `SetMobChoice(name)`.
- `MobDropdownValues(list)` / `RefreshMobDropdown(force)` — пересобирает выпадающий список мобов (`dd:Refresh(values)` + `dd:Select(selected)`) при изменении набора мобов/языка; на время пересборки `SuppressMobCallback = true`, чтобы WindUI-колбэк `Refresh/Select` не зациклил выбор (в `Callback` выхода — при том же значении/подавлении).
- UI Auto Farm: dropdown «Режим фарма» (`Icon="list"`, Квесты/Мобы) и dropdown «Моб (для режима «Мобы»)» (`Icon="skull"`, «Авто (по уровню)» + список мобов `Имя [Lv. N] [Boss]`), `MenuWidth 180/220`; в `SKXBindText` пересобираются подписи и значения обоих dropdown при смене языка.
- `RefreshPanels`: статус в режиме «Квесты» — `Ур. N | Квест: Имя (Quest #Stage) | Цель: Прогресс | Мобы: N | статус`; в «Мобы» — `Ур. N | Мобы: Цель | Цель: Убито: N | Мобы: N | статус` (шаблоны `farm_status_quest_tpl`, `farm_status_mobs_tpl`, `farm_kills_tpl`, `farm_status_tpl` без «Квест:»).
- `BuildDump` (`SKX_diag_farm.txt`): добавлены строки `mode: ... | mob choice: ... | target mob: ... | killed: ...`, `mob list: N (EnemySpawns)` со списком (до 80), `auto mob pick: Name [Lv. N]`.
- Экспорт: `SKX.Farm.SetMode`, `SetMobChoice`, `ParseSpawnName`, `MobList`, `MobDropdownValues`, `RefreshMobDropdown`, `ScanMobEnemies`, `NearestMobSpawn`, `PickMobAuto`, `TickMobs`, `Tick`, `RefreshPanels`.

### i18n, версия, документация
- `src/10_i18n.lua`: новые ключи RU/EN (всего поровну): ESP — `esp_boxes_toggle`, `esp_boxes_desc`, `esp_tracers_toggle`, `esp_tracers_desc`; Farm — `farm_st_idle`, `farm_st_mob_auto`, `farm_mode_dropdown`, `farm_mode_dropdown_desc`, `farm_mode_quests`, `farm_mode_mobs`, `farm_mob_dropdown`, `farm_mob_dropdown_desc`, `farm_mob_auto`, `farm_status_quest_tpl`, `farm_status_mobs_tpl`, `farm_kills_tpl`; обновлены `esp_tip_desc`, `combat_tip_desc` (упомянут клик VirtualUser), `farm_status_tpl`, `home_build_desc` (v1.1).
- `src/00_boot.lua`: шапка v1.1, `SKX_VERSION = "v1.1"`, `SKX_STAGE = 8`.
- `README.md`, `docs/recon/game_map.md`, `docs/recon/references.md`, `docs/STATE.md` обновлены.

## Файлы

- `src/48_esp.lua` — боксы/трейлы, UI-тумблеры, экспорт `Step`.
- `src/45_combat.lua` — `CombatGetVirtualUser`, `CombatClick`, клик в `CombatAttackTool`, `LastClickError`, экспорт `Click`.
- `src/44_farm.lua` — режимы «Квесты»/«Мобы», `TickMobs`, выбор моба, dropdown'ы, статус, дамп, экспорты.
- `src/10_i18n.lua` — новые ключи RU/EN и тексты.
- `src/00_boot.lua` — v1.1 / stage 8.
- `SKX.lua` — собран.
- `README.md`, `docs/STATE.md`, `docs/recon/game_map.md`, `docs/recon/references.md`, `docs/stages/08_fixes_esp_combat_farm.md`.

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (14 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (10393 lines, 357508 bytes)`.
- i18n-паритет (скрипт): RU 343 / EN 343 ключей, расхождений и пропусков нет; плейсхолдеры `%s/%d` совпадают; все статические `L("...")`-ключи в `src/*.lua` есть в обоих словарях (кроме динамических `tab_`/`theme_`).
- Headless-тесты (`luau.exe` из Temp, обновлены под новое поведение):
  - `skx_combat_test.lua` — 22 PASS / 0 FAIL (клик VirtualUser в центре вьюпорта, CaptureController, фолбэк на сервис/ClickButton1, корректная ошибка без VirtualUser);
  - `skx_esp_test.lua` — 19 PASS / 0 FAIL (Square/Line создаются/скрываются, свойства, трейс от низа-центра, статус, снятие тумблеров, цель за камерой);
  - `skx_farm_test.lua` — 43 PASS / 0 FAIL (парсинг спавнов, `MobList`, `PickMobAuto`, `ScanMobEnemies`, `NearestMobSpawn`, `SetMode`/`SetMobChoice`, `TickMobs`, `RefreshPanels` для «Мобы», дамп);
  - `skx_tp_test.lua` — 13 PASS / 0 FAIL;
  - `skx_util_test.lua` — 11 PASS / 0 FAIL;
  - итого 108 PASS / 0 FAIL.
- `git status` / `git log`: см. коммит этапа 8 (чисто после пуша).

## Подтверждено в игре

- Без изменений с прошлых этапов (этапы 0–3 подтверждены; этап 4 — частично: дамп `SKX_diag_farm.txt`; формат `EnemySpawns` `"<Mob> [Lv. N] [Boss]"` и `workspace.Enemies` с `Trainee` — из дампа).
- Новое в этом этапе в Xeno ещё не проверялось.

## Не подтверждено / открытые вопросы

- ESP: работа `Drawing.new("Square")`/`Drawing.new("Line")` и их свойств (`Filled`, `Thickness`, `From`/`To`, `Position`/`Size`) в Xeno v1.4.0; корректность `Model:GetBoundingBox()` + `PointToWorldSpace` + `WorldToViewportPoint` для боксов; поведение при респавне/смене целей.
- Бой: помогает ли клик `VirtualUser:Button1Down/Up` в центре экрана для реальных ударов по мобам (включая Farm `KillMob` и `CombatAutoAttack`); не перехватывает ли клик WindUI; не мешает ли `task.wait(0.05)` после экипировки; `CaptureController` в Xeno.
- Farm «Мобы»: выбор моба/авто-режим на реальных `EnemySpawns`/`Enemies` (имена мобов в `workspace.Enemies` могут отличаться от базового имени спавна — проверка через `NameMatches`), `MoveTo` к спавну, счётчик `Killed`, переключение режима на ходу, пересборка dropdown в WindUI (`Refresh`/`Select`, отсутствие рекурсии и ложных срабатываний).
- Авто-клик может конфликтовать с открытым меню WindUI (кнопки/скролл) — проверить.

## Решения и почему

- **Клик VirtualUser в `CombatAttackTool`, а не отдельный Hitter** — референс `kaitun` подтверждает, что удар по мобам в Blox Fruits требует и `tool:Activate()`, и клика `VirtualUser`; `Modules.Net` для Hitter недоступен (`require` падает). Клик сделан необязательным (ошибка клика не ломает удар) и с фолбэками (`VirtualUser` локал/сервис/`ClickButton1`).
- **Боксы по `GetBoundingBox()` модели** — даёт корректный прямоугольник для любых мобов/игроков/фруктов без ручных размеров; фолбэк на фиксированный размер, если модель не отдаёт рамку.
- **Режим «Мобы» отдельной веткой `TickMobs`, без квест-ремоутов** — квесты требуют NPC и `StartQuest`; для свободной прокачки достаточно бить выбранного моба у его спавна. `KillMob(nil, info)` переиспользуется как есть (псевдо-задача `{ Mob = name, Count = 0 }`).
- **`SuppressMobCallback` при `RefreshMobDropdown`** — `WindUI Dropdown:Refresh/Select` повторно вызывает `Callback` с текущим значением; подавление на время пересборки предотвращает рекурсию/сброс выбора.
- **Версия `v1.1`, `SKX_STAGE = 8`** — фиксирует порцию фиксов после теста v1.0.

## Следующий этап

Отладка v1.1 в Xeno: ESP (тумблеры боксов/трейлов), бой/фарм (клик VirtualUser — реально ли проходят удары), Auto Farm (режим «Мобы»: авто/конкретный моб, движение к спавну, счётчик убийств), затем чек-лист v1.0 из `docs/STATE.md`.
