# Этап 01 — Ядро + диагностика

- Дата: 2026-12-28
- Статус: завершён, подтверждён в Xeno (2026-12-28: self-check, все 4 дампа, разбор в `game_map.md`)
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

- `[VERIFIED: 2026-12-28, Xeno]` Вкладка «Диагностика» открывается, кнопка «Проверить» работает: `SKX_diag_executor.txt` создан в `C:\Users\bolte\AppData\Local\Xeno\workspace\` (Xeno v1.4.0; `writefile`/`readfile`/`isfile`/`listfiles`/`makefolder`/`delfile`/`appendfile` есть, round-trip OK).
- `[VERIFIED: 2026-12-28, Xeno]` После фикса (обёртка callback в `pcall`, `safePart`, `requireWithTimeout`) кнопка «Сделать дамп» сработала: записаны `SKX_diag_executor.txt`, `SKX_diag_game.txt` (40 904 Б), `SKX_diag_quests.txt` (18 696 Б), `SKX_diag_world.txt` (18 070 Б); `SKX_diag_error.txt` не создавался.
- `[VERIFIED: 2026-12-28, Xeno]` По дампам подтверждены: PlaceId 2753915549, `Remotes.CommF_`/`Redeem` (`RemoteFunction`), 114 детей `Remotes`, `Quests` (51 ключ, `require` OK), `Modules.Net` (существует, но `require` падает), `Workspace.Characters.<Name>` как персонаж, `player.Data`, `workspace.NPCs`, `workspace._WorldOrigin.EnemySpawns` (168 точек), `PlayerGui.Main.ChooseTeam`, отсутствие `PlayerGui.Main.Quest`; подробности — в `docs/recon/game_map.md`.
- Первый клик «Сделать дамп» не дал видимого результата, потому что ошибка callback глушилась WindUI `SafeCallback`; после исправления баг закрыт.

## Не подтверждено / открытые вопросы

- Переключение RU/EN и обновление текстов при смене языка в Xeno не проверялись отдельно.
- Безопасность повторного запуска `Start.lua` (закрытие старого окна) не проверялась отдельно.
- Структура заспавненного моба в `workspace.Enemies` (в дампе папка пустая), новый путь активного квеста вместо `PlayerGui.Main.Quest`, альтернатива `Modules.Net` после ошибки `require`, полные списки `workspace.Map` и `Remotes` (114, в дампе 100), содержимое `player.Data.Stats`/`Stars` — см. `game_map.md` → «Что ещё нужно подтвердить».

## Решения и почему

- **Окно и Home вынесены из `00_boot` в `20_home`** — чтобы UI-строки шли через `L()` из `10_i18n`, который выполняется после `00_boot`; общие `local` ядра (`Window`, `WindUI`, `SKX_LOGS`, `SKXWriteDump`, ...) видны дальше по чанку.
- **Heartbeat-планировщик без внешних библиотек** — меньше зависимостей, легко чистится в `unload`; пригодится для Auto Farm/ESP на следующих этапах.
- **Свой сериализатор с лимитами** — дампы не должны вешать клиент и раздувать файлы; циклы и глубокие таблицы обрезаются.
- **`SKXGlobal`** — функции экзекьютора в Xeno могут лежать в `getgenv()`/`_G`/`getfenv(0)`; ищем во всех трёх местах, не падая при отсутствии.
- **Self-check пишет `SKX_diag_executor.txt` сразу** — чтобы даже без кнопки Dump агент мог увидеть список функций, если пользователь нажмёт только «Проверить».

## Следующий этап

**02 — UI-каркас (RU/EN, конфиги, темы).** После подтверждения этапа 1 в Xeno: чтение дампов, фиксация фактов в `docs/recon/game_map.md`, затем универсальные настройки языка/темы/конфигов и каркас вкладок Farm/Fruits/ESP/Teleports/Movement.
