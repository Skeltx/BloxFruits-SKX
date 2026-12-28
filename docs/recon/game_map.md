# Карта внутренностей Blox Fruits (SKX)

Статусы:
- `[UNVERIFIED]` — взято из референсов/догадок, в игре через Xeno не подтверждено.
- `[VERIFIED: YYYY-MM-DD, Xeno]` — подтверждено в игре (пользователем или по дампу из Xeno).

Источники: `universal-kaitun-lite` (K), `mrqwenzy/BloxFruits` (Q), `koli0463/kaitun-level` (L).
Полные ссылки и цитаты — в `docs/recon/references.md`.

## PlaceId (моря)

| Море | PlaceId | Статус |
|---|---|---|
| Sea 1 | `2753915549` | `[UNVERIFIED]` (общеизвестно, K) |
| Sea 2 | `4442272183` | `[UNVERIFIED]` (K) |
| Sea 3 | `7449423635` | `[UNVERIFIED]` (K) |

## Сервисы и папки

| Путь | Назначение | Статус |
|---|---|---|
| `ReplicatedStorage.Remotes.CommF_` | главный remote (`InvokeServer`) | `[UNVERIFIED]` (K) |
| `ReplicatedStorage.Remotes.Redeem` | активация промокодов | `[UNVERIFIED]` (K) |
| `ReplicatedStorage.Modules.Net` → `RE/RegisterAttack`, `RE/RegisterHit` | регистрация атаки/хита (Hitter) | `[UNVERIFIED]` (Q) |
| `ReplicatedStorage.Quests` | модуль с таблицей квестов (require) | `[UNVERIFIED]` (Q) |
| `workspace.Enemies` | модели мобов (Humanoid + HumanoidRootPart), имя вида `Bandit [Lv. 5]` | `[UNVERIFIED]` (K, Q) |
| `workspace.NPCs` | NPC (квест-гиверы и пр.) | `[UNVERIFIED]` (K) |
| `workspace._WorldOrigin.EnemySpawns` | точки спавна мобов (имя содержит имя моба) | `[UNVERIFIED]` (Q) |
| `workspace.Map` | карта (Raycast include) | `[UNVERIFIED]` (Q) |
| `player.Data` | `Level`, `Points`, `Beli`, `Fragments`, `DevilFruit` (NumberValue/StringValue) | `[UNVERIFIED]` (K) |
| `player.Neutral` | false, когда команда выбрана | `[UNVERIFIED]` (K) |
| `PlayerGui.Main.Quest` | активный квест; `.Visible`, `.Container.QuestTitle.Title.Text` | `[UNVERIFIED]` (K) |
| `PlayerGui.Main.ChooseTeam` | выбор команды при старте | `[UNVERIFIED]` (K) |
| `player.Backpack` / `player.Character` |tools: оружие (`WeaponType`/`ToolTip`), фрукты (`ToolTip == "Blox Fruit"`) | `[UNVERIFIED]` (K, Q) |

### `ReplicatedStorage.Quests` (формат по Q)

```
Quests = {
    JungleQuest = {             -- ключ квеста (PascalCase)
        [1] = {                 -- стадия (StageNum)
            LevelReq = 1,
            Task = { Monkey = 8 },   -- [MobName] = count; у боссов одна задача с count = 1
            ...
        },
        ...
    },
    ...
}
```

- Выбор лучшей стадии: максимальный `LevelReq <= Level`, босс-стадии (одна задача, count=1) пропускаем.
- Точные поля стадий (названия, координаты) — **не подтверждены**; этап 1 (диагностика) должен
  дампить `Quests` через `require` и структуру `workspace.NPCs` / `_WorldOrigin.EnemySpawns`.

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

## Что нужно подтвердить в первую очередь (этап 1, дампы из Xeno)

1. `ReplicatedStorage.Remotes` и `CommF_` существуют; список детей `Remotes`.
2. `ReplicatedStorage.Quests` читается через `require`; дамп структуры и 2–3 примеров стадий.
3. `workspace.Enemies`, `workspace.NPCs`, `workspace._WorldOrigin.EnemySpawns`, `workspace.Map`.
4. `player.Data` (список значений и их `.Value`) и `PlayerGui.Main.Quest`.
5. `ReplicatedStorage.Modules.Net` и наличие `RE/RegisterAttack`, `RE/RegisterHit`.
6. Доступные функции экзекьютора в Xeno: `Drawing`, `getconnections`, `sethiddenproperty`, `setfpscap`, `gethui`, `hookmetamethod`, `request`, `writefile`.
