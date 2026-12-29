# Референсы и окружение (разведка 2026-12-28)

Собрано агентом до этапа 0. Здесь — что за репозитории дал пользователь, что из них
полезно, какие свежие репозитории найдены и какие факты из них извлечены. Сами
скрипты-референсы **не исполнялись**, только читались исходники через GitHub API /
raw / zip.

## 1. Восемь репозиториев от пользователя

| Репозиторий | Дата пуша | Что внутри | Вердикт |
|---|---|---|---|
| `MUXHUB169/BloxFruits-Auto-farm` | 2024-05-11 | только `README.md` (63 567 б) — внутри старый `Mu hub` под Update 17 (venyx UI, `_G.Pirate`, `CommF_` и т.п.) | устарел, не используем |
| `bloxfruitsscript/blox-fruits-cheats-hack` | 2023-05-18 | только README с оффером `barlog.org/bf` | мусор, не исполнять |
| `rbkkvn/bloxfruits1` | 2021-01-13 | `Main.luu` (94 471 б) — монолит 2021 года | устарел |
| `SwiSwitch/Maruhub` | 2022-11-28 | `Loader_/script.lua` (562 839 б) — старый Maru Hub | устарел |
| `ssarxz/Blox-Fruits` | 2024-12-27 | README с релизным zip-оффером («Trade Scam» и пр.) | мусор, не исполнять |
| `BananaCat-Hub/BananaCatHub` | 2026-04-11 | 26 файлов: «Blox fruits OP main», «universal gui» (145 КБ) и др. — сборная старых хабов | не основной источник; актуальные обёртки вокруг него см. `koli0463/kaitun-level` |
| `ShutUpRimuru/BloxFruitsAimBot` | 2025-06-27 | `Main.lua` + `modules/{Core,Utils,GUI,AimBot,ESP,Soru}.lua`; GUI на LinoriaLib, aimbot через hook `mouse.__index` / `FindPartOnRayWithIgnoreList` / `FireServer`, `workspace.Enemies` | только концепт; aimbot в v1 не входит |
| `headshot-config/Mukuro-Hub` | 2023-12-30 | только README с оффером `dlgram.com` | мусор, не исполнять |

Итог: из присланных 8 репо актуального кода нет. Механику Blox Fruits 2026 (Update 31)
брали из свежих репозиториев ниже.

## 2. Свежие репозитории (найдены поиском GitHub, декабрь 2026)

### `Windows10DataCenter/universal-kaitun-lite` (обновлён 2026-12-27, ~31 КБ)
Модульный автофарм: `src/10_core.lua`, `20_safety_move.lua`, `30_tasks.lua`,
`40_fruits.lua`, `50_farm.lua`, `90_main.lua`, данные `data/{codes,fruits,quests,abilities,gates}.json`.

- `CommF_` = `ReplicatedStorage.Remotes.CommF_`; вызовы через `:InvokeServer(...)`:
  `StartQuest` (имя квеста, lvl), `AbandonQuest`, `AddPoint` (стат, кол-во),
  `SetTeam` (Pirates/Marines), `BuyHaki` (Geppo/Buso/Soru), `KenTalk`/`Buy`,
  `GetFruits`, `PurchaseRawFruit` (имя), `getInventoryFruits`, `LoadFruit` (имя),
  `StoreFruit` (имя-имя, tool?), `TravelDressrosa`, `TravelZou`.
  (В коде авторов помечены как «confirmed from Xenon», у нас — `[UNVERIFIED]` до проверки в Xeno.)
- `ReplicatedStorage.Remotes.Redeem:InvokeServer(code)` — активация кодов.
- `player.Data.Level/Points/Beli/Fragments/DevilFruit` (`.Value`), `player.Neutral` (команда).
- Квест-статус: `player.PlayerGui.Main.Quest.Visible`, заголовок
  `PlayerGui.Main.Quest.Container.QuestTitle.Title.Text` — искать `q.title`.
- Мобы: `workspace.Enemies` (модели с `Humanoid` и `HumanoidRootPart`), имя вида
  `"Bandit [Lv. 5]"`; телепорт к мобу — `HumanoidRootPart.CFrame = mr.CFrame * CFrame.new(0, 6, 0)`,
  атака — `tool:Activate()` + `VirtualUser:Button1Down/Up`.
- Выбор команды: клик по `PlayerGui.Main.ChooseTeam.Container.<Pirates|Marines>.Frame.ViewportFrame.TextButton`
  через `getconnections(btn.MouseButton1Click)`, фолбэк `CommF_:SetTeam`.
- Fruit tool: `Tool.ToolTip == "Blox Fruit"`, внутри ищут `EatRemote` (**не подтверждено**).
- `Data.DevilFruit.Value` — текущий съеденный фрукт.
- Коды: `Remotes.Redeem`, стат-ресетные коды (`KITT_RESET`, `SUB2GAMERROBOT_RESET1`,
  `Sub2UncleKizaru`) не трогать; `burnInSeas = {1,2}`, `redeemAtLevel = 20`.
- Абилки: Geppo 10k, Buso 25k, Soru 100k, Ken (Instinct V1) 750k при lvl 300+
  (кено покупать только после ручного завершения Saber puzzle — в v1 можно не автоматизировать).
- Гейты морей: Sea 1→2 при lvl 700 (`TravelDressrosa`), Sea 2→3 при lvl 1500 (`TravelZou`) —
  в референсе только уведомление, без авто-прохождения.
- `RunService:Set3dRenderingEnabled(false)` — «чёрный экран» для производительности; `setfpscap`; `settings().Rendering.QualityLevel = Level01`.
- `player.Idled` → `VirtualUser:CaptureController(); ClickButton2(Vector2.new())` — anti-AFK.
- `workspace.NPCs` — фолбэк поиска квест-гивера рядом с координатой (Sea 1 переделан в Update 30).
- Данные квестов в `data/quests.json` — **устарели**: «Xenon (about 2 years old), NOT re-verified
  against Update 31»; Sea 1 — stale, Sea 2 до ~1449 lvl, Sea 3 до ~1899 lvl. Поэтому в SKX
  основной источник — модуль `ReplicatedStorage.Quests` в рантайме (см. mrqwenzy), JSON — фолбэк.

### `mrqwenzy/BloxFruits` (обновлён 2026-12-25, ~97 КБ)
`Main/Loader.lua` (Linoria), `Main/Functions/{Aimbot,BringMobs,GetClosestLivingMob,GetClosestMobs,GetLevelQuest}.lua`,
`Main/Modules/{Hitter,CharacterTween}.lua`.

- `ReplicatedStorage.Modules.Net`: `RE/RegisterAttack` (FireServer(0.4)), `RE/RegisterHit`
  (FireServer(part, hitData, nil, token)); `hitData` — массив `{Model, Part}`.
  Атака через Hitter (`RegisterAttack:FireServer(0.4)` → wait → `RegisterHit:FireServer(part, data, nil, token)`).
- `CharacterTween`: движение через `RunService.PostSimulation` (пишет `RootPart.CFrame` каждый кадр,
  `Humanoid.PlatformStand = true`, нуллит `AssemblyLinearVelocity/AngularVelocity`).
- `ReplicatedStorage.Quests` — модуль с таблицей квестов: ключ → массив стадий
  (`LevelReq`, `Task = { [MobName] = count }`); босс-стадии — одна задача с count=1.
  `require(ReplicatedStorage:WaitForChild("Quests"))` работает на клиенте.
- Враги: `workspace.Enemies`; спавны мобов: `workspace._WorldOrigin.EnemySpawns` (дети с именами мобов,
  позиция: BasePart.Position / Model:GetPivot() / Attachment.WorldPosition).
- Оружие: `Tool:GetAttribute("WeaponType")` ∈ `"Melee"`, `"Sword"`, `"Blox Fruit"`, `"Gun"`.
- `isnetworkowner(part)` — проверка перед перетаскиванием мобов (BringMobs через Heartbeat-lerp).
- `workspace.ChristmasGiftBoxes` — событие «XMas 2026» (в v1 не берём).

### `koli0463/kaitun-level` (обновлён 2026-12-26, ~225 КБ)
Обёртка над Banana Cat Hub V2; полезны `README.md`, `flags_manifest.md`, `KAITUN_CONSTITUTION.md`:
- Подтверждённые имена предметов/флагов: `Library Key`, `Hidden Key`, `Flower 1/2/3`,
  `God's Chalice`, `Sweet Chalice`, `Fist of Darkness`, `Fire Essence`.
- Упомянуты `ItemReplicationService`, `ItemConfig.Data.Inventory`, `RF/GetCraftPlayerData`,
  `getInventoryWeapons` — как источники данных о предметах (нам пока не нужны).
- Заметка: проверки делались на клиенте «Potassium» / «Xenon»; у нас всё это `[UNVERIFIED]`.

### Прочие просмотренные (не используем)
- `Bayu121214/BayzHub-BloxFruits` — инфо-GUI без автоматизации (WindUI-подобный свой UI).
- `FogoSupremo/Blox-Fruits`, `vanductrieu2705-prog/Gonzalo-Script` — старые монолиты.

## 3. WindUI 1.6.53

- Документация: https://footagesus.github.io/WindUI-Docs (исходники `.mdx`:
  `github.com/Footagesus/WindUI-Docs`, `content/docs/*.mdx`).
- Загрузка: `WindUI = loadstring(game:HttpGet(".../lib/WindUI.lua"))()`.
- Создание окна: `WindUI:CreateWindow({ Title, Author, Folder, Icon, Theme, Size, MinSize, MaxSize,
  Resizable, Transparent, ToggleKey, HideSearchBar, ... })`.
- Вкладки/секции: `local Tab = Window:Tab({ Title = "...", Icon = "lucide-name" })`,
  `local Section = Tab:Section({ Title = "...", Icon = "...", Box = true, BoxBorder = true, Opened = true })`.
- Элементы секции: `Section:Paragraph({ Title, Desc, Buttons? })`, `Section:Divider()`,
  `Section:Button({ Title, Desc, Icon, Color, Callback })`,
  `Section:Toggle({ Title, Desc, Value, Flag, Callback })`,
  `Section:Slider({ Title, Desc, Step, Value = { Min, Max, Default }, Flag, Callback })`,
  `Section:Dropdown({ Title, Desc, Values, Value, Multi, AllowNone, Flag, Callback })`,
  `Section:Input({ Title, Desc, Value, Placeholder, Flag, Callback })`,
  `Section:Keybind({ Title, Desc, Value = "G", Flag, Callback })`.
- Уведомления: `WindUI:Notify({ Title, Content, Duration, Icon })`.
- Конфиги: `Window.ConfigManager` → `CreateConfig(name)`, `:Register(name, element)` (или `Flag = "..."`),
  `:Save()`, `:Load()`, файлы в `<workspace экзекьютора>/WindUI/<Folder>/config/*.json`.
- Темы: `WindUI:SetTheme(name)`, `WindUI:GetThemes()`, `WindUI:AddTheme({...})`.
- Вендор: `lib/WindUI.lua` (274 413 б) + `lib/icons/Main.lua` (только lucide) + `lib/icons/lucide.lua`
  взяты из `D:\Projects\GitHub\Mine-a-Mountain-2-Script\lib`; URL-ы иконок переписаны на этот репозиторий.
  В шапке файла WindUI указана версия `v1.6.65` (апстрим-версия внутри), в NOTICE — 1.6.53 (релиз, откуда взято).

## 4. Окружение и инструменты

| Что | Где |
|---|---|
| Репо GitHub | `Skeltx/BloxFruits-SKX` (создано 2026-12-28), `gh` залогинен под `Skeltx` (scopes: repo, workflow, gist, read:org) |
| Локальная папка | `D:\Projects\OpenCode\Roblox\BloxFruits_SKX` |
| Xeno | `D:\Xeno-v1.3.65.exe`, данные `C:\Users\bolte\AppData\Local\Xeno\` |
| Куда Xeno пишет `writefile` | `C:\Users\bolte\AppData\Local\Xeno\workspace\` |
| Roblox | `C:\Users\bolte\AppData\Local\Roblox\Versions\*\RobloxPlayerBeta.exe` |
| Luau-тулчейн | `C:\Users\bolte\AppData\Local\Temp\opencode\luau\{luau-compile.exe, luau.exe}` (скачано из `luau-lang/luau` release `luau-windows.zip`, tag 0.751, 2026-12-28) |
| windui-подобный опыт | `D:\Projects\OpenCode\Roblox\MaM\MaM.lua`, `D:\Projects\GitHub\Mine-a-Mountain-2-Script\` (MaM2: `Test/MaM2.lua`, `Start.lua`, `Start_Test.lua`, `Test/tools/build.ps1`) |
| Заметка из MaM2 | инжект Xeno в уже запущенную игру может крашить клиент; рабочий обход — autoexec на загрузке игры; `raw.githubusercontent.com` отстаёт на 5–10 минут → пин SHA через GitHub API + jsDelivr |

## 4.1. Universal Fly Gui V3 (этап 3, ревизия 2)

- **Оригинал**: ScriptBlox `Universal-Script-Universal-Fly-Gui-V3-15837` (raw — `loadstring(game:HttpGet("https://raw.githubusercontent.com/XNEOFF/FlyGuiV3/main/FlyGuiV3.txt"))()`) — «FLY GUI V3» от XNEO, репозиторий `XNEOFF/FlyGuiV3`.
- **Что делает оригинал**:
  - компактная панель 190×57: два ряда кнопок (`UP` / `+` / заголовок `FLY GUI V3`; `DOWN` / `-` / число скорости / `fly`), кнопки `X` и `-` над панелью, `+` для разворота, перетаскивание `Frame.Draggable = true`;
  - `fly` вкл/выкл: отключает все состояния `Humanoid` (`SetStateEnabled(..., false)`), `Animate.Disabled = true`, останавливает играющие анимации (`AdjustSpeed(0)`), `PlatformStand = true` + `ChangeState(Swimming)`; на `Torso` (R6) или `UpperTorso` (R15) вешает `BodyGyro` (`P = 9e4`) и `BodyVelocity`, каждый кадр поворачивает `BodyGyro.CFrame` по камере;
  - движение — «tpwalk»: `speeds` параллельных циклов на `Heartbeat`, каждый кадр `Character:TranslateBy(Humanoid.MoveDirection)`; кнопки `+`/`-` меняют целочисленный множитель `speeds` (минимум 1, сообщение `cannot be less than 1` при попытке уменьшить);
  - `UP`/`DOWN` — пока зажата кнопка, `HumanoidRootPart.CFrame = HumanoidRootPart.CFrame * CFrame.new(0, ±1, 0)` каждый `wait()`;
  - при выключении: удаляет `BodyGyro`/`BodyVelocity`, включает все состояния `Humanoid` и `RunningNoPhysics`, возвращает `PlatformStand = false`, `Animate.Disabled = false`; `CharacterAdded` сбрасывает `PlatformStand`/`Animate`;
  - уведомление `StarterGui:SetCore("SendNotification", ...)` «FLY GUI V3 / BY XNEO» (в хабе не нужно).
- **Как используем**: только идеи и механика; код SKX Hub (`src/40_movement.lua`, `src/42_flygui.lua`) написан самостоятельно. Панель переоформлена в тёмную «стеклянную» карточку 236 px с сохранением набора элементов V3 (UP/DOWN, +/− множитель, FLY, свернуть/закрыть, drag); в заголовке добавлена статус-точка, множитель ограничен 50 для безопасности; `UP/DOWN` двигают персонажа вверх/вниз с фиксированной скоростью 30 студ/с (в оригинале ~1 студ за `wait()`); закрытие панели скрывает её, полёт продолжает работать, повторное открытие — кнопкой «Открыть Fly GUI» на вкладке «Движение».
- **ScriptBlox API** (доступен без VPN из этой среды): `https://scriptblox.com/api/script/search?q=<query>&page=1` возвращает JSON, raw-скрипт — `https://scriptblox.com/raw/<slug>` (нужен `-H "User-Agent: Mozilla/5.0"`).


## 4.2. Auto Farm (этап 4)

- **Референс**: `Windows10DataCenter/universal-kaitun-lite` (`src/50_farm.lua`, `src/30_tasks.lua`, `src/20_safety_move.lua`, `src/10_core.lua`, `data/codes.json`) — только идеи, код `src/44_farm.lua` написан самостоятельно.
- **Что взято как идея**:
  - `StartQuest` вызывается рядом с квестодателем (`tweenTo(npc + (0, 3, 0))`), затем `CommF_:InvokeServer("StartQuest", quest, stage)`; после выполнения квест перезапускается (HUD исчезает → снова `StartQuest`), `AbandonQuest` — только если активен другой квест.
  - Удержание над мобом: `root.CFrame = mr.CFrame * CFrame.new(0, HoverHeight, 0) * CFrame.Angles(math.rad(-90), 0, 0)`; атака `tool:Activate()` + клик `VirtualUser:Button1Down/Up(Vector2.new(1280,672))` каждые ~0.12 с (в SKX — `SKX.Combat.AttackTool`, интервал ~0.15 с; с этапа 8 после `tool:Activate()` добавлен клик `VirtualUser` в центре вьюпорта — `CombatClick`, см. `src/45_combat.lua`).
  - Float/подлёт через `BodyVelocity` + `TweenService`; у референса `bv.P = 1e6` не переносим (в SKX `P` по умолчанию).
  - `AddPoint` (стат, кол-во); комментарий референса к статам: `Melee Defense Sword Gun "Demon Fruit"` (в SKX в списке оба варианта `Blox Fruit` и `Demon Fruit` до подтверждения `Data.Stats`). В референсах вызов идёт как `CommF_:InvokeServer("AddPoint", stat, n)` (`kaitun_src_30_tasks.lua:29-41`, `blox_fruits.lua:3765-3776`) — с этапа 9 `SkxFarm.Invoke` также передаёт команду первым аргументом; до этого она уходила только в лог, из-за чего авто-статы не работали.
  - `BuyHaki` (`Geppo`/`Buso`/`Soru`), `SetTeam` (фолбэк выбора команды), `Redeem` для кодов 2x EXP с уровня 20 (стат-ресетные коды не трогаем); с этапа 9 можно выбрать один код из dropdown (`CodesChoice`) или ввести выбранный код кнопкой (`RedeemSelected`) — `Remotes.Redeem:InvokeServer(code)`.
  - `BringMobs` через `sethiddenproperty(player, "SimulationRadius", math.huge)` — в этапе 4 не реализован (идея на следующие итерации, `[UNVERIFIED]`).
- **Данные `Quests`**: `ReplicatedStorage.Quests` — 51 квест / 118 стадий, стадии только `LevelReq`, `Name`, `Reward`, `Task` (+ редкие функции `MeetsRequirements`/`OnComplete`); координат NPC в модуле нет, а `quests.json` референса устарел для Sea 1 (не бандлим в этапе 4).
- **Спавны**: `workspace._WorldOrigin.EnemySpawns` — 168 `Part`-точек с именами вида `Bandit [Lv. 5]`, `Prisoner [Lv. 190]`, `Fishman Lord [Lv. 425] [Boss]`; в дампе мира (этап 1) в стартовой зоне `workspace.Enemies` пуст, `workspace.NPCs` — 7 event-NPC.

## 5. Лицензии и атрибуция данных

- WindUI / Icons — MIT (`lib/NOTICE.md`).
- `quests.json`, `fruits.json`, `codes.json`, `abilities.json`, `gates.json` из `universal-kaitun-lite`
  и идеи из `mrqwenzy/BloxFruits` — открытые репозитории без явной лицензии; используем только
  как фолбэк-данные/идеи с указанием источника в `lib/NOTICE.md` (дополним на этапе, где бандлим данные).
