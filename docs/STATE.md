# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v0.4` (dev) · **Этап:** 3 завершён, ждёт проверки в Xeno · **Следующий:** 4 — Auto Farm
- **Обновлено:** 2026-12-28

## Текущий статус

| Этап | Файл | Статус | Проверка в Xeno |
|---|---|---|---|
| 0. Bootstrap | [`stages/00_bootstrap.md`](stages/00_bootstrap.md) | завершён (сборка + пуш) | **OK** — окно «SKX Hub» с вкладкой Home открылось |
| 1. Ядро + диагностика | [`stages/01_core_diag.md`](stages/01_core_diag.md) | завершён (сборка + пуш) | **OK** — self-check и все 4 дампа (`SKX_diag_*.txt`) получены и разобраны |
| 2. UI-каркас (RU/EN, конфиги, темы) | [`stages/02_ui_config.md`](stages/02_ui_config.md) | завершён (сборка + пуш) | **OK** — «Работает всё»: 8 вкладок, язык, список тем, конфиг, перезапуск |
| 3. Движение и бой | [`stages/03_movement_combat.md`](stages/03_movement_combat.md) | завершён (сборка + пуш) | **ждёт** — вкладка «Движение» и секция «Бой» на «Фарме» |
| 4. Auto Farm | — | не начат | — |
| 5. Фрукты | — | не начат | — |
| 6. ESP + телепорты + прочее | — | не начат | — |
| 7. Стабилизация и релиз v1.0 | — | не начат | — |

## Что подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Этап 0: `Start.lua` запускается в Xeno, открывается окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 1 подтверждён: вкладка «Диагностика» работает, «Проверить» и «Сделать дамп» отрабатывают; все 4 файла (`SKX_diag_executor/game/quests/world.txt`) получены и разобраны. Xeno v1.4.0: есть `writefile`/`readfile`/`isfile`/`listfiles`/`makefolder`, `Drawing`, `getconnections`, `sethiddenproperty`, `setfpscap`, `gethui`, `hookfunction`, `request`, `http.request`; нет `syn`, `getrawmetatable`, `hookmetamethod`, `firesignal`.
- `[VERIFIED: 2026-12-28, Xeno]` Этап 2 подтверждён: «Работает всё» — 8 вкладок, переключение RU/EN (заголовки/тексты/список тем), выпадающий список тем, сохранение/загрузка/сброс `SKX_config.json`, подхват конфига после перезапуска, без второго окна. В workspace лежит `SKX_config.json` (пример: `{"Theme":"Rose","Version":1,"Language":"ru"}`).
- `[VERIFIED: 2026-12-28, Xeno]` Игровые пути по дампам: `Remotes.CommF_`/`Redeem` (RemoteFunction), `Quests` (require OK, 51 квест), `Workspace.Characters.<Name>` (персонаж), `player.Data`, `PlayerGui.Main.ChooseTeam`; `PlayerGui.Main.Quest` отсутствует; `Modules.Net` не требуется напрямую (ошибка `require`). Подробности — в [`recon/game_map.md`](recon/game_map.md).
- Локально (не игра): все 11 старых вкладок Xeno перенесены в новый Xeno v1.4.0 и синхронизированы в `Tabs\`.

## Не подтверждено (всё `[UNVERIFIED]`)

- Этап 3 в Xeno: WalkSpeed/JumpPower (вкл/выкл, восстановление), Infinite Jump, No-Clip, Fly (WASD/Space/LeftCtrl), авто-удар и кнопка «Ударить ближайшего» (нужны мобы рядом), структура модели моба в `Workspace.Enemies`, срабатывает ли `Tool:Activate()`. Hitter/`Modules.Net` не реализован (require падает).
- Остальные игровые внутренности из [`recon/game_map.md`](recon/game_map.md) → «Что ещё нужно подтвердить»: модель моба в `Workspace.Enemies`, новый путь активного квеста, полный список `Remotes` (114) и `Map` (13), `player.Data.Stats`, альтернатива `Modules.Net`.

## Следующий шаг

1. **Пользователь:** в Xeno на загрузке Blox Fruits (альт-аккаунт) выполнить `Start.lua`. Ожидаем (этап 3, `v0.4`):
   - вкладка «Движение»: тумблеры/слайдеры **WalkSpeed** (скорость ходьбы), **JumpPower** (сила прыжка), **Infinite Jump**, **No-Clip**, **Fly** (+ скорость полёта). У WalkSpeed/JumpPower при выключении возвращаются исходные значения; Fly: WASD — движение, Space — вверх, LeftCtrl — вниз;
   - вкладка «Фарм» → секция «Бой — базовые примитивы»: строка статуса (инструмент / мобов рядом / ближайший), слайдер радиуса (5–60), кнопка «Ударить ближайшего», тумблер «Авто-удар по ближайшему» (каждые 0.4 с). Для проверки боя нужно подойти к мобам (например, бандитам) — в стартовой зоне `Workspace.Enemies` пуст;
   - проверить также, что при выключении No-Clip/Fly персонаж не остаётся в стене/в воздухе без управления.
   - Если ошибка/пустое окно/кнопка не работает — прислать текст из консоли Xeno (или скриншот).

2. **Агент после подтверждения:** зафиксировать проверку этапа 3 в `stages/03_movement_combat.md` и здесь (статусы `[VERIFIED: 2026-12-28, Xeno]`), затем начать **этап 4 — Auto Farm** (выбор квеста из `ReplicatedStorage.Quests`, `CommF_` вызовы, подход к мобам, авто-атака на базе `SKX.Combat`).

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/03_movement_combat.md`](stages/03_movement_combat.md) — последний завершённый этап (ждёт проверки в Xeno).
