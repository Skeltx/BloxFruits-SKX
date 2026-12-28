-- ============================================================
-- SKX Hub — Start (loader for Xeno)
--
-- Loads SKX.lua from the exact HEAD commit of main. The commit
-- SHA is resolved through the GitHub API and the file is fetched
-- from jsDelivr by SHA (raw.githubusercontent.com keeps serving
-- the previous copy for minutes after a push); raw-by-SHA and
-- statically are fallbacks, then the branch name as a last resort.
--
-- Puts the resolved ref into getgenv().SKXRef so the payload loads
-- lib/WindUI.lua from the same commit.
-- ============================================================

local OWNER = "Skeltx"
local REPO = "BloxFruits-SKX"
local BRANCH = "main"
local FILE = "SKX.lua"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local function join(...)
    return table.concat({ ... }, "")
end

local API = join("https://api.", "github", ".com/repos/", OWNER, "/", REPO, "/commits/", BRANCH)

local function httpGet(url)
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

local function resolveSha()
    local body = httpGet(API)
    return body and body:match('"sha"%s*:%s*"(%x+)"') or nil
end

local function download(ref)
    local mirrors = {
        join("https://cdn.jsdelivr.net/gh/", OWNER, "/", REPO, "@", ref, "/", FILE),
        join("https://raw.", "githubusercontent.com/", OWNER, "/", REPO, "/", ref, "/", FILE),
        join("https://cdn.statically.io/gh/", OWNER, "/", REPO, "/", ref, "/", FILE),
    }
    for _, url in ipairs(mirrors) do
        print("[SKX] fetching " .. url)
        local source = httpGet(url)
        if type(source) == "string" and #source > 1000 then
            return source
        end
        task.wait(0.15)
    end
    return nil
end

local function waitForCharacter(timeout)
    local lp = Players.LocalPlayer
    local deadline = os.clock() + (timeout or 90)
    while os.clock() < deadline do
        local c = lp and lp.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and c:FindFirstChild("HumanoidRootPart") then
            return true
        end
        task.wait(0.25)
    end
    return false
end

if not game:IsLoaded() then
    print("[SKX] waiting for the game to load...")
    game.Loaded:Wait()
end

local sha = resolveSha()
local refs = {}
if sha then
    table.insert(refs, sha)
end
table.insert(refs, BRANCH)

local source, usedRef
for _, ref in ipairs(refs) do
    source = download(ref)
    if source then
        usedRef = ref
        break
    end
end

if not source then
    error("[SKX] could not download " .. FILE .. " (all mirrors failed)")
end

local fn, compileErr = loadstring(source)
if not fn then
    error("[SKX] compile failed: " .. tostring(compileErr))
end

print("[SKX] waiting for character...")
if not waitForCharacter(90) then
    warn("[SKX] character did not spawn in 90s, running anyway")
end

getgenv().SKXRef = usedRef
print(("[SKX] running %s | %d bytes | ref %s"):format(FILE, #source, usedRef:sub(1, 12)))

if getgenv().SKXDryRun then
    print("[SKX] dry run: fetched and compiled, not executing")
    return
end

local ok, err = xpcall(fn, debug.traceback)
if not ok then
    warn("[SKX] runtime error: " .. tostring(err))
end
