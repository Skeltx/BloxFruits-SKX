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
| `AddPoint`, `<stat>`, `<n>` | вложить очки в стат (`Melee`, `Defense`, `Sword`, `Gun`, `Demon Fruit`?) | `[UNVERIFIED]` (K) |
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
- **Оружие (Q)**: `tool:GetAttribute("WeaponType")` ∈ `"Melee"`, `"Sword"`, `"Blox Fruit"`, `"Gun"`; фолбэк — `ToolTip`. `[UNVERIFIED]`
- **Bring mobs (Q)**: для мобов с `isnetworkowner(root)` лерпить `HumanoidRootPart.CFrame` к точке притяжения
  в `RunService.Heartbeat`; в K — `mr.CFrame = target.CFrame` + `sethiddenproperty(player, "SimulationRadius", math.huge)`. `[UNVERIFIED]`
- **Удержание у моба (K)**: `root.CFrame = mr.CFrame * CFrame.new(0, HoverHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0)`. `[UNVERIFIED]`
- **Реализация этапа 3 (`src/45_combat.lua`)**: сканирование `workspace.Enemies` (модель с `Humanoid` `Health > 0` и `HumanoidRootPart`/`PrimaryPart`), `CFrame.lookAt` к цели, `Humanoid:EquipTool(tool)` + `Tool:Activate()`. Hitter/`Modules.Net` не используется. Статус в игре — `[UNVERIFIED]`.
- **Реализация этапа 3, ревизия 2 (`src/40_movement.lua`, `src/42_flygui.lua`)**: Fly GUI — собственный `ScreenGui` `SKXFlyGui` (в `gethui()`/`CoreGui`/`PlayerGui`), не WindUI; панель в стиле Universal Fly Gui V3: `UP`/`DOWN`, `+`/`−` (множитель 1–50), `FLY`, свернуть/закрыть, drag. Полёт — механика V3: `PlatformStand = true`, все состояния `Humanoid` выключены, `Animate.Disabled = true`, треки анимаций на паузе, `BodyGyro` + `BodyVelocity` на `Torso` (R6) / `UpperTorso` (R15), каждый `Heartbeat` — `Character:TranslateBy(Humanoid.MoveDirection)` × множитель (tpwalk), `BodyGyro.CFrame` по камере; `UP`/`DOWN` — сдвиг `RootPart` по Y на 30 студ/с, пока кнопка зажата. При выключении состояния/анимации/`PlatformStand` восстанавливаются; при респавне риг пересоздаётся. WalkSpeed/JumpPower в UI вкладки «Движение» (тумблеры + слайдеры), применяются каждый кадр (`RenderStepped` + `Heartbeat`). Всё это — `[UNVERIFIED]` до проверки в Xeno.
## Движение и утилиты

- **Tween (Q)**: `RunService.PostSimulation` + `Humanoid.PlatformStand = true` + запись `RootPart.CFrame`
  с нулл-велосити; альтернатива (K) — `TweenService:Create(root, TweenInfo.new(dist / speed), { CFrame = cf })` + `BodyVelocity`. `[UNVERIFIED]`
- **Anti-AFK (K)**: `player.Idled` → `VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new())`. `[UNVERIFIED]`
- **FPS/рендер (K)**: `RunService:Set3dRenderingEnabled(false)`, `setfpscap(n)`, `settings().Rendering.QualityLevel = Enum.QualityLevel.Level01`, `Lighting.GlobalShadows = false`. `[UNVERIFIED]`
- **Rejoin (K)**: `TeleportService:Teleport(game.PlaceId, player)` после `ErrorPrompt` или вручную. `[UNVERIFIED]`
- **Выбор команды (K)**: `getconnections(ChooseTeam.Container[<Team>].Frame.ViewportFrame.TextButton.MouseButton1Click)`. `[UNVERIFIED]`

## Коды и данные

Данные-фолбэки (будем бандлить на этапе 4–5, пометка `[UNVERIFIED]`, источник в NOTICE):
- `codes.json` — `exp2x` (18 кодов), `statReset` (не трогать), `joke`, `disputed`; `redeemAtLevel = 20`, `burnInSeas = {1,2}`.
- `fruits.json` — 42 фрукта: `{ name, type, rarity, beli, robux, internal }`.
- `quests.json` — по морям, но устарел (см. references.md).
- `abilities.json`, `gates.json` — см. раздел Remote-вызовы.

## Что ещё нужно подтвердить (после этапа 1)

1. Модель заспавненного моба в `workspace.Enemies` (сейчас папка пустая в стартовой зоне): путь к `Humanoid`/`HumanoidRootPart`, имя, здоровье, владелец сети.
2. Где в современном UI хранится активный квест (вместо отсутствующего `PlayerGui.Main.Quest`) — `HUDRoot`/`HUDTopbarRoot`/`BottomHUDList`/`TopHUDList` или через `CommF_`/`QuestUpdate`.
3. Полный список детей `workspace.Map` (13) и `Remotes` (114, в дампе только первые 100) + проверка аргументов `CommF_:InvokeServer` (`StartQuest`, `AddPoint`, `BuyHaki`, `GetFruits`, `TravelDressrosa` и т.д.).
4. Рабочая альтернатива `Modules.Net` (напрямую `require` падает) — нужна для Hitter/RegisterAttack/RegisterHit, если понадобится fast attack.
5. `player.Data.Stats` (папка — выгрузить дочерние значения) и `player.Data.Stars`/`FruitShards`.
6. Точки появления фруктов (`workspace.Fruit1`, `_WorldOrigin.FruitSpawns`) и структура `FruitShopAndDealer` для Fruit Sniper.
7. `Workspace._WorldOrigin.Locations`, `PlayerSpawns`, `BoatSpawns` для телепортов.
8. Поведение `Window:Destroy()` при повторном запуске (два окна / старый экземпляр).
