--[[
    Fragment 20_home: WindUI window shell + Home tab.
]]

local function SKXSetTabTitle(tab, text)
    if not tab then
        return
    end
    tab.Title = text
    pcall(function()
        local main = tab.UIElements and tab.UIElements.Main
        if not main then
            return
        end
        local frame = main:FindFirstChild("Frame")
        local label = frame and frame:FindFirstChild("TextLabel")
        if label then
            label.Text = text
        end
    end)
end

Window = WindUI:CreateWindow({
    Title = L("window_title"),
    Author = "by Skeltx",
    Folder = "Skeltx",
    Icon = "skull",
    Theme = SKXGetTheme(),
    Size = UDim2.fromOffset(680, 480),
    MinSize = Vector2.new(560, 360),
    MaxSize = Vector2.new(900, 620),
    Resizable = true,
    Transparent = true,
    ToggleKey = Enum.KeyCode.RightControl,
    HideSearchBar = false,
})

if env.SKX then
    env.SKX.Window = Window
    env.SKX.WindUI = WindUI
end

-- Closing the WindUI window (X -> confirm) destroys it for good: run the full
-- unload so every feature (farm, combat, movement, fly, ESP, teleports, fruits,
-- FPS boost, connections) turns off instead of silently staying active.
-- Hiding via the toggle key only calls Close(), not Destroy(), so it does NOT
-- trigger this callback.
pcall(function()
    if type(Window.OnDestroy) == "function" then
        Window:OnDestroy(function()
            local fn = env.SKXUnload
            if type(fn) ~= "function" and env.SKX then
                fn = env.SKX.Unload
            end
            if type(fn) == "function" then
                pcall(fn)
            end
        end)
    end
end)

local HomeTab = Window:Tab({ Title = L("tab_home"), Icon = "layout-dashboard" })
local IntroSection = HomeTab:Section({
    Title = L("home_section_title"),
    Icon = "skull",
    Box = true,
    BoxBorder = true,
    Opened = true,
})

local BuildPara = IntroSection:Paragraph({
    Title = L("home_build_title", SKX_VERSION, SKX_STAGE),
    Desc = L("home_build_desc"),
})

IntroSection:Divider()

local SessionPara = IntroSection:Paragraph({
    Title = L("home_session_title"),
    Desc = L("home_session_desc", LP and LP.Name or "?", game.PlaceId, L("sea_unknown")),
})

IntroSection:Divider()

local LangButton = IntroSection:Button({
    Title = L("home_lang_title"),
    Desc = L("home_lang_desc", L("lang_name_ru")),
    Icon = "languages",
    Callback = function()
        if SKXGetLanguage() == "ru" then
            SKXSetLanguage("en")
        else
            SKXSetLanguage("ru")
        end
    end,
})

SKXBindText(function()
    SKXSetTabTitle(HomeTab, L("tab_home"))
    BuildPara:SetTitle(L("home_build_title", SKX_VERSION, SKX_STAGE))
    BuildPara:SetDesc(L("home_build_desc"))
    SessionPara:SetTitle(L("home_session_title"))
    local seaNum = SKX_PLACES[game.PlaceId]
    local seaText = seaNum and L("sea_n", seaNum) or L("sea_unknown")
    SessionPara:SetDesc(L("home_session_desc", LP and LP.Name or "?", game.PlaceId, seaText))
    LangButton:SetTitle(L("home_lang_title"))
    local langKey = SKXGetLanguage() == "ru" and "lang_name_ru" or "lang_name_en"
    LangButton:SetDesc(L("home_lang_desc", L(langKey)))
end)

pcall(function()
    WindUI:Notify({
        Title = L("window_title"),
        Content = L("notify_loaded_content", SKX_VERSION),
        Duration = 4,
        Icon = "skull",
    })
end)

log(("loaded %s (stage %d), place %d"):format(SKX_VERSION, SKX_STAGE, game.PlaceId))
