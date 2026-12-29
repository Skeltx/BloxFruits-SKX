# Карта внутренностей Blox Fruits (SKX)

Статусы:
- `[UNVERIFIED]` — взято из референсов/догадок, в игре через Xeno не подтверждено.
- `[VERIFIED: YYYY-MM-DD, Xeno]` — подтверждено в игре (пользователем или по дампу из Xeno).

Источники: `universal-kaitun-lite` (K), `mrqwenzy/BloxFruits` (Q), `koli0463/kaitun-level` (L).
Полные ссылки и цитаты — в `docs/recon/references.md`.

## PlaceId (моря)

| Море | PlaceId | Статус |
|---|---|---|
| Sea 1 | `2753915549` | `[VERIFIED: 2026-12-28, Xeno]` (дамп: `game.PlaceId`) |
| Sea 2 | `4442272183` | `[UNVERIFIED]` (K) |
| Sea 3 | `7449423635` | `[UNVERIFIED]` (K) |

## Сервисы и папки

| Путь | Назначение | Статус |
|---|---|---|
| `ReplicatedStorage.Remotes.CommF_` | главный remote (`RemoteFunction`, `InvokeServer`) | `[VERIFIED: 2026-12-28, Xeno]` (существует); аргументы вызовов `[UNVERIFIED]` |
| `ReplicatedStorage.Remotes.Redeem` | активация промокодов (`RemoteFunction`) | `[VERIFIED: 2026-12-28, Xeno]` (существует) |
| `ReplicatedStorage.Remotes` | 114 детей (RemoteEvent/RemoteFunction: `CommE`, `CommF`, `CommF_`, `QuestUpdate`, `Location`, `Ship`, `Stats`, `TradeEvent`, `Redeem`, `DoRejoin`, `Chest`, `GetBestQuestNPC`, `SetLocale` и др.) | `[VERIFIED: 2026-12-28, Xeno]` (список в дампе первые 100 из 114) |
| `ReplicatedStorage.Modules.Net` | `ModuleScript` существует; `require` в Xeno из executor-потока упал: `Requested module experienced an error while loading` | `[VERIFIED: 2026-12-28, Xeno]` — напрямую `require` не работает; `RE/RegisterAttack`, `RE/RegisterHit` `[UNVERIFIED]` |
| `ReplicatedStorage.Modules` | Folder, 101 ребёнок (`CombatUtil`, `FruitSkillUtil`, `WeaponData`, `Net`, …) | `[VERIFIED: 2026-12-28, Xeno]` |
| `ReplicatedStorage.Quests` | `ModuleScript`, `require` из executor работает | `[VERIFIED: 2026-12-28, Xeno]` |
| `workspace.Enemies` | Folder, модели мобов (`Humanoid` + `HumanoidRootPart`); на момент дампа 0 детей (стартовая зона) | `[VERIFIED: 2026-12-28, Xeno]` (папка есть, структура модели моба — `[UNVERIFIED]`) |
| `workspace.NPCs` | Folder, на момент дампа 7 моделей: `Greedy Elf`, `Santa Claus`, `Set Home Point`, `Magic Elf`, `Boat Dealer`, `Santa Claws`, `Tree Elf` (сезонные + бот-дилер) | `[VERIFIED: 2026-12-28, Xeno]` |
| `workspace.Characters.<PlayerName>` | **персонаж игрока**: `LocalPlayer.Character` = `Workspace.Characters.<Name>` (не `Workspace.<Name>`) | `[VERIFIED: 2026-12-28, Xeno]` |
| `workspace._WorldOrigin.EnemySpawns` | `Model`, 168 `Part`-точек; имя = `<Mob> [Lv. N]` (боссы `[Boss]`), напр. `Bandit [Lv. 5]`, `Fishman Lord [Lv. 425] [Boss]`; есть `.Position` | `[VERIFIED: 2026-12-28, Xeno]` (в дампе первые 80 из 168) |
| `workspace._WorldOrigin` | Folder, 33 ребёнка (`EnemyRegions`, `EnemySpawns`, `PlayerSpawns`, `FruitSpawns`, `Locations`, `BoatSpawns`, `SafeZones`, …) | `[VERIFIED: 2026-12-28, Xeno]` |
| `workspace.Map` | Folder, 13 детей (имена не выгружены) | `[VERIFIED: 2026-12-28, Xeno]` (существует) |
| `workspace` | 44 ребёнка; также `Boats`, `SeaBeasts`, `SeaEvents`, `ChestModels`, `Fruit1`, `Melee1`, `Gun1`, `Sword1`, `Characters`, `Enemies`, `NPCs`, `_WorldOrigin`, `Map` | `[VERIFIED: 2026-12-28, Xeno]` |
| `player.Data` | Folder, 21 ребёнок: `Beli`, `Level`, `Exp`, `Points`, `Fragments`, `Valor`, `Race`, `DevilFruit`, `SpawnPoint`, `LastSpawnPoint`, `CrewID`, `StatRefunds`, `RaceRerolls`, `FruitCap`, `SeaEventsCleared`, `Subclass`, `Simulation Data` (IntValue), `Stats`/`Stars`/`FruitShards` (Folder), `FishingData` (Configuration) | `[VERIFIED: 2026-12-28, Xeno]` (на старте: Level=1, Beli=100, DevilFruit="", Race=Human) |
| `player.Neutral` | BoolValue; `false`, когда команда выбрана | `[VERIFIED: 2026-12-28, Xeno]` |
| `player.Team` | `Team`-объект (в дампе `Marines`) | `[VERIFIED: 2026-12-28, Xeno]` |
| `PlayerGui.Main.ChooseTeam` | `Frame`, выбор команды при старте | `[VERIFIED: 2026-12-28, Xeno]` |
| `PlayerGui.Main.Quest` | **ОТСУТСТВУЕТ** (`MISSING`) в `PlayerGui.Main` (29 детей: `ChooseTeam`, `BottomHUDList`, `TopHUDList`, `DynamicTopBar`, `TeamSelect`, `UIController`, …) | `[VERIFIED: 2026-12-28, Xeno]` — путь из K устарел; новый трекер квеста надо найти (кандидаты: `HUDRoot`, `HUDTopbarRoot`, `BottomHUDList`, `TopHUDList`) |
| `player.Backpack` / `player.Character` | `Backpack.Combat` (Tool, ToolTip=`Melee`, attrs: `WeaponName=combat`, `ItemId=1113`, `Level=1`, `MovesetV2=true`, `OwnerId`, …). Атрибут `WeaponType` на `Combat` не обнаружен (есть `WeaponName`) | `[VERIFIED: 2026-12-28, Xeno]` (для стартового `Combat`; фрукты/оружие — `[UNVERIFIED]`) |

### `ReplicatedStorage.Quests` (подтверждённый формат)

```
Quests = {
    BanditQuest1 = {                -- ключ квеста (PascalCase)
        [1] = {
            LevelReq = 0,
            Name = "Bandits",
            Reward = { Beli = 350, Exp = 300 },
            Task = { Bandit = 5 },  -- [MobName] = count
        },
    },
    BuggyQuest1 = {
        [1] = { LevelReq = 30, Name = "Pirates", Reward = { Beli = 3000, Exp = 13000 }, Task = { Pirate = 8 } },
        [2] = { LevelReq = 40, Name = "Brute", Reward = { Beli = 3500, Exp = 22000 }, Task = { Brute = 8 } },
        [3] = { LevelReq = 55, Name = "Chef", Reward = { Beli = 8000, Exp = 45000 }, Task = { Chef = 1 } },
    },
    BartiloQuest = {
        [1] = {
            LevelReq = 850, Name = "Swan's Raid",
            Reward = { Beli = 50000, Exp = 35000000 }, Task = { ["Swan Pirate"] = 50 },
            MeetsRequirements = function() ... end,  -- у некоторых стадий есть функции
            OnComplete = function() ... end,
        },
    },
    ...
}
```

- 51 ключ верхнего уровня (все подтверждены дампом): `Area1Quest`, `Area2Quest`, `BanditQuest1`, `BartiloQuest`, `BuggyQuest1`, `CakeQuest1`, `CakeQuest2`, `CandyQuest1`, `ChocQuest1`, `ChocQuest2`, `CitizenQuest`, `ColosseumQuest`, `DeepForestIsland`, `DeepForestIsland2`, `DeepForestIsland3`, `DesertQuest`, `DragonCrewQuest`, `FireSideQuest`, `FishmanQuest`, `ForgottenQuest`, `FountainQuest`, `FrostQuest`, `HauntedQuest1`, `HauntedQuest2`, `IceCreamIslandQuest`, `IceSideQuest`, `ImpelQuest`, `JungleQuest`, `MagmaQuest`, `MarineQuest`, `MarineQuest2`, `MarineQuest3`, `MarineTreeIsland`, `NutsIslandQuest`, `PiratePortQuest`, `PrisonerQuest`, `ShipQuest1`, `ShipQuest2`, `SkyExp1Quest`, `SkyExp2Quest`, `SkyQuest`, `SnowMountainQuest`, `SnowQuest`, `SubmergedQuest1`, `SubmergedQuest2`, `SubmergedQuest3`, `TikiQuest1`, `TikiQuest2`, `TikiQuest3`, `VenomCrewQuest`, `ZombieQuest`.
- Каждая стадия имеет `LevelReq`, `Name`, `Reward {Beli, Exp}`, `Task {MobName = count}`; у части стадий есть функции `MeetsRequirements` / `OnComplete` (при сериализации пропускаются).
- Выбор стадии: максимальный `LevelReq <= Level` (данные квестов есть, логика выбора — на этапе Auto Farm).
- Для отслеживания активного квеста `PlayerGui.Main.Quest` не подходит — местоположение UI/данных активного квеста ещё нужно подтвердить (кандидаты: `CommF_`, `QuestUpdate`, `HUDRoot`).

### Функции экзекьютора Xeno v1.4.0 (`[VERIFIED: 2026-12-28, Xeno]`)

- **Есть:** `writefile`, `readfile`, `isfile`, `listfiles`, `makefolder`, `delfile`, `appendfile`, `getgenv`, `getrenv`, `getsenv`, `getgc`, `setreadonly`, `isreadonly`, `hookfunction`, `newcclosure`, `getconnections`, `fireclickdetector`, `firetouchinterest`, `fireproximityprompt`, `Drawing`, `sethiddenproperty`, `gethiddenproperty`, `setsimulationradius`, `setfpscap`, `getfpscap`, `gethui`, `http` (`http.request`), `request`, `http_request`, `getcustomasset`, `queue_on_teleport`, `setclipboard`, `toclipboard`, `identifyexecutor`, `getexecutorname`, `isnetworkowner`, `checkcaller`, `iscclosure`, `islclosure`, `decompile`, `getcallingscript`, `getscriptbytecode`, `getloadedmodules`, `getnilinstances`, `setthreadidentity`, `getthreadidentity`, `getinstances`.
- **Нет:** `syn` (`syn.request`), `getrawmetatable`, `hookmetamethod`, `getnamecallmethod`, `setnamecallmethod`, `firesignal`, `protectgui`, `getreg`, `clr`, `clear`, `getfps`, `getinitiator`, `getactors`, `getmemory`.
- Файловые операции: `writefile("SKX_diag_*.txt", ...)` пишет в `C:\Users\bolte\AppData\Local\Xeno\workspace\`, `readfile` возвращает тот же контент (round-trip OK); `identifyexecutor` → `Xeno`, `v1.4.0`.

## Remote-вызовы (`CommF_:InvokeServer(...)`)

| Вызов | Назначение | Статус |
|---|---|---|
| `StartQuest`, `<questKey>`, `<stageNum>` | взять квест | `[UNVERIFIED]` (K) |
| `AbandonQuest` | сбросить квест | `[UNVERIFIED]` (K) |
| `AddPoint`, `<stat>`, `<n>` | вложить очки в стат (`Melee`, `Defense`, `Sword`, `Gun`, `Demon Fruit`?); с этапа 9 SKX шлёт команду первым аргументом (`Invoke("AddPoint", stat, n)`) | `[UNVERIFIED]` (K) |
| `SetTeam`, `"Pirates"` / `"Marines"` | выбрать команду (фолбэк) | `[UNVERIFIED]` (K) |
| `BuyHaki`, `"Geppo"` / `"Buso"` / `"Soru"` | купить абилку (10k / 25k / 100k) | `[UNVERIFIED]` (K) |
| `KenTalk`, `"Buy"` | купить Instinct V1 (750k, lvl 300+, Saber puzzle вручную) | `[UNVERIFIED]` (K) |
| `GetFruits` | сток фруктов у дилера (`{Name, Price, OnSale?}`) | `[UNVERIFIED]` (K) |
| `PurchaseRawFruit`, `<name>` | купить фрукт | `[UNVERIFIED]` (K) |
| `getInventoryFruits` | фрукты на складе (`{Name, ...}`) | `[UNVERIFIED]` (K) |
| `LoadFruit`, `<name>` | достать фрукт со склада | `[UNVERIFIED]` (K) |
| `StoreFruit`, `<base>-<base>`, `<tool?>` | убрать фрукт на склад (аргументы частично догадка) | `[UNVERIFIED]` (K) |
| `TravelDressrosa` | гейт Sea 1→2 (lvl 700) | `[UNVERIFIED]` (K) |
| `TravelZou` | гейт Sea 2→3 (lvl 1500) | `[UNVERIFIED]` (K) |

## Боевые примитивы

- **Hitter (Q)**: `RegisterAttack:FireServer(0.4)` → `task.wait()` → `RegisterHit:FireServer(part, hitData, nil, token)`,
  где `part` — конечность (`Head`, `UpperTorso`, `Torso`, `LowerTorso`, руки/ноги, `ModelHitbox`),
  `hitData = { {Model, Part}, ... }` для мульти-цели; токен — случайная строка. `[UNVERIFIED]`
- **Атака инструментом (K)**: `Humanoid:EquipTool(tool)`, `tool:Activate()` +
  `VirtualUser:Button1Down(Vector2.new(1280,672))`, `Button1Up` каждые ~0.12 с. `[UNVERIFIED]`
  В этапе 8 (`src/45_combat.lua`) `CombatAttackTool` повторяет это: после `hum:EquipTool(tool)` пауза `task.wait(0.05)`, `tool:Activate()`, затем `CombatClick()` — `VirtualUser:CaptureController()` (если есть), `Button1Down/Up` в центре `Camera.ViewportSize` (фолбэк `ClickButton1(pos)`), ошибка клика пишется в `CombatState.LastClickError` и не ломает удар. `[UNVERIFIED]` (в Xeno не проверялось; раньше `tool:Activate()` без клика удары не наносил).
- **Оружие (Q)**: `tool:GetAttribute("WeaponType")` ∈ `"Melee"`, `"Sword"`, `"Blox Fruit"`, `"Gun"`; фолбэк — `ToolTip`. `[UNVERIFIED]`
- **Bring mobs (Q)**: для мобов с `isnetworkowner(root)` лерпить `HumanoidRootPart.CFrame` к точке притяжения
  в `RunService.Heartbeat`; в K — `mr.CFrame = target.CFrame` + `sethiddenproperty(player, "SimulationRadius", math.huge)`. `[UNVERIFIED]`
- **Удержание у моба (K)**: `root.CFrame = mr.CFrame * CFrame.new(0, HoverHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0)`. `[UNVERIFIED]`
- **Реализация этапа 3 (`src/45_combat.lua`)**: сканирование `workspace.Enemies` (модель с `Humanoid` `Health > 0` и `HumanoidRootPart`/`PrimaryPart`), `CFrame.lookAt` к цели, `Humanoid:EquipTool(tool)` + `Tool:Activate()`. Hitter/`Modules.Net` не используется. Подтверждено в Xeno: `[VERIFIED: 2026-12-28, Xeno]` (пользователь подтвердил этап 3 в целом). В этапе 4 добавлен экспорт `SKX.Combat.AttackTool`.
- **Реализация этапа 3, ревизия 2 (`src/40_movement.lua`, `src/42_flygui.lua`)**: Fly GUI — собственный `ScreenGui` `SKXFlyGui` (в `gethui()`/`CoreGui`/`PlayerGui`), не WindUI; панель в стиле Universal Fly Gui V3: `UP`/`DOWN`, `+`/`−` (множитель 1–50), `FLY`, свернуть/закрыть, drag. Полёт — механика V3: `PlatformStand = true`, все состояния `Humanoid` выключены, `Animate.Disabled = true`, треки анимаций на паузе, `BodyGyro` + `BodyVelocity` на `Torso` (R6) / `UpperTorso` (R15), каждый `Heartbeat` — `Character:TranslateBy(Humanoid.MoveDirection)` × множитель (tpwalk), `BodyGyro.CFrame` по камере; `UP`/`DOWN` — сдвиг `RootPart` по Y на 30 студ/с, пока кнопка зажата. При выключении состояния/анимации/`PlatformStand` восстанавливаются; при респавне риг пересоздаётся. WalkSpeed/JumpPower в UI вкладки «Движение» (тумблеры + слайдеры), применяются каждый кадр (`RenderStepped` + `Heartbeat`). Подтверждено в Xeno: `[VERIFIED: 2026-12-28, Xeno]` (этап 3, ревизия 2, подтверждён пользователем общей формулировкой).

## Auto Farm (этап 4, `src/44_farm.lua`) — `[UNVERIFIED]` в Xeno

- **Выбор квеста**: `ReplicatedStorage.Quests` (`require`), все 51 квест / 118 стадий; стадия подходит при `LevelReq <= Level`; исключены только `BartiloQuest`, `CitizenQuest` (`MarineQuest` доступен). Берётся максимальный `LevelReq`; среди равных — приоритет квесту, чьи мобы уже есть в `workspace.Enemies` (реально заспавнены рядом: `Trainee` на Marine Starter, `Bandit` на Pirate Starter), затем с точками в `_WorldOrigin.EnemySpawns`. Прогресс убийств считается локально по `Kills[Task.Mob]`, имя моба сопоставляется с `Task` по префиксу + границе слова (`The ` нормализуется).
- **Цикл**: при смене квеста — твин к точке спавна (`EnemySpawns`) и к найденному NPC в `workspace.NPCs` (имя содержит `quest`/`giver` или имя моба), `AbandonQuest`, затем `StartQuest(quest, stage)`; после выполнения всех `Task` — повторный `StartQuest` и сброс счётчиков. Поиск моба в `workspace.Enemies`; если мобов нет — твин к точке спавна; если 15 с нет убийств — повторный `StartQuest`.
- **Подлёт/удержание**: `BodyVelocity` (`SKX_FarmFloat`, Velocity=0, MaxForce=1e9) + `TweenService` (скорость 100–500, дефолт 280, шаг 10); над мобом `root.CFrame = CFrame.new(mobPos + (0, hover, 0)) * CFrame.Angles(-pi/2, 0, 0)` (высота 0–15, дефолт 5); атака `SKX.Combat.PickTool()` + `SKX.Combat.AttackTool(tool, hum)` каждые ~0.15 с. С этапа 8 `AttackTool` дополнительно кликает `VirtualUser` в центре вьюпорта (см. «Боевые примитивы») — `[UNVERIFIED]`.
- **Авто-статы**: `CommF_ AddPoint(stat, points)` раз в секунду; список статов `Melee`, `Defense`, `Sword`, `Gun`, `Demon Fruit` — папки `player.Data.Stats` подтверждены дампом `SKX_diag_farm.txt` (`[VERIFIED: 2026-12-28, Xeno]`: `Demon Fruit`, `Defense`, `Melee`, `Gun`, `Sword`), принимает ли `AddPoint` ключ `Demon Fruit` — `[UNVERIFIED]`. С этапа 9 (`v1.2`): `SkxFarm.Invoke(command, ...)` кладёт команду в `CommF_:InvokeServer(command, ...)` (раньше команда уходила только в лог — из-за этого авто-статы, `StartQuest`, `BuyHaki`, `SetTeam` не работали); `ValueNode` ищет `Points`/`Level`/`Beli` в `Data` → `PlayerStats` → `leaderstats` → `player.<name>` → атрибут `player:GetAttribute(name)`; алиасы стата для `Demon Fruit` (`Devil Fruit`/`Blox Fruit`/`Fruit`); `StatsBusyAt` watchdog 6 с, повтор через 2 с; `StatsLastCall`/`StatsLastReply` в статусе и дампе (`points node:`, `auto stats:`) — `[UNVERIFIED]` в Xeno.
- **Авто-абилки**: `CommF_ BuyHaki` для `Geppo` (10k), `Buso` (25k), `Soru` (100k), проверка списания `Beli`, повтор через 20 с; `Ken` не покупается.
- **Авто-команда**: клик по `PlayerGui.Main.ChooseTeam.Container.<Team>.Frame.ViewportFrame.TextButton` через `getconnections`, фолбэк `CommF_ SetTeam`; условие `player.Neutral ~= false`.
- **Авто-коды**: 17 2x EXP кодов через `Remotes.Redeem:InvokeServer(code)`, один раз за сессию с уровня 20, стат-ресетные коды не отправляются. С этапа 9 (`v1.2`): dropdown выбора (`CodesChoice` = `"ALL"` или конкретный код; `CodesCandidates`/`CodesValues`), ручная кнопка «Ввести выбранный код» (`RedeemSelected` → `RedeemCodes`, для конкретного кода — принудительная повторная отправка), авто-режим вводит только неотправленные коды выбранного набора; статус «Выбор: ...» — `[UNVERIFIED]` в Xeno.
- **Пометка «РЯДОМ» (этап 9, `v1.2`)**: в режиме «Мобы» `UpdateNearbyMarkers()` каждые 0.25 с ставит `Drawing.new("Text")` (`L("farm_nearby_mark")`) над живыми мобами с именем текущей цели в радиусе 150 студов (`FARM_NEARBY_RADIUS`), проекция `Camera:WorldToViewportPoint(root.Position + (0,3,0))`; тумблер `NearbyMarks` (по умолчанию вкл), очистка при смене режима/моба, выключении Auto/тумблера и выгрузке — `[UNVERIFIED]` в Xeno.
- **`QuestUpdate`**: `Remotes.QuestUpdate.OnClientEvent` только логируется (консоль + дамп) — нужно подтвердить, приходит ли событие при `StartQuest`/прогрессе.
- **Первый тест (ревизия 1)**: `workspace.Enemies` на Marine Starter — 7 `Trainee` (hp=100); `workspace.NPCs` — 6 стартовых NPC (`Marine Leader`, `Marines Boat Dealer` ×2, `Blox Fruit Dealer`, `Pirate Recruiter`, `Sword Dealer`); `HUDRoot` пуст; `PlayerGui.Main.Quest` отсутствует. Фарм ошибочно выбрал `BanditQuest1` и начал твин через всю карту (~4000 студов) к спавну бандитов — исправлено в ревизии 2.
- **Режим «Мобы» (этап 8, `src/44_farm.lua`)** — `[UNVERIFIED]` в Xeno: `State.Mode` = `"Quests"` (по умолчанию) | `"Mobs"`, `State.MobChoice` = `"Auto"` | базовое имя моба. Имена спавнов `"<Mob> [Lv. N]"` (+ `" [Boss]"`) разбираются `ParseSpawnName` (`[VERIFIED: 2026-12-28, Xeno]` — формат из дампа `SKX_diag_farm.txt`); `MobList` агрегирует `_WorldOrigin.EnemySpawns` в `{Name, Level, Boss, Count}` (кэш 5 с); `PickMobAuto(level)` выбирает живого не-босса с `Level <= level + 5` (высший уровень, затем ближайший), иначе спавн не-босса с тем же порогом (иначе ближайший спавн); `ScanMobEnemies`/`NearestMobSpawn` работают по `workspace.Enemies`/`EnemySpawns`; `TickMobs` при живом мобе вызывает `KillMob(nil, info)` с псевдо-задачей `{Mob = targetName, Count = 0}` (счётчик `State.Killed`, ключи `State.Kills[mobName]`), иначе `MoveTo` к ближайшему спавну (статусы `farm_st_to_spawn`/`farm_st_wait_mobs`/`farm_st_no_spawn`/`farm_st_mob_auto`); квест-ремоуты не вызываются.
- **Дамп `SKX_diag_farm.txt`**: игрок/`Data.Stats`/персонаж/оружие, выбранный квест/счётчики/статус, `mode`/`mob choice`/`target mob`/`killed`, `mob list` (до 80) и `auto mob pick`, `workspace.Enemies` (до 10), все `EnemySpawns` (до 260) + уникальные имена, `workspace.NPCs` и `_WorldOrigin.Locations`, `PlayerGui.HUDRoot`, quest-подобные объекты `PlayerGui`, последние 14 вызовов `CommF_`/`Redeem`, последние 8 событий `QuestUpdate`. С этапа 9 (`v1.2`) добавлены: `points node: <FullName|MISSING>`, строка `auto stats: <вкл> | stat: ... | added: ... | last: <вызов> -> <ответ>`, строка `nearby marks: ... | nearby count: ... | radius: 150 | auto codes choice: ...`.

## Фрукты (этап 5, `src/46_fruits.lua`) — `[UNVERIFIED]` в Xeno

- **Сток/покупка**: `CommF_ GetFruits` (список `{Name, Price, OnSale}`), `PurchaseRawFruit <name>` — из референса `universal-kaitun-lite`, в игре не подтверждено.
- **Склад**: `getInventoryFruits` (список фруктов на складе), `LoadFruit <name>`, `StoreFruit <Base-Base> <tool?>` — аргументы и формат ответа `[UNVERIFIED]` (в референсе второй аргумент — догадка).
- **Поедание**: фруктовый инструмент (`ToolTip == "Blox Fruit"`?) с `EatRemote` (`InvokeServer`/`FireServer`) — `[UNVERIFIED]`; текущий съеденный фрукт — `player.Data.DevilFruit.Value` (существует по дампу этапа 1, формат значения не проверен).
- **Данные**: 42 имени + цены Beli из `universal-kaitun-lite/data/fruits.json` (Update 31, `FRUIT_NAMES`/`FRUIT_PRICES`); сопоставление внутренних имён `X-X`/`X Fruit` с отображаемыми (`Fruits.Matches`).
- **Дамп `SKX_diag_fruits.txt`**: Beli, `DevilFruit`, настройки/цели, инструменты-фрукты в руках (имя, `ToolTip`, `WeaponType`, дети), фрукты на земле в `workspace` (имя, родитель, позиция), сырые ответы `GetFruits`/`getInventoryFruits`, последние действия.

## Движение и утилиты

- **Tween (Q)**: `RunService.PostSimulation` + `Humanoid.PlatformStand = true` + запись `RootPart.CFrame`
  с нулл-велосити; альтернатива (K) — `TweenService:Create(root, TweenInfo.new(dist / speed), { CFrame = cf })` + `BodyVelocity`. `[UNVERIFIED]`
- **Anti-AFK (K)**: `player.Idled` → `VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new())`. `[UNVERIFIED]`
- **FPS/рендер (K)**: `RunService:Set3dRenderingEnabled(false)`, `setfpscap(n)`, `settings().Rendering.QualityLevel = Enum.QualityLevel.Level01`, `Lighting.GlobalShadows = false`. `[UNVERIFIED]`
- **Rejoin (K)**: `TeleportService:Teleport(game.PlaceId, player)` после `ErrorPrompt` или вручную. `[UNVERIFIED]`
- **Выбор команды (K)**: `getconnections(ChooseTeam.Container[<Team>].Frame.ViewportFrame.TextButton.MouseButton1Click)`. В этапе 4 используется с фолбэком `CommF_ SetTeam`. `[UNVERIFIED]` (в реализации этапа 4).

## ESP, телепорты и утилиты (этап 6, `src/48_esp.lua`, `49_teleports.lua`, `50_utility.lua`) — `[UNVERIFIED]` в Xeno

- **Teleports (источники)**: `workspace._WorldOrigin.Locations` (24 Part, дубликаты имён: `Skylands` ×3, `Desert` ×2, `Observatory` ×2 — подписи `#2`/`#3` сортируются по позиции X→Z→Y), `workspace.NPCs` (6 на старте: `Marine Leader`, `Marines Boat Dealer` ×2, `Blox Fruit Dealer`, `Pirate Recruiter`, `Sword Dealer`), `workspace._WorldOrigin.EnemySpawns` (153 Part, имена `<Mob> [Lv. N]`, есть `[Boss]`), группировка по имени + средняя позиция. Пути/имена — `[VERIFIED: 2026-12-28, Xeno]` (дамп `SKX_diag_farm.txt`).
- **Teleports (поведение)** — `[UNVERIFIED]`: мгновенный `root.CFrame = target + (0,4,0)`; tween `TweenService:Create(root, TweenInfo.new(dist/280, Linear), { CFrame = target })` + `BodyVelocity` (`SKX_TP_FLOAT`, MaxForce 1e9) для удержания; квест-гивер — `env.SKX.Farm.PickQuest(level)` → `env.SKX.Farm.FindQuestGiver(entry)` (ищет NPC с `quest`/`giver` в имени или с именем моба из квеста), фолбэк в телепортах — `leader`/`recruiter` + префикс квеста (`MarineQuest` → `marine`), минус `dealer`/`boat`.
- **ESP** — `[UNVERIFIED]`: `Drawing` есть в Xeno v1.4.0 (`[VERIFIED: 2026-12-28, Xeno]`, дамп `SKX_diag_executor.txt`), но свойства `Drawing.new("Text")` (`Center`, `Outline`, `OutlineColor`, `Size`) и `Camera:WorldToViewportPoint` в Xeno не проверялись; источники меток — `workspace.Enemies` (Humanoid.Health > 0), `Players:GetPlayers()` (кроме LP), фрукты на земле через `env.SKX.Fruits.GroundTools()` (`ToolTip == "Blox Fruit"`).
- **ESP боксы/трейлы (этап 8, `src/48_esp.lua`)** — `[UNVERIFIED]` в Xeno: тумблеры `EspState.Boxes`/`EspState.Tracers` (UI: `Icon="square"`/`"move-up-right"`); `Drawing.new("Square")` (`Color`, `Thickness=2`, `Filled=false`, `Transparency=1`, `Visible`) по 8 углам `Model:GetBoundingBox()` → `cf:PointToWorldSpace` → `Camera:WorldToViewportPoint` (`EspProjectBox`; фолбэк `Vector2(sp.X-30, sp.Y-45)`/`Vector2(60,80)`; при цели за камерой скрывается); `Drawing.new("Line")` (`From = Vector2(vp.X*0.5, tp.Y)` низ-центр экрана, `To = target screen pos`); удаление `:Remove()` с фолбэком `:Destroy()`.
- **Anti-AFK / Anti-Fall** — `[UNVERIFIED]`: `LP.Idled` → `VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new())`; Anti-Fall следит за `Humanoid.FloorMaterial` / `Humanoid:GetState() == Swimming` и `root.AssemblyLinearVelocity.Y`. С этапа 9 (`v1.2`): не трогает при HP < 35% (`MOVE_ANTIFALL_MIN_HP_FRAC = 0.35`), при `Farm.State.Auto` или наличии `SKX_FarmFloat` на `HumanoidRootPart`; сохраняет точку только на земле/в воде при `|vel.Y| < 80`; возвращает на сохранённый `CFrame` без `+3`, и только если персонаж ниже сохранённой точки (не вверх). В `KillMob` высота зависания якорится на Y моба (подъём не более 10 студов от якоря), чтобы не лететь за подброшенным мобом. Закрытие окна WindUI (крестик → подтверждение) вызывает `Window:OnDestroy` → `env.SKXUnload()` (полная выгрузка; скрытие по клавише меню — только `Close()`, без выгрузки).
- **FPS Boost / Rejoin / Menu key** — `[UNVERIFIED]`: `settings().Rendering.QualityLevel = Enum.QualityLevel.Level01` (прежнее значение сохраняется и возвращается), `Lighting.GlobalShadows = false`, `setfpscap(n)` (30–360, при выкл — 60), `TeleportService:Teleport(game.PlaceId, LP)`, WindUI `Keybind.Value` опрашивается раз в 0.5 с → `Enum.KeyCode[name]` → `Window:SetToggleKey(keyCode)` (мышиные кнопки отклоняются).
- **Фарм-дополнения** — `[UNVERIFIED]`: Fast Attack (авто-атака 0.1 с вместо 0.4 с, удар в `KillMob` каждые 0.05 с вместо 0.15 с), Bring Mobs (`CFrame` одноимённых мобов в радиусе 250 студов к цели, `sethiddenproperty(LP, "SimulationRadius", math.huge)`), выбор оружия `Auto`/`Melee`/`Sword`/`Blox Fruit`/`Gun` по `WeaponType`/`ToolTip`.

## Коды и данные

Данные-фолбэки (этап 4 использует только 17 кодов 2x EXP из `codes.json`; остальное — на этапе 5, пометка `[UNVERIFIED]`, источник в NOTICE):
- `codes.json` — `exp2x` (18 кодов), `statReset` (не трогать), `joke`, `disputed`; `redeemAtLevel = 20`, `burnInSeas = {1,2}`.
- `fruits.json` — 42 фрукта: `{ name, type, rarity, beli, robux, internal }`.
- `quests.json` — по морям, но устарел (см. references.md).
- `abilities.json`, `gates.json` — см. раздел Remote-вызовы.

## Что ещё нужно подтвердить (после этапа 1)

1. Модель заспавненного моба в `workspace.Enemies` (сейчас папка пустая в стартовой зоне): путь к `Humanoid`/`HumanoidRootPart`, имя, здоровье, владелец сети. Дамп `SKX_diag_farm.txt` выгружает мобов/спавны после запуска фарма.
2. Где в современном UI хранится активный квест (вместо отсутствующего `PlayerGui.Main.Quest`) — `HUDRoot` в дампе фарма пуст; проверить `PlayerGui.Main.TopHUDList`/`BottomHUDList`/`HUDTopbarRoot` или `CommF_`/`QuestUpdate`; квест-подобных объектов в `PlayerGui` почти нет (`ClassicDragon`, `AlliesRoot`).
3. Полный список детей `workspace.Map` (13) и `Remotes` (114, в дампе только первые 100) + проверка аргументов `CommF_:InvokeServer` (`StartQuest`, `AbandonQuest`, `AddPoint`, `BuyHaki`, `SetTeam`, `GetFruits`, `TravelDressrosa` и т.д.); в этапе 4 ответы вызовов пишутся в лог и `SKX_diag_farm.txt`.
4. Рабочая альтернатива `Modules.Net` (напрямую `require` падает) — нужна для Hitter/RegisterAttack/RegisterHit, если понадобится fast attack.
5. `player.Data.Stats` — папки `Demon Fruit`, `Defense`, `Melee`, `Gun`, `Sword` подтверждены (`[VERIFIED: 2026-12-28, Xeno]`, дамп фарма); значения внутри папок и приём `AddPoint("Demon Fruit", n)` ещё нет. `player.Data.Stars`/`FruitShards` — не выгружались.
6. Точки появления фруктов (`workspace.Fruit1`, `_WorldOrigin.FruitSpawns`) и структура `FruitShopAndDealer` для Fruit Sniper.
7. `_WorldOrigin.Locations`, `workspace.NPCs`, `_WorldOrigin.EnemySpawns` подтверждены дампом фарма (`[VERIFIED: 2026-12-28, Xeno]`); `PlayerSpawns`/`BoatSpawns` и поведение телепортов/tween в Xeno ещё не проверялись (этап 6).
8. Поведение `Window:Destroy()` при повторном запуске (два окна / старый экземпляр).
