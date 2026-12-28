# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v0.2` (dev) · **Этап:** 1 завершён, ждёт проверки в Xeno · **Следующий:** 2 — UI-каркас (RU/EN, конфиги, темы)
- **Обновлено:** 2026-12-28

## Текущий статус

| Этап | Файл | Статус | Проверка в Xeno |
|---|---|---|---|
| 0. Bootstrap | [`stages/00_bootstrap.md`](stages/00_bootstrap.md) | завершён (сборка + пуш) | **OK** — окно «SKX Hub» с вкладкой Home открылось |
| 1. Ядро + диагностика | [`stages/01_core_diag.md`](stages/01_core_diag.md) | завершён (сборка + пуш) | **ждёт** — вкладка «Диагностика», кнопки «Проверить» и «Сделать дамп» |
| 2. UI-каркас (RU/EN, конфиги, темы) | — | не начат | — |
| 3. Движение и бой | — | не начат | — |
| 4. Auto Farm | — | не начат | — |
| 5. Фрукты | — | не начат | — |
| 6. ESP + телепорты + прочее | — | не начат | — |
| 7. Стабилизация и релиз v1.0 | — | не начат | — |

## Что подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Этап 0: `Start.lua` запускается в Xeno, открывается окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session).
- `[VERIFIED: 2026-12-28, Xeno]` Этап 1 (частично): вкладка «Диагностика» и кнопка «Проверить» работают, `SKX_diag_executor.txt` записан в workspace (Xeno v1.4.0, `writefile`/`readfile`/`isfile`/`listfiles` есть, round-trip OK).
- Этап 1: «Сделать дамп» не сработала с первого раза — ошибка callback'а глушилась WindUI; исправлено (см. `stages/01_core_diag.md`), ждёт повторного прогона в Xeno.
- Локально (не игра): все 11 старых вкладок Xeno перенесены в новый Xeno v1.4.0 и синхронизированы в `Tabs\`.

## Не подтверждено (всё `[UNVERIFIED]`)

- Вся карта игры в [`recon/game_map.md`](recon/game_map.md): пути `CommF_`, `Remotes.Redeem`, `ReplicatedStorage.Quests`, `Modules.Net`, `workspace.Enemies/NPCs/_WorldOrigin`, `player.Data`, `PlayerGui.Main.Quest` и т.д.
- Этап 1 в Xeno: дампы `SKX_diag_game/quests/world.txt` (после фикса кнопки «Сделать дамп»), переключатель RU/EN и обновление текстов при смене языка.
- Повторный запуск `Start.lua` в Xeno и `Window:Destroy()` (защита от двух окон) — не проверялись.
- Точные строки консоли Xeno при загрузке этапа 0 — не сверялись.
- Список функций экзекьютора в Xeno (`Drawing`, `getconnections`, `writefile`, `setfpscap`, …).

## Следующий шаг

1. **Пользователь:** в Xeno на загрузке Blox Fruits (альт-аккаунт) выполнить `Start.lua` (как раньше). Ожидаем:
   - окно WindUI «SKX Hub» с двумя вкладками: «Главная» и «Диагностика» (Home показывает `Сборка v0.2 — этап 1`);
   - на «Главной» кнопка языка переключает RU/EN;
   - на «Диагностике» нажать **«Проверить»**, затем **«Сделать дамп»**. Должны появиться файлы `SKX_diag_executor.txt`, `SKX_diag_game.txt`, `SKX_diag_quests.txt`, `SKX_diag_world.txt` в `C:\Users\bolte\AppData\Local\Xeno\workspace\`.
   - Если ошибка/пустое окно/кнопка не работает — прислать текст из консоли Xeno (или скриншот).

2. **Агент после подтверждения:** прочитать `C:\Users\bolte\AppData\Local\Xeno\workspace\SKX_diag_*.txt`, зафиксировать факты в `recon/game_map.md`, отметить этап 1 как verified в `stages/01_core_diag.md` и здесь, затем начать **этап 2 — UI-каркас** (RU/EN, конфиги, темы).

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/00_bootstrap.md`](stages/00_bootstrap.md) — последний завершённый этап.
