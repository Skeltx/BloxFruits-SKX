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
        tab_diag = "Диагностика",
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
        tab_diag = "Diagnostics",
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
