--[[
    Fragment 10_i18n: RU/EN strings and language switch bindings.
]]

local SKX_LANG_DEFAULT = "ru"
local SKX_LANG = SKX_LANG_DEFAULT
local SKX_TEXT_LISTENERS = {}

local SKX_STRINGS = {
    ru = {
        window_title = "SKX Hub",
        tab_home = "Главная",
        tab_farm = "Фарм",
        tab_fruits = "Фрукты",
        tab_esp = "ESP",
        tab_teleports = "Телепорты",
        tab_movement = "Движение",
        tab_settings = "Настройки",
        tab_diag = "Диагностика",
        soon_title = "Раздел в разработке",
        tab_farm_soon = "Auto Farm, авто-статы, авто-абилки и авто-квесты — этап 4.",
        tab_fruits_soon = "Fruit Sniper, авто-покупка, авто-поедание и склад фруктов — этап 5.",
        tab_esp_soon = "ESP мобов, фруктов, NPC и игроков — этап 6.",
        tab_teleports_soon = "Телепорты по островам и точкам — этап 6.",
        tab_movement_soon = "Fly, скорость, прыжок и no-clip — этап 3.",
        move_section_title = "Движение",
        move_tip_title = "Подсказка",
        move_tip_desc = "Полёт — в панели Fly GUI (кнопка FLY): WASD — движение, UP/DOWN — вверх/вниз, «+»/«−» — множитель скорости. Окно хаба скрывается/показывается RightCtrl.",
        move_flygui_title = "Fly GUI",
        move_flygui_desc = "Плавающая панель полёта в стиле Universal Fly Gui V3: FLY вкл/выкл, UP/DOWN, «+»/«−» — множитель скорости, свернуть и закрыть.",
        move_flygui_open = "Открыть Fly GUI",
        move_flygui_open_desc = "Показать плавающую панель поверх игры (закрывается крестиком на панели).",
        move_speed_toggle = "Ускорение ходьбы",
        move_speed_toggle_desc = "Включает изменённую скорость ходьбы (WalkSpeed).",
        move_speed_slider = "Скорость ходьбы",
        move_speed_slider_desc = "Значение WalkSpeed, пока тумблер включён.",
        move_jump_toggle = "Усиленный прыжок",
        move_jump_toggle_desc = "Включает изменённую силу прыжка (JumpPower).",
        move_jump_slider = "Сила прыжка",
        move_jump_slider_desc = "Значение JumpPower, пока тумблер включён.",
        move_infjump_toggle = "Бесконечный прыжок",
        move_infjump_desc = "Позволяет прыгать в воздухе (повторный прыжок по Space).",
        move_noclip_toggle = "No-Clip",
        move_noclip_desc = "Персонаж проходит сквозь стены и объекты.",
        flygui_title = "FLY GUI V3",
        flygui_fly = "FLY",
        flygui_up = "UP",
        flygui_down = "DOWN",
        flygui_speed = "Скорость",
        combat_section_title = "Бой — базовые примитивы",
        combat_tip_title = "Авто-удар",
        combat_tip_desc = "Бьёт ближайшего моба в радиусе выбранным инструментом (Tool:Activate). Персонаж не двигается.",
        combat_auto_toggle = "Авто-удар по ближайшему",
        combat_auto_desc = "Каждые 0.4 с атакует ближайшего моба в радиусе.",
        combat_range_slider = "Радиус боя",
        combat_range_slider_desc = "Дистанция поиска мобов (студы).",
        combat_attack_btn = "Ударить ближайшего",
        combat_attack_btn_desc = "Разовый удар по ближайшему мобу в радиусе.",
        combat_status_title = "Статус боя",
        combat_status_tpl = "Инструмент: %s | Мобов рядом: %d | Ближайший: %s",
        combat_none = "нет",
        combat_no_enemy = "Нет мобов в радиусе %d",
        combat_no_tool = "Нет инструмента для атаки",
        combat_no_char = "Персонаж не найден",
        combat_attack_error = "Не удалось ударить: %s",
        combat_attacked_tpl = "%s — %s (%.1f ст.)",
        combat_notify_title = "Бой",
        settings_interface_title = "Интерфейс",
        settings_lang_title = "Язык интерфейса",
        settings_lang_desc = "Сейчас: %s. Нажми, чтобы переключить RU / EN.",
        settings_theme_title = "Тема оформления",
        settings_theme_desc = "Сейчас: %s. Нажми, чтобы открыть список и выбрать тему.",
        settings_current_title = "Текущие настройки",
        settings_current_desc = "Язык: %s | Тема: %s",
        settings_config_title = "Конфигурация",
        settings_config_file_title = "Файл конфига",
        settings_config_file_desc = "SKX_config.json в workspace Xeno. Хранит язык и тему.",
        settings_btn_save = "Сохранить конфиг",
        settings_btn_save_desc = "Записать SKX_config.json в workspace.",
        settings_btn_load = "Загрузить конфиг",
        settings_btn_load_desc = "Прочитать SKX_config.json и применить язык и тему.",
        settings_btn_reset = "Сбросить настройки",
        settings_btn_reset_desc = "Вернуть язык RU и тему Dark, сохранить в SKX_config.json.",
        settings_cfg_status_title = "Статус конфига",
        settings_cfg_status_none = "Ещё не сохранялось и не загружалось.",
        settings_cfg_saved = "Сохранено: %s",
        settings_cfg_loaded = "Загружено: %s",
        settings_cfg_reset = "Сброшено: %s",
        settings_cfg_reset_saved = "Сброшено и сохранено: %s",
        settings_cfg_reset_unsaved = "Сброшено, но сохранить не удалось: %s",
        settings_cfg_error = "Ошибка: %s",
        settings_notify_saved_title = "Конфиг сохранён",
        settings_notify_loaded_title = "Конфиг загружен",
        settings_notify_reset_title = "Настройки сброшены",
        settings_notify_error_title = "Ошибка конфига",
        theme_dark = "Тёмная",
        theme_light = "Светлая",
        theme_rose = "Роза",
        theme_plant = "Растение",
        theme_red = "Красная",
        theme_indigo = "Индиго",
        home_section_title = "SKX Hub — Blox Fruits",
        home_build_title = "Сборка %s — этап %d",
        home_build_desc = "Каркас WindUI, ядро и диагностика. Фичи появятся на следующих этапах.",
        home_session_title = "Сессия",
        home_session_desc = "Игрок: %s | PlaceId: %d | %s",
        sea_n = "Море %d",
        sea_unknown = "не Blox Fruits",
        home_lang_title = "Язык интерфейса",
        home_lang_desc = "Сейчас: %s. Нажми, чтобы переключить RU / EN.",
        lang_name_ru = "Русский",
        lang_name_en = "English",
        notify_loaded_content = "Сборка %s загружена",
        diag_selfcheck_title = "Самопроверка",
        diag_env_title = "Окружение и экзекьютор",
        diag_env_desc = "Проверка функций Xeno/экзекьютора и доступа к файлам в workspace.",
        diag_btn_check = "Проверить",
        diag_btn_check_desc = "Запускает self-check и пишет SKX_diag_executor.txt.",
        diag_last_check_title = "Последняя проверка",
        diag_not_run = "Ещё не запускалось.",
        diag_dump_title = "Дамп игры",
        diag_dump_desc = "Собирает Remotes, Quests, enemies/NPCs, player.Data и PlayerGui в SKX_diag_*.txt (workspace Xeno).",
        diag_btn_dump = "Сделать дамп",
        diag_btn_dump_desc = "Пишет SKX_diag_executor/game/quests/world.txt в workspace.",
        diag_last_dump_title = "Последний дамп",
        diag_log_title = "Журнал",
        diag_log_empty = "Пока пусто.",
        diag_check_result_title = "Проверка выполнена",
        diag_check_result_tpl = "Экзекьютор: %s\nФайлы: write=%s read=%s isfile=%s listfiles=%s\nФункций доступно: %d / %d\nФайл: %s",
        diag_dump_running_title = "Дамп собирается...",
        diag_dump_running_desc = "Собираю данные и пишу файлы, подожди пару секунд.",
        diag_dump_result_title = "Дамп сохранён",
        diag_dump_result_tpl = "Файлов записано: %d\n%s",
        diag_dump_failed_title = "Дамп не сохранён",
        diag_dump_failed_tpl = "Не удалось записать файлы:\n%s",
        diag_dump_error_title = "Ошибка дампа",
        diag_dump_error_tpl = "Ошибка при сборке дампа:\n%s\nПодробности в SKX_diag_error.txt.",
        diag_yes = "да",
        diag_no = "нет",
        diag_write_missing = "writefile недоступен в этом экзекьюторе.",
    },
    en = {
        window_title = "SKX Hub",
        tab_home = "Home",
        tab_farm = "Farm",
        tab_fruits = "Fruits",
        tab_esp = "ESP",
        tab_teleports = "Teleports",
        tab_movement = "Movement",
        tab_settings = "Settings",
        tab_diag = "Diagnostics",
        soon_title = "Work in progress",
        tab_farm_soon = "Auto Farm, auto stats, auto abilities and auto quests — stage 4.",
        tab_fruits_soon = "Fruit Sniper, auto buy, auto eat and fruit storage — stage 5.",
        tab_esp_soon = "ESP for enemies, fruits, NPCs and players — stage 6.",
        tab_teleports_soon = "Island and point teleports — stage 6.",
        tab_movement_soon = "Fly, speed, jump and no-clip — stage 3.",
        move_section_title = "Movement",
        move_tip_title = "Hint",
        move_tip_desc = "Flight is in the Fly GUI panel (FLY button): WASD to move, UP/DOWN to go up/down, «+»/«−» for the speed multiplier. Toggle the hub window with RightCtrl.",
        move_flygui_title = "Fly GUI",
        move_flygui_desc = "Floating flight panel in the spirit of Universal Fly Gui V3: FLY on/off, UP/DOWN, «+»/«−» speed multiplier, minimize and close.",
        move_flygui_open = "Open Fly GUI",
        move_flygui_open_desc = "Show the floating panel above the game (close it with × on the panel).",
        move_speed_toggle = "Walk speed boost",
        move_speed_toggle_desc = "Enables custom walk speed (WalkSpeed).",
        move_speed_slider = "Walk speed",
        move_speed_slider_desc = "WalkSpeed value while the toggle is on.",
        move_jump_toggle = "Jump power boost",
        move_jump_toggle_desc = "Enables custom jump power (JumpPower).",
        move_jump_slider = "Jump power",
        move_jump_slider_desc = "JumpPower value while the toggle is on.",
        move_infjump_toggle = "Infinite jump",
        move_infjump_desc = "Lets you jump in mid-air (press Space again).",
        move_noclip_toggle = "No-Clip",
        move_noclip_desc = "Character passes through walls and objects.",
        flygui_title = "FLY GUI V3",
        flygui_fly = "FLY",
        flygui_up = "UP",
        flygui_down = "DOWN",
        flygui_speed = "Speed",
        combat_section_title = "Combat — basic primitives",
        combat_tip_title = "Auto attack",
        combat_tip_desc = "Hits the nearest mob in range with the selected tool (Tool:Activate). The character does not move.",
        combat_auto_toggle = "Auto attack nearest",
        combat_auto_desc = "Attacks the nearest mob in range every 0.4 s.",
        combat_range_slider = "Combat range",
        combat_range_slider_desc = "Mob search distance (studs).",
        combat_attack_btn = "Attack nearest",
        combat_attack_btn_desc = "Single attack on the nearest mob in range.",
        combat_status_title = "Combat status",
        combat_status_tpl = "Tool: %s | Mobs in range: %d | Nearest: %s",
        combat_none = "none",
        combat_no_enemy = "No mobs within %d",
        combat_no_tool = "No attack tool",
        combat_no_char = "Character not found",
        combat_attack_error = "Attack failed: %s",
        combat_attacked_tpl = "%s — %s (%.1f studs)",
        combat_notify_title = "Combat",
        settings_interface_title = "Interface",
        settings_lang_title = "Interface language",
        settings_lang_desc = "Current: %s. Click to switch RU / EN.",
        settings_theme_title = "Theme",
        settings_theme_desc = "Current: %s. Click to open the list and pick a theme.",
        settings_current_title = "Current settings",
        settings_current_desc = "Language: %s | Theme: %s",
        settings_config_title = "Configuration",
        settings_config_file_title = "Config file",
        settings_config_file_desc = "SKX_config.json in Xeno workspace. Stores language and theme.",
        settings_btn_save = "Save config",
        settings_btn_save_desc = "Write SKX_config.json to workspace.",
        settings_btn_load = "Load config",
        settings_btn_load_desc = "Read SKX_config.json and apply language and theme.",
        settings_btn_reset = "Reset settings",
        settings_btn_reset_desc = "Restore RU language and Dark theme, save to SKX_config.json.",
        settings_cfg_status_title = "Config status",
        settings_cfg_status_none = "Not saved or loaded yet.",
        settings_cfg_saved = "Saved: %s",
        settings_cfg_loaded = "Loaded: %s",
        settings_cfg_reset = "Reset: %s",
        settings_cfg_reset_saved = "Reset and saved: %s",
        settings_cfg_reset_unsaved = "Reset, but save failed: %s",
        settings_cfg_error = "Error: %s",
        settings_notify_saved_title = "Config saved",
        settings_notify_loaded_title = "Config loaded",
        settings_notify_reset_title = "Settings reset",
        settings_notify_error_title = "Config error",
        theme_dark = "Dark",
        theme_light = "Light",
        theme_rose = "Rose",
        theme_plant = "Plant",
        theme_red = "Red",
        theme_indigo = "Indigo",
        home_section_title = "SKX Hub — Blox Fruits",
        home_build_title = "Build %s — stage %d",
        home_build_desc = "WindUI shell, core and diagnostics. Features arrive in the next stages.",
        home_session_title = "Session",
        home_session_desc = "Player: %s | PlaceId: %d | %s",
        sea_n = "Sea %d",
        sea_unknown = "not Blox Fruits",
        home_lang_title = "Interface language",
        home_lang_desc = "Current: %s. Click to switch RU / EN.",
        lang_name_ru = "Russian",
        lang_name_en = "English",
        notify_loaded_content = "Build %s loaded",
        diag_selfcheck_title = "Self-check",
        diag_env_title = "Environment & executor",
        diag_env_desc = "Checks Xeno/executor functions and workspace file access.",
        diag_btn_check = "Run check",
        diag_btn_check_desc = "Runs self-check and writes SKX_diag_executor.txt.",
        diag_last_check_title = "Last check",
        diag_not_run = "Not run yet.",
        diag_dump_title = "Game dump",
        diag_dump_desc = "Collects Remotes, Quests, enemies/NPCs, player.Data and PlayerGui into SKX_diag_*.txt (Xeno workspace).",
        diag_btn_dump = "Create dump",
        diag_btn_dump_desc = "Writes SKX_diag_executor/game/quests/world.txt to workspace.",
        diag_last_dump_title = "Last dump",
        diag_log_title = "Log",
        diag_log_empty = "Empty.",
        diag_check_result_title = "Check complete",
        diag_check_result_tpl = "Executor: %s\nFiles: write=%s read=%s isfile=%s listfiles=%s\nFeatures available: %d / %d\nFile: %s",
        diag_dump_running_title = "Building dump...",
        diag_dump_running_desc = "Collecting data and writing files, wait a couple of seconds.",
        diag_dump_result_title = "Dump saved",
        diag_dump_result_tpl = "Files written: %d\n%s",
        diag_dump_failed_title = "Dump failed",
        diag_dump_failed_tpl = "Failed to write files:\n%s",
        diag_dump_error_title = "Dump error",
        diag_dump_error_tpl = "Dump failed with an error:\n%s\nDetails in SKX_diag_error.txt.",
        diag_yes = "yes",
        diag_no = "no",
        diag_write_missing = "writefile is not available in this executor.",
    },
}

local function L(key, ...)
    local langTable = SKX_STRINGS[SKX_LANG] or SKX_STRINGS[SKX_LANG_DEFAULT]
    local s = langTable[key]
    if s == nil then
        s = SKX_STRINGS[SKX_LANG_DEFAULT][key]
    end
    if s == nil then
        return tostring(key)
    end
    if select("#", ...) > 0 then
        local ok, res = pcall(string.format, s, ...)
        if ok then
            return res
        end
    end
    return s
end

local function SKXGetLanguage()
    return SKX_LANG
end

local function SKXBindText(fn)
    if type(fn) ~= "function" then
        return
    end
    SKX_TEXT_LISTENERS[#SKX_TEXT_LISTENERS + 1] = fn
    pcall(fn, SKX_LANG)
end

local function SKXSetLanguage(lang)
    if type(lang) ~= "string" then
        return false
    end
    lang = lang:lower()
    if not SKX_STRINGS[lang] or lang == SKX_LANG then
        return false
    end
    SKX_LANG = lang
    if env.SKX then
        env.SKX.Lang = SKX_LANG
    end
    for i = 1, #SKX_TEXT_LISTENERS do
        pcall(SKX_TEXT_LISTENERS[i], SKX_LANG)
    end
    return true
end

if env.SKX then
    env.SKX.Lang = SKX_LANG
    env.SKX.SetLanguage = SKXSetLanguage
    env.SKX.GetLanguage = SKXGetLanguage
    env.SKX.BindText = SKXBindText
end
