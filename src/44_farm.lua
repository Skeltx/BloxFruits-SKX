--[[
    Fragment 44_farm: Auto Farm + farm utilities for Blox Fruits.
    - quest selection from ReplicatedStorage.Quests (LevelReq <= player level,
      skips side quests, prefers a quest with mobs/spawns in the current place)
    - CommF_:InvokeServer("StartQuest" / "AbandonQuest" / "AddPoint" / "BuyHaki" / "SetTeam")
    - moves to quest mobs in workspace.Enemies (tween), attacks via SKX.Combat,
      uses _WorldOrigin.EnemySpawns spots when no quest mobs are alive
    - Auto Stats, Auto Haki (Geppo/Buso/Soru), Auto Team, Auto Codes (Remotes.Redeem)
    - farm diagnostics dump (SKX_diag_farm.txt)
    Status: built, syntax OK, waiting for Xeno verification ([UNVERIFIED]).
    NOTE: combat primitives live in 45_combat.lua, which is concatenated after this
    fragment; SkxFarm only touches env.SKX.Combat at runtime (after load).
]]

if true then (function()
-- Data.Stats folders in the current game build are Melee / Defense / Sword / Gun / Demon Fruit
-- ([VERIFIED: 2026-12-28, Xeno] via SKX_diag_farm.txt). Whether CommF_ AddPoint accepts
-- "Demon Fruit" as the stat key is still [UNVERIFIED] until tested.
local FARM_STAT_FALLBACK = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }
local FARM_ABILITY_LIST = {
    { Id = "Geppo", Cost = 10000, TitleKey = "farm_abil_geppo", DescKey = "farm_abil_geppo_desc", Icon = "wind" },
    { Id = "Buso", Cost = 25000, TitleKey = "farm_abil_buso", DescKey = "farm_abil_buso_desc", Icon = "flame" },
    { Id = "Soru", Cost = 100000, TitleKey = "farm_abil_soru", DescKey = "farm_abil_soru_desc", Icon = "zap" },
}
-- Community 2x EXP codes (from universal-kaitun-lite data/codes.json, 2026-12-26, low trust:
-- expired codes just fail silently). Stat-reset codes are NEVER redeemed.
local FARM_EXP_CODES = {
    "SUB2GAMERROBOT_EXP1", "EASTEREXP", "SUB2CAPTAINMAUI", "Enyu_is_Pro", "Starcodeheo",
    "Sub2Fer999", "Magicbus", "JCWK", "kittgaming", "Bluxxy", "Axiore", "Sub2Daigrock",
    "Sub2NoobMaster123", "StrawHatMaine", "TantaiGaming", "TheGreatAce", "Sub2OfficialNoobie",
}
local FARM_CODES_MIN_LEVEL = 20
-- Side quests that are in the Quests module but are not the main leveling chain.
-- MarineQuest (Trainees) is NOT excluded: Marine Starter has Trainees right next to the spawn,
-- while Bandits are on Pirate Starter across the map.
local FARM_EXCLUDED_QUESTS = {
    BartiloQuest = true, -- side quest (Swan's Raid), requires manual prerequisites
    CitizenQuest = true, -- side quest (Town Raid)
}
local FARM_FLOAT_NAME = "SKX_FarmFloat"
local FARM_NEARBY_RADIUS = 150
-- Alternate stat keys to try if the server silently ignores the selected one.
-- Melee/Defense/Sword/Gun are accepted by AddPoint as-is (same names as
-- Data.Stats folders); "Demon Fruit" may need a legacy fruit alias on some builds.
local FARM_STAT_ALIASES = {
    ["Demon Fruit"] = { "Devil Fruit", "Blox Fruit", "Fruit" },
}

local SkxFarm = {
    State = {
        Auto = false,
        Speed = 280,
        Hover = 5,
        Mode = "Quests", -- "Quests" (default) or "Mobs"
        MobChoice = "Auto", -- "Auto" or a mob base name from _WorldOrigin.EnemySpawns
        MobName = nil, -- current target mob resolved in Mobs mode
        Entry = nil,
        Kills = {},
        Killed = 0,
        MobsNear = 0,
        NearbyMarks = true,
        NearbyCount = 0,
        StatusKey = "farm_st_off",
        StatusArgs = {},
        PickError = nil,
        LastStartAt = 0,
        LastStartResult = nil,
        LastRemote = nil,
        RemoteLog = {},
        QuestEvents = {},
        -- Auto Stats
        AutoStats = false,
        StatName = "Melee",
        StatsAdded = 0,
        StatsRetryAt = 0,
        StatsBusy = false,
        StatsBusyAt = 0,
        StatsLastCall = nil,
        StatsLastReply = nil,
        -- Auto Abilities
        AbilityWanted = { Geppo = false, Buso = false, Soru = false },
        AbilityBought = {},
        AbilityNextTry = {},
        AbilitiesBusy = false,
        -- Auto Team
        AutoTeam = false,
        TeamChoice = "Pirates",
        TeamNextTry = 0,
        TeamBusy = false,
        TeamLastResult = nil,
        -- Auto Codes
        AutoCodes = false,
        CodesRunning = false,
        CodesSent = {},
        CodesCount = 0,
        CodesLastReply = nil,
        CodesChoice = "ALL",
    },
    UI = {},
}

------------------------------------------------------------------------
-- Player / Data helpers
------------------------------------------------------------------------
function SkxFarm.GetCharacter()
    local combat = env.SKX and env.SKX.Combat
    if combat and type(combat.GetCharacter) == "function" then
        local c, h, r = combat.GetCharacter()
        if c and h and r then
            return c, h, r
        end
    end
    local char = LP and LP.Character
    if not char then
        return nil, nil, nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root then
        return char, hum, root
    end
    return char, hum, root
end

-- Finds Data.<name> with fallbacks so a changed Data path does not silently
-- return 0 points (the old auto-stats symptom: Points() always 0 -> no call).
function SkxFarm.ValueNode(name)
    local ok, inst = pcall(function()
        local paths = {}
        local data = LP and LP:FindFirstChild("Data")
        if data then
            paths[#paths + 1] = data:FindFirstChild(name)
        end
        local stats = LP and LP:FindFirstChild("PlayerStats")
        if stats then
            paths[#paths + 1] = stats:FindFirstChild(name)
        end
        local ls = LP and LP:FindFirstChild("leaderstats")
        if ls then
            paths[#paths + 1] = ls:FindFirstChild(name)
        end
        if LP then
            paths[#paths + 1] = LP:FindFirstChild(name)
        end
        for _, node in ipairs(paths) do
            if node and node:IsA("ValueBase") then
                return node
            end
        end
        -- Last resort: scan Data children for a ValueBase with the same name
        -- (e.g. if Data is nested one folder deeper).
        if data then
            for _, node in ipairs(data:GetDescendants()) do
                if node.Name == name and node:IsA("ValueBase") then
                    return node
                end
            end
        end
        return nil
    end)
    if ok then
        return inst
    end
    return nil
end

function SkxFarm.DataValue(name, default)
    local node = SkxFarm.ValueNode(name)
    if node then
        local ok, v = pcall(function()
            return node.Value
        end)
        if ok and v ~= nil then
            return v
        end
    end
    local okAttr, attr = pcall(function()
        return LP and LP:GetAttribute(name)
    end)
    if okAttr and attr ~= nil then
        return attr
    end
    return default
end

function SkxFarm.Level()
    return tonumber(SkxFarm.DataValue("Level", 1)) or 1
end

function SkxFarm.Points()
    return tonumber(SkxFarm.DataValue("Points", 0)) or 0
end

function SkxFarm.Beli()
    return tonumber(SkxFarm.DataValue("Beli", 0)) or 0
end

function SkxFarm.Neutral()
    local ok, v = pcall(function()
        return LP and LP.Neutral
    end)
    if ok then
        return v
    end
    return nil
end

function SkxFarm.TeamName()
    local ok, v = pcall(function()
        return LP and LP.Team and LP.Team.Name
    end)
    if ok and type(v) == "string" then
        return v
    end
    return "?"
end

------------------------------------------------------------------------
-- CommF_ remote
------------------------------------------------------------------------
function SkxFarm.CommF()
    local ok, inst = pcall(function()
        local remotes = RS:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("CommF_")
    end)
    if ok and inst then
        return inst
    end
    return nil
end

function SkxFarm.LogRemote(callText, resultText)
    local st = SkxFarm.State
    local resultStr = tostring(resultText)
    st.LastRemote = { call = callText, result = resultStr, at = os.clock() }
    st.RemoteLog[#st.RemoteLog + 1] = ("%s -> %s"):format(callText, resultStr)
    if #st.RemoteLog > 14 then
        table.remove(st.RemoteLog, 1)
    end
end

function SkxFarm.Invoke(command, ...)
    -- The first argument is the CommF_ command itself (e.g. "AddPoint") and MUST
    -- be sent to the server: CommF_:InvokeServer("AddPoint", stat, n).
    -- Previously it was only used as a log label, so every call sent ("Melee", 7)
    -- instead of ("AddPoint", "Melee", 7) and the server silently ignored it.
    local args = { command, ... }
    local rf = SkxFarm.CommF()
    local argParts = {}
    for i = 1, #args do
        argParts[i] = tostring(args[i])
    end
    local callText = table.concat(argParts, " ")
    if not rf then
        SkxFarm.LogRemote(callText, "no CommF_ remote")
        log("farm: CommF_ missing for " .. tostring(label))
        return false, "no_commf"
    end
    local ok, res = pcall(function()
        return rf:InvokeServer(table.unpack(args))
    end)
    local resultStr = ok and tostring(res) or ("error: " .. tostring(res))
    SkxFarm.LogRemote(callText, resultStr)
    if ok then
        log(("farm: CommF_ %s -> %s"):format(callText, resultStr))
    else
        log(("farm: CommF_ %s error: %s"):format(callText, tostring(res)))
    end
    return ok, res
end

------------------------------------------------------------------------
-- Quest data
------------------------------------------------------------------------
function SkxFarm.LoadQuests()
    if SkxFarm.QuestCache then
        return SkxFarm.QuestCache
    end
    local questsInst = RS:FindFirstChild("Quests")
    if not questsInst then
        return nil, "no_quests_module"
    end
    local ok, data = pcall(require, questsInst)
    if not ok or type(data) ~= "table" then
        log("farm: require(Quests) failed: " .. tostring(data))
        return nil, "quests_require_failed"
    end
    local list = {}
    for questName, stages in pairs(data) do
        if type(questName) == "string" and type(stages) == "table" then
            for stageIndex, stage in pairs(stages) do
                if type(stage) == "table" and tonumber(stage.LevelReq) ~= nil and type(stage.Task) == "table" then
                    local tasks = {}
                    for mob, cnt in pairs(stage.Task) do
                        if type(mob) == "string" and tonumber(cnt) then
                            tasks[#tasks + 1] = { Mob = mob, Count = tonumber(cnt) }
                        end
                    end
                    table.sort(tasks, function(a, b)
                        return a.Mob < b.Mob
                    end)
                    if #tasks > 0 then
                        list[#list + 1] = {
                            Quest = questName,
                            Stage = tonumber(stageIndex) or 1,
                            LevelReq = tonumber(stage.LevelReq) or 0,
                            Name = tostring(stage.Name or questName),
                            Tasks = tasks,
                            Primary = tasks[1].Mob,
                            Excluded = FARM_EXCLUDED_QUESTS[questName] == true,
                            Order = tostring(questName) .. "#" .. tostring(stageIndex),
                        }
                    end
                end
            end
        end
    end
    -- Ascending preference: higher LevelReq first, excluded quests last,
    -- higher stage first, then deterministic order.
    table.sort(list, function(a, b)
        if a.LevelReq ~= b.LevelReq then
            return a.LevelReq < b.LevelReq
        end
        if a.Excluded ~= b.Excluded then
            return a.Excluded
        end
        if a.Stage ~= b.Stage then
            return a.Stage < b.Stage
        end
        return a.Order < b.Order
    end)
    SkxFarm.QuestCache = list
    log(("farm: quests loaded, stages=%d"):format(#list))
    return list
end

function SkxFarm.NameMatches(instName, taskName)
    if type(instName) ~= "string" or type(taskName) ~= "string" or taskName == "" then
        return false
    end
    if instName == taskName then
        return true
    end
    local variants = { taskName }
    if taskName:sub(1, 4) == "The " then
        variants[#variants + 1] = taskName:sub(5)
    end
    local checkName = instName
    if checkName:sub(1, 4) == "The " then
        checkName = checkName:sub(5)
    end
    for _, v in ipairs(variants) do
        if checkName:sub(1, #v) == v then
            local c = checkName:sub(#v + 1, #v + 1)
            if c == "" or c == " " or c == "[" or c == "(" or c == "-" or c == "_" then
                return true
            end
        end
    end
    return false
end

function SkxFarm.MatchTask(entry, instName)
    if not entry then
        return nil
    end
    for _, task in ipairs(entry.Tasks) do
        if SkxFarm.NameMatches(instName, task.Mob) then
            return task
        end
    end
    return nil
end

------------------------------------------------------------------------
-- World scanning
------------------------------------------------------------------------
function SkxFarm.GetEnemiesFolder()
    local ok, folder = pcall(function()
        return workspace:FindFirstChild("Enemies")
    end)
    if ok and folder then
        return folder
    end
    return nil
end

function SkxFarm.GetSpawnsFolder()
    local ok, folder = pcall(function()
        local wo = workspace:FindFirstChild("_WorldOrigin")
        return wo and wo:FindFirstChild("EnemySpawns")
    end)
    if ok and folder then
        return folder
    end
    return nil
end

function SkxFarm.EnemyInfo(model)
    local ok, hum = pcall(function()
        return model:FindFirstChildOfClass("Humanoid")
    end)
    if not ok or not hum or hum.Health <= 0 then
        return nil
    end
    local rok, root = pcall(function()
        return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    end)
    if not rok or not root then
        return nil
    end
    return { Model = model, Humanoid = hum, Root = root, Name = model.Name }
end

function SkxFarm.WorldSnapshot()
    local snap = { spawns = {}, enemies = {}, hasSpawns = false }
    local spawns = SkxFarm.GetSpawnsFolder()
    if spawns then
        local ok, children = pcall(function()
            return spawns:GetChildren()
        end)
        if ok and children then
            snap.hasSpawns = #children > 0
            for i = 1, #children do
                snap.spawns[#snap.spawns + 1] = children[i].Name
            end
        end
    end
    local enemies = SkxFarm.GetEnemiesFolder()
    if enemies then
        local ok, children = pcall(function()
            return enemies:GetChildren()
        end)
        if ok and children then
            for i = 1, #children do
                snap.enemies[#snap.enemies + 1] = children[i].Name
            end
        end
    end
    return snap
end

function SkxFarm.SnapshotHasTaskIn(snap, entry, list)
    if not snap or not entry or not list then
        return false
    end
    for _, task in ipairs(entry.Tasks) do
        for i = 1, #list do
            if SkxFarm.NameMatches(list[i], task.Mob) then
                return true
            end
        end
    end
    return false
end

function SkxFarm.SnapshotHasTask(snap, entry)
    if not snap or not entry then
        return false
    end
    return SkxFarm.SnapshotHasTaskIn(snap, entry, snap.spawns)
        or SkxFarm.SnapshotHasTaskIn(snap, entry, snap.enemies)
end

function SkxFarm.PickQuest(level, snap)
    local list, err = SkxFarm.LoadQuests()
    if not list or #list == 0 then
        return nil, err or "no_quests"
    end
    snap = snap or SkxFarm.WorldSnapshot()
    -- Highest LevelReq the player can take. Among quests with that same LevelReq prefer the one
    -- whose mobs are already spawned in workspace.Enemies (e.g. Trainees on Marine Starter vs
    -- Bandits on Pirate Starter), then one that has EnemySpawns at all. This prevents a 4000-stud
    -- cross-map tween at level 5 while the player is standing next to Trainees.
    local maxReq = nil
    for i = 1, #list do
        local e = list[i]
        if not e.Excluded and e.LevelReq <= level then
            if maxReq == nil or e.LevelReq > maxReq then
                maxReq = e.LevelReq
            end
        end
    end
    if maxReq == nil then
        return nil, "no_quest_for_level"
    end
    local bestEnemy, bestSpawn, bestOther = nil, nil, nil
    for i = 1, #list do
        local e = list[i]
        if not e.Excluded and e.LevelReq <= level and e.LevelReq == maxReq then
            bestOther = e
            if SkxFarm.SnapshotHasTaskIn(snap, e, snap.spawns) then
                bestSpawn = e
            end
            if SkxFarm.SnapshotHasTaskIn(snap, e, snap.enemies) then
                bestEnemy = e
            end
        end
    end
    if bestEnemy then
        return bestEnemy, nil
    end
    if bestSpawn then
        return bestSpawn, nil
    end
    if snap.hasSpawns then
        return bestOther, "no_spawns_here"
    end
    return bestOther, nil
end

function SkxFarm.TaskProgressText(entry)
    if not entry then
        return L("farm_status_none")
    end
    local parts = {}
    for _, task in ipairs(entry.Tasks) do
        local have = math.min(SkxFarm.State.Kills[task.Mob] or 0, task.Count)
        parts[#parts + 1] = ("%s %d/%d"):format(task.Mob, have, task.Count)
    end
    return table.concat(parts, ", ")
end

function SkxFarm.AllTasksDone(entry)
    if not entry then
        return false
    end
    for _, task in ipairs(entry.Tasks) do
        if (SkxFarm.State.Kills[task.Mob] or 0) < task.Count then
            return false
        end
    end
    return true
end

function SkxFarm.ScanTaskEnemies(entry, rootPos)
    local enemies = SkxFarm.GetEnemiesFolder()
    if not enemies then
        return 0, nil
    end
    local ok, children = pcall(function()
        return enemies:GetChildren()
    end)
    if not ok or not children then
        return 0, nil
    end
    local count, nearest, nearestDist = 0, nil, math.huge
    for _, model in ipairs(children) do
        local task = SkxFarm.MatchTask(entry, model.Name)
        if task then
            local info = SkxFarm.EnemyInfo(model)
            if info then
                info.Task = task
                local dist = math.huge
                if rootPos then
                    local dok, d = pcall(function()
                        return (info.Root.Position - rootPos).Magnitude
                    end)
                    if dok and type(d) == "number" then
                        dist = d
                    end
                end
                count = count + 1
                if dist < nearestDist then
                    nearest, nearestDist = info, dist
                end
            end
        end
    end
    return count, nearest
end

function SkxFarm.SpawnPosition(child)
    local pos = nil
    pcall(function()
        if child:IsA("BasePart") then
            pos = child.Position
        elseif child:IsA("Attachment") then
            pos = child.WorldPosition
        else
            pos = child:GetPivot().Position
        end
    end)
    return pos
end

function SkxFarm.NearestSpawn(entry, rootPos)
    local spawns = SkxFarm.GetSpawnsFolder()
    if not spawns then
        return nil, nil
    end
    local ok, children = pcall(function()
        return spawns:GetChildren()
    end)
    if not ok or not children then
        return nil, nil
    end
    local bestPos, bestName, bestDist = nil, nil, math.huge
    for _, c in ipairs(children) do
        if SkxFarm.MatchTask(entry, c.Name) then
            local pos = SkxFarm.SpawnPosition(c)
            if pos then
                local d = 0
                if rootPos then
                    local dok, res = pcall(function()
                        return (pos - rootPos).Magnitude
                    end)
                    d = dok and res or 0
                end
                if d < bestDist then
                    bestPos, bestName, bestDist = pos, c.Name, d
                end
            end
        end
    end
    return bestPos, bestName
end

------------------------------------------------------------------------
-- Mob mode helpers (Mobs mode: grind a chosen mob without quests)
------------------------------------------------------------------------
-- Spawn names look like "Bandit [Lv. 5]" or "Cyborg [Lv. 675] [Boss]"
-- ([VERIFIED: 2026-12-28, Xeno] via SKX_diag_farm.txt EnemySpawns dump).
function SkxFarm.ParseSpawnName(name)
    local raw = tostring(name or "")
    local base, lvl = raw:match("^(.-)%s*%[Lv%.?%s*(%d+)%]")
    if base then
        base = base:gsub("%s+$", "")
    else
        base = raw:gsub("%s*%[Lv%.?%s*%d+%]%s*$", ""):gsub("%s+$", "")
    end
    local boss = string.find(raw, "[Boss]", 1, true) ~= nil
    return base, tonumber(lvl), boss
end

------------------------------------------------------------------------
-- Nearby mob markers (Mobs farm mode): Drawing text "РЯДОМ"/"NEARBY" over
-- living target mobs within FARM_NEARBY_RADIUS of the player.
------------------------------------------------------------------------
local FarmMarkers = {}

local function FarmDrawingUsable(d)
    if d == nil then
        return nil
    end
    local ok, fn = pcall(function()
        return d.new
    end)
    if ok and type(fn) == "function" then
        return d
    end
    return nil
end

local function FarmGetDrawing()
    local ok, d = pcall(function()
        return Drawing
    end)
    if ok then
        local usable = FarmDrawingUsable(d)
        if usable then
            return usable
        end
    end
    local g = SKXGlobal("Drawing")
    local usableG = FarmDrawingUsable(g)
    if usableG then
        return usableG
    end
    ok, d = pcall(function()
        return env.Drawing
    end)
    if ok then
        return FarmDrawingUsable(d)
    end
    return nil
end

local function FarmRemoveMarker(model, rec)
    local obj = rec and rec.Drawing
    if obj then
        pcall(function()
            obj.Visible = false
        end)
        local ok = pcall(function()
            obj:Remove()
        end)
        if not ok then
            pcall(function()
                obj:Destroy()
            end)
        end
    end
    FarmMarkers[model] = nil
end

function SkxFarm.ClearNearbyMarkers()
    for model, rec in pairs(FarmMarkers) do
        FarmRemoveMarker(model, rec)
    end
    FarmMarkers = {}
    SkxFarm.State.NearbyCount = 0
end

function SkxFarm.NearbyMobs(rootPos, mobName)
    local out = {}
    if not rootPos or not mobName or mobName == "" then
        return out
    end
    local enemies = SkxFarm.GetEnemiesFolder()
    if not enemies then
        return out
    end
    local ok, children = pcall(function()
        return enemies:GetChildren()
    end)
    if not ok or not children then
        return out
    end
    for _, model in ipairs(children) do
        if SkxFarm.NameMatches(model.Name, mobName) then
            local info = SkxFarm.EnemyInfo(model)
            if info then
                local dok, d = pcall(function()
                    return (info.Root.Position - rootPos).Magnitude
                end)
                if dok and type(d) == "number" and d <= FARM_NEARBY_RADIUS then
                    info.Dist = d
                    out[#out + 1] = info
                end
            end
        end
    end
    return out
end

function SkxFarm.UpdateNearbyMarkers()
    local st = SkxFarm.State
    local mobName = st.MobName
    if not (st.Auto and st.Mode == "Mobs" and st.NearbyMarks and mobName and mobName ~= "") then
        if next(FarmMarkers) ~= nil or (st.NearbyCount or 0) ~= 0 then
            SkxFarm.ClearNearbyMarkers()
        end
        return 0
    end
    local _, hum, root = SkxFarm.GetCharacter()
    if not root or not hum or hum.Health <= 0 then
        SkxFarm.ClearNearbyMarkers()
        return 0
    end
    local targets = SkxFarm.NearbyMobs(root.Position, mobName)
    local D = FarmGetDrawing()
    local camera = nil
    pcall(function()
        camera = workspace.CurrentCamera
    end)
    local label = L("farm_nearby_mark")
    local seen = {}
    for _, info in ipairs(targets) do
        local model = info.Model
        seen[model] = true
        local rec = FarmMarkers[model]
        if not rec and D then
            local okObj, draw = pcall(function()
                return D.new("Text")
            end)
            if okObj and draw then
                rec = { Drawing = draw }
                FarmMarkers[model] = rec
                pcall(function()
                    draw.Text = label
                end)
                pcall(function()
                    draw.Color = Color3.fromRGB(255, 230, 70)
                end)
                pcall(function()
                    draw.Size = 15
                end)
                pcall(function()
                    draw.Center = true
                end)
                pcall(function()
                    draw.Outline = true
                end)
                pcall(function()
                    draw.OutlineColor = Color3.fromRGB(0, 0, 0)
                end)
                pcall(function()
                    draw.Visible = false
                end)
            end
        end
        if rec then
            pcall(function()
                rec.Drawing.Text = label
            end)
            local visible = false
            local sx, sy = nil, nil
            if camera then
                local okp, v = pcall(function()
                    return camera:WorldToViewportPoint(info.Root.Position + Vector3.new(0, 3, 0))
                end)
                if okp and v and (tonumber(v.Z) or 0) > 0 then
                    sx, sy = v.X, v.Y
                    visible = true
                end
            end
            if visible then
                local okSet = pcall(function()
                    rec.Drawing.Position = Vector2.new(sx, sy)
                    rec.Drawing.Visible = true
                end)
                if not okSet then
                    pcall(function()
                        rec.Drawing.Visible = false
                    end)
                end
            else
                pcall(function()
                    rec.Drawing.Visible = false
                end)
            end
        end
    end
    for model, rec in pairs(FarmMarkers) do
        if not seen[model] then
            FarmRemoveMarker(model, rec)
        end
    end
    st.NearbyCount = #targets
    return #targets
end

-- Unique mobs from workspace._WorldOrigin.EnemySpawns (cached briefly).
function SkxFarm.MobList(force)
    local now = os.clock()
    if not force and SkxFarm.MobCache and (now - (SkxFarm.MobCacheAt or 0)) < 5 then
        return SkxFarm.MobCache
    end
    local map = {}
    local spawns = SkxFarm.GetSpawnsFolder()
    if spawns then
        local ok, children = pcall(function()
            return spawns:GetChildren()
        end)
        if ok and children then
            for _, c in ipairs(children) do
                local base, lvl, boss = SkxFarm.ParseSpawnName(c.Name)
                if base and base ~= "" then
                    local e = map[base]
                    if not e then
                        e = { Name = base, Level = lvl or 0, Boss = boss == true, Count = 0 }
                        map[base] = e
                    end
                    e.Count = e.Count + 1
                    if boss then
                        e.Boss = true
                    end
                    if lvl and (e.Level == 0 or lvl > e.Level) then
                        e.Level = lvl
                    end
                end
            end
        end
    end
    local list = {}
    for _, e in pairs(map) do
        list[#list + 1] = e
    end
    table.sort(list, function(a, b)
        if a.Level ~= b.Level then
            return a.Level < b.Level
        end
        return a.Name < b.Name
    end)
    SkxFarm.MobCache = list
    SkxFarm.MobCacheAt = now
    return list
end

function SkxFarm.ScanMobEnemies(mobName, rootPos)
    local enemies = SkxFarm.GetEnemiesFolder()
    if not enemies then
        return 0, nil
    end
    local ok, children = pcall(function()
        return enemies:GetChildren()
    end)
    if not ok or not children then
        return 0, nil
    end
    local count, nearest, nearestDist = 0, nil, math.huge
    for _, model in ipairs(children) do
        if SkxFarm.NameMatches(model.Name, mobName) then
            local info = SkxFarm.EnemyInfo(model)
            if info then
                local dist = math.huge
                if rootPos then
                    local dok, d = pcall(function()
                        return (info.Root.Position - rootPos).Magnitude
                    end)
                    if dok and type(d) == "number" then
                        dist = d
                    end
                end
                count = count + 1
                if dist < nearestDist then
                    nearest, nearestDist = info, dist
                end
            end
        end
    end
    return count, nearest
end

function SkxFarm.NearestMobSpawn(mobName, rootPos)
    local spawns = SkxFarm.GetSpawnsFolder()
    if not spawns then
        return nil, nil
    end
    local ok, children = pcall(function()
        return spawns:GetChildren()
    end)
    if not ok or not children then
        return nil, nil
    end
    local bestPos, bestName, bestDist = nil, nil, math.huge
    for _, c in ipairs(children) do
        local base = SkxFarm.ParseSpawnName(c.Name)
        if SkxFarm.NameMatches(base or c.Name, mobName) then
            local pos = SkxFarm.SpawnPosition(c)
            if pos then
                local d = 0
                if rootPos then
                    local dok, res = pcall(function()
                        return (pos - rootPos).Magnitude
                    end)
                    d = dok and res or 0
                end
                if d < bestDist then
                    bestPos, bestName, bestDist = pos, c.Name, d
                end
            end
        end
    end
    return bestPos, bestName
end

-- Picks a mob for "Auto": living enemies near the player with level <= level + 5
-- (highest level first, then nearest), else the highest-level non-boss spawn entry
-- <= level + 5 (tie-break nearest spawn).
function SkxFarm.PickMobAuto(level, rootPos)
    level = tonumber(level) or 1
    local list = SkxFarm.MobList()
    local maxLevel = level + 5
    local bestName, bestLevel, bestDist = nil, -1, math.huge
    local enemies = SkxFarm.GetEnemiesFolder()
    if enemies then
        local ok, children = pcall(function()
            return enemies:GetChildren()
        end)
        if ok and children then
            for _, model in ipairs(children) do
                local info = SkxFarm.EnemyInfo(model)
                if info then
                    local entry = nil
                    if #list == 0 then
                        entry = { Name = model.Name, Level = 0, Boss = false }
                    else
                        for _, e in ipairs(list) do
                            if SkxFarm.NameMatches(model.Name, e.Name) then
                                entry = e
                                break
                            end
                        end
                    end
                    if entry and not entry.Boss and entry.Level <= maxLevel then
                        local d = math.huge
                        if rootPos then
                            local dok, res = pcall(function()
                                return (info.Root.Position - rootPos).Magnitude
                            end)
                            if dok then
                                d = res
                            end
                        end
                        if entry.Level > bestLevel or (entry.Level == bestLevel and d < bestDist) then
                            bestName, bestLevel, bestDist = entry.Name, entry.Level, d
                        end
                    end
                end
            end
        end
    end
    if bestName then
        return bestName, bestLevel
    end
    if #list == 0 then
        return nil
    end
    local bestEntry, bestSpawnDist = nil, math.huge
    for _, e in ipairs(list) do
        if not e.Boss and e.Level > 0 and e.Level <= maxLevel then
            local d = math.huge
            local pos = SkxFarm.NearestMobSpawn(e.Name, rootPos)
            if pos and rootPos then
                local dok, res = pcall(function()
                    return (pos - rootPos).Magnitude
                end)
                if dok then
                    d = res
                end
            elseif pos then
                d = 0
            end
            if not bestEntry or e.Level > bestEntry.Level or (e.Level == bestEntry.Level and d < bestSpawnDist) then
                bestEntry, bestSpawnDist = e, d
            end
        end
    end
    if bestEntry then
        return bestEntry.Name, bestEntry.Level
    end
    return nil
end

function SkxFarm.MobDropdownValues(list)
    list = list or SkxFarm.MobList()
    local values = { { Title = L("farm_mob_auto"), Value = "Auto" } }
    for _, e in ipairs(list) do
        local title = ("%s [Lv. %d]"):format(e.Name, tonumber(e.Level) or 0)
        if e.Boss then
            title = title .. " [Boss]"
        end
        values[#values + 1] = { Title = title, Value = e.Name }
    end
    return values
end

function SkxFarm.RefreshMobDropdown(force)
    local ui = SkxFarm.UI
    local dd = ui and ui.MobDropdown
    if not dd then
        return
    end
    local list = SkxFarm.MobList()
    local sig = tostring(L("farm_mob_auto"))
    for _, e in ipairs(list) do
        sig = sig .. "|" .. tostring(e.Name) .. ":" .. tostring(e.Level) .. (e.Boss and "b" or "")
    end
    if not force and sig == SkxFarm.MobDropdownSig then
        return
    end
    SkxFarm.MobDropdownSig = sig
    local values = SkxFarm.MobDropdownValues(list)
    local choice = tostring(SkxFarm.State.MobChoice or "Auto")
    local selected = values[1]
    for _, v in ipairs(values) do
        if v.Value == choice then
            selected = v
            break
        end
    end
    -- Refresh/Select fire the element callback again; suppress it while rebuilding.
    SkxFarm.SuppressMobCallback = true
    pcall(function()
        dd:Refresh(values)
    end)
    pcall(function()
        dd:Select(selected)
    end)
    SkxFarm.SuppressMobCallback = false
end

function SkxFarm.SetMode(mode)
    local value = tostring(mode or "Quests")
    if value ~= "Mobs" and value ~= "Quests" then
        value = "Quests"
    end
    if SkxFarm.State.Mode == value then
        return
    end
    SkxFarm.State.Mode = value
    SkxFarm.State.Entry = nil
    SkxFarm.State.Kills = {}
    SkxFarm.State.Killed = 0
    SkxFarm.State.MobName = nil
    SkxFarm.State.MobsNear = 0
    SkxFarm.ClearNearbyMarkers()
    SkxFarm.State.MobChoice = SkxFarm.State.MobChoice or "Auto"
    SkxFarm.SetStatus(SkxFarm.State.Auto and "farm_st_idle" or "farm_st_off")
    log("farm: mode -> " .. value)
end

function SkxFarm.SetMobChoice(name)
    local value = tostring(name or "Auto")
    if value == "" then
        value = "Auto"
    end
    SkxFarm.State.MobChoice = value
    SkxFarm.State.MobName = nil
    SkxFarm.ClearNearbyMarkers()
    log("farm: mob -> " .. value)
end

------------------------------------------------------------------------
-- Movement / attack
------------------------------------------------------------------------
function SkxFarm.Float(root)
    if not root then
        return
    end
    if root:FindFirstChild(FARM_FLOAT_NAME) then
        return
    end
    pcall(function()
        local bv = Instance.new("BodyVelocity")
        bv.Name = FARM_FLOAT_NAME
        bv.Velocity = Vector3.zero
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Parent = root
    end)
end

function SkxFarm.Unfloat()
    local _, _, root = SkxFarm.GetCharacter()
    if not root then
        return
    end
    pcall(function()
        local bv = root:FindFirstChild(FARM_FLOAT_NAME)
        if bv then
            bv:Destroy()
        end
    end)
end

function SkxFarm.MoveTo(targetCFrame)
    local char, hum, root = SkxFarm.GetCharacter()
    if not root or not targetCFrame then
        return false
    end
    SkxFarm.Float(root)
    local dok, dist = pcall(function()
        return (root.Position - targetCFrame.Position).Magnitude
    end)
    dist = dok and dist or 0
    if dist <= 8 then
        pcall(function()
            root.CFrame = targetCFrame
        end)
        return true
    end
    local speed = math.clamp(tonumber(SkxFarm.State.Speed) or 280, 50, 600)
    local duration = dist / speed
    local done = false
    local conn = nil
    local tween = nil
    local okCreate = pcall(function()
        tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = targetCFrame })
        conn = tween.Completed:Connect(function()
            done = true
        end)
        tween:Play()
    end)
    if not okCreate or not tween then
        pcall(function()
            root.CFrame = targetCFrame
        end)
        return false
    end
    local deadline = os.clock() + duration + 5
    while not done and alive() and SkxFarm.State.Auto and os.clock() < deadline do
        local c2, h2, r2 = SkxFarm.GetCharacter()
        if not r2 or r2 ~= root or not h2 or h2.Health <= 0 then
            break
        end
        task.wait(0.1)
    end
    pcall(function()
        if conn then
            conn:Disconnect()
        end
    end)
    if not done then
        pcall(function()
            tween:Cancel()
        end)
    end
    return done
end

function SkxFarm.KillMob(entry, info)
    local mob, mhum, mroot, task = info.Model, info.Humanoid, info.Root, info.Task
    local combat = env.SKX and env.SKX.Combat
    if not combat then
        return false
    end
    local attacked = false
    local guard = 0
    -- Anchor the hover height to the mob's ground Y. Without this, when a mob
    -- gets launched into the air the farm teleports the character up after it
    -- (the "teleports into the air" symptom, most visible at low HP).
    local anchorY = nil
    while alive() and SkxFarm.State.Auto do
        if not mob or not mob.Parent then
            break
        end
        if not mhum or mhum.Health <= 0 then
            break
        end
        local char, hum, root = SkxFarm.GetCharacter()
        if not root or not hum or hum.Health <= 0 then
            return false
        end
        if SkxFarm.State.Entry ~= entry then
            return false
        end
        local pok, mobPos = pcall(function()
            return mroot.Position
        end)
        if not pok or not mobPos then
            break
        end
        local hover = math.clamp(tonumber(SkxFarm.State.Hover) or 5, 0, 20)
        if anchorY == nil then
            anchorY = mobPos.Y
        elseif mobPos.Y < anchorY then
            anchorY = mobPos.Y
        elseif mobPos.Y <= anchorY + 10 then
            -- Follow gentle slopes/stairs, but never a launch higher than 10 studs.
            anchorY = mobPos.Y
        end
        local hoverPos = Vector3.new(mobPos.X, anchorY + hover, mobPos.Z)
        local dnow = 0
        pcall(function()
            dnow = (mobPos - root.Position).Magnitude
        end)
        if dnow > 22 then
            SkxFarm.MoveTo(CFrame.new(hoverPos))
        end
        -- Same hover pose as the reference killMob: directly above the mob, pitched
        -- straight down (CFrame.lookAt straight down would be degenerate).
        pcall(function()
            root.CFrame = CFrame.new(hoverPos) * CFrame.Angles(-math.pi / 2, 0, 0)
        end)
        SkxFarm.Float(root)
        local combatState = combat.State
        if combatState and combatState.BringMobs and type(combat.BringMobsTo) == "function" then
            pcall(combat.BringMobsTo, info)
        end
        local tool = (type(combat.PickTool) == "function") and combat.PickTool() or nil
        if not tool then
            SkxFarm.SetStatus("farm_st_no_tool")
            task.wait(0.3)
        else
            local okAtk, atkRes
            if type(combat.AttackTool) == "function" then
                okAtk, atkRes = combat.AttackTool(tool, hum)
            else
                okAtk, atkRes = false, "no AttackTool"
            end
            attacked = true
            if not okAtk then
                log("farm: attack failed: " .. tostring(atkRes))
            end
            SkxFarm.SetStatus("farm_st_killing", mob.Name)
            task.wait(combatState and combatState.FastAttack and 0.05 or 0.15)
        end
        guard = guard + 1
        if guard > 4000 then
            break
        end
    end
    local dead = false
    if not mob or not mob.Parent then
        dead = true
    else
        local hok, hp = pcall(function()
            return mhum and mhum.Health
        end)
        dead = (not hok) or (hp == nil) or (hp <= 0)
    end
    if attacked and dead and SkxFarm.State.Auto then
        local key = task and task.Mob or "?"
        local need = task and task.Count or 0
        SkxFarm.State.Kills[key] = (SkxFarm.State.Kills[key] or 0) + 1
        SkxFarm.State.Killed = SkxFarm.State.Killed + 1
        if need > 0 then
            log(("farm: killed %s (%s %d/%d)"):format(tostring(mob and mob.Name or key), key, SkxFarm.State.Kills[key], need))
        else
            log(("farm: killed %s (%s %d)"):format(tostring(mob and mob.Name or key), key, SkxFarm.State.Kills[key]))
        end
    end
    return dead
end

------------------------------------------------------------------------
-- Farm loop
------------------------------------------------------------------------
function SkxFarm.SetStatus(key, ...)
    SkxFarm.State.StatusKey = key
    SkxFarm.State.StatusArgs = { ... }
end

function SkxFarm.StatusText()
    local st = SkxFarm.State
    local key = st.StatusKey or "farm_st_off"
    if st.StatusArgs and #st.StatusArgs > 0 then
        return L(key, table.unpack(st.StatusArgs))
    end
    return L(key)
end

function SkxFarm.FindQuestGiver(entry)
    local ok, npcs = pcall(function()
        return workspace:FindFirstChild("NPCs")
    end)
    if not ok or not npcs then
        return nil
    end
    local cok, children = pcall(function()
        return npcs:GetChildren()
    end)
    if not cok or not children then
        return nil
    end
    for _, c in ipairs(children) do
        local name = tostring(c.Name)
        local low = name:lower()
        local hit = string.find(low, "quest", 1, true) ~= nil or string.find(low, "giver", 1, true) ~= nil
        if not hit and entry then
            for _, task in ipairs(entry.Tasks) do
                if SkxFarm.NameMatches(name, task.Mob) then
                    hit = true
                    break
                end
            end
        end
        if hit then
            local pos = SkxFarm.SpawnPosition(c)
            if pos then
                return pos, name
            end
        end
    end
    return nil
end

-- Mobs mode: attack the chosen mob (or auto-picked by level), travel to its
-- nearest spawn point when none are alive. No quest remotes are called.
function SkxFarm.TickMobs(root)
    local st = SkxFarm.State
    local level = SkxFarm.Level()
    local choice = tostring(st.MobChoice or "Auto")
    local targetName
    if choice == "Auto" then
        targetName = SkxFarm.PickMobAuto(level, root and root.Position)
    else
        targetName = choice
    end
    if not targetName or targetName == "" then
        st.MobName = nil
        st.MobsNear = 0
        SkxFarm.SetStatus("farm_st_mob_auto", level)
        task.wait(0.8)
        return
    end
    st.MobName = targetName
    local count, nearest = SkxFarm.ScanMobEnemies(targetName, root and root.Position)
    st.MobsNear = count
    if nearest then
        nearest.Task = { Mob = targetName, Count = 0 }
        SkxFarm.SetStatus("farm_st_killing", nearest.Name)
        SkxFarm.KillMob(nil, nearest)
        return
    end
    local spawnPos, spawnName = SkxFarm.NearestMobSpawn(targetName, root and root.Position)
    if spawnPos then
        local _, _, r2 = SkxFarm.GetCharacter()
        if r2 then
            local d = 0
            pcall(function()
                d = (spawnPos - r2.Position).Magnitude
            end)
            if d > 10 then
                SkxFarm.SetStatus("farm_st_to_spawn", spawnName or targetName)
                SkxFarm.MoveTo(CFrame.new(spawnPos + Vector3.new(0, 5, 0)))
            else
                SkxFarm.SetStatus("farm_st_wait_mobs", spawnName or targetName)
            end
        end
    else
        SkxFarm.SetStatus("farm_st_no_spawn", targetName)
    end
    task.wait(0.5)
end

function SkxFarm.Tick()
    local char, hum, root = SkxFarm.GetCharacter()
    if not root or not hum or hum.Health <= 0 then
        SkxFarm.SetStatus("farm_st_wait_char")
        task.wait(0.4)
        return
    end
    if SkxFarm.State.Mode == "Mobs" then
        SkxFarm.TickMobs(root)
        return
    end
    local level = SkxFarm.Level()
    local snap = SkxFarm.WorldSnapshot()
    local entry, pickErr = SkxFarm.PickQuest(level, snap)
    SkxFarm.State.PickError = pickErr
    if not entry then
        SkxFarm.SetStatus("farm_st_no_quest")
        task.wait(1)
        return
    end
    if SkxFarm.State.Entry ~= entry then
        local prevEntry = SkxFarm.State.Entry
        SkxFarm.State.Entry = entry
        SkxFarm.State.Kills = {}
        SkxFarm.State.Killed = 0
        -- Go to the quest island first: this streams in its NPCs/mobs and matches the
        -- reference flow (teleport near the quest giver before StartQuest).
        local spawnPos, spawnName = SkxFarm.NearestSpawn(entry, root.Position)
        if spawnPos then
            local d = 0
            pcall(function()
                d = (spawnPos - root.Position).Magnitude
            end)
            if d > 40 then
                SkxFarm.SetStatus("farm_st_to_spawn", spawnName or entry.Primary)
                SkxFarm.MoveTo(CFrame.new(spawnPos + Vector3.new(0, 5, 0)))
                task.wait(0.4)
            end
        end
        if not alive() or not SkxFarm.State.Auto then
            return
        end
        local giverPos = SkxFarm.FindQuestGiver(entry)
        if giverPos then
            local _, _, r2 = SkxFarm.GetCharacter()
            if r2 then
                local gd = 0
                pcall(function()
                    gd = (giverPos - r2.Position).Magnitude
                end)
                if gd > 8 then
                    SkxFarm.SetStatus("farm_st_to_giver")
                    SkxFarm.MoveTo(CFrame.new(giverPos + Vector3.new(0, 4, 0)))
                    task.wait(0.3)
                end
            end
        end
        if prevEntry then
            SkxFarm.SetStatus("farm_st_abandon")
            SkxFarm.Invoke("AbandonQuest")
            task.wait(0.3)
        end
        if not alive() or not SkxFarm.State.Auto then
            return
        end
        SkxFarm.SetStatus("farm_st_starting", entry.Name, entry.Quest .. " #" .. tostring(entry.Stage))
        local ok, res = SkxFarm.Invoke("StartQuest", entry.Quest, entry.Stage)
        SkxFarm.State.LastStartAt = os.clock()
        SkxFarm.State.LastStartResult = ok and tostring(res) or ("error: " .. tostring(res))
        task.wait(0.5)
        return
    end
    if SkxFarm.AllTasksDone(entry) then
        SkxFarm.SetStatus("farm_st_claim", entry.Name)
        local ok, res = SkxFarm.Invoke("StartQuest", entry.Quest, entry.Stage)
        SkxFarm.State.LastStartResult = ok and tostring(res) or ("error: " .. tostring(res))
        SkxFarm.State.Kills = {}
        SkxFarm.State.Killed = 0
        SkxFarm.State.LastStartAt = os.clock()
        task.wait(0.8)
        return
    end
    local count, nearest = SkxFarm.ScanTaskEnemies(entry, root.Position)
    SkxFarm.State.MobsNear = count
    if not nearest then
        local spawnPos, spawnName = SkxFarm.NearestSpawn(entry, root.Position)
        if spawnPos then
            local c2, h2, r2 = SkxFarm.GetCharacter()
            if r2 then
                local d = 0
                pcall(function()
                    d = (spawnPos - r2.Position).Magnitude
                end)
                if d > 10 then
                    SkxFarm.SetStatus("farm_st_to_spawn", spawnName or entry.Primary)
                    SkxFarm.MoveTo(CFrame.new(spawnPos + Vector3.new(0, 5, 0)))
                else
                    SkxFarm.SetStatus("farm_st_wait_mobs", spawnName or entry.Primary)
                end
            end
        else
            SkxFarm.SetStatus("farm_st_no_spawn", entry.Primary)
        end
        -- Safety: StartQuest may have failed silently; retry when nothing died for 15 s.
        if SkxFarm.State.Killed == 0 and os.clock() - (SkxFarm.State.LastStartAt or 0) > 15 then
            SkxFarm.State.LastStartAt = os.clock()
            local ok, res = SkxFarm.Invoke("StartQuest", entry.Quest, entry.Stage)
            SkxFarm.State.LastStartResult = ok and tostring(res) or ("error: " .. tostring(res))
        end
        task.wait(0.5)
        return
    end
    SkxFarm.SetStatus("farm_st_killing", nearest.Name)
    SkxFarm.KillMob(entry, nearest)
end

function SkxFarm.EnsureLoop()
    if SkxFarm.LoopStarted then
        return
    end
    SkxFarm.LoopStarted = true
    task.spawn(function()
        while alive() do
            if SkxFarm.State.Auto then
                local ok, err = pcall(SkxFarm.Tick)
                if not ok then
                    log("farm loop error: " .. tostring(err))
                    SkxFarm.SetStatus("farm_st_error", tostring(err))
                    task.wait(0.5)
                end
            else
                task.wait(0.25)
            end
        end
        SkxFarm.LoopStarted = false
    end)
end

function SkxFarm.SetAuto(on)
    local value = on == true
    if SkxFarm.State.Auto == value then
        return
    end
    SkxFarm.State.Auto = value
    if value then
        SkxFarm.EnsureLoop()
        log("farm: auto ON")
    else
        SkxFarm.Unfloat()
        SkxFarm.ClearNearbyMarkers()
        SkxFarm.SetStatus("farm_st_off")
        log("farm: auto OFF")
    end
end

------------------------------------------------------------------------
-- Background helpers (remote calls run in their own thread)
------------------------------------------------------------------------
function SkxFarm.Spawn(fn)
    task.spawn(function()
        local ok, err = pcall(fn)
        if not ok then
            log("farm task error: " .. tostring(err))
        end
    end)
end

function SkxFarm.StatsTick()
    local st = SkxFarm.State
    if not st.AutoStats then
        return
    end
    local now = os.clock()
    if st.StatsBusy then
        -- Watchdog: never let a dead/yielded thread block auto stats forever.
        if now - (st.StatsBusyAt or 0) < 6 then
            return
        end
        st.StatsBusy = false
    end
    if now < (st.StatsRetryAt or 0) then
        return
    end
    if SkxFarm.Points() <= 0 then
        return
    end
    st.StatsBusy = true
    st.StatsBusyAt = now
    SkxFarm.Spawn(function()
        local okRun, errRun = pcall(function()
            local before = SkxFarm.Points()
            if before <= 0 then
                return
            end
            local stat = tostring(st.StatName or "Melee")
            local statsToTry = { stat }
            local aliases = FARM_STAT_ALIASES[stat]
            if aliases then
                for _, alias in ipairs(aliases) do
                    statsToTry[#statsToTry + 1] = alias
                end
            end
            local after = before
            for _, tryStat in ipairs(statsToTry) do
                local ok, res = SkxFarm.Invoke("AddPoint", tryStat, before)
                local reply = ok and tostring(res) or ("error: " .. tostring(res))
                st.StatsLastCall = ("AddPoint %s x%d"):format(tryStat, before)
                st.StatsLastReply = reply
                task.wait(0.35)
                after = SkxFarm.Points()
                if after < before then
                    break
                end
            end
            local added = math.max(0, before - after)
            if added > 0 then
                st.StatsAdded = (st.StatsAdded or 0) + added
                st.StatsRetryAt = 0
                log(("farm: auto stats %s +%d (points %d -> %d)"):format(stat, added, before, after))
            else
                st.StatsRetryAt = os.clock() + 2
                log(("farm: auto stats no points spent (%s x%d): %s"):format(
                    stat, before, tostring(st.StatsLastReply)))
            end
        end)
        if not okRun then
            log("stats task error: " .. tostring(errRun))
            st.StatsRetryAt = os.clock() + 2
        end
        st.StatsBusy = false
        st.StatsBusyAt = 0
    end)
end

function SkxFarm.AbilitiesTick()
    local st = SkxFarm.State
    if st.AbilitiesBusy then
        return
    end
    local now = os.clock()
    local wantId, wantCost = nil, 0
    for _, ab in ipairs(FARM_ABILITY_LIST) do
        if st.AbilityWanted[ab.Id] and not st.AbilityBought[ab.Id] and now >= (st.AbilityNextTry[ab.Id] or 0) then
            wantId, wantCost = ab.Id, ab.Cost
            break
        end
    end
    if not wantId then
        return
    end
    if SkxFarm.Beli() < wantCost then
        return
    end
    st.AbilitiesBusy = true
    st.AbilityNextTry[wantId] = now + 20
    SkxFarm.Spawn(function()
        local before = SkxFarm.Beli()
        local ok, res = SkxFarm.Invoke("BuyHaki", wantId)
        local after = SkxFarm.Beli()
        if ok and before - after >= wantCost * 0.9 then
            st.AbilityBought[wantId] = true
            log(("farm: ability bought: %s (-%d Beli)"):format(wantId, before - after))
        else
            log(("farm: BuyHaki %s not bought (beli %d -> %d, result %s)"):format(wantId, before, after, tostring(res)))
        end
        st.AbilitiesBusy = false
    end)
end

function SkxFarm.ClickChooseTeam(team)
    local clicked = false
    pcall(function()
        local pg = LP and LP:FindFirstChild("PlayerGui")
        local main = pg and pg:FindFirstChild("Main")
        local ct = main and main:FindFirstChild("ChooseTeam")
        if not ct or not ct.Visible then
            return
        end
        local container = ct:FindFirstChild("Container")
        local box = container and container:FindFirstChild(team)
        local frame = box and box:FindFirstChild("Frame")
        local vf = frame and frame:FindFirstChild("ViewportFrame")
        local btn = vf and vf:FindFirstChild("TextButton")
        if not btn then
            return
        end
        local gc = SKXGlobal("getconnections")
        if type(gc) ~= "function" then
            return
        end
        local conns = gc(btn.MouseButton1Click)
        if type(conns) ~= "table" then
            return
        end
        for _, c in ipairs(conns) do
            local fn = c.Function or c["function"]
            if type(fn) == "function" then
                fn()
                clicked = true
            end
        end
    end)
    return clicked
end

function SkxFarm.TeamTick()
    local st = SkxFarm.State
    if not st.AutoTeam or st.TeamBusy then
        return
    end
    if SkxFarm.Neutral() == false then
        return
    end
    if os.clock() < (st.TeamNextTry or 0) then
        return
    end
    st.TeamBusy = true
    st.TeamNextTry = os.clock() + 4
    SkxFarm.Spawn(function()
        local team = st.TeamChoice
        if SkxFarm.ClickChooseTeam(team) then
            st.TeamLastResult = "gui: " .. tostring(team)
            log("farm: clicked ChooseTeam button: " .. tostring(team))
        else
            local ok, res = SkxFarm.Invoke("SetTeam", team)
            st.TeamLastResult = ok and ("SetTeam -> " .. tostring(res)) or ("SetTeam error: " .. tostring(res))
        end
        st.TeamBusy = false
    end)
end

function SkxFarm.CodesCandidates()
    local choice = tostring(SkxFarm.State.CodesChoice or "ALL")
    if choice ~= "ALL" then
        for _, code in ipairs(FARM_EXP_CODES) do
            if code == choice then
                return { code }, choice
            end
        end
    end
    return FARM_EXP_CODES, "ALL"
end

function SkxFarm.CodesValues()
    local values = {
        { Title = L("farm_codes_all"), Value = "ALL" },
    }
    for _, code in ipairs(FARM_EXP_CODES) do
        values[#values + 1] = { Title = code, Value = code }
    end
    return values
end

-- opts.auto=true: stop when AutoCodes is turned off; opts.force=true: re-send
-- even if the code was already attempted this session (manual button).
function SkxFarm.RedeemCodes(candidates, opts)
    local st = SkxFarm.State
    opts = type(opts) == "table" and opts or {}
    if st.CodesRunning then
        st.CodesLastReply = L("farm_codes_busy")
        return false, "busy"
    end
    if type(candidates) ~= "table" or #candidates == 0 then
        return false, "empty"
    end
    st.CodesRunning = true
    SkxFarm.Spawn(function()
        local okAll, errAll = pcall(function()
            local remotes = RS:FindFirstChild("Remotes")
            local redeem = remotes and remotes:FindFirstChild("Redeem")
            if not redeem then
                st.CodesLastReply = "no Redeem remote"
                log("farm: Redeem remote missing")
                return
            end
            for _, code in ipairs(candidates) do
                if not alive() then
                    break
                end
                if opts.auto and not st.AutoCodes then
                    break
                end
                if opts.force or not st.CodesSent[code] then
                    local ok, res = pcall(function()
                        return redeem:InvokeServer(code)
                    end)
                    local reply = ok and tostring(res) or ("error: " .. tostring(res))
                    local firstTime = not st.CodesSent[code]
                    st.CodesSent[code] = true
                    if firstTime then
                        st.CodesCount = st.CodesCount + 1
                    end
                    st.CodesLastReply = reply
                    SkxFarm.LogRemote("Redeem " .. code, reply)
                    log(("farm: redeem %s -> %s"):format(code, reply))
                    task.wait(1.5)
                end
            end
        end)
        if not okAll then
            log("farm codes error: " .. tostring(errAll))
            st.CodesLastReply = "error: " .. tostring(errAll)
        end
        st.CodesRunning = false
    end)
    return true
end

function SkxFarm.CodesStep()
    local st = SkxFarm.State
    if not st.AutoCodes or st.CodesRunning then
        return
    end
    if SkxFarm.Level() < FARM_CODES_MIN_LEVEL then
        return
    end
    local candidates = SkxFarm.CodesCandidates()
    local pending = false
    for _, code in ipairs(candidates) do
        if not st.CodesSent[code] then
            pending = true
            break
        end
    end
    if not pending then
        return
    end
    SkxFarm.RedeemCodes(candidates, { auto = true, force = false })
end

-- Manual "Redeem selected code" button: works even with AutoCodes off.
function SkxFarm.RedeemSelected()
    local st = SkxFarm.State
    if st.CodesRunning then
        st.CodesLastReply = L("farm_codes_busy")
        return false, "busy"
    end
    local list, choice = SkxFarm.CodesCandidates()
    if choice == "ALL" then
        local pending = {}
        for _, code in ipairs(list) do
            if not st.CodesSent[code] then
                pending[#pending + 1] = code
            end
        end
        if #pending == 0 then
            st.CodesLastReply = L("farm_codes_done")
            return false, "done"
        end
        return SkxFarm.RedeemCodes(pending, { auto = false, force = false })
    end
    return SkxFarm.RedeemCodes({ choice }, { auto = false, force = true })
end

------------------------------------------------------------------------
-- QuestUpdate listener (server -> client RemoteEvent, payload logged for diagnostics)
------------------------------------------------------------------------
local FarmQuestUpdateConn = nil

do
    local ok = pcall(function()
        local remotes = RS:FindFirstChild("Remotes")
        local qu = remotes and remotes:FindFirstChild("QuestUpdate")
        if qu and qu:IsA("RemoteEvent") then
            FarmQuestUpdateConn = qu.OnClientEvent:Connect(function(...)
                if not alive() then
                    return
                end
                local args = table.pack(...)
                pcall(function()
                    local parts = {}
                    for i = 1, args.n do
                        local v = args[i]
                        if type(v) == "table" then
                            local ser = env.SKX and env.SKX.Serialize
                            v = type(ser) == "function" and ser(v, { MaxDepth = 2, MaxItems = 8, Indent = false }) or "{table}"
                        end
                        parts[i] = tostring(v)
                    end
                    local line = ("QuestUpdate(%d): %s"):format(#args, table.concat(parts, " | "))
                    local events = SkxFarm.State.QuestEvents
                    events[#events + 1] = line
                    if #events > 8 then
                        table.remove(events, 1)
                    end
                    log("farm event: " .. line)
                end)
            end)
        end
    end)
    if not ok then
        log("farm: QuestUpdate listener failed")
    end
end

------------------------------------------------------------------------
-- Diagnostics dump (SKX_diag_farm.txt)
------------------------------------------------------------------------
function SkxFarm.BuildDump()
    local out = {}
    local function add(s)
        out[#out + 1] = tostring(s)
    end
    add("SKX FARM DUMP")
    add("time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("version: " .. tostring(env.SKX and env.SKX.Version) .. " | stage: " .. tostring(env.SKX and env.SKX.Stage))
    add("place: " .. tostring(game.PlaceId))
    add("")
    add("=== player ===")
    add("level: " .. tostring(SkxFarm.Level()))
    add("points: " .. tostring(SkxFarm.Points()))
    local pointsNode = SkxFarm.ValueNode("Points")
    add("points node: " .. tostring(pointsNode and pointsNode:GetFullName() or "MISSING"))
    add("auto stats: " .. tostring(SkxFarm.State.AutoStats)
        .. " | stat: " .. tostring(SkxFarm.State.StatName)
        .. " | added: " .. tostring(SkxFarm.State.StatsAdded)
        .. " | last: " .. tostring(SkxFarm.State.StatsLastCall or "-")
        .. " -> " .. tostring(SkxFarm.State.StatsLastReply or "-"))
    add("beli: " .. tostring(SkxFarm.Beli()))
    add("neutral: " .. tostring(SkxFarm.Neutral()))
    add("team: " .. tostring(SkxFarm.TeamName()))
    local char, hum, root = SkxFarm.GetCharacter()
    add("character: " .. tostring(char and char.Name) .. " | health: " .. tostring(hum and hum.Health))
    if root then
        local okPos, pos = pcall(function()
            return root.Position
        end)
        if okPos and pos then
            add("root pos: " .. tostring(pos))
        end
    end
    local combat = env.SKX and env.SKX.Combat
    local tool = combat and type(combat.PickTool) == "function" and combat.PickTool() or nil
    add("weapon: " .. tostring(tool and tool.Name or "none") .. " | kind: " .. tostring(tool and combat.ToolKind and combat.ToolKind(tool) or "-"))
    add("")
    add("=== Data.Stats ===")
    pcall(function()
        local data = LP and LP:FindFirstChild("Data")
        local stats = data and data:FindFirstChild("Stats")
        if stats then
            local ch = stats:GetChildren()
            add("count: " .. tostring(#ch))
            for i = 1, #ch do
                local c = ch[i]
                local val = c:IsA("ValueBase") and tostring(c.Value) or ""
                add(("  - %s [%s] %s"):format(c.Name, c.ClassName, val))
            end
        else
            add("Data.Stats: MISSING")
        end
    end)
    add("")
    add("=== quests ===")
    local list, err = SkxFarm.LoadQuests()
    add("stages: " .. tostring(list and #list or 0) .. " | err: " .. tostring(err))
    local snap = SkxFarm.WorldSnapshot()
    local entry, pickErr = SkxFarm.PickQuest(SkxFarm.Level(), snap)
    if entry then
        local t = {}
        for _, task in ipairs(entry.Tasks) do
            t[#t + 1] = task.Mob .. " x" .. tostring(task.Count)
        end
        add(("picked: %s #%d | name=%s | LevelReq=%d | tasks=%s"):format(entry.Quest, entry.Stage, entry.Name, entry.LevelReq, table.concat(t, ", ")))
    else
        add("picked: none | err=" .. tostring(pickErr))
    end
    add("pick note: " .. tostring(pickErr))
    local cur = SkxFarm.State.Entry
    add("farm entry: " .. (cur and (cur.Quest .. "#" .. tostring(cur.Stage)) or "nil"))
    add("kills: " .. SkxFarm.TaskProgressText(cur or entry))
    add(("mode: %s | mob choice: %s | target mob: %s | killed: %s"):format(
        tostring(SkxFarm.State.Mode),
        tostring(SkxFarm.State.MobChoice),
        tostring(SkxFarm.State.MobName),
        tostring(SkxFarm.State.Killed)
    ))
    add(("nearby marks: %s | nearby count: %s | radius: %d | auto codes choice: %s"):format(
        tostring(SkxFarm.State.NearbyMarks),
        tostring(SkxFarm.State.NearbyCount),
        FARM_NEARBY_RADIUS,
        tostring(SkxFarm.State.CodesChoice)
    ))
    local mobList = SkxFarm.MobList(true)
    add("mob list: " .. tostring(#mobList) .. " (EnemySpawns)")
    local mobParts = {}
    for i = 1, math.min(#mobList, 80) do
        local e = mobList[i]
        mobParts[#mobParts + 1] = ("%s [Lv. %d]%s"):format(e.Name, tonumber(e.Level) or 0, e.Boss and " [Boss]" or "")
    end
    if #mobParts > 0 then
        add("  " .. table.concat(mobParts, ", "))
    end
    local autoMob, autoLvl = SkxFarm.PickMobAuto(SkxFarm.Level())
    add("auto mob pick: " .. tostring(autoMob) .. " [Lv. " .. tostring(autoLvl or "-") .. "]")
    add("status: " .. tostring(SkxFarm.State.StatusKey) .. " | " .. SkxFarm.StatusText())
    add("last start result: " .. tostring(SkxFarm.State.LastStartResult))
    if SkxFarm.State.LastRemote then
        add(("last remote: %s -> %s"):format(SkxFarm.State.LastRemote.call, SkxFarm.State.LastRemote.result))
    end
    add("")
    add("=== workspace.Enemies ===")
    local enemies = SkxFarm.GetEnemiesFolder()
    if enemies then
        local ch = enemies:GetChildren()
        add("count: " .. tostring(#ch))
        for i = 1, math.min(#ch, 10) do
            local m = ch[i]
            local infoOk, info = pcall(SkxFarm.EnemyInfo, m)
            if infoOk and info then
                local pok, pos = pcall(function()
                    return info.Root.Position
                end)
                add(("  - %s | hp=%.0f | pos=%s"):format(m.Name, info.Humanoid.Health, tostring(pok and pos or "?")))
            else
                add("  - " .. m.Name .. " (no humanoid/root)")
            end
        end
    else
        add("Enemies folder: MISSING")
    end
    add("")
    add("=== workspace._WorldOrigin.EnemySpawns ===")
    local spawns = SkxFarm.GetSpawnsFolder()
    if spawns then
        local ch = spawns:GetChildren()
        add("count: " .. tostring(#ch))
        for i = 1, math.min(#ch, 260) do
            local c = ch[i]
            local pos = SkxFarm.SpawnPosition(c)
            add(("  - %s [%s] %s"):format(c.Name, c.ClassName, pos and tostring(pos) or ""))
        end
        local seen, uniq = {}, {}
        for _, c in ipairs(ch) do
            local base = c.Name:gsub("%s*%[Lv%.?%s*%d+%]%s*$", "")
            if not seen[base] then
                seen[base] = true
                uniq[#uniq + 1] = base
            end
        end
        add("unique names (" .. tostring(#uniq) .. "): " .. table.concat(uniq, ", "))
    else
        add("EnemySpawns folder: MISSING")
    end
    add("")
    add("=== workspace.NPCs / Locations (streamed) ===")
    pcall(function()
        local npcs = workspace:FindFirstChild("NPCs")
        if npcs then
            local names = {}
            for _, c in ipairs(npcs:GetChildren()) do
                local pos = SkxFarm.SpawnPosition(c)
                names[#names + 1] = c.Name .. (pos and (" @ " .. tostring(pos)) or "")
            end
            add("NPCs (" .. tostring(#names) .. "): " .. table.concat(names, " | "))
        else
            add("NPCs: MISSING")
        end
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local locs = wo and wo:FindFirstChild("Locations")
        if locs then
            local names = {}
            for _, c in ipairs(locs:GetChildren()) do
                names[#names + 1] = c.Name .. " [" .. c.ClassName .. "]"
            end
            add("Locations (" .. tostring(#names) .. "): " .. table.concat(names, ", "))
        else
            add("Locations: MISSING")
        end
    end)
    add("")
    add("=== HUDRoot text labels ===")
    pcall(function()
        local pg = LP and LP:FindFirstChild("PlayerGui")
        local hud = pg and pg:FindFirstChild("HUDRoot")
        if not hud then
            add("HUDRoot: MISSING")
            return
        end
        local ch = hud:GetChildren()
        local names = {}
        for i = 1, math.min(#ch, 30) do
            names[#names + 1] = ch[i].Name
        end
        add("HUDRoot children: " .. table.concat(names, ", "))
        local desc = hud:GetDescendants()
        local n = 0
        for _, d in ipairs(desc) do
            if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and type(d.Text) == "string" and d.Text ~= "" then
                n = n + 1
                if n <= 60 then
                    add(("  - %s | %q | visible=%s"):format(d:GetFullName(), d.Text, tostring(d.Visible)))
                end
            end
        end
        add("text labels: " .. tostring(n))
    end)
    add("")
    add("=== quest-like objects in PlayerGui ===")
    pcall(function()
        local pg = LP and LP:FindFirstChild("PlayerGui")
        if not pg then
            return
        end
        local n = 0
        for _, d in ipairs(pg:GetDescendants()) do
            local nm = string.lower(d.Name)
            if string.find(nm, "quest", 1, true) and nm ~= "questupdate" then
                n = n + 1
                if n <= 40 then
                    add("  - " .. d:GetFullName() .. " [" .. d.ClassName .. "]")
                end
            end
        end
        add("total: " .. tostring(n))
    end)
    add("")
    add("=== CommF_ / Redeem calls (last 14) ===")
    if #SkxFarm.State.RemoteLog == 0 then
        add("(none)")
    end
    for _, line in ipairs(SkxFarm.State.RemoteLog) do
        add("  " .. line)
    end
    add("")
    add("=== QuestUpdate events (last 8) ===")
    if #SkxFarm.State.QuestEvents == 0 then
        add("(none)")
    end
    for _, line in ipairs(SkxFarm.State.QuestEvents) do
        add("  " .. line)
    end
    return table.concat(out, "\n") .. "\n"
end

function SkxFarm.WriteDump()
    local text = SkxFarm.BuildDump()
    local ok, res, size = SKXWriteDump("SKX_diag_farm.txt", text)
    if ok then
        log(("farm dump written: %s (%d B)"):format(tostring(res), tonumber(size) or #text))
        return true, res, tonumber(size) or #text
    end
    log("farm dump failed: " .. tostring(res))
    return false, tostring(res)
end

------------------------------------------------------------------------
-- Text status for panels
------------------------------------------------------------------------
function SkxFarm.AbilityLabel(id)
    local st = SkxFarm.State
    if st.AbilityBought[id] then
        return L("farm_abil_bought")
    end
    if st.AbilityWanted[id] then
        return L("farm_abil_waiting")
    end
    return L("farm_abil_off")
end

function SkxFarm.TeamLabel(team)
    if team == "Marines" then
        return L("farm_team_marines")
    end
    return L("farm_team_pirates")
end

function SkxFarm.CodesStatusText()
    local st = SkxFarm.State
    local choice = tostring(st.CodesChoice or "ALL")
    local choiceLabel = choice == "ALL" and L("farm_codes_all") or choice
    local sentAll = 0
    for _, c in ipairs(FARM_EXP_CODES) do
        if st.CodesSent[c] then
            sentAll = sentAll + 1
        end
    end
    local total = #FARM_EXP_CODES
    local sent = sentAll
    if choice ~= "ALL" then
        total = 1
        sent = st.CodesSent[choice] and 1 or 0
    end
    local last = st.CodesLastReply
    if last == nil then
        last = "-"
    end
    local text = L("farm_codes_status_tpl", sent, total, tostring(last))
    text = text .. " | " .. L("farm_codes_status_choice_tpl", choiceLabel)
    if st.AutoCodes and SkxFarm.Level() < FARM_CODES_MIN_LEVEL then
        text = L("farm_codes_wait_level", FARM_CODES_MIN_LEVEL) .. " | " .. text
    end
    if sent >= total and not st.CodesRunning then
        text = text .. " | " .. L("farm_codes_done")
    end
    return text
end

function SkxFarm.RefreshPanels()
    local ui = SkxFarm.UI
    local st = SkxFarm.State
    local function setPara(para, titleKey, desc)
        if not para then
            return
        end
        pcall(function()
            para:SetTitle(L(titleKey))
            para:SetDesc(desc)
        end)
    end
    local entry = st.Entry
    local questText = L("farm_status_none")
    local goalText = SkxFarm.TaskProgressText(entry)
    if st.Mode == "Mobs" then
        local target = st.MobName or (tostring(st.MobChoice or "Auto") ~= "Auto" and st.MobChoice or L("farm_status_none"))
        questText = L("farm_status_mobs_tpl", tostring(target))
        goalText = L("farm_kills_tpl", tonumber(st.Killed) or 0)
    elseif entry then
        questText = L("farm_status_quest_tpl", entry.Name, entry.Quest .. " #" .. tostring(entry.Stage))
    end
    SkxFarm.RefreshMobDropdown(false)
    local autoDesc = L("farm_status_tpl", SkxFarm.Level(), questText, goalText, st.MobsNear or 0, SkxFarm.StatusText())
    setPara(ui.AutoStatus, "farm_status_title", autoDesc)
    local statsLast = L("farm_stats_last_none")
    if st.StatsLastCall then
        statsLast = tostring(st.StatsLastCall) .. " -> " .. tostring(st.StatsLastReply or "-")
    end
    setPara(ui.StatsStatus, "farm_stats_status_title", L("farm_stats_status_tpl", SkxFarm.Points(), tostring(st.StatName), st.StatsAdded or 0, statsLast))
    setPara(ui.AbilStatus, "farm_abil_status_title", L("farm_abil_status_tpl", SkxFarm.Beli(), SkxFarm.AbilityLabel("Geppo"), SkxFarm.AbilityLabel("Buso"), SkxFarm.AbilityLabel("Soru")))
    local neutral = SkxFarm.Neutral()
    local neutralText = neutral == nil and "?" or (neutral and L("farm_yes") or L("farm_no"))
    setPara(ui.TeamStatus, "farm_team_status_title", L("farm_team_status_tpl", SkxFarm.TeamLabel(st.TeamChoice), neutralText))
    setPara(ui.CodesStatus, "farm_codes_status_title", SkxFarm.CodesStatusText())
end

function SkxFarm.DropdownValue(selected, fallback)
    local v = type(selected) == "table" and selected.Value or selected
    if type(v) == "string" and v ~= "" then
        return v
    end
    return fallback
end

------------------------------------------------------------------------
-- UI: Farm tab sections
------------------------------------------------------------------------
local FarmAutoTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.Farm
if FarmAutoTab then
    local UI = SkxFarm.UI

    -- Auto Farm -----------------------------------------------------------
    UI.AutoSection = FarmAutoTab:Section({
        Title = L("farm_af_section_title"),
        Icon = "sprout",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    UI.AutoTip = UI.AutoSection:Paragraph({
        Title = L("farm_tip_title"),
        Desc = L("farm_tip_desc"),
    })
    UI.AutoToggle = UI.AutoSection:Toggle({
        Title = L("farm_toggle"),
        Desc = L("farm_toggle_desc"),
        Value = false,
        Icon = "sprout",
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.SetAuto(v == true)
            pcall(function()
                WindUI:Notify({
                    Title = L("farm_notify_title"),
                    Content = SkxFarm.State.Auto and L("farm_notify_on") or L("farm_notify_off"),
                    Duration = 3,
                    Icon = "sprout",
                })
            end)
            SkxFarm.RefreshPanels()
        end,
    })
    local modeValues = {
        { Title = L("farm_mode_quests"), Value = "Quests" },
        { Title = L("farm_mode_mobs"), Value = "Mobs" },
    }
    UI.ModeDropdown = UI.AutoSection:Dropdown({
        Title = L("farm_mode_dropdown"),
        Desc = L("farm_mode_dropdown_desc"),
        Icon = "list",
        Values = modeValues,
        Value = modeValues[1],
        MenuWidth = 180,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = SkxFarm.DropdownValue(selected, SkxFarm.State.Mode)
            if (v == "Quests" or v == "Mobs") and v ~= SkxFarm.State.Mode then
                SkxFarm.SetMode(v)
                SkxFarm.RefreshPanels()
            end
        end,
    })
    UI.MobDropdown = UI.AutoSection:Dropdown({
        Title = L("farm_mob_dropdown"),
        Desc = L("farm_mob_dropdown_desc"),
        Icon = "skull",
        Values = SkxFarm.MobDropdownValues(),
        Value = { Title = L("farm_mob_auto"), Value = "Auto" },
        MenuWidth = 220,
        Callback = function(selected)
            if not alive() then
                return
            end
            if SkxFarm.SuppressMobCallback then
                return
            end
            local v = SkxFarm.DropdownValue(selected, SkxFarm.State.MobChoice)
            -- WindUI Dropdown:Refresh/Select invokes the element callback again with the
            -- current Value; ignore it so RefreshMobDropdown does not recurse.
            if v == SkxFarm.State.MobChoice then
                return
            end
            SkxFarm.SetMobChoice(v)
            SkxFarm.RefreshMobDropdown(true)
            SkxFarm.RefreshPanels()
        end,
    })
    UI.SpeedSlider = UI.AutoSection:Slider({
        Title = L("farm_speed_slider"),
        Desc = L("farm_speed_slider_desc"),
        Value = { Min = 100, Max = 500, Default = 280 },
        Step = 10,
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.State.Speed = tonumber(v) or SkxFarm.State.Speed
        end,
    })
    UI.HoverSlider = UI.AutoSection:Slider({
        Title = L("farm_hover_slider"),
        Desc = L("farm_hover_slider_desc"),
        Value = { Min = 0, Max = 15, Default = 5 },
        Step = 1,
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.State.Hover = tonumber(v) or SkxFarm.State.Hover
        end,
    })
    UI.NearbyToggle = UI.AutoSection:Toggle({
        Title = L("farm_nearby_toggle"),
        Desc = L("farm_nearby_toggle_desc"),
        Value = true,
        Icon = "map-pin",
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.State.NearbyMarks = v == true
            if not SkxFarm.State.NearbyMarks then
                SkxFarm.ClearNearbyMarkers()
            end
            log("farm: nearby marks " .. (SkxFarm.State.NearbyMarks and "ON" or "OFF"))
            SkxFarm.RefreshPanels()
        end,
    })
    UI.AutoStatus = UI.AutoSection:Paragraph({
        Title = L("farm_status_title"),
        Desc = L("farm_st_off"),
    })
    UI.DumpBtn = UI.AutoSection:Button({
        Title = L("farm_dump_btn"),
        Desc = L("farm_dump_btn_desc"),
        Icon = "download",
        Callback = function()
            if not alive() then
                return
            end
            local ok, res, size = SkxFarm.WriteDump()
            pcall(function()
                WindUI:Notify({
                    Title = L("farm_dump_notify_title"),
                    Content = ok and L("farm_dump_ok", tostring(res), tonumber(size) or 0) or L("farm_dump_fail", tostring(res)),
                    Duration = 4,
                    Icon = ok and "download" or "x",
                })
            end)
            SkxFarm.RefreshPanels()
        end,
    })

    -- Auto Stats ----------------------------------------------------------
    UI.StatsSection = FarmAutoTab:Section({
        Title = L("farm_stats_section_title"),
        Icon = "trending-up",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    local statValues = {}
    for _, name in ipairs(FARM_STAT_FALLBACK) do
        statValues[#statValues + 1] = { Title = name, Value = name }
    end
    UI.StatsToggle = UI.StatsSection:Toggle({
        Title = L("farm_stats_toggle"),
        Desc = L("farm_stats_toggle_desc"),
        Value = false,
        Icon = "trending-up",
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.State.AutoStats = v == true
            SkxFarm.State.StatsRetryAt = 0
            log("farm: auto stats " .. (SkxFarm.State.AutoStats and "ON" or "OFF"))
            if SkxFarm.State.AutoStats then
                SkxFarm.StatsTick()
            end
            SkxFarm.RefreshPanels()
        end,
    })
    UI.StatsDropdown = UI.StatsSection:Dropdown({
        Title = L("farm_stats_dropdown"),
        Desc = L("farm_stats_dropdown_desc"),
        Icon = "trending-up",
        Values = statValues,
        Value = statValues[1],
        MenuWidth = 180,
        Callback = function(selected)
            if not alive() then
                return
            end
            SkxFarm.State.StatName = SkxFarm.DropdownValue(selected, SkxFarm.State.StatName)
            SkxFarm.State.StatsRetryAt = 0
            log("farm: stat -> " .. tostring(SkxFarm.State.StatName))
            if SkxFarm.State.AutoStats then
                SkxFarm.StatsTick()
            end
            SkxFarm.RefreshPanels()
        end,
    })
    UI.StatsStatus = UI.StatsSection:Paragraph({
        Title = L("farm_stats_status_title"),
        Desc = "",
    })

    -- Auto Abilities (Haki) -----------------------------------------------
    UI.AbilSection = FarmAutoTab:Section({
        Title = L("farm_abil_section_title"),
        Icon = "flame",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    UI.AbilTip = UI.AbilSection:Paragraph({
        Title = L("farm_abil_tip_title"),
        Desc = L("farm_abil_tip_desc"),
    })
    UI.AbilToggles = {}
    for _, ab in ipairs(FARM_ABILITY_LIST) do
        local id = ab.Id
        UI.AbilToggles[id] = UI.AbilSection:Toggle({
            Title = L(ab.TitleKey),
            Desc = L(ab.DescKey),
            Value = false,
            Icon = ab.Icon,
            Callback = function(v)
                if not alive() then
                    return
                end
                SkxFarm.State.AbilityWanted[id] = v == true
                if v == true then
                    SkxFarm.State.AbilityNextTry[id] = 0
                end
                log("farm: ability " .. tostring(id) .. " " .. (v == true and "ON" or "OFF"))
                SkxFarm.RefreshPanels()
            end,
        })
    end
    UI.AbilStatus = UI.AbilSection:Paragraph({
        Title = L("farm_abil_status_title"),
        Desc = "",
    })

    -- Auto Team -----------------------------------------------------------
    UI.TeamSection = FarmAutoTab:Section({
        Title = L("farm_team_section_title"),
        Icon = "users",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    local teamValues = {
        { Title = L("farm_team_pirates"), Value = "Pirates" },
        { Title = L("farm_team_marines"), Value = "Marines" },
    }
    UI.TeamToggle = UI.TeamSection:Toggle({
        Title = L("farm_team_toggle"),
        Desc = L("farm_team_toggle_desc"),
        Value = false,
        Icon = "users",
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.State.AutoTeam = v == true
            SkxFarm.State.TeamNextTry = 0
            log("farm: auto team " .. (SkxFarm.State.AutoTeam and "ON" or "OFF"))
            SkxFarm.RefreshPanels()
        end,
    })
    UI.TeamDropdown = UI.TeamSection:Dropdown({
        Title = L("farm_team_dropdown"),
        Desc = L("farm_team_dropdown_desc"),
        Icon = "users",
        Values = teamValues,
        Value = teamValues[1],
        MenuWidth = 180,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = SkxFarm.DropdownValue(selected, SkxFarm.State.TeamChoice)
            if v == "Pirates" or v == "Marines" then
                SkxFarm.State.TeamChoice = v
            end
            SkxFarm.State.TeamNextTry = 0
            log("farm: team -> " .. tostring(SkxFarm.State.TeamChoice))
            SkxFarm.RefreshPanels()
        end,
    })
    UI.TeamStatus = UI.TeamSection:Paragraph({
        Title = L("farm_team_status_title"),
        Desc = "",
    })

    -- Auto Codes ----------------------------------------------------------
    UI.CodesSection = FarmAutoTab:Section({
        Title = L("farm_codes_section_title"),
        Icon = "gift",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    UI.CodesToggle = UI.CodesSection:Toggle({
        Title = L("farm_codes_toggle"),
        Desc = L("farm_codes_toggle_desc"),
        Value = false,
        Icon = "gift",
        Callback = function(v)
            if not alive() then
                return
            end
            SkxFarm.State.AutoCodes = v == true
            log("farm: auto codes " .. (SkxFarm.State.AutoCodes and "ON" or "OFF"))
            if SkxFarm.State.AutoCodes then
                SkxFarm.CodesStep()
            end
            SkxFarm.RefreshPanels()
        end,
    })
    local codeValues = SkxFarm.CodesValues()
    UI.CodesDropdown = UI.CodesSection:Dropdown({
        Title = L("farm_codes_dropdown"),
        Desc = L("farm_codes_dropdown_desc"),
        Icon = "list",
        Values = codeValues,
        Value = codeValues[1],
        MenuWidth = 240,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = SkxFarm.DropdownValue(selected, SkxFarm.State.CodesChoice)
            if v ~= "ALL" then
                local found = false
                for _, code in ipairs(FARM_EXP_CODES) do
                    if code == v then
                        found = true
                        break
                    end
                end
                if not found then
                    v = "ALL"
                end
            end
            if v == SkxFarm.State.CodesChoice then
                return
            end
            SkxFarm.State.CodesChoice = v
            SkxFarm.State.CodesLastReply = nil
            log("farm: codes choice -> " .. tostring(v))
            SkxFarm.RefreshPanels()
        end,
    })
    UI.CodesRedeemBtn = UI.CodesSection:Button({
        Title = L("farm_codes_redeem_btn"),
        Desc = L("farm_codes_redeem_btn_desc"),
        Icon = "gift",
        Callback = function()
            if not alive() then
                return
            end
            local ok, err = SkxFarm.RedeemSelected()
            log(("farm: manual redeem -> %s%s"):format(tostring(ok), err and (" (" .. tostring(err) .. ")") or ""))
            SkxFarm.RefreshPanels()
        end,
    })
    UI.CodesStatus = UI.CodesSection:Paragraph({
        Title = L("farm_codes_status_title"),
        Desc = "",
    })

    SKXBindText(function()
        local function setSection(section, key)
            if section then
                setSectionTitleSafe(section, L(key))
            end
        end
        local function setEl(el, titleKey, descKey)
            if not el then
                return
            end
            pcall(function()
                el:SetTitle(L(titleKey))
                if descKey then
                    el:SetDesc(L(descKey))
                end
            end)
        end
        setSection(UI.AutoSection, "farm_af_section_title")
        setEl(UI.AutoTip, "farm_tip_title", "farm_tip_desc")
        setEl(UI.AutoToggle, "farm_toggle", "farm_toggle_desc")
        setEl(UI.ModeDropdown, "farm_mode_dropdown", "farm_mode_dropdown_desc")
        setEl(UI.MobDropdown, "farm_mob_dropdown", "farm_mob_dropdown_desc")
        setEl(UI.SpeedSlider, "farm_speed_slider", "farm_speed_slider_desc")
        setEl(UI.HoverSlider, "farm_hover_slider", "farm_hover_slider_desc")
        setEl(UI.NearbyToggle, "farm_nearby_toggle", "farm_nearby_toggle_desc")
        setEl(UI.DumpBtn, "farm_dump_btn", "farm_dump_btn_desc")
        setSection(UI.StatsSection, "farm_stats_section_title")
        setEl(UI.StatsToggle, "farm_stats_toggle", "farm_stats_toggle_desc")
        setEl(UI.StatsDropdown, "farm_stats_dropdown", "farm_stats_dropdown_desc")
        setSection(UI.AbilSection, "farm_abil_section_title")
        setEl(UI.AbilTip, "farm_abil_tip_title", "farm_abil_tip_desc")
        for _, ab in ipairs(FARM_ABILITY_LIST) do
            setEl(UI.AbilToggles[ab.Id], ab.TitleKey, ab.DescKey)
        end
        setSection(UI.TeamSection, "farm_team_section_title")
        setEl(UI.TeamToggle, "farm_team_toggle", "farm_team_toggle_desc")
        setEl(UI.TeamDropdown, "farm_team_dropdown", "farm_team_dropdown_desc")
        setSection(UI.CodesSection, "farm_codes_section_title")
        setEl(UI.CodesToggle, "farm_codes_toggle", "farm_codes_toggle_desc")
        setEl(UI.CodesDropdown, "farm_codes_dropdown", "farm_codes_dropdown_desc")
        setEl(UI.CodesRedeemBtn, "farm_codes_redeem_btn", "farm_codes_redeem_btn_desc")
        pcall(function()
            if UI.CodesDropdown and type(UI.CodesDropdown.Refresh) == "function" then
                local values = SkxFarm.CodesValues()
                UI.CodesDropdown:Refresh(values)
                local cur = values[1]
                for _, v in ipairs(values) do
                    if v.Value == SkxFarm.State.CodesChoice then
                        cur = v
                        break
                    end
                end
                UI.CodesDropdown:Select(cur)
            end
        end)
        -- Dropdown option labels ("Auto", mode names) depend on the language: rebuild them.
        pcall(function()
            if UI.ModeDropdown and type(UI.ModeDropdown.Refresh) == "function" then
                local values = {
                    { Title = L("farm_mode_quests"), Value = "Quests" },
                    { Title = L("farm_mode_mobs"), Value = "Mobs" },
                }
                UI.ModeDropdown:Refresh(values)
                local cur = values[1]
                for _, v in ipairs(values) do
                    if v.Value == SkxFarm.State.Mode then
                        cur = v
                        break
                    end
                end
                UI.ModeDropdown:Select(cur)
            end
        end)
        SkxFarm.MobDropdownSig = nil
        SkxFarm.RefreshMobDropdown(true)
        SkxFarm.RefreshPanels()
    end)
end

------------------------------------------------------------------------
-- Scheduler + unload
------------------------------------------------------------------------
SKXEvery(0.5, function()
    if alive() then
        SkxFarm.RefreshPanels()
    end
end, { Name = "farm_panels" })

SKXEvery(1, function()
    if alive() then
        SkxFarm.StatsTick()
    end
end, { Name = "farm_auto_stats" })

SKXEvery(0.25, function()
    if alive() then
        SkxFarm.UpdateNearbyMarkers()
    end
end, { Name = "farm_nearby_marks" })

SKXEvery(2, function()
    if alive() then
        SkxFarm.AbilitiesTick()
    end
end, { Name = "farm_auto_abilities" })

SKXEvery(2, function()
    if alive() then
        SkxFarm.TeamTick()
    end
end, { Name = "farm_auto_team" })

SKXEvery(2, function()
    if alive() then
        SkxFarm.CodesStep()
    end
end, { Name = "farm_auto_codes" })

SKXOnUnload(function()
    SkxFarm.State.Auto = false
    SkxFarm.State.AutoStats = false
    SkxFarm.State.StatsBusy = false
    SkxFarm.State.StatsBusyAt = 0
    SkxFarm.State.StatsRetryAt = 0
    SkxFarm.State.AutoTeam = false
    SkxFarm.State.TeamBusy = false
    SkxFarm.State.AutoCodes = false
    SkxFarm.State.CodesRunning = false
    for id in pairs(SkxFarm.State.AbilityWanted or {}) do
        SkxFarm.State.AbilityWanted[id] = false
    end
    SkxFarm.State.AbilitiesBusy = false
    SkxFarm.Unfloat()
    SkxFarm.ClearNearbyMarkers()
    if FarmQuestUpdateConn then
        pcall(function()
            FarmQuestUpdateConn:Disconnect()
        end)
        FarmQuestUpdateConn = nil
    end
end)

if env.SKX then
    env.SKX.Farm = {
        State = SkxFarm.State,
        UI = SkxFarm.UI,
        LoadQuests = SkxFarm.LoadQuests,
        NameMatches = SkxFarm.NameMatches,
        MatchTask = SkxFarm.MatchTask,
        AllTasksDone = SkxFarm.AllTasksDone,
        PickQuest = SkxFarm.PickQuest,
        Invoke = SkxFarm.Invoke,
        SetAuto = SkxFarm.SetAuto,
        SetMode = SkxFarm.SetMode,
        SetMobChoice = SkxFarm.SetMobChoice,
        ParseSpawnName = SkxFarm.ParseSpawnName,
        MobList = SkxFarm.MobList,
        MobDropdownValues = SkxFarm.MobDropdownValues,
        RefreshMobDropdown = SkxFarm.RefreshMobDropdown,
        ScanMobEnemies = SkxFarm.ScanMobEnemies,
        NearestMobSpawn = SkxFarm.NearestMobSpawn,
        PickMobAuto = SkxFarm.PickMobAuto,
        TickMobs = SkxFarm.TickMobs,
        Tick = SkxFarm.Tick,
        RefreshPanels = SkxFarm.RefreshPanels,
        StatsTick = SkxFarm.StatsTick,
        ValueNode = SkxFarm.ValueNode,
        DataValue = SkxFarm.DataValue,
        Points = SkxFarm.Points,
        Level = SkxFarm.Level,
        Beli = SkxFarm.Beli,
        AbilitiesTick = SkxFarm.AbilitiesTick,
        TeamTick = SkxFarm.TeamTick,
        CodesStep = SkxFarm.CodesStep,
        CodesStatusText = SkxFarm.CodesStatusText,
        CodesCandidates = SkxFarm.CodesCandidates,
        CodesValues = SkxFarm.CodesValues,
        RedeemCodes = SkxFarm.RedeemCodes,
        RedeemSelected = SkxFarm.RedeemSelected,
        NearbyMobs = SkxFarm.NearbyMobs,
        UpdateNearbyMarkers = SkxFarm.UpdateNearbyMarkers,
        ClearNearbyMarkers = SkxFarm.ClearNearbyMarkers,
        NearbyRadius = FARM_NEARBY_RADIUS,
        ClickChooseTeam = SkxFarm.ClickChooseTeam,
        FindQuestGiver = SkxFarm.FindQuestGiver,
        StatusText = SkxFarm.StatusText,
        TaskProgressText = SkxFarm.TaskProgressText,
        BuildDump = SkxFarm.BuildDump,
        WriteDump = SkxFarm.WriteDump,
        Codes = FARM_EXP_CODES,
    }
end
end)()
end
