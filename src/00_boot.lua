--[[
    SKX Hub — Blox Fruits
    v0.1 (dev) — stage 0: bootstrap
    Fragment 00_boot: services, lifecycle, WindUI shell.
]]

local SKX_VERSION = "v0.1"
local SKX_STAGE = 0
local SKX_PLACES = {
    [2753915549] = "Sea 1",
    [4442272183] = "Sea 2",
    [7449423635] = "Sea 3",
}

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")

local LP = Players.LocalPlayer
local env = getgenv()

-- Any re-execution invalidates the previous instance.
do
    local prev = env.SKXUnload
    if type(prev) == "function" then
        pcall(prev)
    end
end

local token = {}
env.SKXToken = token

local function alive()
    return env.SKXToken == token
end

local function log(...)
    print("[SKX]", ...)
end

local function fetch(url)
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if type(req) == "function" then
        local ok, res = pcall(req, { Url = url, Method = "GET" })
        if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0
            and (res.StatusCode == nil or res.StatusCode == 200) then
            return res.Body
        end
    end
    local ok, body = pcall(function()
        return game:HttpGet(url, true)
    end)
    if ok and type(body) == "string" and #body > 0 then
        return body
    end
    ok, body = pcall(function()
        return HttpService:GetAsync(url, true)
    end)
    if ok and type(body) == "string" and #body > 0 then
        return body
    end
    return nil
end

------------------------------------------------------------------------
-- WindUI 1.6.53 (vendored in this repo; loaded at the ref Start.lua resolved)
------------------------------------------------------------------------
local SKX_REPO = "Skeltx/BloxFruits-SKX"
local SKX_REF = (type(env.SKXRef) == "string" and env.SKXRef ~= "" and env.SKXRef) or "main"
local WindUI

do
    local rawBase = "https://raw." .. "githubusercontent.com/" .. SKX_REPO .. "/" .. SKX_REF .. "/"
    local jsdBase = "https://cdn.jsdelivr.net/gh/" .. SKX_REPO .. "@" .. SKX_REF .. "/"
    local urls = { rawBase .. "lib/WindUI.lua", jsdBase .. "lib/WindUI.lua" }
    local source, used
    for _, url in ipairs(urls) do
        local body = fetch(url)
        if type(body) == "string" and #body > 10000 then
            source, used = body, url
            break
        end
    end
    if not source then
        error("[SKX] WindUI download failed")
    end
    local fn, compileErr = loadstring(source)
    if not fn then
        error("[SKX] WindUI compile failed: " .. tostring(compileErr))
    end
    local ok, result = pcall(fn)
    if not ok or type(result) ~= "table" then
        error("[SKX] WindUI init failed: " .. tostring(result))
    end
    WindUI = result
    log("WindUI loaded from " .. tostring(used))
end

------------------------------------------------------------------------
-- Window (stage 0 shell)
------------------------------------------------------------------------
local Window = WindUI:CreateWindow({
    Title = "SKX Hub",
    Author = "by Skeltx",
    Folder = "Skeltx",
    Icon = "skull",
    Theme = "Dark",
    Size = UDim2.fromOffset(680, 480),
    MinSize = Vector2.new(560, 360),
    MaxSize = Vector2.new(900, 620),
    Resizable = true,
    Transparent = true,
    ToggleKey = Enum.KeyCode.RightControl,
    HideSearchBar = false,
})

local HomeTab = Window:Tab({ Title = "Home", Icon = "layout-dashboard" })
local IntroSection = HomeTab:Section({
    Title = "SKX Hub — Blox Fruits",
    Icon = "skull",
    Box = true,
    BoxBorder = true,
    Opened = true,
})

IntroSection:Paragraph({
    Title = ("Build %s — stage %d"):format(SKX_VERSION, SKX_STAGE),
    Desc = "Stage 0: WindUI shell. Diagnostics and feature modules arrive in the next stages.",
})
IntroSection:Divider()

local seaName = SKX_PLACES[game.PlaceId]
IntroSection:Paragraph({
    Title = "Session",
    Desc = ("Player: %s | PlaceId: %d%s"):format(
        LP and LP.Name or "?",
        game.PlaceId,
        seaName and (" (" .. seaName .. ")") or " (not Blox Fruits)"
    ),
})

------------------------------------------------------------------------
-- Lifecycle
------------------------------------------------------------------------
local function unload()
    if env.SKXToken ~= token then
        return
    end
    env.SKXToken = nil
    pcall(function()
        Window:Destroy()
    end)
    if env.SKXUnload == unload then
        env.SKXUnload = nil
    end
    if env.SKX == nil or env.SKX.Token == token then
        env.SKX = nil
    end
    log("unloaded")
end

env.SKXUnload = unload
env.SKX = {
    Version = SKX_VERSION,
    Stage = SKX_STAGE,
    Token = token,
    Window = Window,
    WindUI = WindUI,
    Unload = unload,
}

pcall(function()
    WindUI:Notify({
        Title = "SKX Hub",
        Content = ("Build %s loaded"):format(SKX_VERSION),
        Duration = 4,
        Icon = "skull",
    })
end)

log(("loaded %s (stage %d), place %d"):format(SKX_VERSION, SKX_STAGE, game.PlaceId))
