# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v0.5` (dev) · **Этап:** 3 подтверждён в Xeno · 4 (Auto Farm) собран и запушен, ждёт проверки в Xeno · **Следующий:** 5 — Фрукты
- **Обновлено:** 2026-12-28

## Текущий статус

| Этап | Файл | Статус | Проверка в Xeno |
|---|---|---|---|
| 0. Bootstrap | [`stages/00_bootstrap.md`](stages/00_bootstrap.md) | завершён (сборка + пуш) | **OK** — окно «SKX Hub» с вкладкой Home открылось |
| 1. Ядро + диагностика | [`stages/01_core_diag.md`](stages/01_core_diag.md) | завершён (сборка + пуш) | **OK** — self-check и все 4 дампа (`SKX_diag_*.txt`) получены и разобраны |
| 2. UI-каркас (RU/EN, конфиги, темы) | [`stages/02_ui_config.md`](stages/02_ui_config.md) | завершён (сборка + пуш) | **OK** — «Работает всё»: 8 вкладок, язык, список тем, конфиг, перезапуск |
| 3. Движение и бой | [`stages/03_movement_combat.md`](stages/03_movement_combat.md) | завершён (сборка + пуш), ревизия 2 — Fly GUI V3 | **OK** — подтверждено пользователем 2026-12-28 |
| 4. Auto Farm | [`stages/04_auto_farm.md`](stages/04_auto_farm.md) | завершён (сборка + пуш), ждёт проверки в Xeno | **ждёт** — Auto Farm, авто-статы/абилки/команда/коды, дамп `SKX_diag_farm.txt` |
| 5. Фрукты | — | не начат | — |
| 6. ESP + телепорты + прочее | — | не начат | — |
| 7. Стабилизация и релиз v1.0 | — | не начат | — |

## Что подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Этап 0: `Start.lua` запускается в Xeno, открывается окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 1 подтверждён: вкладка «Диагностика» работает, «Проверить» и «Сделать дамп» отрабатывают; все 4 файла (`SKX_diag_executor/game/quests/world.txt`) получены и разобраны. Xeno v1.4.0: есть `writefile`/`readfile`/`isfile`/`listfiles`/`makefolder`, `Drawing`, `getconnections`, `sethiddenproperty`, `setfpscap`, `gethui`, `hookfunction`, `request`, `http.request`; нет `syn`, `getrawmetatable`, `hookmetamethod`, `firesignal`.
- `[VERIFIED: 2026-12-28, Xeno]` Этап 2 подтверждён: «Работает всё» — 8 вкладок, переключение RU/EN (заголовки/тексты/список тем), выпадающий список тем, сохранение/загрузка/сброс `SKX_config.json`, подхват конфига после перезапуска, без второго окна. В workspace лежит `SKX_config.json` (пример: `{"Theme":"Rose","Version":1,"Language":"ru"}`).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 3 (ревизия 2) подтверждён пользователем («Отлично, работаем дальше. Теперь фарм»): Fly GUI V3 (ленивая загрузка по кнопке, компактная тёмная панель, FLY, полёт на WASD с множителем, UP/DOWN, свернуть/закрыть), вкладка «Движение» (WalkSpeed, JumpPower, Infinite Jump, No-Clip), секция «Бой» на «Фарме». Подробности — в [`stages/03_movement_combat.md`](stages/03_movement_combat.md).
- `[VERIFIED: 2026-12-28, Xeno]` Игровые пути по дампам: `Remotes.CommF_`/`Redeem` (RemoteFunction), `Quests` (require OK, 51 квест / 118 стадий), `Workspace.Characters.<Name>` (персонаж), `player.Data`, `PlayerGui.Main.ChooseTeam`; `PlayerGui.Main.Quest` отсутствует; `Modules.Net` не требуется напрямую (ошибка `require`). Подробности — в [`recon/game_map.md`](recon/game_map.md).
- Локально (не игра): все 11 старых вкладок Xeno перенесены в новый Xeno v1.4.0 и синхронизированы в `Tabs\`.

## Не подтверждено (всё `[UNVERIFIED]`)

- **Этап 4 (Auto Farm, `src/44_farm.lua`) в Xeno ещё не проверялся**:
  - `CommF_:InvokeServer("StartQuest", <questKey>, <stageNum>)`: принимается ли вызов (в фарме перед ним твин к точке спавна мобов квеста и подход к найденному NPC квестодателя в `workspace.NPCs`), что возвращает, приходит ли `QuestUpdate`, засчитывается ли награда и перезапуск при повторном `StartQuest`;
  - `AbandonQuest`, `AddPoint(stat, points)` (какой ключ фруктового стата: `Blox Fruit` или `Demon Fruit`), `BuyHaki` (`Geppo`/`Buso`/`Soru`), `SetTeam` (фолбэк), клик по `ChooseTeam.Container.<Team>.Frame.ViewportFrame.TextButton` через `getconnections`;
  - `Remotes.Redeem` для 17 кодов 2x EXP (с уровня 20);
  - модель моба в `workspace.Enemies` (`Humanoid`/`HumanoidRootPart`, имя вида `"Bandit [Lv. 5]"`), срабатывает ли `Tool:Activate()` по мобам квеста, работает ли удержание `BodyVelocity` + `TweenService` (`root.CFrame = CFrame.new(mobPos + (0, hover, 0)) * CFrame.Angles(-pi/2, 0, 0)`), счёт убийств по `Task`;
  - путь активного квеста в актуальном UI (вместо отсутствующего `PlayerGui.Main.Quest`) — дамп `SKX_diag_farm.txt` выгружает `HUDRoot` и quest-подобные объекты;
  - соответствие имён `Task` ↔ спавнов для всех стадий (замечено `MagmaQuest #3`: Task `Magma Admiral`, в сэмпле спавнов `Magma General [Lv. 350] [Boss]`).
- Остальные игровые внутренности из [`recon/game_map.md`](recon/game_map.md) → «Что ещё нужно подтвердить»: `player.Data.Stats` (дамп фарма уже выгружает), `_WorldOrigin.Locations`, полный список `Remotes` (114) и `Map` (13), альтернатива `Modules.Net`.

## Следующий шаг

1. **Пользователь:** в Xeno на загрузке Blox Fruits (альт-аккаунт) выполнить `Start.lua` (`v0.5`, этап 4). Что проверить:
   - вкладка «Фарм» → секция **«Авто-фарм»**: нажать тумблер «Авто-фарм». В строке статуса должны появиться выбор квеста (на 1 уровне ожидается `BanditQuest1 #1 — Bandits`), переход к точке спавна/квестодателю, вызов `StartQuest` (в консоли Xeno строка `farm: CommF_ StartQuest ... -> ...`); проверить, появился ли квест в игровом HUD и пошли ли убийства бандитов (счётчик в статусе / в дампе); после 5 убийств — повторный `StartQuest` (награда/рестарт);
   - если персонаж не летит к мобу / проваливается / не бьёт — зафиксировать, что в строке статуса и в консоли; рядом слайдеры «Скорость полёта» (100–500) и «Высота над мобом» (0–15);
   - секция **«Авто-статы»**: выбрать стат (начни с `Melee`), включить тумблер при наличии свободных очков — очки должны списаться (`Data.Stats` в дампе покажет точный ключ фруктового стата);
   - секция **«Авто-абилки (Haki)»**: тумблеры `Geppo` / `Buso` / `Soru` (нужны бели; на низком уровне можно просто проверить, что вызов уходит в лог и не ломает хаб); `Ken` не покупается;
   - секция **«Авто-команда»**: выбрать `Pirates`/`Marines`, включить тумблер — если ты уже в этой команде (`Neutral = false`), ничего не произойдёт; при смене должен уйти клик/вызов `SetTeam`;
   - секция **«Авто-коды»**: тумблер работает с 20 уровня (на 1 уровне ничего не отправляет); если есть персонаж 20+, проверить ответы `Redeem` в логе;
   - кнопка **«Дамп фарма»** → в `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_diag_farm.txt`; прислать этот файл (или его содержимое) и текст из консоли Xeno (строки `farm:` / `QuestUpdate`). Если ошибка/пустое окно/кнопка не работает — текст из консоли или скриншот.
2. **Агент после подтверждения:** разобрать `SKX_diag_farm.txt` и логи, исправить фарм (имена/NPC/пути/статы), заменить `[UNVERIFIED]` на `[VERIFIED: 2026-12-28, Xeno]` в коде, `stages/04_auto_farm.md`, `game_map.md` и здесь, затем начать **этап 5 — Фрукты** (Fruit Sniper, авто-покупка/еда/склад, инвентарь).

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/04_auto_farm.md`](stages/04_auto_farm.md) — последний завершённый этап (ждёт проверки в Xeno).
