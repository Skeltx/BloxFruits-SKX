# Этап 04 — Auto Farm

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ревизия 2 — ждёт проверки в Xeno
- Следующий этап: 05 — Фрукты (Fruit Sniper, авто-еда/склад, инвентарь)

## Что сделано

- **Новый фрагмент `src/44_farm.lua`** (идёт после `42_flygui.lua` и до `45_combat.lua`; боевые примитивы берёт из `SKX.Combat` в рантайме).
- **Выбор квеста из `ReplicatedStorage.Quests`**:
  - парсятся все 51 квест / 118 стадий (кэш `QuestCache`): `LevelReq`, `Name`, `Task {Mob = count}`, `Reward` (пропуск функций `MeetsRequirements`/`OnComplete`);
  - исключены только побочные квесты: `BartiloQuest` (Swan's Raid), `CitizenQuest` (Town Raid); `MarineQuest` (Trainees) доступен — на Marine Starter мобы-трейни рядом со спавном;
  - выбирается **максимальный доступный `LevelReq <= Level`** (выше стадия/имя в отсортированном списке); среди квестов с одинаковым максимальным `LevelReq` приоритет: (1) мобы квеста уже есть в `workspace.Enemies` (реально заспавнены рядом), (2) есть подходящие `EnemySpawns`, (3) последний в отсортированном списке. Так на Marine Starter 5 уровня выбирается `MarineQuest #1` (Trainees), а на Pirate Starter — `BanditQuest1 #1` (Bandits), без твина через всю карту;
  - прогресс убийств считается на клиенте (`Kills[Task.Mob]`), сопоставление имени моба с ключом `Task` — по префиксу с границей слова (`"Bandit [Lv. 5]"` ↔ `Bandit`), с нормализацией артикля `The ` (`"The Gorilla King"` ↔ `"Gorilla King ..."`).
- **Вызовы `CommF_:InvokeServer`**: `StartQuest` (квест, стадия), `AbandonQuest` (при смене квеста), `AddPoint` (стат, кол-во), `BuyHaki` (`Geppo`/`Buso`/`Soru`), `SetTeam` (фолбэк). Каждый вызов логируется в консоль и в кольцевой буфер `RemoteLog` (последние 14) с текстом ответа.
- **Фарм-цикл** (вкл/выкл тумблером, `SKXEvery`/`task.spawn`, всё в `pcall`):
  1. нет персонажа/мёртв → ждём;
  2. выбираем квест; при смене квеста — твин к ближайшей точке спавна мобов квеста (`EnemySpawns`, чтобы прогрузился остров), поиск NPC квестодателя в `workspace.NPCs` (имя содержит `quest`/`giver` или имя моба квеста) и подход к нему, `AbandonQuest` для прошлого квеста, затем `StartQuest`;
  3. если все `Task` выполнены — повторный `StartQuest` (перезапуск/получение награды), счётчики сбрасываются;
  4. ищем ближайшего моба квеста в `workspace.Enemies` (модель с `Humanoid.Health > 0` и `HumanoidRootPart`/`PrimaryPart`); если нет — твин к ближайшей точке `workspace._WorldOrigin.EnemySpawns` с подходящим именем, ожидание спавна; если убийств нет 15 с — повторный `StartQuest`;
  5. подлёт к мобу: `BodyVelocity` `SKX_FarmFloat` (Velocity=0, MaxForce=1e9) + `TweenService` (скорость из слайдера, 100–500 студ/с, дефолт 280, шаг 10);
  6. удержание над мобом: `root.CFrame = CFrame.new(mobPos + (0, hover, 0)) * CFrame.Angles(-pi/2, 0, 0)` (высота 0–15, дефолт 5; `CFrame.lookAt` строго вниз не используется — вырожденный случай), атака через `SKX.Combat.PickTool()` + `SKX.Combat.AttackTool(tool, hum)` (`EquipTool` + `Tool:Activate()`) каждые ~0.15 с; `VirtualUser`-клик не используется, чтобы не попадать по WindUI;
  7. при смерти моба (или исчезновении) и если мы его атаковали — `Kills[Task.Mob] += 1`, лог; при выключении тумблера — выход из цикла, удаление `BodyVelocity`.
- **Авто-статы**: тумблер + выпадающий список стата (`Melee`, `Defense`, `Sword`, `Gun`, `Demon Fruit` — по дампу `Data.Stats` папки называются именно так, `Blox Fruit` убран); каждую секунду все свободные `Points` уходят в `AddPoint(stat, points)`, проверка по уменьшению `Points`, при неудаче пауза 5 с.
- **Авто-абилки (Haki)**: тумблеры `Geppo` (10 000), `Buso` (25 000), `Soru` (100 000); раз в 2 с проверяется `Beli`, вызов `BuyHaki <id>`, успех определяется по списанию ~стоимости; повторная попытка через 20 с; `Ken` не покупается (нужен ручной Saber puzzle).
- **Авто-команда**: тумблер «Выбрать команду» + выпадающий список `Pirates`/`Marines`; если `Neutral ~= false` — клик по кнопке в `PlayerGui.Main.ChooseTeam` через `getconnections(TextButton.MouseButton1Click)`, фолбэк `CommF_ SetTeam`; интервал 4 с.
- **Авто-коды (2x EXP)**: тумблер; один раз за сессию с 20 уровня отправляет 17 кодов из `codes.json` референса через `Remotes.Redeem:InvokeServer(code)` (стат-ресетные коды никогда не отправляются), пауза 1.5 с; ответы пишутся в лог/статус.
- **Слушатель `Remotes.QuestUpdate.OnClientEvent`**: payload логируется в консоль и в кольцевой буфер (последние 8) — понадобится, чтобы понять, приходит ли подтверждение старта/прогресса квеста.
- **UI вкладки «Фарм»** (заглушка из `25_tabs.lua` убрана): секции «Авто-фарм» (подсказка, тумблер, слайдеры скорости/высоты, статус-строка, кнопка «Дамп фарма»), «Авто-статы», «Авто-абилки (Haki)», «Авто-команда», «Авто-коды»; ниже остаётся секция «Бой» из `45_combat.lua`. Все строки RU/EN через `L("...")` (добавлено 72 ключа `farm_*` в оба языка), обновление заголовков через `SKXBindText`, статусы обновляются каждые 0.5 с.
- **Дамп фарма** — кнопка «Дамп фарма» → `SKX_diag_farm.txt` в workspace Xeno: игрок (уровень/очки/бели/команда/персонаж/оружие/позиция), `Data.Stats` (дети и значения), разобранные квесты/выбранный квест/счётчики/статус/результаты вызовов, `workspace.Enemies` (до 10 моделей с HP/позицией), все точки `workspace._WorldOrigin.EnemySpawns` (до 260) + полный список уникальных имён, `workspace.NPCs` (с позициями) и `_WorldOrigin.Locations`, текстовые элементы `PlayerGui.HUDRoot`, все quest-подобные объекты в `PlayerGui`, последние 14 вызовов `CommF_`/`Redeem`, последние 8 событий `QuestUpdate`.
- **`src/45_combat.lua`**: в `SKX.Combat` добавлен экспорт `AttackTool = CombatAttackTool` (нужен фарму); статус боя обновлён на `[VERIFIED: 2026-12-28, Xeno]`.
- **Подтверждение этапа 3**: в `src/40_movement.lua`, `src/42_flygui.lua`, `src/45_combat.lua` теги ожидания заменены на `[VERIFIED: 2026-12-28, Xeno]` (пользователь подтвердил этап 3 и попросил переходить к фарму); обновлены `docs/stages/03_movement_combat.md`, `docs/recon/game_map.md`.
- **Версия/этап**: `src/00_boot.lua` → `SKX_VERSION = "v0.5"`, `SKX_STAGE = 4`.

### Ревизия 2 (по фидбеку и дампу `SKX_diag_farm.txt` от 20:18)

- **Симптом пользователя**: при включении фичи персонаж «проигрывает последнюю анимацию» и происходит что-то странное со всем игровым UI.
- **Что показал дамп**: игрок 5 уровня, команда Marines, на Marine Starter; в `workspace.Enemies` 7 `Trainee` (hp=100) рядом с персонажем (`root pos -2844, 59, 1992`), в `workspace.NPCs` 6 стартовых NPC (Marine Leader, дилеры, Pirate Recruiter). Фарм выбрал `BanditQuest1 #1` (потому что `MarineQuest` был в исключениях), статус `farm_st_to_spawn | мобов нет, идём к точке спавна: Bandit [Lv. 5]`, `last start result: nil`, `CommF_` вызовов ещё нет: фарм начал `TweenService`-полёт с `BodyVelocity` на ближайший спавн бандитов (`~1000–1300, 10, 1500–1600`), это ~4000 студов, ~14 секунд через всю карту и стриминг островов. В таком полёте персонаж остаётся в последней анимации, а игровой стриминг/UI может вести себя странно.
- **Исправления**:
  - `MarineQuest` больше не исключается; выбор квеста переписан: максимальный `LevelReq <= Level`, среди равных — приоритет квесту с реально заспавненными мобами в `workspace.Enemies`, затем с `EnemySpawns`; на Marine Starter 5 уровня теперь выбирается `MarineQuest #1` (Trainee ×5) без полёта через карту;
  - `FARM_STAT_FALLBACK` → `Melee`, `Defense`, `Sword`, `Gun`, `Demon Fruit` (в дампе `Data.Stats`: папки `Demon Fruit`, `Defense`, `Melee`, `Gun`, `Sword`), `Blox Fruit` убран;
  - шапка `src/00_boot.lua` обновлена на `v0.5 (dev) — stage 4`.
- **Осталось проверить**: что после исправления фарм стартует локальный квест и `StartQuest`/убийства/дамп работают; если «странность с UI» повторяется на других тумблерах (Fly, No-Clip, бой и т.д.) — нужны точное название тумблера, скриншот/описание, что именно ломается в UI, и текст консоли Xeno.

## Файлы

- `src/00_boot.lua` (`v0.5`, этап `4`)
- `src/10_i18n.lua` (72 ключа `farm_*` в RU и EN)
- `src/25_tabs.lua` (вкладка «Фарм» без заглушки)
- `src/44_farm.lua` (новый: авто-фарм, авто-статы/абилки/команда/коды, дамп фарма)
- `src/45_combat.lua` (экспорт `AttackTool`, тег `[VERIFIED]`)
- `src/40_movement.lua`, `src/42_flygui.lua` (теги `[VERIFIED]`)
- `SKX.lua` (собран), `README.md`, `docs/STATE.md`, `docs/stages/04_auto_farm.md`, `docs/recon/game_map.md`, `docs/recon/references.md`

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (10 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (6372 lines, 216124 bytes)` (ревизия 2).
- Сверка ключей i18n: RU 202 / EN 202 литеральных ключа (плюс ложное совпадение `s` из `local s = langTable[key]` в EN-блоке), все `L("...")` из `src/*.lua` есть в обоих языках; `farm_*` — 72 в RU и 72 в EN; число `%s`/`%d` в RU и EN совпадает.
- Иконки новых секций (`sprout`, `trending-up`, `flame`, `users`, `gift`, `download`, `wind`, `zap`, `x`) есть в `lib/icons/lucide.lua`.
- Headless-проверка чистых функций `44_farm.lua` (`luau.exe`, temp-скрипт со стабами `env`/`RS`/`require`/`task`/`workspace`): 20/20 PASS — `NameMatches` (префикс + граница слова, `The `, без ложных срабатываний), загрузка квестов, выбор по уровню/исключениям/локальным мобам (`lvl5 Trainees nearby -> MarineQuest`, `lvl5 Bandits nearby -> BanditQuest1`, `lvl30 higher quest beats local low-level enemy`), `TaskProgressText`, `AllTasksDone`, `MatchTask`.
- Статический разбор `SKX_diag_quests.txt`: 51 квест / 118 стадий, у всех стадий есть `Task`; для 1 уровня выбирается `BanditQuest1 #1` (Bandit ×5). В сэмпле `SKX_diag_world.txt` (80 из 168 спавнов) сопоставление имён работает для `Bandit [Lv. 5]`, `Trainee [Lv. 5]`, `Monkey [Lv. 14]`, `Pirate [Lv. 35]`, `Dangerous Prisoner [Lv. 210]`, `Fishman Commando [Lv. 400]` и др.

## Подтверждено в игре

- Этап 4 в Xeno полностью ещё не проверялся; первый тест 2026-12-28 (до ревизии 2) и дамп `SKX_diag_farm.txt` подтвердили: `player.Data.Stats` содержит папки `Demon Fruit`, `Defense`, `Melee`, `Gun`, `Sword` (5 шт., `[VERIFIED: 2026-12-28, Xeno]`); в `workspace.Enemies` на Marine Starter реально спавнятся `Trainee` (hp=100, 7 шт.); `workspace.NPCs` на старте — 6 NPC (`Marine Leader`, `Marines Boat Dealer` ×2, `Blox Fruit Dealer`, `Pirate Recruiter`, `Sword Dealer`); `HUDRoot` пуст (0 детей), quest-подобных объектов в `PlayerGui` почти нет (`ClassicDragon`, `AlliesRoot`).
- Первый тест показал баг выбора квеста (см. «Ревизия 2»): фарм выбрал `BanditQuest1` на Marine Starter и начал 4000-студовый твин к спавну бандитов; `StartQuest` в том дампе ещё не вызывался (`CommF_ calls: none`). Исправлено в ревизии 2, ждёт повторной проверки.
- Опора на подтверждённые факты этапов 0–3: `ReplicatedStorage.Quests` (`require` OK, 51 квест / 118 стадий), `workspace.Enemies` (папка для моделей мобов), `workspace._WorldOrigin.EnemySpawns` (168 `Part`-точек с именами `<Mob> [Lv. N]`), `workspace.NPCs`, `player.Data` (`Beli/Level/Exp/Points`, папка `Stats`), `Remotes.CommF_`, `Remotes.QuestUpdate`, `Remotes.Redeem`, `PlayerGui.Main.ChooseTeam`, `PlayerGui.HUDRoot`; `PlayerGui.Main.Quest` отсутствует.

## Не подтверждено / открытые вопросы

- Аргументы и поведение `CommF_:InvokeServer`: `("StartQuest", <questKey>, <stageNum>)` — принимается ли вызов на расстоянии от квестодателя (в фарме сначала твин к точке спавна мобов и поиск NPC квестодателя в `workspace.NPCs`, но точное имя/расположение гивера неизвестно), что возвращает вызов, приходит ли `QuestUpdate`; `AbandonQuest`, `AddPoint` (папка стата `Demon Fruit` подтверждена, но принимает ли её `AddPoint` — ещё нет), `BuyHaki` (`Geppo`/`Buso`/`Soru`), `SetTeam`.
- Где в актуальном UI хранится активный квест (вместо `PlayerGui.Main.Quest`): дамп фарма выгрузит `HUDRoot` и quest-подобные объекты в `PlayerGui`; до подтверждения путь не используется, прогресс считается по убийствам.
- Модель моба в `workspace.Enemies`: `Humanoid`/`HumanoidRootPart`, имя вида `"Bandit [Lv. 5]"`, наносит ли урон `Tool:Activate()` по мобам квеста (проверялось ли в бою этапа 3 — не зафиксировано отдельно), работает ли удержание через `BodyVelocity` + `TweenService` без падений/вылетов.
- Перезапуск квеста после выполнения: засчитывается ли награда и начинается ли квест заново при повторном `StartQuest` без `AbandonQuest`; не требуется ли сначала поговорить с гивером.
- Соответствие имён `Task` ↔ имён спавнов/мобов для всех стадий (замечено расхождение: `MagmaQuest #3` Task `Magma Admiral`, а в сэмпле спавнов `Magma General [Lv. 350] [Boss]`); полный список уникальных имён будет в `SKX_diag_farm.txt`.
- Авто-команда: срабатывает ли клик по `ChooseTeam.Container.<Team>.Frame.ViewportFrame.TextButton` через `getconnections`; фолбэк `SetTeam`.
- Авто-статы/абилки/коды: списание `Points`/`Beli`, ответы `Redeem` на 17 кодов, поведение `AddPoint`/`BuyHaki` в текущей версии игры.
- Нужен ли автопереход между морями при достижении гейта (700 / 1500 lvl) — в этап 4 не входил.

## Решения и почему

- **Отдельный фрагмент `44_farm.lua` до `45_combat.lua`** — фарм использует `SKX.Combat` только в рантайме (после загрузки всех фрагментов), поэтому UI секции «Авто-фарм» идёт выше секции «Бой» на вкладке, как и задумано.
- **Свой счётчик убийств вместо HUD квеста** — путь `PlayerGui.Main.Quest` в текущей версии отсутствует; считаем убитых нами мобов по `Task`, а `QuestUpdate` пишем в дамп для следующей итерации.
- **Максимальный `LevelReq`, затем локальные мобы** — в текущем море `EnemySpawns` содержит точки всех островов, поэтому «есть спавн» не значит «рядом». Сначала берём максимальный доступный уровень, чтобы не застрять на стартовых бандитах; среди квестов одного уровня предпочитаем тот, чьи мобы уже в `workspace.Enemies` (Trainees на Marine Starter / Bandits на Pirate Starter). При отсутствии подходящих спавнов всё равно берём максимальный подходящий квест и пишем `no_spawns_here` в дамп.
- **`StartQuest` после твина к точке спавна и подхода к найденному NPC** — по мотивам референса `universal-kaitun-lite` (там `StartQuest` вызывается рядом с координатой квестодателя и есть фолбэк по ближайшим NPC); код написан самостоятельно, позиции NPC не бандлятся (модуль `Quests` их не содержит, а JSON-координаты референса устарели).
- **Удержание над мобом `CFrame.Angles(-pi/2, 0, 0)` вместо `CFrame.lookAt` вниз** — `lookAt` на вектор, параллельный `up`, даёт вырожденный CFrame; ориентация как в референсе `killMob`.
- **Без `VirtualUser`-кликов** — чтобы клики фарма не попадали по WindUI/игровому UI; используется `Tool:Activate()` (подтверждено этапом 3).
- **`Ken` не покупается, стат-ресетные коды не отправляются** — `Ken` требует ручного Saber puzzle, ресет-коды сбрасывают прокачку.
- **Фруктовый стат — `Demon Fruit`** — по дампу `Data.Stats` папка называется `Demon Fruit`, поэтому в списке статов оставлен только он (`Blox Fruit` убран).

## Следующий этап

**05 — Фрукты** после подтверждения этапа 4 в Xeno: Fruit Sniper (цели, макс. цена, keep beli), авто-покупка/еда/склад, инвентарь — по плану из `docs/STATE.md`.
