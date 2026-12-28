# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v0.3` (dev) · **Этап:** 2 завершён, ждёт проверки в Xeno · **Следующий:** 3 — Движение и бой
- **Обновлено:** 2026-12-28

## Текущий статус

| Этап | Файл | Статус | Проверка в Xeno |
|---|---|---|---|
| 0. Bootstrap | [`stages/00_bootstrap.md`](stages/00_bootstrap.md) | завершён (сборка + пуш) | **OK** — окно «SKX Hub» с вкладкой Home открылось |
| 1. Ядро + диагностика | [`stages/01_core_diag.md`](stages/01_core_diag.md) | завершён (сборка + пуш) | **OK** — self-check и все 4 дампа (`SKX_diag_*.txt`) получены и разобраны |
| 2. UI-каркас (RU/EN, конфиги, темы) | [`stages/02_ui_config.md`](stages/02_ui_config.md) | завершён (сборка + пуш) | **ждёт** — 8 вкладок, язык/темы, `SKX_config.json` |
| 3. Движение и бой | — | не начат | — |
| 4. Auto Farm | — | не начат | — |
| 5. Фрукты | — | не начат | — |
| 6. ESP + телепорты + прочее | — | не начат | — |
| 7. Стабилизация и релиз v1.0 | — | не начат | — |

## Что подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Этап 0: `Start.lua` запускается в Xeno, открывается окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 1 подтверждён: вкладка «Диагностика» работает, «Проверить» и «Сделать дамп» отрабатывают; все 4 файла (`SKX_diag_executor/game/quests/world.txt`) получены и разобраны. Xeno v1.4.0: есть `writefile`/`readfile`/`isfile`/`listfiles`/`makefolder`, `Drawing`, `getconnections`, `sethiddenproperty`, `setfpscap`, `gethui`, `hookfunction`, `request`, `http.request`; нет `syn`, `getrawmetatable`, `hookmetamethod`, `firesignal`.
- `[VERIFIED: 2026-12-28, Xeno]` Этап 2 (частично): «Сохранить конфиг» работает — в `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_config.json` записано `{"Theme":"Rose","Version":1,"Language":"ru"}`; смена темы на Rose применилась (тема в файле — выбранная пользователем). Выбор темы переделан на выпадающий список WindUI `Dropdown`.
- `[VERIFIED: 2026-12-28, Xeno]` Игровые пути по дампам: `Remotes.CommF_`/`Redeem` (RemoteFunction), `Quests` (require OK, 51 квест), `Workspace.Characters.<Name>` (персонаж), `player.Data`, `PlayerGui.Main.ChooseTeam`; `PlayerGui.Main.Quest` отсутствует; `Modules.Net` не требуется напрямую (ошибка `require`). Подробности — в [`recon/game_map.md`](recon/game_map.md).
- Локально (не игра): все 11 старых вкладок Xeno перенесены в новый Xeno v1.4.0 и синхронизированы в `Tabs\`.

## Не подтверждено (всё `[UNVERIFIED]`)

- Этап 2 в Xeno: выпадающий список тем (открытие/выбор, синхронизация при смене языка и загрузке конфига), переключение языка, кнопки «Загрузить конфиг»/«Сбросить настройки», обновление текстов при смене языка, подхват конфига после перезапуска.
- Повторный запуск `Start.lua` в Xeno и `Window:Destroy()` (защита от двух окон) — не проверялись (проверятся заодно с перезапуском для конфига).
- Остальные игровые внутренности из [`recon/game_map.md`](recon/game_map.md) → «Что ещё нужно подтвердить»: модель моба в `Workspace.Enemies`, новый путь активного квеста, полный список `Remotes` (114) и `Map` (13), `player.Data.Stats`, альтернатива `Modules.Net`.

## Следующий шаг

1. **Пользователь:** в Xeno на загрузке Blox Fruits (альт-аккаунт) выполнить `Start.lua`. Ожидаем (этап 2, `v0.3`):
   - вкладки: «Главная», «Фарм», «Фрукты», «ESP», «Телепорты», «Движение», «Настройки», «Диагностика»;
   - в «Настройках» язык переключается кнопкой, тема выбирается из выпадающего списка (Dark/Light/Rose/Plant/Red/Indigo), есть кнопки сохранить/загрузить/сбросить конфиг; после смены языка обновляются заголовки вкладок, тексты и названия тем в списке;
   - кнопка «Сохранить конфиг» создаёт `SKX_config.json` в workspace Xeno; после перезапуска `Start.lua` выбранные язык/тема подхватываются (если `SKX_config.json` есть).
   - Если ошибка/пустое окно/кнопка не работает — прислать текст из консоли Xeno (или скриншот).

2. **Агент после подтверждения:** проверить `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_config.json`, зафиксировать этап 2 в `stages/02_ui_config.md` и здесь, затем начать **этап 3 — Движение и бой**.

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/02_ui_config.md`](stages/02_ui_config.md) — последний завершённый этап.
