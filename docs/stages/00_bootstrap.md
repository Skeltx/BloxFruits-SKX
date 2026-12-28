# Этап 00 — Bootstrap

- Дата: 2026-12-28
- Статус: завершён, подтверждён в Xeno (2026-12-28: окно «SKX Hub» с вкладкой Home открылось)
- Следующий этап: 01 — Ядро + диагностика

## Что сделано

- Создан GitHub-репозиторий `Skeltx/BloxFruits-SKX` (публичный) и локальная папка `D:\Projects\OpenCode\Roblox\BloxFruits_SKX` (`git init -b main`).
- Скачан тулчейн Luau (release `0.751`, `luau-windows.zip`) в `C:\Users\bolte\AppData\Local\Temp\opencode\luau\` (`luau-compile.exe`, `luau.exe`).
- Вендорены `lib/WindUI.lua` (WindUI, релиз `1.6.53`), `lib/icons/Main.lua` (только lucide-пак) и `lib/icons/lucide.lua` из `D:\Projects\GitHub\Mine-a-Mountain-2-Script\lib`. В `WindUI.lua` и `Main.lua` URL иконок перенаправлены с `Skeltx/Mine-a-Mountain-Script` на `Skeltx/BloxFruits-SKX` (следующий основной коммит `main`). Обновлён `lib/NOTICE.md`.
- `Start.lua` — лоадер для Xeno:
  - ждёт `game:IsLoaded()`;
  - резолвит HEAD SHA ветки `main` через GitHub API (`api.github.com/repos/Skeltx/BloxFruits-SKX/commits/main`);
  - качает `SKX.lua` с jsDelivr по SHA, фолбэк — raw по SHA, statically по SHA, затем ветка `main`;
  - компилирует (`loadstring`), ждёт персонажа (до 90 с), кладёт ref в `getgenv().SKXRef`;
  - поддерживает `getgenv().SKXDryRun = true` (только скачать и скомпилировать);
  - запускает через `xpcall` с выводом ошибки в консоль.
- `src/00_boot.lua` — каркас этапа 0:
  - сервисы и `LP`; защита от повторного запуска через `getgenv().SKXToken`, выгрузка через `getgenv().SKXUnload`;
  - загрузка WindUI из этого же репо по `getgenv().SKXRef` (raw → jsDelivr);
  - окно WindUI `SKX Hub` (`Author = "by Skeltx"`, `Folder = "Skeltx"`, `Icon = "skull"`, `Theme = "Dark"`, `ToggleKey = RightControl`, размер 680×480);
  - вкладка Home с вкладкой-секцией: версия/этап, игрок, PlaceId и море (Sea 1/2/3 по PlaceId);
  - уведомление `WindUI:Notify` о загрузке; `Window:Destroy()` при `unload()`;
  - публичное состояние `getgenv().SKX = { Version, Stage, Token, Window, WindUI, Unload }`.
- `tools/build.ps1` — `luau-compile --binary` для каждого `src/*.lua`, затем конкатенация в `SKX.lua`, затем проверка `SKX.lua`; флаги `-Check` (только синтаксис) и `-SkipCompile`.
- Документация: `AGENTS.md` (процесс этапов, шаблон stage-файла, правила кода и статусов), `README.md`, `docs/STATE.md`, `docs/recon/references.md`, `docs/recon/game_map.md`, этот файл. `LICENSE` — Apache 2.0 (взят из шаблона MaM2).

## Файлы

- `AGENTS.md`, `README.md`, `LICENSE`, `.gitignore`
- `Start.lua`, `SKX.lua` (собран), `src/00_boot.lua`, `tools/build.ps1`
- `lib/WindUI.lua`, `lib/icons/Main.lua`, `lib/icons/lucide.lua`, `lib/NOTICE.md`
- `docs/STATE.md`, `docs/recon/references.md`, `docs/recon/game_map.md`, `docs/stages/00_bootstrap.md`

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools\build.ps1` → `syntax: OK (1 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (191 lines, 5580 bytes)`.
- `luau-compile.exe --binary` вручную для `lib\WindUI.lua`, `lib\icons\Main.lua`, `lib\icons\lucide.lua`, `Start.lua` → exit 0 у всех.
- Запушено в `main` (см. `git log`). Проверка загрузки в Xeno — впереди.

## Подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Пользователь запустил `Start.lua` в Xeno: скрипт выполнился, открылось окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session) — ожидаемый shell этапа 0.

## Не подтверждено / открытые вопросы

- Повторный запуск и `Window:Destroy()` (закрытие прошлого окна без двух окон) — не проверялись отдельно.
- Точные строки консоли Xeno (`[SKX] WindUI loaded from ...`, `[SKX] loaded ...`) не сверялись; важно, что окно открылось.
- Есть ли в Xeno `writefile`/`readfile` (нужно для конфигов и дампов на этапах 1–2) — проверим на этапе 1 в self-check.

## Решения и почему

- **Монолит из `src/*.lua`** (конкатенация по именам) — как в MaM2: общие `local` из `00_boot` видны всем фрагментам, а `luau-compile` проверяет каждый фрагмент отдельно (фрагменты должны быть синтаксически самодостаточными).
- **Вендор WindUI в репо + загрузка по закреплённому ref** — не зависим от изменений апстрима и от кэша `raw.githubusercontent.com`; `Start.lua` и `00_boot` используют один и тот же SHA.
- **`SKXRef` через `getgenv()`** — `Start.lua` передаёт ref в payload, чтобы `00_boot` грузил WindUI с того же коммита.
- **Лоадер ждёт персонажа до 90 с** — Xeno инжектится на загрузке игры; без персонажа нет `LocalPlayer.Character` и `PlayerGui.Main`.
- **Публичный репозиторий** — как остальные хабы Skeltx; при необходимости можно переключить на приватный до релиза.
- **Этап 0 без фич** — сначала проверяем цепочку «GitHub → лоадер → WindUI-окно в Xeno», потом добавляем ядро/диагностику.

## Следующий этап

**01 — Ядро + диагностика.** Расширить `src/00_boot.lua` (утилиты, scheduler, logger, safe-call), добавить `src/30_diag.lua` и вкладку «Диагностика» с self-check и дампами в `C:\Users\bolte\AppData\Local\Xeno\workspace\`. После запуска в Xeno агент читает дампы и переносит подтверждённые факты в `docs/recon/game_map.md`.
