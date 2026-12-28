# Этап 07 — стабилизация и релиз v1.0

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: — (релиз v1.0; дальше — отладка в Xeno по чек-листу)

## Что сделано

### Релизная версия
- `src/00_boot.lua`: шапка `v1.0 — release (stage 7: stabilization + v1.0)`, `SKX_VERSION = "v1.0"`, `SKX_STAGE = 7`.
- `src/10_i18n.lua`: `home_build_desc` (RU и EN) вместо заглушки «Каркас WindUI, ядро и диагностика. Фичи появятся на следующих этапах.» описывает состав v1 (Фарм, Фрукты, ESP, Телепорты, Движение, Настройки).
- `README.md`: статус `v1.0 (релиз)` с перечнем всех фич v1 и пометкой, что в игре они ещё не проверялись; заголовок «Что будет в v1 (этапы)» → «Что в v1».

### Аудит выгрузки / повторного запуска / pcall
- Проверены все подключения и фоновые циклы по фрагментам:
  - `00_boot.lua`: планировщик `SKXEvery`/`SKXAfter` снимается в `unload()` (Heartbeat-коннект отключается, очередь задач очищается), `SKXOnUnload`-колбэки выполняются в обратном порядке, окно `Window:Destroy()`, `env.SKX`/`env.SKXUnload` очищаются; повторный запуск в начале вызывает предыдущий `env.SKXUnload`.
  - `40_movement.lua`: `LP.Idled`, `UserInputService.JumpRequest`, `RunService.RenderStepped`, `RunService.Heartbeat` — все коннекты сохраняются и отключаются в `SKXOnUnload`; состояния (скорости/прыжок/No-Clip/Fly/Anti-AFK/Anti-Fall) сбрасываются, исходные WalkSpeed/JumpPower/коллизии восстанавливаются, Fly-риг удаляется.
  - `42_flygui.lua`: коннекты панели и `Root` уничтожаются в `SKXOnUnload`.
  - `44_farm.lua`: farm-loop и tween-циклы проверяют `alive()`, `State.Auto/AutoStats/AutoTeam/AutoCodes` сбрасываются, `Unfloat()` удаляет BodyVelocity.
    - **Найден и исправлен leak:** `Remotes.QuestUpdate.OnClientEvent:Connect(...)` подключался без сохранения connection и не отключался при выгрузке (после выгрузки колбэк был инертен из-за `alive()`, но при каждом повторном запуске оставалась мёртвая связь). Теперь коннект хранится в `FarmQuestUpdateConn` и отключается в `SKXOnUnload`.
  - `45_combat.lua`: флаги AutoAttack/FastAttack/BringMobs сбрасываются в `SKXOnUnload`.
  - `46_fruits.lua`: фоновые `task.spawn` завершаются по `alive()`/`Busy`, есть `SKXOnUnload`.
  - `48_esp.lua`: RenderStepped-коннект отключается, очистка Drawing-меток (`Esp.DestroyAll`) и сброс тумблеров в `SKXOnUnload`; `Drawing` ищется через глобал → `SKXGlobal("Drawing")` → `env.Drawing`, через `pcall`.
  - `49_teleports.lua`: `Stop()` отменяет tween и удаляет BodyVelocity, `SKXOnUnload` вызывает `Stop()`.
  - `50_utility.lua`: `SKXOnUnload` выключает FPS Boost (возвращает качество/тени/лимит 60); `Rejoin`/`Unload`/`ApplyMenuKey`/`ApplyFpsBoost` — все игровые вызовы в `pcall`; `settings`/`setfpscap` — через `SKXGlobal`.
- Всего `SKXOnUnload`-регистраций: `40_movement`, `42_flygui`, `44_farm`, `45_combat`, `46_fruits`, `48_esp`, `49_teleports`, `50_utility` — по одной на фрагмент.
- Executor-функции (`Drawing`, `settings`, `setfpscap`, `sethiddenproperty`, `identifyexecutor`, `gethui`, `getconnections`, …) вызываются только после проверки наличия/через `SKXGlobal` с фолбэками.

### Конфиг
- Без изменений: `15_config.lua` по-прежнему авто-загружает `SKX_config.json` (язык + тема) при старте (до создания окна), в «Настройках» — кнопки сохранить/загрузить/сбросить. Клавиша меню в конфиг не сохраняется (см. «Решения и почему»).

## Файлы

- `src/00_boot.lua` (версия v1.0, stage 7, шапка)
- `src/10_i18n.lua` (`home_build_desc` RU/EN)
- `src/44_farm.lua` (`FarmQuestUpdateConn`: сохранение и отключение `QuestUpdate` при выгрузке)
- `README.md` (статус v1.0, раздел «Что в v1»)
- `SKX.lua` (собран)
- `docs/stages/07_release_v1.md`, `docs/STATE.md`

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (14 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (9629 lines, 330013 bytes)`.
- i18n: RU 327 / EN 327 ключей, расхождений нет; несовпадений плейсхолдеров `%s/%d` нет; отсутствующих статических `L("...")` ключей нет (кроме динамических префиксов `tab_`/`theme_` в `25_tabs.lua`).
- Headless-тесты (`luau.exe` из Temp) перезапущены после релизных правок:
  - `skx_tp_test.lua` — 13 PASS / 0 FAIL;
  - `skx_esp_test.lua` — 9 PASS / 0 FAIL;
  - `skx_combat_test.lua` — 11 PASS / 0 FAIL;
  - `skx_util_test.lua` — 11 PASS / 0 FAIL;
  - итого 44 PASS / 0 FAIL.
- `git status` / `git log`: чистый рабочий каталог после коммита и пуша (Stage 7, v1.0).

## Подтверждено в игре

- Сборка v1.0 в Xeno ещё не запускалась (сначала собирались все фичи, дебаг — вместе с пользователем).
- Ранее подтверждённое (этапы 0–3 и игровые пути из дампов) не менялось: окно WindUI, вкладки/язык/темы/конфиг, Fly GUI V3, движение и бой (этап 3), `Remotes.CommF_`, `Quests`, `Workspace.Characters`, `player.Data.Stats`, `_WorldOrigin.Locations`/`workspace.NPCs`/`_WorldOrigin.EnemySpawns`, `Drawing` в окружении Xeno v1.4.0.

## Не подтверждено / открытые вопросы

- Всё, что перечислено в [`06_esp_teleports_utility.md`](06_esp_teleports_utility.md) → «Не подтверждено / открытые вопросы» (ESP, телепорты/tween, Anti-AFK/Anti-Fall, FPS Boost, клавиша меню, Rejoin/Unload, Bring Mobs/Fast Attack/выбор оружия) — ждёт проверки в Xeno.
- Этапы 4 (ревизия 2: выбор локального квеста `MarineQuest`/Trainees, `StartQuest`, статы/абилки/команда/коды) и 5 (Фрукты: сток/покупка/еда/склад, дамп `SKX_diag_fruits.txt`) — ждут проверки в Xeno (см. `STATE.md`).
- v1.0 целиком: повторный запуск поверх работающего экземпляра и кнопка Unload в реальном WindUI-окне; сохранение/загрузка `SKX_config.json` в `C:\Users\bolte\AppData\Local\Xeno\workspace\`; что `home_build_desc` v1 отображается в Home после смены языка.
- Неиспользуемые i18n-ключи (`tab_esp_soon`, `tab_teleports_soon`, `soon_title` и ещё ~44 ключа от ранних этапов) оставлены в словаре — не влияют на работу, можно вычистить позже.

## Решения и почему

- **Не расширять скоуп этапа 7** — релизный этап ограничен версией/документацией и аудитом выгрузки; новые фичи (сохранение клавиши меню в конфиг, чистка i18n-мусора) сознательно отложены, чтобы не менять проверенные на этапе 2 экраны настроек и формат `SKX_config.json` перед первой игровой проверкой.
- **Починка `QuestUpdate`-коннекта** — единственный найденный реальный leak при повторном запуске; исправление минимальное (переменная + Disconnect в уже существующем `SKXOnUnload`), не меняет поведение во время работы.
- **`home_build_desc` вместо нового ключа** — новый текст использует существующий ключ и уже существующие привязки `SKXBindText`, поэтому смена языка подхватывает описание v1 без правок UI-кода.
- **Версия `v1.0` при `SKX_STAGE = 7`** — Home/Diagnostics показывают «Сборка v1.0 — этап 7», лог загрузки пишет `loaded v1.0 (stage 7)`.

## Следующий этап

Отладка в Xeno (v1.0). Пользователь запускает `Start.lua` на загрузке Blox Fruits (альт-аккаунт) и проходит чек-лист из `docs/STATE.md` → «Следующий шаг» (Фарм + новые тумблеры, Фрукты + дамп, ESP, Телепорты, Движение, Настройки, повторный запуск/Unload), присылает логи `[SKX]`, дампы `SKX_diag_farm.txt`/`SKX_diag_fruits.txt` и скриншоты проблем. Агент исправляет пути/параметры и меняет `[UNVERIFIED]` на `[VERIFIED: 2026-12-28, Xeno]`.
