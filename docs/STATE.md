# SKX Hub — состояние проекта

> Индекс состояния. Перед началом работы читаются: `AGENTS.md` → этот файл → последний завершённый
> `docs/stages/NN_*.md` → `docs/recon/game_map.md` (если трогаешь игру) → `docs/recon/references.md` (если нужны источники).

- **Репо:** `https://github.com/Skeltx/BloxFruits-SKX` (ветка `main`)
- **Локально:** `D:\Projects\OpenCode\Roblox\BloxFruits_SKX`
- **Версия в `src/`:** `v0.1` (dev) · **Этап:** 0 завершён, ждёт проверки в Xeno · **Следующий:** 1 — Ядро + диагностика
- **Обновлено:** 2026-12-28

## Текущий статус

| Этап | Файл | Статус | Проверка в Xeno |
|---|---|---|---|
| 0. Bootstrap | [`stages/00_bootstrap.md`](stages/00_bootstrap.md) | завершён (сборка + пуш) | **OK** — окно «SKX Hub» с вкладкой Home открылось |
| 1. Ядро + диагностика | — | не начат | — |
| 2. UI-каркас (RU/EN, конфиги, темы) | — | не начат | — |
| 3. Движение и бой | — | не начат | — |
| 4. Auto Farm | — | не начат | — |
| 5. Фрукты | — | не начат | — |
| 6. ESP + телепорты + прочее | — | не начат | — |
| 7. Стабилизация и релиз v1.0 | — | не начат | — |

## Что подтверждено в игре

- `[VERIFIED: 2026-12-28, Xeno]` Этап 0: `Start.lua` запускается в Xeno, открывается окно WindUI «SKX Hub» с одной вкладкой `Home` (Build/Session).
- Локально (не игра): все 11 старых вкладок Xeno перенесены в новый Xeno v1.4.0 и синхронизированы в `Tabs\`.

## Не подтверждено (всё `[UNVERIFIED]`)

- Вся карта игры в [`recon/game_map.md`](recon/game_map.md): пути `CommF_`, `Remotes.Redeem`, `ReplicatedStorage.Quests`, `Modules.Net`, `workspace.Enemies/NPCs/_WorldOrigin`, `player.Data`, `PlayerGui.Main.Quest` и т.д.
- Повторный запуск `Start.lua` в Xeno и `Window:Destroy()` (защита от двух окон) — не проверялись.
- Точные строки консоли Xeno при загрузке этапа 0 — не сверялись.
- Список функций экзекьютора в Xeno (`Drawing`, `getconnections`, `writefile`, `setfpscap`, …).

## Следующий шаг

1. **Пользователь:** в Xeno на загрузке Blox Fruits (альт-аккаунт) выполнить:

   ```lua
   loadstring(game:HttpGet("https://raw.githubusercontent.com/Skeltx/BloxFruits-SKX/main/Start.lua"))()
   ```

   Ожидаем: в консоли Xeno `[SKX] WindUI loaded from ...`, `[SKX] loaded v0.1 (stage 0), place ...`, окно WindUI «SKX Hub» с вкладкой Home. Повторный запуск не должен оставлять два окна.
   Если ошибка/пустое окно — прислать текст из консоли Xeno (или скриншот).

2. **Агент после подтверждения:** отметить этап 0 как verified в `stages/00_bootstrap.md` и здесь, затем начать **этап 1 — Ядро + диагностика**:
   - `src/00_boot.lua` расширить (services, util, scheduler, logger, dump-хелперы);
   - `src/30_diag.lua` + вкладка «Диагностика»: self-check и дампы `SKX_diag_*.txt` в `C:\Users\bolte\AppData\Local\Xeno\workspace\`;
   - пользователь запускает в Xeno, жмёт Dump; агент читает дампы с диска и фиксирует факты в `recon/game_map.md`.

## Файлы-ориентиры

- [`../AGENTS.md`](../AGENTS.md) — правила работы и шаблон stage-файла.
- [`../README.md`](../README.md) — описание для пользователей.
- [`recon/game_map.md`](recon/game_map.md) — внутренности Blox Fruits и статусы проверки.
- [`recon/references.md`](recon/references.md) — источники, референсы, окружение.
- [`stages/00_bootstrap.md`](stages/00_bootstrap.md) — последний завершённый этап.
