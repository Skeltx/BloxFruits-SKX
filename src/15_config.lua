--[[
    Fragment 15_config: persistent config (language, theme) in Xeno workspace.
    Loaded after i18n and before the UI is built.
]]

local SKX_CONFIG_FILE = "SKX_config.json"
local SKX_DEFAULT_LANGUAGE = "ru"
local SKX_DEFAULT_THEME = "Dark"
local SKX_THEME_NAMES = { "Dark", "Light", "Rose", "Plant", "Red", "Indigo" }

local SKXConfigState = {
    Language = SKX_DEFAULT_LANGUAGE,
    Theme = SKX_DEFAULT_THEME,
}

local function normalizeLanguage(lang)
    if type(lang) == "string" then
        local low = lang:lower()
        if low == "ru" or low == "en" then
            return low
        end
    end
    return nil
end

local function normalizeTheme(theme)
    if type(theme) == "string" then
        local low = theme:lower()
        for _, name in ipairs(SKX_THEME_NAMES) do
            if name:lower() == low then
                return name
            end
        end
    end
    return nil
end

local function SKXGetTheme()
    return SKXConfigState.Theme
end

local function SKXSetTheme(theme)
    local normalized = normalizeTheme(theme)
    if not normalized then
        return false
    end
    SKXConfigState.Theme = normalized
    if env.SKX and env.SKX.Window then
        pcall(function()
            WindUI:SetTheme(normalized)
        end)
    end
    return true
end

local function SKXApplyConfig(lang, theme)
    local normLang = normalizeLanguage(lang) or SKX_DEFAULT_LANGUAGE
    local normTheme = normalizeTheme(theme) or SKX_DEFAULT_THEME
    SKXConfigState.Language = normLang
    SKXConfigState.Theme = normTheme
    SKXSetLanguage(normLang)
    SKXSetTheme(normTheme)
    return normLang, normTheme
end

local function SKXLoadConfig()
    local exists, existsInfo = SKXFileExists(SKX_CONFIG_FILE)
    if not exists then
        if existsInfo == false then
            return false, "config file not found"
        end
        return false, tostring(existsInfo)
    end
    local okRead, data = SKXReadDump(SKX_CONFIG_FILE)
    if not okRead then
        return false, "readfile failed: " .. tostring(data)
    end
    if type(data) ~= "string" or #data == 0 then
        return false, "config file is empty"
    end
    local okDecode, decoded = pcall(function()
        return HttpService:JSONDecode(data)
    end)
    if not okDecode or type(decoded) ~= "table" then
        return false, "config is not valid JSON"
    end
    local lang = normalizeLanguage(decoded.Language) or normalizeLanguage(SKXGetLanguage()) or SKX_DEFAULT_LANGUAGE
    local theme = normalizeTheme(decoded.Theme) or SKXGetTheme()
    local appliedLang, appliedTheme = SKXApplyConfig(lang, theme)
    return true, ("language=%s, theme=%s"):format(appliedLang, appliedTheme)
end

local function SKXSaveConfig()
    local payload = {
        Version = 1,
        Language = SKXGetLanguage(),
        Theme = SKXGetTheme(),
    }
    local okEncode, json = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if not okEncode or type(json) ~= "string" then
        return false, "encode failed: " .. tostring(json)
    end
    local ok, res, size = SKXWriteFile(SKX_CONFIG_FILE, json)
    if not ok then
        return false, tostring(res)
    end
    return true, ("%s (%d B)"):format(SKX_CONFIG_FILE, size or #json)
end

local function SKXResetConfig()
    local lang, theme = SKXApplyConfig(SKX_DEFAULT_LANGUAGE, SKX_DEFAULT_THEME)
    return true, ("language=%s, theme=%s"):format(lang, theme)
end

-- Startup: silently apply saved config (Window is not created yet, so the
-- theme value is picked up by CreateWindow).
do
    local okLoaded, loadMsg = SKXLoadConfig()
    if okLoaded then
        log("config loaded: " .. tostring(loadMsg))
    elseif loadMsg ~= "config file not found" then
        log("config: " .. tostring(loadMsg))
    end
end

if env.SKX then
    env.SKX.Config = {
        File = SKX_CONFIG_FILE,
        Themes = SKX_THEME_NAMES,
        DefaultLanguage = SKX_DEFAULT_LANGUAGE,
        DefaultTheme = SKX_DEFAULT_THEME,
        Get = function()
            return {
                Language = SKXGetLanguage(),
                Theme = SKXGetTheme(),
            }
        end,
        GetTheme = SKXGetTheme,
        SetTheme = SKXSetTheme,
        Load = SKXLoadConfig,
        Save = SKXSaveConfig,
        Reset = SKXResetConfig,
    }
end
