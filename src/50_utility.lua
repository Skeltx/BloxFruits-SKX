--[[
    Fragment 50_utility: Settings extras — FPS Boost (QualityLevel / GlobalShadows / setfpscap),
    menu toggle key (WindUI Keybind + Window:SetToggleKey), Rejoin and Unload.

    Executor functions (settings, setfpscap) are looked up through SKXGlobal with fallbacks.
    All game/UI calls are wrapped in pcall. [UNVERIFIED] until checked in Xeno.
]]

if true then (function()
local UtilityState = {
    FpsBoost = false,
    FpsCap = 240,
    MenuKey = "RightControl",
    QualityBefore = nil,
    ShadowsBefore = nil,
    LastError = "",
    Applied = false,
}

local UtilityUI = {}
local Utility = {}

local function UtilityNotify(titleKey, content, icon, duration)
    pcall(function()
        WindUI:Notify({
            Title = L(titleKey),
            Content = tostring(content or ""),
            Duration = tonumber(duration) or 4,
            Icon = icon or "zap",
        })
    end)
end

local function UtilityLighting()
    local ok, lighting = pcall(function()
        return game:GetService("Lighting")
    end)
    if ok then
        return lighting
    end
    return nil
end

local function UtilitySettingsObj()
    local fn = SKXGlobal("settings")
    if type(fn) ~= "function" then
        return nil, nil
    end
    local ok, obj = pcall(fn)
    if ok and obj ~= nil then
        return obj, fn
    end
    return nil, fn
end

local function UtilitySetFpsCap(n)
    local fn = SKXGlobal("setfpscap")
    if type(fn) ~= "function" then
        return false, "no setfpscap"
    end
    local ok, err = pcall(fn, tonumber(n) or 60)
    if not ok then
        return false, tostring(err)
    end
    return true
end

function Utility.ApplyFpsBoost(on)
    on = on == true
    if on == UtilityState.FpsBoost and UtilityState.Applied then
        return true
    end
    local lighting = UtilityLighting()
    if on then
        local s = UtilitySettingsObj()
        if s and s.Rendering then
            local okQ, prevQ = pcall(function()
                return s.Rendering.QualityLevel
            end)
            if okQ then
                UtilityState.QualityBefore = prevQ
            end
            local okSet, errSet = pcall(function()
                s.Rendering.QualityLevel = Enum.QualityLevel.Level01
            end)
            if not okSet then
                UtilityState.LastError = "quality: " .. tostring(errSet)
            end
        end
        if lighting then
            local okS, prevS = pcall(function()
                return lighting.GlobalShadows
            end)
            if okS then
                UtilityState.ShadowsBefore = prevS
            end
            local okSet, errSet = pcall(function()
                lighting.GlobalShadows = false
            end)
            if not okSet then
                UtilityState.LastError = "shadows: " .. tostring(errSet)
            end
        end
        local okCap, capErr = UtilitySetFpsCap(UtilityState.FpsCap)
        if not okCap then
            UtilityState.LastError = capErr
        end
        UtilityState.FpsBoost = true
        UtilityState.Applied = true
        log(("utility: fps boost ON (cap=%s)"):format(tostring(UtilityState.FpsCap)))
        return true
    end
    local s = UtilitySettingsObj()
    if s and s.Rendering and UtilityState.QualityBefore ~= nil then
        pcall(function()
            s.Rendering.QualityLevel = UtilityState.QualityBefore
        end)
    end
    if lighting and UtilityState.ShadowsBefore ~= nil then
        pcall(function()
            lighting.GlobalShadows = UtilityState.ShadowsBefore
        end)
    end
    if UtilityState.FpsCap ~= 60 then
        pcall(UtilitySetFpsCap, 60)
    end
    UtilityState.QualityBefore = nil
    UtilityState.ShadowsBefore = nil
    UtilityState.FpsBoost = false
    UtilityState.Applied = false
    log("utility: fps boost OFF")
    return true
end

function Utility.SetFpsCap(n)
    n = tonumber(n)
    if not n then
        return
    end
    UtilityState.FpsCap = math.clamp(math.floor(n + 0.5), 30, 360)
    if UtilityState.FpsBoost then
        local ok, err = UtilitySetFpsCap(UtilityState.FpsCap)
        if not ok then
            UtilityState.LastError = tostring(err)
        end
    end
end

function Utility.ApplyMenuKey(name)
    if type(name) ~= "string" or name == "" then
        return false, "bad key"
    end
    if name:sub(1, 5):lower() == "mouse" then
        return false, "mouse button is not a window toggle key"
    end
    local okEnum, keyCode = pcall(function()
        return Enum.KeyCode[name]
    end)
    if not okEnum or not keyCode then
        return false, "not a keyboard key"
    end
    local okSet, errSet = pcall(function()
        Window:SetToggleKey(keyCode)
    end)
    if not okSet then
        return false, tostring(errSet)
    end
    UtilityState.MenuKey = name
    return true
end

function Utility.Rejoin()
    local ok, err = pcall(function()
        TeleportService:Teleport(game.PlaceId, LP)
    end)
    if ok then
        log(("utility: rejoin -> place %d"):format(game.PlaceId))
        UtilityNotify("util_rejoin_notify_title", L("util_rejoin_started"), "log-out", 4)
        return true
    end
    local msg = tostring(err)
    UtilityState.LastError = msg
    log("utility: rejoin error: " .. msg)
    UtilityNotify("util_rejoin_notify_title", L("util_error_tpl", msg), "x", 5)
    return false, msg
end

function Utility.Unload()
    log("utility: unload requested")
    task.spawn(function()
        task.wait(0.15)
        local fn = env.SKXUnload
        if type(fn) ~= "function" and env.SKX then
            fn = env.SKX.Unload
        end
        if type(fn) == "function" then
            pcall(fn)
        end
    end)
    return true
end

function Utility.StatusText()
    local s = UtilitySettingsObj()
    local quality = L("util_none")
    if s and s.Rendering then
        local okQ, q = pcall(function()
            return s.Rendering.QualityLevel
        end)
        if okQ and q ~= nil then
            quality = tostring(q)
        end
    end
    local shadows = L("util_none")
    local lighting = UtilityLighting()
    if lighting then
        local okS, v = pcall(function()
            return lighting.GlobalShadows
        end)
        if okS then
            shadows = v and L("util_on") or L("util_off")
        end
    end
    local capFn = SKXGlobal("setfpscap")
    local capText = type(capFn) == "function" and tostring(UtilityState.FpsCap) or L("util_unavailable")
    local boostText = UtilityState.FpsBoost and L("util_on") or L("util_off")
    return L("util_fps_status_tpl", boostText, quality, shadows, capText)
end

function Utility.RefreshPanels()
    if not UtilityUI.StatusPara then
        return
    end
    pcall(function()
        UtilityUI.StatusPara:SetTitle(L("util_fps_status_title"))
        UtilityUI.StatusPara:SetDesc(Utility.StatusText())
    end)
    if UtilityUI.MenuKeyBind then
        pcall(function()
            UtilityUI.MenuKeyBind:SetDesc(L("util_menu_key_desc", UtilityState.MenuKey))
        end)
    end
end

SKXEvery(0.5, function()
    if not alive() then
        return
    end
    -- Menu keybind: WindUI Keybind callbacks fire on key press, not on assignment,
    -- so poll its Value and apply it to the window toggle key.
    if UtilityUI.MenuKeyBind and type(UtilityUI.MenuKeyBind.Value) == "string" then
        local v = UtilityUI.MenuKeyBind.Value
        if v ~= UtilityState.MenuKey then
            local ok, err = Utility.ApplyMenuKey(v)
            if ok then
                log("utility: menu key -> " .. v)
                Utility.RefreshPanels()
            else
                log("utility: menu key rejected (" .. tostring(v) .. "): " .. tostring(err))
                pcall(function()
                    UtilityUI.MenuKeyBind:Set(UtilityState.MenuKey)
                end)
            end
        end
    end
    Utility.RefreshPanels()
end, { Name = "utility_panels" })

SKXOnUnload(function()
    if UtilityState.FpsBoost then
        pcall(Utility.ApplyFpsBoost, false)
    end
    UtilityState.FpsBoost = false
end)

if env.SKX then
    env.SKX.Utility = {
        State = UtilityState,
        ApplyFpsBoost = Utility.ApplyFpsBoost,
        SetFpsCap = Utility.SetFpsCap,
        ApplyMenuKey = Utility.ApplyMenuKey,
        Rejoin = Utility.Rejoin,
        Unload = Utility.Unload,
        StatusText = Utility.StatusText,
    }
end

------------------------------------------------------------------------
-- UI: Settings tab additions (Performance + Menu/Session)
------------------------------------------------------------------------
if SettingsTab then
    local ui = UtilityUI
    ui.PerfSection = SettingsTab:Section({
        Title = L("util_perf_section_title"),
        Icon = "zap",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.FpsToggle = ui.PerfSection:Toggle({
        Title = L("util_fps_toggle"),
        Desc = L("util_fps_toggle_desc"),
        Value = false,
        Icon = "zap",
        Callback = function(v)
            if not alive() then
                return
            end
            Utility.ApplyFpsBoost(v == true)
            Utility.RefreshPanels()
        end,
    })
    ui.FpsCapSlider = ui.PerfSection:Slider({
        Title = L("util_fpscap_slider"),
        Desc = L("util_fpscap_slider_desc"),
        Value = { Min = 30, Max = 360, Default = 240 },
        Step = 10,
        Callback = function(v)
            if not alive() then
                return
            end
            Utility.SetFpsCap(v)
            Utility.RefreshPanels()
        end,
    })
    ui.StatusPara = ui.PerfSection:Paragraph({
        Title = L("util_fps_status_title"),
        Desc = "",
    })

    ui.SessionSection = SettingsTab:Section({
        Title = L("util_menu_section_title"),
        Icon = "keyboard",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.MenuKeyBind = ui.SessionSection:Keybind({
        Title = L("util_menu_key_title"),
        Desc = L("util_menu_key_desc", UtilityState.MenuKey),
        Value = UtilityState.MenuKey,
        Icon = "keyboard",
        Callback = function() end,
    })
    ui.RejoinBtn = ui.SessionSection:Button({
        Title = L("util_rejoin_btn"),
        Desc = L("util_rejoin_btn_desc"),
        Icon = "log-out",
        Callback = function()
            if not alive() then
                return
            end
            Utility.Rejoin()
        end,
    })
    ui.UnloadBtn = ui.SessionSection:Button({
        Title = L("util_unload_btn"),
        Desc = L("util_unload_btn_desc"),
        Icon = "power",
        Callback = function()
            Utility.Unload()
        end,
    })

    pcall(Utility.ApplyMenuKey, UtilityState.MenuKey)

    SKXBindText(function()
        setSectionTitleSafe(ui.PerfSection, L("util_perf_section_title"))
        setSectionTitleSafe(ui.SessionSection, L("util_menu_section_title"))
        local function setEl(el, titleKey, descKey, descArgs)
            if not el then
                return
            end
            pcall(function()
                el:SetTitle(L(titleKey))
                if descKey then
                    if descArgs then
                        el:SetDesc(L(descKey, table.unpack(descArgs)))
                    else
                        el:SetDesc(L(descKey))
                    end
                end
            end)
        end
        setEl(ui.FpsToggle, "util_fps_toggle", "util_fps_toggle_desc")
        setEl(ui.FpsCapSlider, "util_fpscap_slider", "util_fpscap_slider_desc")
        -- Keybind title/desc: bind to element if it forwards SetTitle/SetDesc; ignore if not.
        if ui.MenuKeyBind then
            pcall(function()
                ui.MenuKeyBind:SetTitle(L("util_menu_key_title"))
            end)
            pcall(function()
                ui.MenuKeyBind:SetDesc(L("util_menu_key_desc", UtilityState.MenuKey))
            end)
        end
        setEl(ui.RejoinBtn, "util_rejoin_btn", "util_rejoin_btn_desc")
        setEl(ui.UnloadBtn, "util_unload_btn", "util_unload_btn_desc")
        Utility.RefreshPanels()
    end)
end
end)()
end
