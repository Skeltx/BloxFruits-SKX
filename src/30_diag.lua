--[[
    Fragment 30_diag: self-check + dumps (SKX_diag_*.txt) + Diagnostics tab.
    Output files go to Xeno workspace (writefile relative path).
]]

local Workspace = game:GetService("Workspace")

local FILE_EXECUTOR = "SKX_diag_executor.txt"
local FILE_GAME = "SKX_diag_game.txt"
local FILE_QUESTS = "SKX_diag_quests.txt"
local FILE_WORLD = "SKX_diag_world.txt"
local FILE_ERROR = "SKX_diag_error.txt"

local EXEC_FEATURES = {
    "writefile", "readfile", "isfile", "listfiles", "makefolder", "delfile", "appendfile",
    "getgenv", "getrenv", "getsenv", "getgc", "getreg", "getrawmetatable", "setreadonly", "isreadonly",
    "hookmetamethod", "hookfunction", "newcclosure", "getnamecallmethod", "setnamecallmethod",
    "getconnections", "firesignal", "fireclickdetector", "firetouchinterest", "fireproximityprompt",
    "Drawing", "sethiddenproperty", "gethiddenproperty", "setsimulationradius", "setfpscap",
    "gethui", "protectgui", "syn", "http", "request", "http_request", "getcustomasset",
    "queue_on_teleport", "setclipboard", "toclipboard", "identifyexecutor", "getexecutorname",
    "isnetworkowner", "clr", "clear", "checkcaller", "iscclosure", "islclosure", "decompile",
    "getcallingscript", "getscriptbytecode", "getloadedmodules", "getnilinstances",
    "setthreadidentity", "getthreadidentity", "getinitiator", "getinstances", "getactors",
    "getmemory", "getfpscap", "getfps", "setclipboard",
}

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
local function addLine(out, s)
    out[#out + 1] = tostring(s or "")
end

local function addHeader(out, title)
    out[#out + 1] = ""
    out[#out + 1] = "=== " .. tostring(title) .. " ==="
end

local function yn(flag)
    return flag and L("diag_yes") or L("diag_no")
end

local function safeGet(obj, prop)
    if obj == nil then
        return nil
    end
    local ok, v = pcall(function()
        return obj[prop]
    end)
    if ok then
        return v
    end
    return nil
end

local function valueToString(v)
    local tv = typeof(v)
    if tv == "nil" or tv == "string" or tv == "number" or tv == "boolean" then
        return tostring(v)
    end
    return SKXSerialize(v, { MaxDepth = 2, MaxItems = 12, MaxString = 200, Indent = false })
end

local function instanceLine(inst)
    local okName, name = pcall(function()
        return inst.Name
    end)
    local okCls, cls = pcall(function()
        return inst.ClassName
    end)
    local okFull, full = pcall(function()
        return inst:GetFullName()
    end)
    return (okName and name or "?") .. " [" .. (okCls and cls or "?") .. "] path=" .. (okFull and full or "?")
end

local function listChildren(out, inst, limit, label)
    addHeader(out, label or "children")
    if not inst then
        addLine(out, "(missing)")
        return
    end
    local ok, children = pcall(function()
        return inst:GetChildren()
    end)
    if not ok then
        addLine(out, "GetChildren error: " .. tostring(children))
        return
    end
    addLine(out, ("count: %d"):format(#children))
    local maxN = math.min(#children, limit or 100)
    for i = 1, maxN do
        local c = children[i]
        local extra = ""
        local okVal, val = pcall(function()
            if c:IsA("ValueBase") then
                return c.Value
            end
            return nil
        end)
        if okVal and val ~= nil then
            extra = " Value=" .. valueToString(val)
        end
        addLine(out, ("  - %s%s"):format(instanceLine(c), extra))
    end
    if #children > maxN then
        addLine(out, ("  ... +%d more"):format(#children - maxN))
    end
end

local function findDescendantsNamed(root, target, limit)
    local found = {}
    if not root then
        return found
    end
    local ok, desc = pcall(function()
        return root:GetDescendants()
    end)
    if not ok then
        return found
    end
    for _, d in ipairs(desc) do
        if d.Name == target then
            found[#found + 1] = d
            if #found >= (limit or 10) then
                break
            end
        end
    end
    return found
end

local function getExecutorInfo()
    local name, ver = "?", ""
    local fn = SKXGlobal("identifyexecutor") or SKXGlobal("getexecutorname")
    if type(fn) == "function" then
        local ok, a, b = pcall(fn)
        if ok and a ~= nil then
            name = tostring(a)
        end
        if ok and b ~= nil then
            ver = tostring(b)
        end
    end
    return name, ver
end

local function collectSelfCheck()
    local features = {}
    local available = 0
    for _, name in ipairs(EXEC_FEATURES) do
        local v = SKXGlobal(name)
        local present = v ~= nil and v ~= false
        features[name] = present
        if present then
            available = available + 1
        end
    end

    local execName, execVer = getExecutorInfo()
    local writefileFn = SKXGlobal("writefile")
    local readfileFn = SKXGlobal("readfile")
    local isfileFn = SKXGlobal("isfile")
    local listfilesFn = SKXGlobal("listfiles")
    local makefolderFn = SKXGlobal("makefolder")
    local delfileFn = SKXGlobal("delfile")

    local synOk, synReq = pcall(function()
        return syn and syn.request
    end)
    local httpOk, httpReq = pcall(function()
        return http and http.request
    end)

    local out = {}
    addLine(out, "SKX EXECUTOR SELF-CHECK")
    addLine(out, "time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    addLine(out, "build: " .. SKX_VERSION .. " (stage " .. tostring(SKX_STAGE) .. ")")
    addLine(out, "executor: " .. execName .. ((execVer ~= "" and (" " .. execVer)) or ""))
    addLine(out, "placeId: " .. tostring(game.PlaceId))
    addLine(out, "jobId: " .. tostring(game.JobId))
    addLine(out, "player: " .. tostring(LP and LP.Name or "?"))
    addLine(out, "")
    addLine(out, "--- functions ---")
    for _, name in ipairs(EXEC_FEATURES) do
        addLine(out, name .. " = " .. tostring(features[name]))
    end
    addLine(out, "")
    addLine(out, "--- request alternatives ---")
    addLine(out, "request = " .. tostring(type(SKXGlobal("request")) == "function"))
    addLine(out, "http_request = " .. tostring(type(SKXGlobal("http_request")) == "function"))
    addLine(out, "syn.request = " .. tostring(synOk and type(synReq) == "function"))
    addLine(out, "http.request = " .. tostring(httpOk and type(httpReq) == "function"))
    addLine(out, "")
    addLine(out, "--- file test ---")
    addLine(out, "writefile function = " .. tostring(type(writefileFn) == "function"))
    addLine(out, "readfile function = " .. tostring(type(readfileFn) == "function"))
    addLine(out, "isfile function = " .. tostring(type(isfileFn) == "function"))
    addLine(out, "listfiles function = " .. tostring(type(listfilesFn) == "function"))
    addLine(out, "makefolder function = " .. tostring(type(makefolderFn) == "function"))
    addLine(out, "delfile function = " .. tostring(type(delfileFn) == "function"))

    local baseText = table.concat(out, "\n") .. "\n"
    local writeOk, writeErr = false, nil
    local readOk, readErr, existsOk = false, nil, false

    if type(writefileFn) == "function" then
        local ok, err = pcall(writefileFn, FILE_EXECUTOR, baseText)
        writeOk = ok
        if not ok then
            writeErr = tostring(err)
        end
    else
        writeErr = "writefile is not available"
    end

    if type(isfileFn) == "function" then
        local ok, res = pcall(isfileFn, FILE_EXECUTOR)
        existsOk = ok and res == true
    end

    if type(readfileFn) == "function" and writeOk then
        local ok, data = pcall(readfileFn, FILE_EXECUTOR)
        if not ok then
            readErr = tostring(data)
        elseif type(data) ~= "string" then
            readErr = "readfile returned " .. typeof(data)
        elseif data ~= baseText then
            readErr = ("content mismatch (%d vs %d bytes)"):format(#data, #baseText)
        else
            readOk = true
        end
    elseif not writeOk then
        readErr = "skipped: write failed"
    end

    addLine(out, "writefile_ok = " .. tostring(writeOk) .. (writeErr and (" (" .. tostring(writeErr) .. ")") or ""))
    addLine(out, "isfile_after_write = " .. tostring(existsOk))
    addLine(out, "readfile_roundtrip = " .. tostring(readOk) .. (readErr and (" (" .. tostring(readErr) .. ")") or ""))
    addLine(out, "file = " .. FILE_EXECUTOR)
    local finalText = table.concat(out, "\n") .. "\n"
    if writeOk then
        local wOk, _, wSize = SKXWriteDump(FILE_EXECUTOR, finalText)
        if wOk then
            log(("self-check saved: %s (%d bytes)"):format(FILE_EXECUTOR, wSize or #finalText))
        end
    end

    return {
        text = finalText,
        features = features,
        available = available,
        total = #EXEC_FEATURES,
        execName = execName,
        execVer = execVer,
        writeOk = writeOk,
        readOk = readOk,
        existsOk = existsOk,
        listfilesOk = type(listfilesFn) == "function",
        wroteFile = writeOk,
        writeErr = writeErr,
        readErr = readErr,
    }
end

-- Requiring a game ModuleScript may yield; never let the dump hang on it.
local function requireWithTimeout(inst, timeoutSec)
    if not inst then
        return false, "instance is missing"
    end
    local done, ok, result = false, false, nil
    local okSpawn, spawnErr = pcall(function()
        task.spawn(function()
            local callOk, callRes = pcall(require, inst)
            ok, result = callOk, callRes
            done = true
        end)
    end)
    if not okSpawn then
        return false, tostring(spawnErr)
    end
    local timeout = tonumber(timeoutSec) or 3
    local deadline = os.clock() + timeout
    while not done and os.clock() < deadline do
        task.wait(0.05)
    end
    if not done then
        return false, ("require timed out after %.1fs"):format(timeout)
    end
    return ok, result
end

local function collectQuests(timeoutSec)
    local data = { inst = nil, required = false, err = nil, value = nil }
    local inst = RS:FindFirstChild("Quests")
    if not inst then
        local found = findDescendantsNamed(RS, "Quests", 5)
        inst = found[1]
    end
    data.inst = inst
    if not inst then
        data.err = "Quests not found under ReplicatedStorage"
        return data
    end
    if inst.ClassName ~= "ModuleScript" then
        data.err = "Quests is " .. tostring(inst.ClassName) .. ", not ModuleScript"
        return data
    end
    local ok, res = requireWithTimeout(inst, timeoutSec or 3)
    if ok then
        data.required = true
        data.value = res
    else
        data.err = tostring(res)
    end
    return data
end

local function collectNet(timeoutSec)
    local data = { inst = nil, required = false, err = nil, value = nil }
    local Modules = RS:FindFirstChild("Modules")
    local inst = Modules and Modules:FindFirstChild("Net")
    data.inst = inst
    if not inst then
        data.err = "Modules.Net not found"
        return data
    end
    if inst.ClassName ~= "ModuleScript" then
        data.err = "Net is " .. tostring(inst.ClassName) .. ", not ModuleScript"
        return data
    end
    local ok, res = requireWithTimeout(inst, timeoutSec or 3)
    if ok then
        data.required = true
        data.value = res
    else
        data.err = tostring(res)
    end
    return data
end

local function buildQuestsText(q)
    local out = {}
    addLine(out, "SKX QUESTS DUMP")
    addLine(out, "time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    addHeader(out, "module")
    if q.inst then
        addLine(out, instanceLine(q.inst))
    else
        addLine(out, "(Quests not found)")
    end
    addLine(out, "require_ok: " .. tostring(q.required))
    if q.err then
        addLine(out, "error: " .. tostring(q.err))
    end

    if q.required and type(q.value) == "table" then
        local keys = {}
        for k in pairs(q.value) do
            keys[#keys + 1] = k
        end
        table.sort(keys, function(a, b)
            return tostring(a) < tostring(b)
        end)
        addHeader(out, "summary")
        addLine(out, "top_level_count: " .. tostring(#keys))
        for _, k in ipairs(keys) do
            local v = q.value[k]
            local line = "- " .. tostring(k) .. " [" .. typeof(v) .. "]"
            if type(v) == "table" then
                local n = 0
                local firstIdx, lastIdx = nil, nil
                for ik in pairs(v) do
                    n = n + 1
                    if type(ik) == "number" then
                        if firstIdx == nil or ik < firstIdx then firstIdx = ik end
                        if lastIdx == nil or ik > lastIdx then lastIdx = ik end
                    end
                end
                line = line .. " entries=" .. tostring(n)
                if firstIdx then
                    line = line .. " numeric_range=" .. tostring(firstIdx) .. ".." .. tostring(lastIdx)
                end
            elseif type(v) ~= "function" then
                line = line .. " = " .. valueToString(v)
            end
            addLine(out, line)
        end
        addHeader(out, "full_dump")
        local dump = SKXSerialize(q.value, { MaxDepth = 12, MaxItems = 1000, MaxString = 1000 })
        if #dump > 600000 then
            dump = dump:sub(1, 600000) .. "\n...<truncated at 600000 chars>"
        end
        addLine(out, dump)
    elseif q.required then
        addLine(out, "require result: " .. SKXSerialize(q.value, { MaxDepth = 4, MaxItems = 100, Indent = false }))
    end
    return table.concat(out, "\n") .. "\n"
end

local function addToolList(out, container, label)
    addHeader(out, label)
    if not container then
        addLine(out, "(missing)")
        return
    end
    local ok, children = pcall(function()
        return container:GetChildren()
    end)
    if not ok then
        addLine(out, "GetChildren error: " .. tostring(children))
        return
    end
    addLine(out, ("count: %d"):format(#children))
    for _, item in ipairs(children) do
        local bits = { instanceLine(item) }
        local okTip, tip = pcall(function()
            return item.ToolTip
        end)
        if okTip and tip ~= nil then
            bits[#bits + 1] = "ToolTip=" .. tostring(tip)
        end
        local okAttr, attrs = pcall(function()
            return item:GetAttributes()
        end)
        if okAttr and type(attrs) == "table" then
            local keys = {}
            for k in pairs(attrs) do
                keys[#keys + 1] = k
            end
            table.sort(keys, function(a, b)
                return tostring(a) < tostring(b)
            end)
            local shown = math.min(#keys, 12)
            for i = 1, shown do
                local k = keys[i]
                bits[#bits + 1] = tostring(k) .. "=" .. valueToString(attrs[k])
            end
            if #keys > shown then
                bits[#bits + 1] = ("+%d attrs"):format(#keys - shown)
            end
        end
        addLine(out, "  - " .. table.concat(bits, " | "))
    end
end

local function buildGameText(q, net)
    local out = {}
    addLine(out, "SKX GAME DUMP")
    addLine(out, "time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    addLine(out, "build: " .. SKX_VERSION .. " (stage " .. tostring(SKX_STAGE) .. ")")
    addLine(out, "placeId: " .. tostring(game.PlaceId) .. " (" .. tostring(game.PlaceVersion or "?") .. ")")
    addLine(out, "jobId: " .. tostring(game.JobId))
    addLine(out, "player: " .. tostring(LP and LP.Name or "?") .. " (" .. tostring(LP and LP.UserId or "?") .. ")")

    listChildren(out, RS, 100, "ReplicatedStorage children")

    local Remotes = RS:FindFirstChild("Remotes")
    addHeader(out, "Remotes")
    if Remotes then
        addLine(out, "exists: " .. instanceLine(Remotes))
        listChildren(out, Remotes, 100, "Remotes children")
    else
        addLine(out, "ReplicatedStorage.Remotes: MISSING")
    end
    local CommF = Remotes and Remotes:FindFirstChild("CommF_")
    if not CommF then
        local found = findDescendantsNamed(RS, "CommF_", 5)
        CommF = found[1]
    end
    if CommF then
        addLine(out, "CommF_: " .. instanceLine(CommF))
    else
        addLine(out, "CommF_: MISSING")
        local found = findDescendantsNamed(game, "CommF_", 5)
        for _, d in ipairs(found) do
            addLine(out, "CommF_ candidate: " .. instanceLine(d))
        end
    end
    local Redeem = Remotes and Remotes:FindFirstChild("Redeem")
    addLine(out, "Redeem: " .. (Redeem and instanceLine(Redeem) or "MISSING"))

    local Modules = RS:FindFirstChild("Modules")
    addHeader(out, "Modules")
    if Modules then
        addLine(out, "exists: " .. instanceLine(Modules))
        listChildren(out, Modules, 100, "Modules children")
    else
        addLine(out, "ReplicatedStorage.Modules: MISSING")
    end

    addHeader(out, "Modules.Net")
    if net and net.inst then
        addLine(out, "Net: " .. instanceLine(net.inst))
        addLine(out, "Net require_ok: " .. tostring(net.required))
        if net.err then
            addLine(out, "Net require error: " .. tostring(net.err))
        end
        if net.required then
            local netVal = net.value
            if type(netVal) == "table" then
                local keys = {}
                for k in pairs(netVal) do
                    keys[#keys + 1] = k
                end
                table.sort(keys, function(a, b)
                    return tostring(a) < tostring(b)
                end)
                addLine(out, "Net keys (" .. tostring(#keys) .. "):")
                for i = 1, math.min(#keys, 80) do
                    local k = keys[i]
                    local v = netVal[k]
                    addLine(out, "  - " .. tostring(k) .. " [" .. typeof(v) .. "] " .. valueToString(v))
                end
            else
                addLine(out, "Net result: " .. valueToString(netVal))
            end
        end
    else
        addLine(out, "Modules.Net: MISSING")
    end

    addHeader(out, "Quests (see " .. FILE_QUESTS .. " for the full dump)")
    if q.inst then
        addLine(out, instanceLine(q.inst))
        addLine(out, "require_ok: " .. tostring(q.required))
        if q.err then
            addLine(out, "error: " .. tostring(q.err))
        end
        if q.required and type(q.value) == "table" then
            local keys = {}
            for k in pairs(q.value) do
                keys[#keys + 1] = k
            end
            table.sort(keys, function(a, b)
                return tostring(a) < tostring(b)
            end)
            local keyNames = {}
            for i = 1, #keys do
                keyNames[i] = tostring(keys[i])
            end
            addLine(out, "top_level_count: " .. tostring(#keys) .. " | keys: " .. table.concat(keyNames, ", "))
        end
    else
        addLine(out, "MISSING (Quests not found under ReplicatedStorage)")
    end

    addLine(out, "")
    addHeader(out, "LocalPlayer")
    if LP then
        addLine(out, "Name: " .. tostring(LP.Name) .. " | UserId: " .. tostring(LP.UserId))
        addLine(out, "Neutral: " .. valueToString(safeGet(LP, "Neutral")))
        local okTeam, team = pcall(function()
            return LP.Team and LP.Team.Name or nil
        end)
        addLine(out, "Team: " .. tostring(okTeam and team or "?"))
        local okChar, char = pcall(function()
            return LP.Character
        end)
        addLine(out, "Character: " .. (okChar and char and instanceLine(char) or "nil"))
        if okChar and char then
            local okRoot, root = pcall(function()
                return char:FindFirstChild("HumanoidRootPart")
            end)
            if okRoot and root then
                addLine(out, "CFrame: " .. tostring(safeGet(root, "CFrame")))
            end
        end

        addHeader(out, "LocalPlayer children")
        local okLpc, lpc = pcall(function()
            return LP:GetChildren()
        end)
        if okLpc then
            for _, c in ipairs(lpc) do
                local extra = ""
                local okV, v = pcall(function()
                    if c:IsA("ValueBase") then
                        return c.Value
                    end
                    return nil
                end)
                if okV and v ~= nil then
                    extra = " Value=" .. valueToString(v)
                end
                addLine(out, "  - " .. instanceLine(c) .. extra)
            end
        end

        local Data = LP:FindFirstChild("Data")
        addHeader(out, "LocalPlayer.Data")
        if Data then
            addLine(out, "exists: " .. instanceLine(Data))
            listChildren(out, Data, 100, "Data children")
        else
            addLine(out, "(missing)")
        end

        addToolList(out, LP:FindFirstChild("Backpack"), "Backpack")
        addToolList(out, okChar and char or nil, "Character children (tools etc.)")

        local PG = LP:FindFirstChild("PlayerGui")
        addHeader(out, "PlayerGui")
        if PG then
            addLine(out, "exists: " .. instanceLine(PG))
            listChildren(out, PG, 100, "PlayerGui children")
            local Main = PG:FindFirstChild("Main")
            if Main then
                addLine(out, "Main: " .. instanceLine(Main))
                listChildren(out, Main, 100, "PlayerGui.Main children")
                local Quest = Main:FindFirstChild("Quest")
                if Quest then
                    addLine(out, "Quest: " .. instanceLine(Quest))
                    addLine(out, "Quest.Visible: " .. valueToString(safeGet(Quest, "Visible")))
                    local okTitle, title = pcall(function()
                        return Quest.Container.QuestTitle.Title.Text
                    end)
                    addLine(out, "Quest title: " .. (okTitle and tostring(title) or "?"))
                    local okDesc, desc = pcall(function()
                        return Quest.Container.QuestTitle.Desc.Text
                    end)
                    addLine(out, "Quest desc: " .. (okDesc and tostring(desc) or "?"))
                else
                    addLine(out, "PlayerGui.Main.Quest: MISSING")
                end
                local ChooseTeam = Main:FindFirstChild("ChooseTeam")
                addLine(out, "ChooseTeam: " .. (ChooseTeam and instanceLine(ChooseTeam) or "MISSING"))
            else
                addLine(out, "PlayerGui.Main: MISSING")
            end
        else
            addLine(out, "LocalPlayer.PlayerGui: MISSING")
        end
    else
        addLine(out, "(LocalPlayer is nil)")
    end
    return table.concat(out, "\n") .. "\n"
end

local function buildWorldText()
    local out = {}
    addLine(out, "SKX WORLD DUMP")
    addLine(out, "time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    addLine(out, "placeId: " .. tostring(game.PlaceId))

    listChildren(out, Workspace, 100, "Workspace children")

    local Enemies = Workspace:FindFirstChild("Enemies")
    addHeader(out, "Workspace.Enemies")
    if Enemies then
        addLine(out, "exists: " .. instanceLine(Enemies))
        local ok, children = pcall(function()
            return Enemies:GetChildren()
        end)
        if ok then
            addLine(out, ("count: %d"):format(#children))
            for i = 1, math.min(#children, 30) do
                local e = children[i]
                local bits = { instanceLine(e) }
                local okHum, hum = pcall(function()
                    return e:FindFirstChildOfClass("Humanoid")
                end)
                if okHum and hum then
                    bits[#bits + 1] = "Humanoid=" .. tostring(safeGet(hum, "DisplayName") or safeGet(hum, "Name") or "?")
                    bits[#bits + 1] = "Health=" .. tostring(safeGet(hum, "Health"))
                    bits[#bits + 1] = "MaxHealth=" .. tostring(safeGet(hum, "MaxHealth"))
                end
                local okRoot, root = pcall(function()
                    return e:FindFirstChild("HumanoidRootPart")
                end)
                if okRoot and root then
                    bits[#bits + 1] = "CFrame=" .. tostring(safeGet(root, "CFrame"))
                end
                addLine(out, "  - " .. table.concat(bits, " | "))
            end
        else
            addLine(out, "GetChildren error: " .. tostring(children))
        end
    else
        addLine(out, "(missing)")
    end

    local NPCs = Workspace:FindFirstChild("NPCs")
    addHeader(out, "Workspace.NPCs")
    if NPCs then
        addLine(out, "exists: " .. instanceLine(NPCs))
        local ok, children = pcall(function()
            return NPCs:GetChildren()
        end)
        if ok then
            addLine(out, ("count: %d"):format(#children))
            for i = 1, math.min(#children, 50) do
                addLine(out, "  - " .. instanceLine(children[i]))
            end
        end
    else
        addLine(out, "(missing)")
    end

    local WorldOrigin = Workspace:FindFirstChild("_WorldOrigin")
    addHeader(out, "Workspace._WorldOrigin")
    if WorldOrigin then
        addLine(out, "exists: " .. instanceLine(WorldOrigin))
        listChildren(out, WorldOrigin, 60, "_WorldOrigin children")
        local Spawns = WorldOrigin:FindFirstChild("EnemySpawns")
        if Spawns then
            addLine(out, "EnemySpawns: " .. instanceLine(Spawns))
            local ok, children = pcall(function()
                return Spawns:GetChildren()
            end)
            if ok then
                addLine(out, ("EnemySpawns count: %d"):format(#children))
                for i = 1, math.min(#children, 80) do
                    local c = children[i]
                    addLine(out, ("  - %s pos=%s"):format(instanceLine(c), tostring(safeGet(c, "Position"))))
                end
            end
        end
    else
        addLine(out, "(missing)")
    end

    local Map = Workspace:FindFirstChild("Map")
    addHeader(out, "Workspace.Map")
    if Map then
        addLine(out, "exists: " .. instanceLine(Map))
        local ok, children = pcall(function()
            return Map:GetChildren()
        end)
        addLine(out, "children: " .. tostring(ok and #children or "?"))
    else
        addLine(out, "(missing)")
    end

    addHeader(out, "Workspace top-level interesting names")
    local okW, wsChildren = pcall(function()
        return Workspace:GetChildren()
    end)
    if okW then
        for _, c in ipairs(wsChildren) do
            local name = tostring(c.Name)
            local low = name:lower()
            if low:find("fruit", 1, true) or low:find("dealer", 1, true) or low:find("boat", 1, true)
                or low:find("island", 1, true) or low:find("spawn", 1, true) then
                addLine(out, "  - " .. instanceLine(c))
            end
        end
    end
    return table.concat(out, "\n") .. "\n"
end

local function writeDumpFiles(items)
    local written, failed = {}, {}
    for _, item in ipairs(items) do
        local ok, res, size = SKXWriteDump(item.name, item.content)
        if ok then
            written[#written + 1] = { name = item.name, size = size or #item.content }
        else
            failed[#failed + 1] = { name = item.name, error = tostring(res) }
        end
    end
    return written, failed
end

local function safePart(label, fn, fallback, errors)
    local ok, res = pcall(fn)
    if ok then
        return res
    end
    local err = tostring(res)
    errors[#errors + 1] = tostring(label) .. ": " .. err
    SKXLog("ERROR", "dump " .. tostring(label) .. ": " .. err)
    if type(fallback) == "function" then
        return fallback(err)
    end
    return fallback
end

local function runDump()
    local errors = {}
    local check = safePart("self-check", function()
        return collectSelfCheck()
    end, function(err)
        return {
            text = "SKX EXECUTOR SELF-CHECK\nself-check error: " .. tostring(err) .. "\n",
            features = {},
            available = 0,
            total = #EXEC_FEATURES,
            execName = "?",
            execVer = "",
            writeOk = false,
            readOk = false,
            existsOk = false,
            listfilesOk = false,
            wroteFile = false,
        }
    end, errors)

    local q = safePart("quests", function()
        return collectQuests(3)
    end, function(err)
        return { inst = RS:FindFirstChild("Quests"), required = false, err = err, value = nil }
    end, errors)

    local net = safePart("net", function()
        return collectNet(3)
    end, function(err)
        return { inst = nil, required = false, err = err, value = nil }
    end, errors)

    local gameText = safePart("game", function()
        return buildGameText(q, net)
    end, function(err)
        return "SKX GAME DUMP\nbuild error: " .. tostring(err) .. "\n"
    end, errors)

    local questText = safePart("quests-text", function()
        return buildQuestsText(q)
    end, function(err)
        return "SKX QUESTS DUMP\nbuild error: " .. tostring(err) .. "\n"
    end, errors)

    local worldText = safePart("world", function()
        return buildWorldText()
    end, function(err)
        return "SKX WORLD DUMP\nbuild error: " .. tostring(err) .. "\n"
    end, errors)

    local items = {
        { name = FILE_EXECUTOR, content = check.text },
        { name = FILE_GAME, content = gameText },
        { name = FILE_QUESTS, content = questText },
        { name = FILE_WORLD, content = worldText },
    }
    if #errors > 0 then
        local errLines = { "SKX DUMP ERRORS", "time: " .. os.date("%Y-%m-%d %H:%M:%S"), "" }
        for i = 1, #errors do
            errLines[#errLines + 1] = "- " .. errors[i]
        end
        items[#items + 1] = { name = FILE_ERROR, content = table.concat(errLines, "\n") .. "\n" }
    end

    local written, failed = writeDumpFiles(items)
    log(("dump: written=%d failed=%d errors=%d"):format(#written, #failed, #errors))
    return { written = written, failed = failed, errors = errors, check = check }
end

------------------------------------------------------------------------
-- Diagnostics tab
------------------------------------------------------------------------
local DiagTab, SelfSection, SelfInfo, CheckBtn, CheckOut
local DumpSection, DumpInfo, DumpBtn, DumpOut
local LogSection, LogOut
local lastCheck, lastDump

local function updateLog()
    if not LogOut then
        return
    end
    local lines = {}
    local start = math.max(1, #SKX_LOGS - 7)
    for i = start, #SKX_LOGS do
        lines[#lines + 1] = SKX_LOGS[i]
    end
    if #lines > 0 then
        LogOut:SetDesc(table.concat(lines, "\n"))
    else
        LogOut:SetDesc(L("diag_log_empty"))
    end
end

local function renderCheck()
    if not CheckOut then
        return
    end
    if not lastCheck then
        CheckOut:SetTitle(L("diag_last_check_title"))
        CheckOut:SetDesc(L("diag_not_run"))
        return
    end
    local c = lastCheck
    local execStr = tostring(c.execName or "?")
    if c.execVer and c.execVer ~= "" then
        execStr = execStr .. " " .. tostring(c.execVer)
    end
    local fileStr = c.wroteFile and FILE_EXECUTOR or L("diag_write_missing")
    CheckOut:SetTitle(L("diag_check_result_title"))
    CheckOut:SetDesc(L(
        "diag_check_result_tpl",
        execStr,
        yn(c.writeOk),
        yn(c.readOk),
        yn(c.existsOk),
        yn(c.listfilesOk),
        c.available,
        c.total,
        fileStr
    ))
end

local function renderDump()
    if not DumpOut then
        return
    end
    if not lastDump then
        DumpOut:SetTitle(L("diag_last_dump_title"))
        DumpOut:SetDesc(L("diag_not_run"))
        return
    end
    local dumpErrors = lastDump.errors or {}
    if #lastDump.written == 0 then
        local lines = {}
        for i = 1, math.min(#lastDump.failed, 4) do
            lines[#lines + 1] = lastDump.failed[i].name .. ": " .. lastDump.failed[i].error
        end
        for i = 1, math.min(#dumpErrors, 4) do
            lines[#lines + 1] = dumpErrors[i]
        end
        if #lines == 0 then
            lines[1] = L("diag_write_missing")
        end
        DumpOut:SetTitle(L("diag_dump_failed_title"))
        DumpOut:SetDesc(L("diag_dump_failed_tpl", table.concat(lines, "\n")))
        return
    end
    local lines = {}
    for i = 1, #lastDump.written do
        lines[#lines + 1] = ("- %s (%d B)"):format(lastDump.written[i].name, lastDump.written[i].size)
    end
    for i = 1, #lastDump.failed do
        lines[#lines + 1] = ("! %s: %s"):format(lastDump.failed[i].name, lastDump.failed[i].error)
    end
    for i = 1, math.min(#dumpErrors, 5) do
        lines[#lines + 1] = "! " .. dumpErrors[i]
    end
    DumpOut:SetTitle(L("diag_dump_result_title"))
    DumpOut:SetDesc(L("diag_dump_result_tpl", #lastDump.written, table.concat(lines, "\n")))
end

local function onCheckClicked()
    if not alive() then
        return
    end
    local ok, res = pcall(collectSelfCheck)
    if not alive() then
        return
    end
    if not ok then
        log("self-check error: " .. tostring(res))
        if CheckOut then
            pcall(function()
                CheckOut:SetTitle(L("diag_dump_error_title"))
                CheckOut:SetDesc(tostring(res))
            end)
        end
        updateLog()
        pcall(function()
            WindUI:Notify({
                Title = L("diag_dump_error_title"),
                Content = tostring(res),
                Duration = 6,
                Icon = "x",
            })
        end)
        return
    end
    lastCheck = res
    renderCheck()
    updateLog()
    pcall(function()
        WindUI:Notify({
            Title = L("diag_check_result_title"),
            Content = lastCheck.wroteFile and FILE_EXECUTOR or L("diag_write_missing"),
            Duration = 4,
            Icon = "shield-check",
        })
    end)
end

local function onDumpClicked()
    if not alive() then
        return
    end
    log("dump: started")
    if DumpOut then
        pcall(function()
            DumpOut:SetTitle(L("diag_dump_running_title"))
            DumpOut:SetDesc(L("diag_dump_running_desc"))
        end)
    end
    local ok, res = pcall(runDump)
    if not alive() then
        return
    end
    if not ok then
        log("dump: fatal " .. tostring(res))
        SKXWriteDump(FILE_ERROR, "SKX DUMP ERROR\n" .. tostring(res) .. "\n")
        lastDump = { written = {}, failed = {}, errors = { tostring(res) }, check = lastCheck }
        if DumpOut then
            pcall(function()
                DumpOut:SetTitle(L("diag_dump_error_title"))
                DumpOut:SetDesc(L("diag_dump_error_tpl", tostring(res)))
            end)
        end
        updateLog()
        pcall(function()
            WindUI:Notify({
                Title = L("diag_dump_error_title"),
                Content = tostring(res),
                Duration = 6,
                Icon = "x",
            })
        end)
        return
    end
    lastDump = res
    lastCheck = lastDump.check
    renderCheck()
    renderDump()
    updateLog()
    pcall(function()
        if #lastDump.failed > 0 and #lastDump.written == 0 then
            WindUI:Notify({
                Title = L("diag_dump_failed_title"),
                Content = lastDump.failed[1] and lastDump.failed[1].error or L("diag_write_missing"),
                Duration = 5,
                Icon = "x",
            })
        else
            local content = ("%d: %s"):format(#lastDump.written, FILE_GAME .. ", " .. FILE_QUESTS .. ", " .. FILE_WORLD)
            local dumpErrors = lastDump.errors or {}
            if #dumpErrors > 0 then
                content = content .. ("\n! errors: %d (%s)"):format(#dumpErrors, FILE_ERROR)
            end
            WindUI:Notify({
                Title = L("diag_dump_result_title"),
                Content = content,
                Duration = 5,
                Icon = "database",
            })
        end
    end)
end

DiagTab = Window:Tab({ Title = L("tab_diag"), Icon = "stethoscope" })

if env.SKX and env.SKX.Tabs then
    env.SKX.Tabs.Diagnostics = DiagTab
end

SelfSection = DiagTab:Section({
    Title = L("diag_selfcheck_title"),
    Icon = "shield-check",
    Box = true,
    BoxBorder = true,
    Opened = true,
})
SelfInfo = SelfSection:Paragraph({
    Title = L("diag_env_title"),
    Desc = L("diag_env_desc"),
})
CheckBtn = SelfSection:Button({
    Title = L("diag_btn_check"),
    Desc = L("diag_btn_check_desc"),
    Icon = "refresh-cw",
    Callback = onCheckClicked,
})
CheckOut = SelfSection:Paragraph({
    Title = L("diag_last_check_title"),
    Desc = L("diag_not_run"),
})

DumpSection = DiagTab:Section({
    Title = L("diag_dump_title"),
    Icon = "database",
    Box = true,
    BoxBorder = true,
    Opened = true,
})
DumpInfo = DumpSection:Paragraph({
    Title = L("diag_dump_title"),
    Desc = L("diag_dump_desc"),
})
DumpBtn = DumpSection:Button({
    Title = L("diag_btn_dump"),
    Desc = L("diag_btn_dump_desc"),
    Icon = "download",
    Callback = onDumpClicked,
})
DumpOut = DumpSection:Paragraph({
    Title = L("diag_last_dump_title"),
    Desc = L("diag_not_run"),
})

LogSection = DiagTab:Section({
    Title = L("diag_log_title"),
    Icon = "terminal",
    Box = true,
    BoxBorder = true,
    Opened = true,
})
LogOut = LogSection:Paragraph({
    Title = L("diag_log_title"),
    Desc = L("diag_log_empty"),
})

SKXBindText(function()
    SKXSetTabTitle(DiagTab, L("tab_diag"))
    if SelfSection and type(SelfSection.SetTitle) == "function" then
        pcall(SelfSection.SetTitle, SelfSection, L("diag_selfcheck_title"))
    end
    if DumpSection and type(DumpSection.SetTitle) == "function" then
        pcall(DumpSection.SetTitle, DumpSection, L("diag_dump_title"))
    end
    if LogSection and type(LogSection.SetTitle) == "function" then
        pcall(LogSection.SetTitle, LogSection, L("diag_log_title"))
    end
    SelfInfo:SetTitle(L("diag_env_title"))
    SelfInfo:SetDesc(L("diag_env_desc"))
    CheckBtn:SetTitle(L("diag_btn_check"))
    CheckBtn:SetDesc(L("diag_btn_check_desc"))
    DumpInfo:SetTitle(L("diag_dump_title"))
    DumpInfo:SetDesc(L("diag_dump_desc"))
    DumpBtn:SetTitle(L("diag_btn_dump"))
    DumpBtn:SetDesc(L("diag_btn_dump_desc"))
    LogOut:SetTitle(L("diag_log_title"))
    renderCheck()
    renderDump()
    updateLog()
end)

if env.SKX then
    env.SKX.Diagnostics = {
        RunSelfCheck = function()
            lastCheck = collectSelfCheck()
            renderCheck()
            updateLog()
            return lastCheck
        end,
        Dump = function()
            lastDump = runDump()
            lastCheck = lastDump.check
            renderCheck()
            renderDump()
            updateLog()
            return lastDump
        end,
        LastCheck = function()
            return lastCheck
        end,
        LastDump = function()
            return lastDump
        end,
        Files = { FILE_EXECUTOR, FILE_GAME, FILE_QUESTS, FILE_WORLD, FILE_ERROR },
    }
end
