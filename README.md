# SKX Hub — Blox Fruits

Скрипт-хаб для **Blox Fruits** (Roblox) на **WindUI 1.6.53**, запуск через **Xeno**.

> **Статус: v0.6 (stage 5 — fruits).** Вкладка «Фрукты»: **Fruit Sniper** (авто-покупка выбранных фруктов из стока дилера с лимитами цены и Keep Beli), **авто-еда** (с приоритетом и подгрузкой со склада), **авто-склад** (`StoreFruit`), просмотр склада/стока и дамп `SKX_diag_fruits.txt`. Вкладка «Фарм»: **Auto Farm** (выбор квеста из `ReplicatedStorage.Quests` по уровню, вызовы `CommF_`, подход к мобам/спавну, авто-удар и перезапуск квеста), **авто-статы** (`AddPoint`), **авто-абилки** (`Geppo`/`Buso`/`Soru`), **авто-команда**, **авто-коды 2x EXP**, кнопка дампа `SKX_diag_farm.txt`; плавающая панель **Fly GUI** в стиле Universal Fly Gui V3 (тёмное оформление: FLY, UP/DOWN, +/− скорость, drag/свернуть/закрыть), вкладка «Движение» (WalkSpeed, JumpPower, Infinite Jump, No-Clip), боевые примитивы на «Фарме», «Настройки» (RU/EN, 6 тем, `SKX_config.json`) и «Диагностика» (self-check + дампы).
> Фичи подключаются этапами — актуальный статус и чек-лист в [`docs/STATE.md`](docs/STATE.md).

## Запуск (Xeno)

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Skeltx/BloxFruits-SKX/main/Start.lua"))()
```

- Вставлять **на загрузке игры** (autoexec / экран загрузки Roblox). Инжект в уже запущенную игру может крашить Xeno.
- `Start.lua` сам резолвит HEAD-коммит `main` через GitHub API и тянет `SKX.lua` с jsDelivr по SHA (фолбэк — raw по SHA / statically / ветка).
- Окно открывается по **RightCtrl** (клавиша меняется в настройках).
- Dry-run (только скачать и скомпилировать, не запускать): `getgenv().SKXDryRun = true` перед запуском лоадера.
- Тестировать только на **альт-аккаунте**.

## Что будет в v1 (этапы)

| Вкладка | Фичи |
|---|---|
| Фарм | Auto Farm (квесты по уровню, килл мобов, bring mobs, fast attack, выбор оружия), авто-статы, авто-абилки, авто-команда, авто-коды |
| Фрукты | Fruit Sniper (цели, макс. цена, keep beli), авто-еда, авто-склад, инвентарь |
| ESP | Мобы, игроки, фрукты на земле |
| Телепорты | К квест-гиверу, к спавну моба, локации по морям |
| Движение | Fly GUI (панель), WalkSpeed, JumpPower, Infinite Jump, Noclip, Anti-AFK, Anti-Fall |
| Настройки | Язык RU/EN, темы WindUI, конфиги, клавиша меню, FPS boost, Rejoin, Unload |
| Диагностика | self-check, дампы окружения для адаптации под обновления игры |

Aimbot / Kill Aura / PvP-фичи по игрокам в v1 не входят.

## Структура репозитория

```
Start.lua                лоадер для Xeno
SKX.lua                  собранный монолит (генерируется, руками не править)
src/*.lua                исходники по фрагментам (00_boot, 10_i18n, ...)
tools/build.ps1          luau-compile + сборка SKX.lua
lib/                     вендор WindUI 1.6.53 + lucide-иконки (см. lib/NOTICE.md)
docs/STATE.md            индекс состояния и этапов
docs/stages/             отчёты по завершённым этапам
docs/recon/              карта игры и разбор референсов
AGENTS.md                правила для агентов (читать перед работой)
```

## Разработка

```powershell
pwsh -File tools/build.ps1          # синтаксис всех src/*.lua + сборка SKX.lua
pwsh -File tools/build.ps1 -Check   # только проверка синтаксиса
```

Правки — только в `src/*.lua`, затем сборка и пуш в `main`. Порядок работы и правила описаны в [`AGENTS.md`](AGENTS.md).

## Дисклеймер

Использование скрипта нарушает правила Roblox и может привести к блокировке аккаунта. Используй на свой риск, тестируй на альт-аккаунте.

## Благодарности и лицензии

- [WindUI](https://github.com/Footagesus/WindUI) и [Icons](https://github.com/Footagesus/Icons) — Footagesus, MIT (см. `lib/NOTICE.md`).
- Идея, набор элементов и механика Fly GUI — по открытому Universal Fly Gui V3 (XNEO, `XNEOFF/FlyGuiV3`, ScriptBlox `Universal-Script-Universal-Fly-Gui-V3-15837`); UI и код SKX Hub написаны самостоятельно.
- Игровые данные и имена ремоутов сверялись с открытыми репозиториями сообщества — см. `docs/recon/references.md`.
- Код SKX Hub — Apache 2.0 (см. `LICENSE`).
