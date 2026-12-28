# Этап 05 — Фрукты

- Дата: 2026-12-28
- Статус: завершён (собрано, запушено), ждёт проверки в Xeno
- Следующий этап: 06 — ESP + телепорты + прочее

## Что сделано

- **Новый фрагмент `src/46_fruits.lua`** (идёт после `45_combat.lua`): вкладка «Фрукты» (`env.SKX.Tabs.Fruits`), заглушка «Раздел в разработке» для неё убрана из `src/25_tabs.lua`.
- **Данные**: 42 актуальных имени фруктов и ориентировочные цены Beli (`FRUIT_NAMES`, `FRUIT_PRICES` из `data/fruits.json` референса `universal-kaitun-lite`, Update 31; источник — `docs/recon/references.md`).
- **Сопоставление имён** (`Fruits.Matches`): `gameName` = внутреннее имя игры (`Bomb-Bomb`, `Bomb Fruit`, `Bomb`, `T-Rex-T-Rex`) ↔ отображаемое (`Bomb`, `T-Rex`); нормализация регистра, суффикса ` Fruit`, повторяющейся половины `X-X` (включая дефисные имена вроде `T-Rex`).
- **Fruit Sniper (авто-покупка)**: тумблер + Multi-dropdown целей (порядок отметки = приоритет) + слайдеры «Макс. цена» (10k–15M, дефолт 1M) и «Keep Beli» (0–10M, дефолт 100k). Раз в 15 с: `CommF_:InvokeServer("GetFruits")` → ищем цель в стоке с `OnSale ~= false`, цена из стока или из `FRUIT_PRICES`; если `цена <= MaxPrice` и `Beli - цена >= KeepBeli` → `PurchaseRawFruit <name>`, пауза 30 с.
- **Авто-еда**: тумблер + Multi-dropdown «какие фрукты есть» (первый выбранный — самый желанный) + тумблер «Брать со склада». Логика: если текущий `player.Data.DevilFruit.Value` уже не первый приоритет — ищем лучший фрукт в рюкзаке/руках; если нет и включён склад — `getInventoryFruits` → `LoadFruit <name>`, ждём 1.5 с, ищем инструмент; `Humanoid:EquipTool`, ждём 0.6 с, ищем `EatRemote` у инструмента и вызываем `InvokeServer`/`FireServer`; если `EatRemote` нет — пишем в лог список детей инструмента (для дампа).
- **Авто-склад**: тумблер; фрукты из рюкзака, кроме текущего съеденного (`DevilFruit`) и целей авто-еды, отправляются через `StoreFruit <Base-Base> <tool>` (база имени: `Bomb-Bomb`/`Bomb Fruit` → `Bomb`), пауза 1 с между отправками.
- **Инвентарь/склад**: статус-параграф (текущий фрукт, Beli, фрукты в руках/на складе/на стоке), кнопка «Обновить склад и сток» (`getInventoryFruits` + `GetFruits`), параграф со списками, лог последних действий (6 строк).
- **Дамп `SKX_diag_fruits.txt`**: кнопка «Дамп фруктов» — Beli, `DevilFruit.Value`, настройки и цели, инструменты-фрукты в руках (имя, `ToolTip`, `WeaponType`, дети — есть ли `EatRemote`), фрукты на земле в `workspace` (имя, родитель, позиция), сырые ответы `GetFruits` / `getInventoryFruits`, последние действия.
- **Экспорт**: `env.SKX.Fruits` (`State`, `Names`, `Prices`, `Matches`, `RankIn`, `BaseName`, `GroundTools`, `CollectEntries`, тики, дамп).
- **i18n**: 46 ключей `fr_*` в RU и EN (`src/10_i18n.lua`).

## Файлы

- `src/46_fruits.lua` (новый)
- `src/10_i18n.lua`
- `src/25_tabs.lua`
- `SKX.lua` (собран)
- `docs/stages/05_fruits.md`, `docs/STATE.md`, `docs/recon/game_map.md`, `README.md`

## Проверки (команда → результат)

- `pwsh -NoProfile -File tools/build.ps1` → `syntax: OK (11 fragments)`, `built: D:\Projects\OpenCode\Roblox\BloxFruits_SKX\SKX.lua (7420 lines, 253878 bytes)`.
- Сверка ключей i18n: RU 247 / EN 247, расхождений набора ключей и плейсхолдеров нет; все `L("...")` из `src/*.lua` есть в обоих языках (кроме динамических `"theme_" ..` / `"tab_" ..`).
- Headless-проверка чистых функций `46_fruits.lua` (`luau.exe`, стабы `env`/`LP`/`RS`/`workspace`/`task`/`L`/`SKXEvery`/`SKXOnUnload`): 15/15 PASS — `Matches` (`Bomb-Bomb`, `Bomb Fruit`, `Bomb`, `T-Rex-T-Rex`, без ложных `Bomber`/`Dragon`), `RankIn` (порядок/`nil`), `BaseName` (`Bomb-Bomb`, `Bomb Fruit`, `T-Rex-T-Rex`), `CollectEntries` (массив и словарь), 42 имени и цены.

## Подтверждено в игре

- Этап 5 в Xeno ещё не проверялся.

## Не подтверждено / открытые вопросы

- `CommF_:InvokeServer("GetFruits")` — формат ответа (массив/словарь, поля `Name`/`Price`/`OnSale`, внутренние имена `X-X`); `PurchaseRawFruit <name>` — принимает ли внутреннее имя из стока, списывает ли Beli, кладёт ли фрукт в рюкзак.
- `getInventoryFruits` — формат списка склада; `LoadFruit <name>` — аргумент (внутреннее имя/отображаемое) и результат.
- `StoreFruit <Base-Base> <tool>` — точный формат первого аргумента и нужен ли второй аргумент (в референсе «частично догадка»).
- `Tool.EatRemote` — существует ли у фруктового инструмента и `InvokeServer`/`FireServer`; какой `ToolTip` у фруктов в актуальной версии (`Blox Fruit`); как отличить силу съеденного фрукта от фрукта в рюкзаке.
- `player.Data.DevilFruit.Value` — точное значение (отображаемое имя или внутреннее).
- Фрукты на земле: где лежат (прямо в `workspace` как `Tool` или в `workspace.Fruit1`/`FruitSpawns`-папках) — дамп `SKX_diag_fruits.txt` покажет.
- `ToolTip == "Blox Fruit"` для фруктов и `GetAttribute("WeaponType")` — проверка в дампе.

## Решения и почему

- **Multi-dropdown вместо ввода текста** — цели выбираются из 42 актуальных имён, порядок отметки задаёт приоритет (для еды), меньше шансов опечататься.
- **Массовая покупка/еда/склад в `task.spawn` с флагом `Busy`** — внутри есть `task.wait` (загрузка/экипировка/поедание), и они не должны блокировать Heartbeat-планировщик остальных фич хаба.
- **Отдельный дамп `SKX_diag_fruits.txt`** — этап нельзя подтвердить без реальных ответов `GetFruits`/`getInventoryFruits` и списка детей фруктового инструмента (есть ли `EatRemote`), поэтому дамп собирает всё нужное сразу.
- **`FRUIT_PRICES` как фолбэк цены** — если сток не отдаёт цену, используется цена из данных референса; при расхождении с игрой приоритет у цены из стока.

## Следующий этап

06 — ESP (мобы, игроки, фрукты на земле), телепорты (квест-гивер, спавн квеста, ближайший моб, NPC, локации, гейты морей) и прочее (Anti-AFK, Anti-Fall, FPS Boost, Rejoin, Unload, клавиша меню; Bring Mobs / Fast Attack / выбор оружия в фарме).
