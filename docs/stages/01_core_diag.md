# Этап 01 — Ядро + диагностика

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: 02 — UI-каркас (RU/EN, конфиги, темы)

## Что сделано

- `src/00_boot.lua` переработан в ядро (UI-окно вынесено в отдельный фрагмент):
  - константы `SKX_VERSION = "v0.2"`, `SKX_STAGE = 1`, `SKX_PLACES` (номер моря);
  - логгер `SKXLog(level, ...)` / `log(...)` с кольцевым буфером `SKX_LOGS` (200 строк) и выводом `[SKX] [LEVEL] ...`;
  - `SKXSafe(label, fn, ...)`, `SKXGlobal(name)` (поиск функций экзекьютора в `getgenv()`, `_G`, `getfenv(0)`);
  - сериализатор `SKXSerialize(value, opts)` (таблицы, циклы, ограничения глубины/элементов/строк, сортировка ключей);
  - дамп-хелперы `SKXWriteDump(filename, content)` (префикс `SKX_diag_`, `writefile` в workspace Xeno), `SKXReadDump`, `SKXFileExists`;
  - планировщик на `RunService.Heartbeat`: `SKXEvery`, `SKXAfter`, `SKXCancel`; отключается в `unload()`;
  - `SKXOnUnload(fn)`, очистка задач/хуков/окна в `unload()`, защита от повторного запуска сохранена;
  - публичное состояние `getgenv().SKX`: `Version`, `Stage`, `Token`, `Window`, `WindUI`, `Unload`, `Logs`, `Places`, `Scheduler`, `Serialize`, `WriteDump`, `ReadDump`, `FileExists`, `Safe`, `Global`, `OnUnload`, `Log`, `Lang`, `SetLanguage`, `GetLanguage`, `BindText`, `Diagnostics`.
- `src/10_i18n.lua` — строки RU/EN для Home и Diagnostics, `L(key, ...)`, `SKXBindText(fn)`, `SKXGetLanguage()`, `SKXSetLanguage(lang)` (по умолчанию `ru`).
- `src/20_home.lua` — создание окна WindUI «SKX Hub» (параметры этапа 0 сохранены), вкладка «Главная»:
  - Build/этап, сессия (игрок, PlaceId, море);
  - кнопка переключения языка RU/EN (обновляет тексты обеих вкладок);
  - уведомление о загрузке, лог `loaded v0.2 (stage 1), place ...`.
- `src/30_diag.lua` — вкладка «Диагностика»:
  - секция самопроверки: кнопка «Проверить» → self-check функций экзекьютора, запросов и файловых операций; пишет `SKX_diag_executor.txt` и проверяет round-trip `writefile` → `readfile`;
  - секция дампа: кнопка «Сделать дамп» → собирает и пишет 4 файла в `C:\Users\bolte\AppData\Local\Xeno\workspace\`:
    - `SKX_diag_executor.txt` — окружение, функции экзекьютора, файловые функции, запросы;
    - `SKX_diag_game.txt` — `ReplicatedStorage`/`Remotes`/`CommF_`/`Redeem`, `Modules.Net`, `Quests` (сводка), `LocalPlayer`, `Data`, `Backpack`, `Character`, `PlayerGui.Main.Quest`/`ChooseTeam`;
    - `SKX_diag_quests.txt` — `require(Quests)` и полный дамп таблицы (до 600 000 символов);
    - `SKX_diag_world.txt` — `workspace`, `Enemies` (до 30 с health/CFrame), `NPCs` (до 50), `_WorldOrigin.EnemySpawns` (до 80), `Map`;
  - секция «Журнал» (последние строки `SKX_LOGS`);
  - все игровые обращения внутри `pcall`; ошибки не роняют UI.
- Версия в шапке/доках поднята до `v0.2` (этап 1).

## Файлы

- `src/00_boot.lua` (переработан), `src/30_diag.lua` (новый)
- `src/10_i18n.lua` (новый), `src/20_home.lua` (новый; окно и Home вынесены из `00_boot`)
- `SKX.lua` (собран)
- `README.md`, `docs/STATE.md`, `docs/stages/01_core_diag.md`
- `docs/stages/00_bootstrap.md` (обновлён статус проверки этапа 0)

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (4 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (1878 lines, 62582 bytes)`.
- `luau.exe` headless-тест `SKXSerialize` (вложенные таблицы, mixed keys, цикл, обрезка строк) → exit 0, вывод корректный.
- Сборка этапа 0 подтверждена в Xeno пользователем (см. `00_bootstrap.md`).

## Подтверждено в игре

- Частично: `[VERIFIED: 2026-12-28, Xeno]` кнопка «Проверить» работает, `SKX_diag_executor.txt` создан в `C:\Users\bolte\AppData\Local\Xeno\workspace\` (89 строк, Xeno v1.4.0, `writefile`/`readfile`/`isfile`/`listfiles` доступны, round-trip OK).
- Кнопка «Сделать дамп» при первом прогоне не дала видимого результата (ошибка внутри callback глушилась WindUI `SafeCallback`).
- Исправлено: callback обёрнут в `pcall` с показом ошибки в UI/журнале и записью `SKX_diag_error.txt`; каждая часть дампа (`self-check`, `Quests`, `Net`, game/world/quests) изолирована (`safePart`), `require` модулей — с таймаутом 3 с через `requireWithTimeout`; при ошибке части остальные файлы всё равно пишутся; при клике сразу показывается статус «Дамп собирается...». Ждёт повторного прогона в Xeno.

## Не подтверждено / открытые вопросы

- Откроется ли вкладка «Диагностика» и вызовутся ли кнопки WindUI (`Section:Button` с `Callback`) в Xeno.
- Работают ли `writefile`/`readfile`/`isfile`/`listfiles` в Xeno и куда именно пишет `writefile` (ожидаем `C:\Users\bolte\AppData\Local\Xeno\workspace\`).
- Доступность функций экзекьютора (см. `SKX_diag_executor.txt` после прогона).
- Наличие и формат игровых путей (`CommF_`, `Quests`, `Modules.Net`, `Enemies/NPCs/_WorldOrigin`, `player.Data`, `PlayerGui.Main.Quest`) — фиксируется после чтения дампов.
- Переключение RU/EN обновляет ли заголовки секций (`SetTitle` у Section может отсутствовать — тексты пунктов обновляются в любом случае).

## Решения и почему

- **Окно и Home вынесены из `00_boot` в `20_home`** — чтобы UI-строки шли через `L()` из `10_i18n`, который выполняется после `00_boot`; общие `local` ядра (`Window`, `WindUI`, `SKX_LOGS`, `SKXWriteDump`, ...) видны дальше по чанку.
- **Heartbeat-планировщик без внешних библиотек** — меньше зависимостей, легко чистится в `unload`; пригодится для Auto Farm/ESP на следующих этапах.
- **Свой сериализатор с лимитами** — дампы не должны вешать клиент и раздувать файлы; циклы и глубокие таблицы обрезаются.
- **`SKXGlobal`** — функции экзекьютора в Xeno могут лежать в `getgenv()`/`_G`/`getfenv(0)`; ищем во всех трёх местах, не падая при отсутствии.
- **Self-check пишет `SKX_diag_executor.txt` сразу** — чтобы даже без кнопки Dump агент мог увидеть список функций, если пользователь нажмёт только «Проверить».

## Следующий этап

**02 — UI-каркас (RU/EN, конфиги, темы).** После подтверждения этапа 1 в Xeno: чтение дампов, фиксация фактов в `docs/recon/game_map.md`, затем универсальные настройки языка/темы/конфигов и каркас вкладок Farm/Fruits/ESP/Teleports/Movement.
