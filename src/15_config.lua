--[[
    Fragment 15_config: persistent config (language, theme, Fly GUI prefs) in Xeno workspace.
    Loaded after i18n and before the UI is built.
]]

local SKX_CONFIG_FILE = "SKX_config.json"
local SKX_DEFAULT_LANGUAGE = "ru"
local SKX_DEFAULT_THEME = "Dark"
local SKX_THEME_NAMES = { "Dark", "Light", "Rose", "Plant", "Red", "Indigo" }
local SKX_FLY_SPEED_MIN = 10
local SKX_FLY_SPEED_MAX = 300
local SKX_DEFAULT_FLY_SPEED = 50
local SKX_DEFAULT_FLY_KEYBIND = "F"

local SKXConfigState = {
    Language = SKX_DEFAULT_LANGUAGE,
    Theme = SKX_DEFAULT_THEME,
    FlySpeed = SKX_DEFAULT_FLY_SPEED,
    FlyKeybind = SKX_DEFAULT_FLY_KEYBIND,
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

local function normalizeFlySpeed(speed)
    local n = tonumber(speed)
    if not n or n ~= n then
        return nil
    end
    n = math.floor(n + 0.5)
    return math.clamp(n, SKX_FLY_SPEED_MIN, SKX_FLY_SPEED_MAX)
end

local function normalizeFlyKeybind(keybind)
    if type(keybind) ~= "string" or keybind == "" then
        return nil
    end
    local ok, keyCode = pcall(function()
        return Enum.KeyCode[keybind]
    end)
    if ok and keyCode ~= nil and keyCode ~= Enum.KeyCode.Unknown then
        local okName, name = pcall(function()
            return keyCode.Name
        end)
        if okName and type(name) == "string" and name ~= "" then
            return name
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

local function SKXApplyConfig(lang, theme, flySpeed, flyKeybind)
    local normLang = normalizeLanguage(lang) or SKX_DEFAULT_LANGUAGE
    local normTheme = normalizeTheme(theme) or SKX_DEFAULT_THEME
    SKXConfigState.Language = normLang
    SKXConfigState.Theme = normTheme
    SKXConfigState.FlySpeed = normalizeFlySpeed(flySpeed) or SKX_DEFAULT_FLY_SPEED
    SKXConfigState.FlyKeybind = normalizeFlyKeybind(flyKeybind) or SKX_DEFAULT_FLY_KEYBIND
    SKXSetLanguage(normLang)
    SKXSetTheme(normTheme)
    if env.SKX and env.SKX.Move and type(env.SKX.Move.ApplyPrefs) == "function" then
        pcall(env.SKX.Move.ApplyPrefs, SKXConfigState.FlySpeed, SKXConfigState.FlyKeybind)
    end
    return normLang, normTheme, SKXConfigState.FlySpeed, SKXConfigState.FlyKeybind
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
    local flySpeed = normalizeFlySpeed(decoded.FlySpeed) or SKXConfigState.FlySpeed
    local flyKeybind = normalizeFlyKeybind(decoded.FlyKeybind) or SKXConfigState.FlyKeybind
    local appliedLang, appliedTheme, appliedFlySpeed, appliedFlyKeybind = SKXApplyConfig(lang, theme, flySpeed, flyKeybind)
    return true, ("language=%s, theme=%s, fly=%s/%s"):format(appliedLang, appliedTheme, tostring(appliedFlySpeed), tostring(appliedFlyKeybind))
end

local function SKXSaveConfig()
    local payload = {
        Version = 2,
        Language = SKXGetLanguage(),
        Theme = SKXGetTheme(),
        FlySpeed = SKXConfigState.FlySpeed,
        FlyKeybind = SKXConfigState.FlyKeybind,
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
    local lang, theme, flySpeed, flyKeybind = SKXApplyConfig(
        SKX_DEFAULT_LANGUAGE,
        SKX_DEFAULT_THEME,
        SKX_DEFAULT_FLY_SPEED,
        SKX_DEFAULT_FLY_KEYBIND
    )
    return true, ("language=%s, theme=%s, fly=%s/%s"):format(lang, theme, tostring(flySpeed), tostring(flyKeybind))
end

local function SKXGetFlyPrefs()
    return SKXConfigState.FlySpeed, SKXConfigState.FlyKeybind
end

local function SKXSetFlyPrefs(speed, keybind)
    if speed ~= nil then
        local normSpeed = normalizeFlySpeed(speed)
        if normSpeed then
            SKXConfigState.FlySpeed = normSpeed
        end
    end
    if keybind ~= nil then
        local normKeybind = normalizeFlyKeybind(keybind)
        if normKeybind then
            SKXConfigState.FlyKeybind = normKeybind
        end
    end
    return SKXConfigState.FlySpeed, SKXConfigState.FlyKeybind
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
                FlySpeed = SKXConfigState.FlySpeed,
                FlyKeybind = SKXConfigState.FlyKeybind,
            }
        end,
        GetTheme = SKXGetTheme,
        SetTheme = SKXSetTheme,
        GetFlyPrefs = SKXGetFlyPrefs,
        SetFlyPrefs = SKXSetFlyPrefs,
        Load = SKXLoadConfig,
        Save = SKXSaveConfig,
        Reset = SKXResetConfig,
    }
end
