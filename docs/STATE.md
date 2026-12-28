# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v0.6` (dev) · **Этап:** 3 подтверждён в Xeno · 4 (Auto Farm) ревизия 2 — ждёт проверки · 5 (Фрукты) — собран, ждёт проверки в Xeno · **Следующий:** 6 — ESP + телепорты + прочее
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
| 6. ESP + телепорты + прочее | — | не начат | — |
| 7. Стабилизация и релиз v1.0 | — | не начат | — |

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
- Остальные игровые внутренности из [`recon/game_map.md`](recon/game_map.md) → «Что ещё нужно подтвердить»: `player.Data.Stats` (дамп фарма уже выгружает), `_WorldOrigin.Locations`, полный список `Remotes` (114) и `Map` (13), альтернатива `Modules.Net`.

## Следующий шаг

0. **Пользователь (этап 5, Фрукты):** перезапустить Xeno на загрузке игры (`Start.lua` подтянет `v0.6`). Вкладка «Фрукты»:
   - нажать «Обновить склад и сток» — в параграфе «Инвентарь и склад» появятся списки, в консоли Xeno строки `fruits: CommF_ getInventoryFruits -> ...` и `GetFruits -> ...`;
   - выбрать 1–2 фрукта в «Какие фрукты покупать», включить «Скупать фрукты» (для проверки можно поставить макс. цену побольше, Keep Beli 0) — при появлении цели в стоке должен уйти `PurchaseRawFruit`;
   - если есть фрукт в рюкзаке/на складе — отметить его в «Какие фрукты есть» и включить «Авто-еда» (встанет ли `EatRemote`, съестся ли фрукт);
   - включить «Убирать лишние фрукты на склад» при наличии лишнего фрукта;
   - нажать «Дамп фруктов» и прислать `SKX_diag_fruits.txt` + строки `fruits:` из консоли. Если чего-то не хватает в UI — скриншот.

1. **Пользователь:** в Xeno на загрузке Blox Fruits (альт-аккаунт) выполнить `Start.lua` (`v0.5`, этап 4). Что проверить:
   - **важно (ревизия 2)**: перезапустить Xeno/скрипт на загрузке игры, чтобы подтянулся новый билд. Вкладка «Фарм» → секция **«Авто-фарм»**: нажать тумблер «Авто-фарм». На Marine Starter 5 уровня ожидается выбор `MarineQuest #1 — Trainees` (мобы-трейни рядом, без полёта через карту), переход к точке спавна, вызов `StartQuest` (в консоли Xeno строка `farm: CommF_ StartQuest ... -> ...`); проверить, появился ли квест в игровом HUD и пошли ли убийства трейни (счётчик в статусе / в дампе); после 5 убийств — повторный `StartQuest` (награда/рестарт);
   - если персонаж не летит к мобу / проваливается / не бьёт — зафиксировать, что в строке статуса и в консоли; рядом слайдеры «Скорость полёта» (100–500) и «Высота над мобом» (0–15);
   - секция **«Авто-статы»**: выбрать стат (начни с `Melee`), включить тумблер при наличии свободных очков — очки должны списаться (`Data.Stats` в дампе покажет точный ключ фруктового стата);
   - секция **«Авто-абилки (Haki)»**: тумблеры `Geppo` / `Buso` / `Soru` (нужны бели; на низком уровне можно просто проверить, что вызов уходит в лог и не ломает хаб); `Ken` не покупается;
   - секция **«Авто-команда»**: выбрать `Pirates`/`Marines`, включить тумблер — если ты уже в этой команде (`Neutral = false`), ничего не произойдёт; при смене должен уйти клик/вызов `SetTeam`;
   - секция **«Авто-коды»**: тумблер работает с 20 уровня (на 1 уровне ничего не отправляет); если есть персонаж 20+, проверить ответы `Redeem` в логе;
   - кнопка **«Дамп фарма»** → в `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_diag_farm.txt`; прислать этот файл (или его содержимое) и текст из консоли Xeno (строки `farm:` / `QuestUpdate`). Если снова заметишь «странность с игровым UI» — напиши, какой именно тумблер включал, что именно ломается в UI (HUD пропал/мигает, кнопки не нажимаются, чёрный экран и т.п.), и приложи скриншот/консоль.
2. **Агент после подтверждения:** разобрать `SKX_diag_farm.txt` и логи, исправить фарм (имена/NPC/пути/статы), заменить `[UNVERIFIED]` на `[VERIFIED: 2026-12-28, Xeno]` в коде, `stages/04_auto_farm.md`, `game_map.md` и здесь, затем начать **этап 5 — Фрукты** (Fruit Sniper, авто-покупка/еда/склад, инвентарь).

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/05_fruits.md`](stages/05_fruits.md) — последний завершённый этап (ждёт проверки в Xeno).
- [`stages/04_auto_farm.md`](stages/04_auto_farm.md) — Auto Farm (ревизия 2, ждёт проверки).
