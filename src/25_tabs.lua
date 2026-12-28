--[[
    Fragment 25_tabs: feature tab skeletons + Settings tab (language, theme, config).
    Diagnostics tab is created later in 30_diag.lua.
]]

local function themeDisplayName(name)
    return L("theme_" .. tostring(name or "Dark"):lower())
end

local function languageDisplayName(lang)
    if lang == "en" then
        return L("lang_name_en")
    end
    return L("lang_name_ru")
end

local renderSettings

local function buildThemeValues()
    local list = { "Dark", "Light", "Rose", "Plant", "Red", "Indigo" }
    if env.SKX and env.SKX.Config and type(env.SKX.Config.Themes) == "table" then
        list = env.SKX.Config.Themes
    end
    local values = {}
    local entries = {}
    for _, name in ipairs(list) do
        local entry = { Title = themeDisplayName(name), Value = name }
        values[#values + 1] = entry
        entries[name] = entry
    end
    return values, entries
end

local themeValuesLang = nil
local themeValues, themeEntries = buildThemeValues()
themeValuesLang = SKXGetLanguage()

------------------------------------------------------------------------
-- Placeholder tabs for upcoming stages
------------------------------------------------------------------------
local FeatureTabs = {
    {
        key = "farm",
        icon = "sprout",
        descKey = "tab_farm_soon",
    },
    {
        key = "fruits",
        icon = "apple",
        descKey = "tab_fruits_soon",
    },
    {
        key = "esp",
        icon = "eye",
        descKey = "tab_esp_soon",
    },
    {
        key = "teleports",
        icon = "map-pin",
        descKey = "tab_teleports_soon",
    },
    {
        key = "movement",
        icon = "wind",
    },
}

for _, item in ipairs(FeatureTabs) do
    local tab = Window:Tab({ Title = L("tab_" .. item.key), Icon = item.icon })
    item.tab = tab
    if item.descKey then
        local section = tab:Section({
            Title = L("soon_title"),
            Icon = item.icon,
            Box = true,
            BoxBorder = true,
            Opened = true,
        })
        local paragraph = section:Paragraph({
            Title = L("soon_title"),
            Desc = L(item.descKey),
        })
        item.section = section
        item.paragraph = paragraph
    end
end

------------------------------------------------------------------------
-- Settings tab
------------------------------------------------------------------------
local SettingsTab = Window:Tab({ Title = L("tab_settings"), Icon = "settings" })

local InterfaceSection = SettingsTab:Section({
    Title = L("settings_interface_title"),
    Icon = "palette",
    Box = true,
    BoxBorder = true,
    Opened = true,
})

local CurrentPara = InterfaceSection:Paragraph({
    Title = L("settings_current_title"),
    Desc = L("settings_current_desc", languageDisplayName(SKXGetLanguage()), themeDisplayName(SKXGetTheme())),
})

local LangBtn = InterfaceSection:Button({
    Title = L("settings_lang_title"),
    Desc = L("settings_lang_desc", languageDisplayName(SKXGetLanguage())),
    Icon = "languages",
    Callback = function()
        if SKXGetLanguage() == "ru" then
            SKXSetLanguage("en")
        else
            SKXSetLanguage("ru")
        end
    end,
})

local ThemeDropdown = InterfaceSection:Dropdown({
    Title = L("settings_theme_title"),
    Desc = L("settings_theme_desc", themeDisplayName(SKXGetTheme())),
    Icon = "palette",
    Values = themeValues,
    Value = themeEntries[SKXGetTheme()] or themeValues[1],
    MenuWidth = 180,
    Callback = function(selected)
        local key = type(selected) == "table" and selected.Value or selected
        if type(key) ~= "string" or key == SKXGetTheme() then
            return
        end
        if SKXSetTheme(key) then
            log("theme changed: " .. tostring(key))
            if renderSettings then
                renderSettings()
            end
        end
    end,
})

local ConfigSection = SettingsTab:Section({
    Title = L("settings_config_title"),
    Icon = "save",
    Box = true,
    BoxBorder = true,
    Opened = true,
})

local ConfigFilePara = ConfigSection:Paragraph({
    Title = L("settings_config_file_title"),
    Desc = L("settings_config_file_desc"),
})

local configStatus = { key = "settings_cfg_status_none", args = {} }

local function statusText()
    if configStatus.key == "settings_cfg_status_none" then
        return L(configStatus.key)
    end
    return L(configStatus.key, table.unpack(configStatus.args))
end

local ConfigStatusPara
local function renderSettingsStatus()
    if not ConfigStatusPara then
        return
    end
    ConfigStatusPara:SetTitle(L("settings_cfg_status_title"))
    ConfigStatusPara:SetDesc(statusText())
end

local function setConfigStatus(key, ...)
    configStatus = { key = key, args = { ... } }
    renderSettingsStatus()
end

local function notifyConfig(titleKey, content, icon)
    pcall(function()
        WindUI:Notify({
            Title = L(titleKey),
            Content = tostring(content),
            Duration = 5,
            Icon = icon or "save",
        })
    end)
end

local SaveBtn = ConfigSection:Button({
    Title = L("settings_btn_save"),
    Desc = L("settings_btn_save_desc"),
    Icon = "save",
    Callback = function()
        if not alive() then
            return
        end
        local ok, msg = SKXSaveConfig()
        if ok then
            log("config saved: " .. tostring(msg))
            setConfigStatus("settings_cfg_saved", msg)
            notifyConfig("settings_notify_saved_title", msg, "save")
        else
            log("config save error: " .. tostring(msg))
            setConfigStatus("settings_cfg_error", msg)
            notifyConfig("settings_notify_error_title", msg, "x")
        end
    end,
})

local LoadBtn = ConfigSection:Button({
    Title = L("settings_btn_load"),
    Desc = L("settings_btn_load_desc"),
    Icon = "folder-open",
    Callback = function()
        if not alive() then
            return
        end
        local ok, msg = SKXLoadConfig()
        if ok then
            log("config loaded: " .. tostring(msg))
            setConfigStatus("settings_cfg_loaded", msg)
            renderSettings()
            notifyConfig("settings_notify_loaded_title", msg, "folder-open")
        else
            log("config load error: " .. tostring(msg))
            setConfigStatus("settings_cfg_error", msg)
            renderSettings()
            notifyConfig("settings_notify_error_title", msg, "x")
        end
    end,
})

local ResetBtn = ConfigSection:Button({
    Title = L("settings_btn_reset"),
    Desc = L("settings_btn_reset_desc"),
    Icon = "rotate-ccw",
    Callback = function()
        if not alive() then
            return
        end
        local resetOk, resetMsg = SKXResetConfig()
        local saved, saveMsg = SKXSaveConfig()
        if saved then
            log("config reset+saved: " .. tostring(saveMsg))
            setConfigStatus("settings_cfg_reset_saved", saveMsg)
            renderSettings()
            notifyConfig("settings_notify_reset_title", saveMsg, "rotate-ccw")
        else
            log("config reset (save failed): " .. tostring(saveMsg))
            setConfigStatus("settings_cfg_reset_unsaved", saveMsg)
            renderSettings()
            notifyConfig("settings_notify_error_title", saveMsg, "x")
        end
    end,
})

ConfigStatusPara = ConfigSection:Paragraph({
    Title = L("settings_cfg_status_title"),
    Desc = statusText(),
})

renderSettings = function()
    local currentLang = SKXGetLanguage()
    local currentTheme = SKXGetTheme()
    local langName = languageDisplayName(currentLang)
    local themeName = themeDisplayName(currentTheme)
    CurrentPara:SetTitle(L("settings_current_title"))
    CurrentPara:SetDesc(L("settings_current_desc", langName, themeName))
    LangBtn:SetDesc(L("settings_lang_desc", langName))
    ThemeDropdown:SetDesc(L("settings_theme_desc", themeName))

    if themeValuesLang ~= currentLang or not themeEntries[currentTheme] then
        themeValues, themeEntries = buildThemeValues()
        themeValuesLang = currentLang
        if type(ThemeDropdown.Refresh) == "function" then
            pcall(ThemeDropdown.Refresh, ThemeDropdown, themeValues)
        end
    end
    local selectedEntry = themeEntries[currentTheme] or themeValues[1]
    if selectedEntry and type(ThemeDropdown.Select) == "function" then
        pcall(ThemeDropdown.Select, ThemeDropdown, selectedEntry)
    end

    renderSettingsStatus()
end

local function setSectionTitleSafe(section, text)
    if section and type(section.SetTitle) == "function" then
        pcall(section.SetTitle, section, text)
    end
end

SKXBindText(function()
    for _, item in ipairs(FeatureTabs) do
        SKXSetTabTitle(item.tab, L("tab_" .. item.key))
        if item.section and item.paragraph then
            setSectionTitleSafe(item.section, L("soon_title"))
            item.paragraph:SetTitle(L("soon_title"))
            item.paragraph:SetDesc(L(item.descKey))
        end
    end

    SKXSetTabTitle(SettingsTab, L("tab_settings"))
    setSectionTitleSafe(InterfaceSection, L("settings_interface_title"))
    setSectionTitleSafe(ConfigSection, L("settings_config_title"))

    LangBtn:SetTitle(L("settings_lang_title"))
    ThemeDropdown:SetTitle(L("settings_theme_title"))

    ConfigFilePara:SetTitle(L("settings_config_file_title"))
    ConfigFilePara:SetDesc(L("settings_config_file_desc"))
    SaveBtn:SetTitle(L("settings_btn_save"))
    SaveBtn:SetDesc(L("settings_btn_save_desc"))
    LoadBtn:SetTitle(L("settings_btn_load"))
    LoadBtn:SetDesc(L("settings_btn_load_desc"))
    ResetBtn:SetTitle(L("settings_btn_reset"))
    ResetBtn:SetDesc(L("settings_btn_reset_desc"))
    renderSettings()
end)

if env.SKX then
    env.SKX.Tabs = {
        Home = HomeTab,
        Farm = FeatureTabs[1].tab,
        Fruits = FeatureTabs[2].tab,
        ESP = FeatureTabs[3].tab,
        Teleports = FeatureTabs[4].tab,
        Movement = FeatureTabs[5].tab,
        Settings = SettingsTab,
    }
    env.SKX.Settings = {
        Render = renderSettings,
        SetStatus = setConfigStatus,
        Elements = {
            CurrentPara = CurrentPara,
            LangBtn = LangBtn,
            ThemeDropdown = ThemeDropdown,
            SaveBtn = SaveBtn,
            LoadBtn = LoadBtn,
            ResetBtn = ResetBtn,
            ConfigStatusPara = ConfigStatusPara,
        },
    }
end
