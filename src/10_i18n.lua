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
