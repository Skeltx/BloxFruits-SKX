--[[
    SKX Hub — Blox Fruits
    v1.2 — stage 9: auto stats fix, nearby mob markers, low-HP anti-fall fix, codes dropdown, full unload on close
    Fragment 00_boot: services, lifecycle, logger, utils, scheduler, dump helpers.
]]

local SKX_VERSION = "v1.2"
local SKX_STAGE = 9
local SKX_DUMP_PREFIX = "SKX_diag_"
local SKX_PLACES = {
    [2753915549] = 1,
    [4442272183] = 2,
    [7449423635] = 3,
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

local SKX_LOGS = {}
local function SKXLog(level, ...)
    local parts = { ... }
    for i = 1, #parts do
        parts[i] = tostring(parts[i])
    end
    local msg = table.concat(parts, " ")
    local line = ("[%s] %s"):format(tostring(level or "INFO"), msg)
    SKX_LOGS[#SKX_LOGS + 1] = line
    if #SKX_LOGS > 200 then
        table.remove(SKX_LOGS, 1)
    end
    print("[SKX]", line)
end

local function log(...)
    SKXLog("INFO", ...)
end

local function SKXSafe(label, fn, ...)
    if type(fn) ~= "function" then
        return false, "not a function"
    end
    local ok, a, b = pcall(fn, ...)
    if not ok then
        SKXLog("ERROR", tostring(label or "safe"), a)
    end
    return ok, a, b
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
-- Global lookup (executor functions may live in getgenv() or _G)
------------------------------------------------------------------------
local function SKXGlobal(name)
    if type(name) ~= "string" then
        return nil
    end
    local ok, v = pcall(function()
        return env[name]
    end)
    if ok and v ~= nil then
        return v
    end
    ok, v = pcall(function()
        return rawget(_G, name)
    end)
    if ok and v ~= nil then
        return v
    end
    local gf = rawget(_G, "getfenv") or env.getfenv
    if type(gf) == "function" then
        ok, v = pcall(function()
            local g = gf(0)
            return g and g[name]
        end)
        if ok and v ~= nil then
            return v
        end
    end
    return nil
end

------------------------------------------------------------------------
-- Safe serializer for diagnostics dumps
------------------------------------------------------------------------
local function SKXSerialize(value, opts)
    opts = type(opts) == "table" and opts or {}
    local maxDepth = tonumber(opts.MaxDepth) or 6
    local maxItems = tonumber(opts.MaxItems) or 120
    local maxString = tonumber(opts.MaxString) or 800
    local indent = opts.Indent ~= false
    local seen = {}

    local function quote(s)
        s = s:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\r", "\\r"):gsub("\n", "\\n"):gsub("\t", "\\t")
        return '"' .. s .. '"'
    end

    local function fmt(v, depth)
        local tv = typeof(v)
        if tv == "nil" then
            return "nil"
        elseif tv == "boolean" or tv == "number" then
            return tostring(v)
        elseif tv == "string" then
            if #v > maxString then
                return quote(v:sub(1, maxString) .. ("...<+%d chars>"):format(#v - maxString))
            end
            return quote(v)
        elseif tv == "EnumItem" then
            return "Enum." .. tostring(v)
        elseif tv == "Vector2" or tv == "Vector3" or tv == "CFrame" or tv == "UDim2"
            or tv == "Color3" or tv == "BrickColor" or tv == "Instance" or tv == "RBXScriptSignal" then
            local ok, s = pcall(tostring, v)
            return ok and s or ("<" .. tv .. ">")
        elseif tv == "table" then
            if seen[v] then
                return "<cycle>"
            end
            if depth >= maxDepth then
                return "<table depth=" .. tostring(depth) .. ">"
            end
            seen[v] = true
            local keys = {}
            for k in pairs(v) do
                keys[#keys + 1] = k
            end
            table.sort(keys, function(a, b)
                local ta, tb = type(a), type(b)
                if ta ~= tb then
                    return ta < tb
                end
                if ta == "number" or ta == "string" then
                    return a < b
                end
                return tostring(a) < tostring(b)
            end)
            local parts = {}
            local total = #keys
            for i = 1, total do
                if i > maxItems then
                    parts[#parts + 1] = ("... +%d more"):format(total - maxItems)
                    break
                end
                local k = keys[i]
                local keyStr
                if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                    keyStr = k
                else
                    keyStr = "[" .. fmt(k, depth + 1) .. "]"
                end
                local ok, val = pcall(function()
                    return v[k]
                end)
                parts[#parts + 1] = keyStr .. " = " .. (ok and fmt(val, depth + 1) or "<error reading key>")
            end
            seen[v] = nil
            if indent and #parts > 0 then
                return "{\n" .. table.concat(parts, ",\n") .. "\n}"
            end
            return "{" .. table.concat(parts, ", ") .. "}"
        else
            local ok, s = pcall(tostring, v)
            return ok and tostring(s) or ("<" .. tv .. ">")
        end
    end

    local ok, res = pcall(fmt, value, 0)
    if ok then
        return tostring(res)
    end
    return "<serialize failed: " .. tostring(res) .. ">"
end

------------------------------------------------------------------------
-- Dump file helpers (Xeno writefile -> workspace root)
------------------------------------------------------------------------
local function SKXWriteFile(filename, content)
    filename = tostring(filename or "SKX_file.txt")
    content = type(content) == "string" and content or tostring(content)
    local writefileFn = SKXGlobal("writefile")
    if type(writefileFn) ~= "function" then
        return false, "writefile is not available", filename
    end
    local ok, err = pcall(writefileFn, filename, content)
    if not ok then
        return false, tostring(err), filename
    end
    return true, filename, #content
end

local function SKXWriteDump(filename, content)
    filename = tostring(filename or (SKX_DUMP_PREFIX .. "dump.txt"))
    if not filename:match("^SKX_diag_") then
        filename = SKX_DUMP_PREFIX .. filename
    end
    return SKXWriteFile(filename, content)
end

local function SKXReadDump(filename)
    local readfileFn = SKXGlobal("readfile")
    if type(readfileFn) ~= "function" then
        return false, "readfile is not available"
    end
    local ok, data = pcall(readfileFn, filename)
    if not ok then
        return false, tostring(data)
    end
    return true, data
end

local function SKXFileExists(filename)
    local isfileFn = SKXGlobal("isfile")
    if type(isfileFn) ~= "function" then
        return false, "isfile is not available"
    end
    local ok, res = pcall(isfileFn, filename)
    return ok and res == true, res
end

------------------------------------------------------------------------
-- WindUI 1.6.53 (vendored in this repo; loaded at the ref Start.lua resolved)
------------------------------------------------------------------------
local SKX_REPO = "Skeltx/BloxFruits-SKX"
local SKX_REF = (type(env.SKXRef) == "string" and env.SKXRef ~= "" and env.SKXRef) or "main"
local WindUI
local Window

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
-- Scheduler (Heartbeat based, cleaned up on unload)
------------------------------------------------------------------------
local SKX_SCHED = {
    tasks = {},
    nextId = 0,
    conn = nil,
}

local function SKX_StepScheduler(dt)
    if not alive() then
        return
    end
    local tasks = SKX_SCHED.tasks
    for i = #tasks, 1, -1 do
        local t = tasks[i]
        if t then
            t.elapsed = t.elapsed + dt
            if t.elapsed >= t.interval then
                t.elapsed = 0
                if t.once then
                    table.remove(tasks, i)
                end
                local ok, err = pcall(t.fn, dt)
                if not ok then
                    SKXLog("ERROR", "scheduler task '" .. tostring(t.name) .. "': " .. tostring(err))
                end
            end
        end
    end
end

local function SKX_EnsureScheduler()
    if SKX_SCHED.conn then
        return true
    end
    local ok, conn = pcall(function()
        return RunService.Heartbeat:Connect(SKX_StepScheduler)
    end)
    if ok and conn then
        SKX_SCHED.conn = conn
        return true
    end
    SKXLog("ERROR", "scheduler connect failed: " .. tostring(conn))
    return false
end

local function SKXSchedule(interval, fn, opts)
    if type(interval) ~= "number" or interval <= 0 then
        interval = 1
    end
    if type(fn) ~= "function" then
        return nil
    end
    opts = type(opts) == "table" and opts or {}
    SKX_SCHED.nextId = SKX_SCHED.nextId + 1
    local id = SKX_SCHED.nextId
    SKX_SCHED.tasks[#SKX_SCHED.tasks + 1] = {
        id = id,
        interval = interval,
        elapsed = opts.Immediate and interval or 0,
        fn = fn,
        name = tostring(opts.Name or ("task#" .. tostring(id))),
        once = opts.Once == true,
    }
    SKX_EnsureScheduler()
    return id
end

local function SKXEvery(interval, fn, opts)
    opts = type(opts) == "table" and opts or {}
    opts.Once = false
    return SKXSchedule(interval, fn, opts)
end

local function SKXAfter(delay, fn, opts)
    opts = type(opts) == "table" and opts or {}
    opts.Once = true
    return SKXSchedule(delay, fn, opts)
end

local function SKXCancel(id)
    for i = #SKX_SCHED.tasks, 1, -1 do
        if SKX_SCHED.tasks[i].id == id then
            table.remove(SKX_SCHED.tasks, i)
            return true
        end
    end
    return false
end

------------------------------------------------------------------------
-- Lifecycle / unload
------------------------------------------------------------------------
local SKX_CLEANUPS = {}

local function SKXOnUnload(fn)
    if type(fn) == "function" then
        SKX_CLEANUPS[#SKX_CLEANUPS + 1] = fn
    end
end

local function unload()
    if env.SKXToken ~= token then
        return
    end
    env.SKXToken = nil

    if SKX_SCHED.conn then
        pcall(function()
            SKX_SCHED.conn:Disconnect()
        end)
        SKX_SCHED.conn = nil
    end
    SKX_SCHED.tasks = {}

    for i = #SKX_CLEANUPS, 1, -1 do
        pcall(SKX_CLEANUPS[i])
    end
    SKX_CLEANUPS = {}

    if Window then
        pcall(function()
            Window:Destroy()
        end)
    end
    Window = nil

    if env.SKXUnload == unload then
        env.SKXUnload = nil
    end
    if env.SKX == nil or env.SKX.Token == token then
        env.SKX = nil
    end
    log("unloaded")
end

env.SKXUnload = unload

local SKXState = {
    Version = SKX_VERSION,
    Stage = SKX_STAGE,
    Token = token,
    Unload = unload,
    Logs = SKX_LOGS,
    Places = SKX_PLACES,
    Scheduler = {
        Every = SKXEvery,
        After = SKXAfter,
        Cancel = SKXCancel,
        Count = function()
            return #SKX_SCHED.tasks
        end,
    },
    Serialize = SKXSerialize,
    WriteFile = SKXWriteFile,
    WriteDump = SKXWriteDump,
    ReadFile = SKXReadDump,
    ReadDump = SKXReadDump,
    FileExists = SKXFileExists,
    Safe = SKXSafe,
    Global = SKXGlobal,
    OnUnload = SKXOnUnload,
    Log = SKXLog,
}
env.SKX = SKXState
