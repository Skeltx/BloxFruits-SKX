# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v1.1` · **Этап:** 0–3 подтверждены в Xeno · 4 (Auto Farm) ревизия 2 — ждёт проверки · 5 (Фрукты), 6 (ESP + телепорты + движение + настройки), 7 (релиз v1.0), 8 (ESP боксы/трейлы, клик VirtualUser, режимы фарма «Квесты»/«Мобы») — собраны, ждут проверки в Xeno · **Следующий:** отладка v1.1 в Xeno по чек-листу ниже
- **Обновлено:** 2026-12-28

## Текущий статус

| Этап | Файл | Статус | Проверка в Xeno |
|---|---|---|---|
| 0. Bootstrap | [`stages/00_bootstrap.md`](stages/00_bootstrap.md) | завершён (сборка + пуш) | **OK** — окно «SKX Hub» с вкладкой Home открылось |
| 1. Ядро + диагностика | [`stages/01_core_diag.md`](stages/01_core_diag.md) | завершён (сборка + пуш) | **OK** — self-check и все 4 дампа (`SKX_diag_*.txt`) получены и разобраны |
| 2. UI-каркас (RU/EN, конфиги, темы) | [`stages/02_ui_config.md`](stages/02_ui_config.md) | завершён (сборка + пуш) | **OK** — «Работает всё»: 8 вкладок, язык, список тем, конфиг, перезапуск |
| 3. Движение и бой | [`stages/03_movement_combat.md`](stages/03_movement_combat.md) | завершён (сборка + пуш), ревизия 2 — Fly GUI V3 | **OK** — подтверждено пользователем 2026-12-28 |
| 4. Auto Farm | [`stages/04_auto_farm.md`](stages/04_auto_farm.md) | завершён (сборка + пуш), ревизия 2 — ждёт проверки в Xeno | **частично** — дамп получен; исправлен выбор квеста (MarineQuest/Trainees на Marine Starter) |
| 5. Фрукты | [`stages/05_fruits.md`](stages/05_fruits.md) | завершён (сборка + пуш), ждёт проверки в Xeno | **ждёт** — Fruit Sniper, авто-еда/склад, `SKX_diag_fruits.txt` |
| 6. ESP + телепорты + прочее | [`stages/06_esp_teleports_utility.md`](stages/06_esp_teleports_utility.md) | завершён (сборка + пуш), ждёт проверки в Xeno | **ждёт** — ESP, телепорты, Anti-AFK/Anti-Fall, FPS Boost/Rejoin/Unload/клавиша меню, Bring Mobs/Fast Attack/выбор оружия |
| 7. Стабилизация и релиз v1.0 | [`stages/07_release_v1.md`](stages/07_release_v1.md) | завершён (сборка + пуш), ждёт проверки в Xeno | **ждёт** — v1.0: аудит выгрузки (фикс `QuestUpdate`-коннекта), версия v1.0, Home/README |
| 8. Фиксы теста v1.0 | [`stages/08_fixes_esp_combat_farm.md`](stages/08_fixes_esp_combat_farm.md) | завершён (сборка + пуш), ждёт проверки в Xeno | **ждёт** — v1.1: ESP боксы/трейлы, клик VirtualUser в ударах, Auto Farm «Квесты»/«Мобы» |

## Что подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Этап 0: `Start.lua` запускается в Xeno, открывается окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 1 подтверждён: вкладка «Диагностика» работает, «Проверить» и «Сделать дамп» отрабатывают; все 4 файла (`SKX_diag_executor/game/quests/world.txt`) получены и разобраны. Xeno v1.4.0: есть `writefile`/`readfile`/`isfile`/`listfiles`/`makefolder`, `Drawing`, `getconnections`, `sethiddenproperty`, `setfpscap`, `gethui`, `hookfunction`, `request`, `http.request`; нет `syn`, `getrawmetatable`, `hookmetamethod`, `firesignal`.
- `[VERIFIED: 2026-12-28, Xeno]` Этап 2 подтверждён: «Работает всё» — 8 вкладок, переключение RU/EN (заголовки/тексты/список тем), выпадающий список тем, сохранение/загрузка/сброс `SKX_config.json`, подхват конфига после перезапуска, без второго окна. В workspace лежит `SKX_config.json` (пример: `{"Theme":"Rose","Version":1,"Language":"ru"}`).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 3 (ревизия 2) подтверждён пользователем («Отлично, работаем дальше. Теперь фарм»): Fly GUI V3 (ленивая загрузка по кнопке, компактная тёмная панель, FLY, полёт на WASD с множителем, UP/DOWN, свернуть/закрыть), вкладка «Движение» (WalkSpeed, JumpPower, Infinite Jump, No-Clip), секция «Бой» на «Фарме». Подробности — в [`stages/03_movement_combat.md`](stages/03_movement_combat.md).
- `[VERIFIED: 2026-12-28, Xeno]` Игровые пути по дампам: `Remotes.CommF_`/`Redeem` (RemoteFunction), `Quests` (require OK, 51 квест / 118 стадий), `Workspace.Characters.<Name>` (персонаж), `player.Data`, `PlayerGui.Main.ChooseTeam`; `PlayerGui.Main.Quest` отсутствует; `Modules.Net` не требуется напрямую (ошибка `require`). Подробности — в [`recon/game_map.md`](recon/game_map.md).
- `[VERIFIED: 2026-12-28, Xeno]` Первый тест этапа 4 (дамп `SKX_diag_farm.txt`, до ревизии 2): `player.Data.Stats` — папки `Demon Fruit`, `Defense`, `Melee`, `Gun`, `Sword`; `workspace.Enemies` на Marine Starter — 7 `Trainee` (hp=100); `workspace.NPCs` на старте — 6 NPC (`Marine Leader`, `Marines Boat Dealer` ×2, `Blox Fruit Dealer`, `Pirate Recruiter`, `Sword Dealer`); `HUDRoot` пуст, `PlayerGui.Main.Quest` отсутствует. В этом тесте фарм ошибочно выбрал `BanditQuest1` на Marine Starter и начал твин через всю карту к бандитам (~4000 студов); `StartQuest` ещё не вызывался. Исправлено в ревизии 2.
- Локально (не игра): все 11 старых вкладок Xeno перенесены в новый Xeno v1.4.0 и синхронизированы в `Tabs\`.

## Не подтверждено (всё `[UNVERIFIED]`)

- **Этап 4 (Auto Farm, `src/44_farm.lua`) в Xeno проверен частично (ревизия 2 ещё нет)**:
  - `CommF_:InvokeServer("StartQuest", <questKey>, <stageNum>)`: в первом тесте вызов так и не ушёл (фарм ещё твинил к бандитам); после исправления выбора квеста на Marine Starter должен выбраться `MarineQuest #1` (Trainee ×5) — проверить, принимается ли `StartQuest`, что возвращает, приходит ли `QuestUpdate`, засчитывается ли награда и перезапуск при повторном `StartQuest`;
  - `AbandonQuest`, `AddPoint(stat, points)` (ключ `Demon Fruit` есть в `Data.Stats`, но принимает ли его `AddPoint` — ещё нет), `BuyHaki` (`Geppo`/`Buso`/`Soru`), `SetTeam` (фолбэк), клик по `ChooseTeam.Container.<Team>.Frame.ViewportFrame.TextButton` через `getconnections`;
  - `Remotes.Redeem` для 17 кодов 2x EXP (с уровня 20);
  - модель моба в `workspace.Enemies` (`Trainee`, hp=100 — есть; `Humanoid`/`HumanoidRootPart` работают в дампе), срабатывает ли `Tool:Activate()` по мобам квеста, работает ли удержание `BodyVelocity` + `TweenService` (`root.CFrame = CFrame.new(mobPos + (0, hover, 0)) * CFrame.Angles(-pi/2, 0, 0)`), счёт убийств по `Task`;
  - путь активного квеста в актуальном UI (вместо отсутствующего `PlayerGui.Main.Quest`) — `HUDRoot` в дампе пуст, ищем дальше (вероятно `PlayerGui.Main.TopHUDList`/`BottomHUDList` или отдельный `ScreenGui`);
  - «странность с игровым UI» при первом включении Auto Farm: по дампу фарм тащил персонажа через всю карту к бандитам (ошибка выбора квеста). После фикса проверить, ушло ли; если повторяется на других тумблерах — нужны название тумблера, описание/скриншот и консоль Xeno;
  - соответствие имён `Task` ↔ спавнов для всех стадий (замечено `MagmaQuest #3`: Task `Magma Admiral`, в сэмпле спавнов `Magma General [Lv. 350] [Boss]`).
- **Этап 5 (Фрукты, `src/46_fruits.lua`) в Xeno не проверялся**:
  - `CommF_ GetFruits` (формат стока, `Name`/`Price`/`OnSale`), `PurchaseRawFruit <name>`, `getInventoryFruits`, `LoadFruit <name>`, `StoreFruit <Base-Base> <tool>` — аргументы и ответы;
  - `Tool.EatRemote` у фруктового инструмента и способ вызова; `ToolTip`/`WeaponType` фруктов;
  - `player.Data.DevilFruit.Value` — формат значения; фрукты на земле в `workspace` (`ToolTip == "Blox Fruit"` или папки `Fruit1`/`FruitSpawns`);
  - кнопка «Дамп фруктов» пишет `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_diag_fruits.txt` — по нему подтвердить/исправить все вызовы.
- **Этап 6 (ESP, телепорты, движение, настройки; `src/48_esp.lua`, `src/49_teleports.lua`, `src/50_utility.lua`, `src/40_movement.lua`, `src/44_farm.lua`, `src/45_combat.lua`) в Xeno не проверялся**:
  - телепорты: мгновенный `CFrame`-телепорт и tween (`TweenService` + `BodyVelocity`), смещение +4 по Y, средняя точка групп спавнов, поиск квест-гивера (`PickQuest` + `FindQuestGiver` + фолбэк на `leader`/`recruiter`);
  - ESP: `Drawing.new("Text")` (свойства `Center`/`Outline`/`OutlineColor`), `WorldToViewportPoint`, фрукты на земле (`ToolTip == "Blox Fruit"`);
  - Anti-AFK (`LP.Idled` + `VirtualUser`), Anti-Fall (пороги 90 студов / `vel.Y < -320`);
  - FPS Boost (`settings().Rendering.QualityLevel`, `Lighting.GlobalShadows`, `setfpscap`), клавиша меню (`Keybind` → `Window:SetToggleKey`), Rejoin (`TeleportService:Teleport`), Unload;
  - фарм-дополнения: Bring Mobs, Fast Attack, выбор оружия (`WeaponType`/`ToolTip`).
- **Этап 8 (`v1.1`, `src/48_esp.lua`, `src/45_combat.lua`, `src/44_farm.lua`) в Xeno не проверялся**:
  - ESP боксы/трейлы: `Drawing.new("Square")` (`Filled`/`Thickness`/`Position`/`Size`) и `Drawing.new("Line")` (`From`/`To`/`Thickness`), `Model:GetBoundingBox()` + `PointToWorldSpace` + `WorldToViewportPoint`; тумблеры «Боксы вокруг целей» и «Трейлы к целям»;
  - бой/фарм: клик `VirtualUser:Button1Down/Button1Up` в центре вьюпорта после `tool:Activate()` (`CaptureController`, фолбэк `ClickButton1`) — реально ли проходят удары по мобам в `CombatAutoAttack` и в `KillMob`; не мешает ли открытому UI WindUI;
  - Auto Farm «Мобы»: dropdown «Режим фарма» (Квесты/Мобы), dropdown «Моб» (Авто + список из `_WorldOrigin.EnemySpawns`), `PickMobAuto` (живой не-босс `Level <= level + 5` → иначе спавн), `ScanMobEnemies`, `MoveTo` к ближайшему спавну, `KillMob(nil, info)` со счётчиком `Killed`, пересборка dropdown при смене языка, статус/дамп (`mode:`, `mob list:`, `auto mob pick:`).
- Остальные игровые внутренности из [`recon/game_map.md`](recon/game_map.md) → «Что ещё нужно подтвердить»: `player.Data.Stats` (дамп фарма уже выгружает), полный список `Remotes` (114) и `Map` (13), альтернатива `Modules.Net`.

## Следующий шаг

0. **Пользователь (отладка v1.1 в Xeno):** на загрузке Blox Fruits (альт-аккаунт) выполнить `Start.lua` — подтянется `v1.1` (stage 8). Сначала проверить новое, затем пройти чек-лист v1.0; прислать строки `[SKX]` из консоли Xeno + дампы/скриншоты проблем:
   - **Новое v1.1:** ESP — тумблеры «Боксы вокруг целей» и «Трейлы к целям» (прямоугольники вокруг мобов/игроков/фруктов и линии от низа экрана); Бой/Фарм — проходят ли удары по мобам (клик VirtualUser: в логе/дампе `LastClickError`, счётчик убийств растёт); Фарм — dropdown «Режим фарма» → «Мобы», dropdown «Моб» («Авто (по уровню)» и конкретный моб), персонаж идёт к спавну и бьёт моба, в статусе «Мобы: <цель> | Цель: Убито: N»; кнопка «Дамп фарма» → `SKX_diag_farm.txt` (строки `mode:`, `mob list:`, `auto mob pick:`).
   - **Главная:** «Сборка v1.1 — этап 8», описание фич v1.1 в Build; переключение RU/EN.
   - **Фарм:** Auto Farm (ревизия 2 — локальный квест `MarineQuest`/Trainees), секции «Авто-статы», «Авто-абилки (Haki)», «Авто-команда», «Авто-коды»; новые **Fast Attack**, **Bring Mobs** и dropdown **«Какое оружие использовать»** (секция Combat); кнопка «Дамп фарма» → `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_diag_farm.txt`.
   - **Фрукты:** «Обновить склад и сток», Fruit Sniper (цели, макс. цена, Keep Beli), авто-еда/авто-склад, кнопка «Дамп фруктов» → `SKX_diag_fruits.txt`.
   - **ESP:** тумблеры мобов/игроков/фруктов + слайдер дистанции (100–5000) — видны ли метки «Имя (дистанция)», что в параграфе статуса (Drawing OK / нет Drawing).
   - **Телепорты:** «Обновить списки» → выбрать локацию/NPC/спавн → «Телепорт…» (сначала с выключенным Tween — мгновенно; затем с Tween и скоростью); «К квест-гиверу».
   - **Движение:** Anti-AFK (не кикает за AFK), Anti-Fall (возвращает вверх при падении), плюс проверить, что прежние Fly GUI / WalkSpeed / JumpPower / Inf Jump / No-Clip работают.
   - **Настройки:** FPS Boost и слайдер лимита FPS (возврат качества/теней/60 при выключении), смена клавиши меню через Keybind (окно открывается новой клавишей, старая не открывает), Rejoin, Unload (окно закрывается, все функции выключаются), сохранить/загрузить/сбросить конфиг.
   - **Повторный запуск:** запустить `Start.lua` второй раз / нажать Unload и запустить снова — не должно быть двух окон и зависших функций.
1. **Агент после подтверждения:** разобрать дампы `SKX_diag_farm.txt` / `SKX_diag_fruits.txt` и логи, исправить пути/параметры, заменить `[UNVERIFIED]` на `[VERIFIED: 2026-12-28, Xeno]` в коде, `docs/recon/game_map.md` и `docs/STATE.md`.

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/08_fixes_esp_combat_farm.md`](stages/08_fixes_esp_combat_farm.md) — последний завершённый этап (v1.1: ESP боксы/трейлы, клик VirtualUser, режимы фарма; ждёт проверки в Xeno).
- [`stages/07_release_v1.md`](stages/07_release_v1.md) — релиз v1.0 (ждёт проверки в Xeno).
- [`stages/06_esp_teleports_utility.md`](stages/06_esp_teleports_utility.md) — ESP, телепорты, движение, настройки (ждёт проверки в Xeno).
- [`stages/05_fruits.md`](stages/05_fruits.md) — Фрукты (ждёт проверки в Xeno).
- [`stages/04_auto_farm.md`](stages/04_auto_farm.md) — Auto Farm (ревизия 2, ждёт проверки).
