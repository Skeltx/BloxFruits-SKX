# Этап 03 — Движение и бой

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: 04 — Auto Farm

## Что сделано

- Версия поднята до `v0.4`, этап `3`.
- `src/25_tabs.lua`: вкладка «Движение» больше не заглушка (создаётся пустой, наполняется в `40_movement.lua`); у остальных будущих вкладок заглушки сохранены; `SKXBindText` пропускает вкладки без заглушки.
- `src/40_movement.lua` (новый) — движение:
  - общий помощник `MoveGetCharacter()` (берёт `LP.Character`, фолбэк — `Workspace.Characters.<Name>`, возвращает `char, humanoid, root`);
  - **WalkSpeed**: тумблер + слайдер 16–300 (по умолчанию 60), запоминает исходное значение `Humanoid.WalkSpeed` и восстанавливает его при выключении/выгрузке; при респавне применяется к новому персонажу;
  - **JumpPower**: тумблер + слайдер 50–500 (шаг 5, по умолчанию 100), запоминает `UseJumpPower`/`JumpPower`, восстанавливает при выключении/выгрузке;
  - **Infinite Jump**: `UserInputService.JumpRequest` → подброс `AssemblyLinearVelocity` вверх + `Humanoid:ChangeState(Jumping)` (кроме режима Fly);
  - **No-Clip**: снимает `CanCollide` у всех `BasePart` персонажа (цикл 0.1 с), при выключении/выгрузке возвращает `CanCollide = true`;
  - **Fly**: `Humanoid.PlatformStand = true`, полёт по камере на `Heartbeat` (WASD, Space вверх, LeftCtrl вниз), `AssemblyLinearVelocity/AngularVelocity = Vector3.zero` каждый кадр, скорость 25–300 (слайдер, по умолчанию 100);
  - фоновые задачи через `SKXEvery` (`move_fly` 0.01 с, `move_apply` 0.1 с), очистка и восстановление состояния в `SKXOnUnload`;
  - API: `getgenv().SKX.Move` (`State`, `GetCharacter`, `ApplyAll`, `SetSpeed`, `SetJump`, `SetInfJump`, `SetNoClip`, `SetFly`).
- `src/45_combat.lua` (новый) — базовые боевые примитивы:
  - сканирование `workspace.Enemies` (модели с `Humanoid` с `Health > 0` и `HumanoidRootPart`/`PrimaryPart`), поиск ближайшего моба в радиусе;
  - выбор инструмента: экипированный `Tool`, иначе из `Backpack` по приоритету `Sword` → `Melee` → `Blox Fruit` → `Gun` → любой (тип берётся из атрибутов `WeaponType`/`ToolTip` с фолбэком на `Tool.ToolTip`);
  - атака: поворот `HumanoidRootPart` к цели (`CFrame.lookAt`), `Humanoid:EquipTool(tool)` (если не экипирован), `Tool:Activate()` — всё в `pcall`;
  - авто-удар по ближайшему каждые 0.4 с (тумблер + слайдер радиуса 5–60, по умолчанию 25), кнопка разового удара с уведомлением WindUI;
  - параграф статуса (инструмент / мобов в радиусе / ближайший), обновляется раз в 1 с;
  - секция «Бой — базовые примитивы» на вкладке «Фарм» (заглушка «Auto Farm — этап 4» остаётся ниже);
  - API: `getgenv().SKX.Combat` (`State`, `GetCharacter`, `GetEnemies`, `ScanEnemies`, `PickTool`, `ToolKind`, `AttackNearest`, `SetAutoAttack`).
- `src/10_i18n.lua`: добавлены ключи RU/EN для движения и боя.
- **Hitter (`Modules.Net`) не используется**: в дампе этапа 1 `require(ReplicatedStorage.Modules.Net)` падает с `Requested module experienced an error while loading`; альтернатива не подтверждена, поэтому атака идёт через `Tool:Activate()` (`[UNVERIFIED]` в игре).
- `README.md`, `docs/STATE.md`, `docs/recon/game_map.md` (статусы) обновлены.

## Файлы

- `src/00_boot.lua` (версия `v0.4`, этап `3`)
- `src/10_i18n.lua` (ключи движения/боя RU/EN)
- `src/25_tabs.lua` (вкладка «Движение» без заглушки)
- `src/40_movement.lua` (новый), `src/45_combat.lua` (новый)
- `SKX.lua` (собран), `README.md`, `docs/STATE.md`, `docs/recon/game_map.md`, `docs/stages/03_movement_combat.md`

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (8 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (3382 lines, 113300 bytes)`.

## Подтверждено в игре

- Этап 3 в Xeno ещё не проверялся.
- Опора на подтверждённые ранее факты: персонаж — `Workspace.Characters.<Name>` (`LP.Character`), `Workspace.Enemies` — папка для мобов, стартовый `Backpack.Combat` с `ToolTip = "Melee"`, Xeno не имеет `hookmetamethod`/`firesignal`, но поддерживает `lp.Character`, `Humanoid`, `UserInputService`.

## Не подтверждено / открытые вопросы

- WalkSpeed / JumpPower: применяются ли значения в Blox Fruits и восстанавливаются ли исходные при выключении и респавне.
- Infinite Jump: срабатывает ли `JumpRequest` + подброс скорости в воздухе в Xeno.
- No-Clip: проходит ли персонаж сквозь стены и не застревает ли после выключения.
- Fly: управление WASD/Space/LeftCtrl, отсутствие падения/дрожания, выключение возвращает `PlatformStand = false`.
- Бой: структура модели моба в `Workspace.Enemies` (в дампе этапа 1 папка была пуста) — имя `HumanoidRootPart`, наличие `Humanoid`; срабатывает ли `Tool:Activate()` для стартового `Combat` и наносит ли урон.
- `workspace.Enemies` может быть пустым в стартовой зоне — для теста боя нужно подойти к мобам (например, к бандитам).
- Hitter (`Modules.Net`) не реализован — нужна подтверждённая альтернатива `require`.

## Решения и почему

- **Движение отдельным фрагментом `40_movement.lua`** — этап 3 даёт самостоятельный модуль с API `SKX.Move`, который позже используют Auto Farm/телепорты.
- **Инструмент вместо Hitter** — `Modules.Net` не грузится в Xeno; `Tool:Activate()` не требует Net и проверяем в игре.
- **Авто-удар без движения** — на этапе 3 только примитив атаки; подход/телепорт к мобу и выбор квеста будут в этапе 4 (Auto Farm).
- **Оригинальные WalkSpeed/JumpPower запоминаются в weak-таблицах по `Humanoid`** — корректное восстановление при респавне и выгрузке без утечек.
- **Fly на `Heartbeat` с обнулением скоростей** — не требует `hookmetamethod`/`BodyVelocity` и работает на доступных в Xeno API.
- **Кнопка «Ударить ближайшего» + статус** — позволяет проверить боевой примитив до реализации Auto Farm.

## Следующий этап

**04 — Auto Farm.** После подтверждения этапа 3 в Xeno: выбор квеста из `ReplicatedStorage.Quests` по уровню, `CommF_:InvokeServer("StartQuest", ...)`, поиск/подход к мобам, авто-удар (на базе `SKX.Combat`), сбор награды, авто-статы (`AddPoint`), авто-абилки/команда/коды — по плану из `docs/STATE.md`.
