--[[
    Fragment 49_teleports: Teleports tab — locations (workspace._WorldOrigin.Locations),
    NPCs (workspace.NPCs), enemy spawns (workspace._WorldOrigin.EnemySpawns) and quest giver.
    Instant CFrame teleport or TweenService tween with BodyVelocity float.

    Game paths: _WorldOrigin.Locations (24 parts), EnemySpawns (153 parts, "Mob [Lv. N]"),
    workspace.NPCs (streamed) — [VERIFIED: 2026-12-28, Xeno] by stage 4 dump.
    Actual teleport/tween behaviour — [UNVERIFIED] until checked in Xeno.
]]

if true then (function()
local TeleportState = {
    UseTween = false,
    Speed = 280,
    OffsetY = 4,
    Busy = false,
    Generation = 0,
    LastTarget = "",
    SelectedLoc = "",
    SelectedNpc = "",
    SelectedSpawn = "",
    LocCount = 0,
    NpcCount = 0,
    SpawnCount = 0,
}

local TpUI = {}
local Teleports = {}
local TpLocations = {}
local TpNpcs = {}
local TpSpawns = {}
local TpFloatName = "SKX_TP_FLOAT"
local TpFloatRoot = nil
local TpTween = nil

local function TpNotify(titleKey, content, icon)
    pcall(function()
        WindUI:Notify({
            Title = L(titleKey),
            Content = tostring(content or ""),
            Duration = 4,
            Icon = icon or "map-pin",
        })
    end)
end

local function TpGetChar()
    local move = env.SKX and env.SKX.Move
    if move and type(move.GetCharacter) == "function" then
        local char, hum, root = move.GetCharacter()
        if root then
            return char, hum, root
        end
    end
    local char = LP and LP.Character
    if not char then
        local chars = workspace:FindFirstChild("Characters")
        char = chars and chars:FindFirstChild(LP and LP.Name or "")
    end
    if not char then
        return nil, nil, nil
    end
    return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function TpPartPosition(inst)
    if not inst then
        return nil
    end
    local ok, pos = pcall(function()
        if inst:IsA("BasePart") then
            return inst.Position
        end
        if inst:IsA("Model") then
            local part = inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle")
            if part and part:IsA("BasePart") then
                return part.Position
            end
            return inst:GetPivot().Position
        end
        if inst:IsA("Attachment") then
            return inst.WorldPosition
        end
        return nil
    end)
    if ok and typeof(pos) == "Vector3" then
        return pos
    end
    return nil
end

local function TpModelPosition(model)
    if not model then
        return nil
    end
    local ok, pos = pcall(function()
        local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("Handle")
        if part and part:IsA("BasePart") then
            return part.Position
        end
        return model:GetPivot().Position
    end)
    if ok and typeof(pos) == "Vector3" then
        return pos
    end
    return nil
end

local function TpUniqueLabel(counts, base)
    base = tostring(base or "?")
    local n = (counts[base] or 0) + 1
    counts[base] = n
    if n == 1 then
        return base
    end
    return base .. " #" .. tostring(n)
end

local function TpSortChildren(children)
    local out = {}
    if type(children) ~= "table" then
        return out
    end
    for _, c in ipairs(children) do
        out[#out + 1] = c
    end
    local function sortPos(inst)
        local pos = TpPartPosition(inst) or TpModelPosition(inst)
        if pos then
            return pos
        end
        return nil
    end
    table.sort(out, function(a, b)
        local an, bn = tostring(a.Name), tostring(b.Name)
        if an ~= bn then
            return an < bn
        end
        -- Duplicate names (Skylands x3, Desert x2, Observatory x2): order by position
        -- so labels "#2", "#3" are stable between refreshes.
        local ap, bp = sortPos(a), sortPos(b)
        if ap and bp then
            local ax, bx = math.floor(ap.X + 0.5), math.floor(bp.X + 0.5)
            if ax ~= bx then
                return ax < bx
            end
            local az, bz = math.floor(ap.Z + 0.5), math.floor(bp.Z + 0.5)
            if az ~= bz then
                return az < bz
            end
            local ay, by = math.floor(ap.Y + 0.5), math.floor(bp.Y + 0.5)
            if ay ~= by then
                return ay < by
            end
        elseif ap ~= nil or bp ~= nil then
            return ap ~= nil
        end
        return tostring(a) < tostring(b)
    end)
    return out
end

function Teleports.RefreshTargets()
    -- Keep the exported tables stable: clear in place (SKX.Teleports.Locations etc.).
    for i = #TpLocations, 1, -1 do
        TpLocations[i] = nil
    end
    for i = #TpNpcs, 1, -1 do
        TpNpcs[i] = nil
    end
    for i = #TpSpawns, 1, -1 do
        TpSpawns[i] = nil
    end
    local world = workspace:FindFirstChild("_WorldOrigin")

    -- Locations
    local locFolder = world and world:FindFirstChild("Locations")
    if locFolder then
        local ok, kids = pcall(function()
            return locFolder:GetChildren()
        end)
        if ok and kids then
            local counts = {}
            for _, c in ipairs(TpSortChildren(kids)) do
                local pos = TpPartPosition(c)
                if pos then
                    local label = TpUniqueLabel(counts, c.Name)
                    TpLocations[#TpLocations + 1] = {
                        Label = label,
                        Value = "loc:" .. label,
                        Pos = pos,
                    }
                end
            end
        end
    end

    -- NPCs
    local npcFolder = workspace:FindFirstChild("NPCs")
    if npcFolder then
        local ok, kids = pcall(function()
            return npcFolder:GetChildren()
        end)
        if ok and kids then
            local counts = {}
            for _, c in ipairs(TpSortChildren(kids)) do
                local pos = TpModelPosition(c)
                if pos then
                    local label = TpUniqueLabel(counts, c.Name)
                    TpNpcs[#TpNpcs + 1] = {
                        Label = label,
                        Value = "npc:" .. label,
                        Pos = pos,
                    }
                end
            end
        end
    end

    -- Enemy spawns grouped by name, sorted by level then name
    local spawnFolder = world and world:FindFirstChild("EnemySpawns")
    if spawnFolder then
        local ok, kids = pcall(function()
            return spawnFolder:GetChildren()
        end)
        if ok and kids then
            local groups = {}
            local order = {}
            for _, c in ipairs(kids) do
                local pos = TpPartPosition(c)
                if pos then
                    local name = tostring(c.Name)
                    local g = groups[name]
                    if not g then
                        local level = tonumber(name:match("%[Lv%.%s*(%d+)%]")) or 0
                        g = { Name = name, Sum = Vector3.zero, Count = 0, Level = level }
                        groups[name] = g
                        order[#order + 1] = g
                    end
                    g.Sum = g.Sum + pos
                    g.Count = g.Count + 1
                end
            end
            table.sort(order, function(a, b)
                if a.Level ~= b.Level then
                    return a.Level < b.Level
                end
                return a.Name < b.Name
            end)
            for _, g in ipairs(order) do
                if g.Count > 0 then
                    TpSpawns[#TpSpawns + 1] = {
                        Label = g.Name,
                        Value = "spawn:" .. g.Name,
                        Pos = g.Sum / g.Count,
                        Level = g.Level,
                    }
                end
            end
        end
    end

    TeleportState.LocCount = #TpLocations
    TeleportState.NpcCount = #TpNpcs
    TeleportState.SpawnCount = #TpSpawns
    log(("tp: targets locations=%d npcs=%d spawns=%d"):format(#TpLocations, #TpNpcs, #TpSpawns))
    return #TpLocations, #TpNpcs, #TpSpawns
end

local function TpDropdownValues(list, emptyKey)
    local values = {}
    if #list == 0 then
        values[1] = { Title = L(emptyKey), Value = "" }
    else
        for _, e in ipairs(list) do
            values[#values + 1] = { Title = e.Label, Value = e.Value }
        end
    end
    return values
end

function Teleports.RefreshDropdowns()
    if not TpUI.LocDropdown then
        return
    end
    local locVals = TpDropdownValues(TpLocations, "tp_no_locations")
    local npcVals = TpDropdownValues(TpNpcs, "tp_no_npcs")
    local spawnVals = TpDropdownValues(TpSpawns, "tp_no_spawns")
    pcall(function()
        TpUI.LocDropdown:Refresh(locVals)
    end)
    pcall(function()
        TpUI.NpcDropdown:Refresh(npcVals)
    end)
    pcall(function()
        TpUI.SpawnDropdown:Refresh(spawnVals)
    end)
end

local function TpFindEntry(list, value)
    if type(value) ~= "string" or value == "" then
        return nil
    end
    for _, e in ipairs(list) do
        if e.Value == value then
            return e
        end
    end
    return nil
end

local function TpDestroyFloat()
    local root = TpFloatRoot
    if not root then
        local _, _, r = TpGetChar()
        root = r
    end
    if not root then
        TpFloatRoot = nil
        return
    end
    pcall(function()
        local bv = root:FindFirstChild(TpFloatName)
        if bv then
            bv:Destroy()
        end
    end)
    TpFloatRoot = nil
end

local function TpCreateFloat(root)
    if not root then
        return
    end
    TpFloatRoot = root
    if root:FindFirstChild(TpFloatName) then
        return
    end
    pcall(function()
        local bv = Instance.new("BodyVelocity")
        bv.Name = TpFloatName
        bv.Velocity = Vector3.zero
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Parent = root
    end)
end

function Teleports.Stop()
    TeleportState.Generation = (TeleportState.Generation or 0) + 1
    if TpTween then
        local tw = TpTween
        TpTween = nil
        pcall(function()
            tw:Cancel()
        end)
    end
    TpDestroyFloat()
    TeleportState.Busy = false
end

function Teleports.Go(pos, label)
    if not alive() then
        return false, "unloaded"
    end
    if typeof(pos) ~= "Vector3" then
        return false, "bad_pos"
    end
    local char, hum, root = TpGetChar()
    if not root then
        log("tp: character not found")
        TpNotify("tp_status_title", L("tp_need_char"), "x")
        return false, "no_char"
    end
    label = tostring(label or "?")
    local offset = tonumber(TeleportState.OffsetY) or 4
    local targetPos = pos + Vector3.new(0, offset, 0)
    local targetCF = CFrame.new(targetPos)

    Teleports.Stop()
    local gen = TeleportState.Generation
    TeleportState.Busy = true
    TeleportState.LastTarget = label

    if not TeleportState.UseTween then
        local ok, err = pcall(function()
            root.CFrame = targetCF
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
        if TeleportState.Generation == gen then
            TeleportState.Busy = false
        end
        if ok then
            log(("tp: %s (instant)"):format(label))
            return true
        end
        log("tp: instant error: " .. tostring(err))
        return false, tostring(err)
    end

    task.spawn(function()
        local okRun, errRun = pcall(function()
            local dok, dist = pcall(function()
                return (root.Position - targetPos).Magnitude
            end)
            dist = dok and tonumber(dist) or 0
            local speed = math.clamp(tonumber(TeleportState.Speed) or 280, 50, 1200)
            if dist <= 6 then
                pcall(function()
                    root.CFrame = targetCF
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end)
                if TeleportState.Generation == gen then
                    TeleportState.Busy = false
                end
                log(("tp: %s (close, instant)"):format(label))
                return
            end
            TpCreateFloat(root)
            local duration = math.max(dist / speed, 0.05)
            local done = false
            local tween
            local conn
            local okCreate = pcall(function()
                tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = targetCF })
                TpTween = tween
                conn = tween.Completed:Connect(function()
                    done = true
                end)
                tween:Play()
            end)
            if not okCreate or not tween then
                pcall(function()
                    root.CFrame = targetCF
                    root.AssemblyLinearVelocity = Vector3.zero
                end)
                if TeleportState.Generation == gen then
                    TeleportState.Busy = false
                    TpDestroyFloat()
                end
                log(("tp: %s (tween create failed, instant)"):format(label))
                return
            end
            local deadline = os.clock() + duration + 5
            while alive() and TeleportState.Generation == gen and not done and os.clock() < deadline do
                local _, h2, r2 = TpGetChar()
                if not r2 or r2 ~= root or not h2 or h2.Health <= 0 then
                    break
                end
                task.wait(0.05)
            end
            pcall(function()
                if conn then
                    conn:Disconnect()
                end
            end)
            if TeleportState.Generation ~= gen then
                return
            end
            if not done then
                pcall(function()
                    tween:Cancel()
                end)
            end
            pcall(function()
                root.CFrame = targetCF
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end)
            TpTween = nil
            TpDestroyFloat()
            TeleportState.Busy = false
            log(("tp: %s (tween %.1f studs in %.2fs)"):format(label, dist, duration))
        end)
        if not okRun then
            log("tp: tween error: " .. tostring(errRun))
            if TeleportState.Generation == gen then
                TeleportState.Busy = false
                TpTween = nil
                TpDestroyFloat()
            end
        end
    end)
    return true
end

function Teleports.GoLocation(value)
    if #TpLocations == 0 then
        Teleports.RefreshTargets()
        Teleports.RefreshDropdowns()
    end
    local entry = TpFindEntry(TpLocations, value)
    if not entry then
        return false, "no_selection"
    end
    return Teleports.Go(entry.Pos, entry.Label)
end

function Teleports.GoNpc(value)
    if #TpNpcs == 0 then
        Teleports.RefreshTargets()
        Teleports.RefreshDropdowns()
    end
    local entry = TpFindEntry(TpNpcs, value)
    if not entry then
        return false, "no_selection"
    end
    return Teleports.Go(entry.Pos, entry.Label)
end

function Teleports.GoSpawn(value)
    if #TpSpawns == 0 then
        Teleports.RefreshTargets()
        Teleports.RefreshDropdowns()
    end
    local entry = TpFindEntry(TpSpawns, value)
    if not entry then
        return false, "no_selection"
    end
    local label = entry.Label .. " (spawn)"
    return Teleports.Go(entry.Pos, label)
end

function Teleports.FindQuestGiver()
    local level = 1
    pcall(function()
        local data = LP and LP:FindFirstChild("Data")
        local lvl = data and data:FindFirstChild("Level")
        level = tonumber(lvl and lvl.Value) or 1
    end)
    local entry = nil
    local farm = env.SKX and env.SKX.Farm
    if farm and type(farm.PickQuest) == "function" then
        local ok, e = pcall(farm.PickQuest, level)
        if ok and type(e) == "table" then
            entry = e
        end
    end
    if farm and entry and type(farm.FindQuestGiver) == "function" then
        local ok, pos, name = pcall(farm.FindQuestGiver, entry)
        if ok and typeof(pos) == "Vector3" then
            return pos, name or "Quest Giver"
        end
    end
    -- Fallback: NPC names — "quest"/"giver", quest prefix ("MarineQuest" -> "marine"),
    -- or "leader"/"recruiter" (Marine Leader / Pirate Recruiter on starter islands).
    local npcs = workspace:FindFirstChild("NPCs")
    if not npcs then
        return nil
    end
    local want = entry and tostring(entry.Quest or ""):lower():gsub("quest%d*$", "") or ""
    local _, _, root = TpGetChar()
    local myPos = root and root.Position or Vector3.zero
    local bestPos, bestName, bestScore, bestDist = nil, nil, 0, math.huge
    local ok, kids = pcall(function()
        return npcs:GetChildren()
    end)
    if not ok or not kids then
        return nil
    end
    for _, npc in ipairs(kids) do
        local name = tostring(npc.Name)
        local low = name:lower()
        local score = 0
        if string.find(low, "quest", 1, true) or string.find(low, "giver", 1, true) then
            score = score + 4
        end
        if want ~= "" and string.find(low, want, 1, true) then
            score = score + 3
        end
        if string.find(low, "leader", 1, true) or string.find(low, "recruiter", 1, true) then
            score = score + 2
        end
        if string.find(low, "dealer", 1, true) or string.find(low, "boat", 1, true) then
            score = score - 2
        end
        local pos = TpModelPosition(npc)
        if pos and score > 0 then
            local d = 0
            pcall(function()
                d = (pos - myPos).Magnitude
            end)
            if score > bestScore or (score == bestScore and d < bestDist) then
                bestPos, bestName, bestScore, bestDist = pos, name, score, d
            end
        end
    end
    if bestPos then
        return bestPos, bestName
    end
    return nil
end

function Teleports.GoQuestGiver()
    local pos, name = Teleports.FindQuestGiver()
    if not pos then
        log("tp: quest giver not found")
        TpNotify("tp_status_title", L("tp_giver_not_found"), "x")
        return false, "no_giver"
    end
    local ok, err = Teleports.Go(pos, name)
    if ok then
        log("tp: quest giver -> " .. tostring(name))
    end
    return ok, err
end

function Teleports.RefreshPanels()
    if not TpUI.StatusPara then
        return
    end
    local _, _, root = TpGetChar()
    local posText = L("tp_none")
    if root then
        pcall(function()
            local p = root.Position
            posText = ("%d, %d, %d"):format(math.floor(p.X), math.floor(p.Y), math.floor(p.Z))
        end)
    end
    local toggles = TeleportState.UseTween and L("util_on") or L("util_off")
    local targetText = TeleportState.LastTarget ~= "" and TeleportState.LastTarget or L("tp_none")
    pcall(function()
        TpUI.StatusPara:SetTitle(L("tp_status_title"))
        TpUI.StatusPara:SetDesc(L("tp_status_tpl", posText, #TpLocations, #TpNpcs, #TpSpawns, toggles, targetText))
    end)
end

SKXEvery(0.5, function()
    if alive() then
        Teleports.RefreshPanels()
    end
end, { Name = "tp_panels" })

SKXOnUnload(function()
    Teleports.Stop()
    TeleportState.UseTween = false
end)

if env.SKX then
    env.SKX.Teleports = {
        State = TeleportState,
        RefreshTargets = Teleports.RefreshTargets,
        RefreshDropdowns = Teleports.RefreshDropdowns,
        Go = Teleports.Go,
        GoLocation = Teleports.GoLocation,
        GoNpc = Teleports.GoNpc,
        GoSpawn = Teleports.GoSpawn,
        GoQuestGiver = Teleports.GoQuestGiver,
        FindQuestGiver = Teleports.FindQuestGiver,
        Stop = Teleports.Stop,
        Locations = TpLocations,
        Npcs = TpNpcs,
        Spawns = TpSpawns,
    }
end

------------------------------------------------------------------------
-- UI: Teleports tab
------------------------------------------------------------------------
local TpTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.Teleports
if TpTab then
    local ui = TpUI
    ui.Section = TpTab:Section({
        Title = L("tp_section_title"),
        Icon = "map-pin",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.Tip = ui.Section:Paragraph({
        Title = L("tp_tip_title"),
        Desc = L("tp_tip_desc"),
    })
    ui.StatusPara = ui.Section:Paragraph({
        Title = L("tp_status_title"),
        Desc = "",
    })
    ui.RefreshBtn = ui.Section:Button({
        Title = L("tp_refresh_btn"),
        Desc = L("tp_refresh_btn_desc"),
        Icon = "refresh-cw",
        Callback = function()
            if not alive() then
                return
            end
            task.spawn(function()
                Teleports.RefreshTargets()
                Teleports.RefreshDropdowns()
                Teleports.RefreshPanels()
            end)
        end,
    })
    ui.TweenToggle = ui.Section:Toggle({
        Title = L("tp_tween_toggle"),
        Desc = L("tp_tween_toggle_desc"),
        Value = false,
        Icon = "navigation",
        Callback = function(v)
            if not alive() then
                return
            end
            TeleportState.UseTween = v == true
            log("tp: tween " .. (TeleportState.UseTween and "ON" or "OFF"))
        end,
    })
    ui.SpeedSlider = ui.Section:Slider({
        Title = L("tp_speed_slider"),
        Desc = L("tp_speed_slider_desc"),
        Value = { Min = 100, Max = 1000, Default = 280 },
        Step = 20,
        Callback = function(v)
            if not alive() then
                return
            end
            TeleportState.Speed = tonumber(v) or TeleportState.Speed
        end,
    })

    ui.LocDropdown = ui.Section:Dropdown({
        Title = L("tp_loc_dropdown"),
        Desc = L("tp_loc_dropdown_desc"),
        Icon = "map-pin",
        Values = { { Title = L("tp_none"), Value = "" } },
        MenuWidth = 220,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = type(selected) == "table" and selected.Value or selected
            TeleportState.SelectedLoc = tostring(v or "")
        end,
    })
    ui.LocBtn = ui.Section:Button({
        Title = L("tp_loc_btn"),
        Desc = L("tp_loc_btn_desc"),
        Icon = "navigation",
        Callback = function()
            if not alive() then
                return
            end
            local ok, err = Teleports.GoLocation(TeleportState.SelectedLoc)
            if not ok and err == "no_selection" then
                TpNotify("tp_status_title", L("tp_need_select"), "x")
            elseif not ok and err == "no_char" then
                -- Go() already notified
            end
        end,
    })

    ui.NpcDropdown = ui.Section:Dropdown({
        Title = L("tp_npc_dropdown"),
        Desc = L("tp_npc_dropdown_desc"),
        Icon = "users",
        Values = { { Title = L("tp_none"), Value = "" } },
        MenuWidth = 220,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = type(selected) == "table" and selected.Value or selected
            TeleportState.SelectedNpc = tostring(v or "")
        end,
    })
    ui.NpcBtn = ui.Section:Button({
        Title = L("tp_npc_btn"),
        Desc = L("tp_npc_btn_desc"),
        Icon = "navigation",
        Callback = function()
            if not alive() then
                return
            end
            local ok, err = Teleports.GoNpc(TeleportState.SelectedNpc)
            if not ok and err == "no_selection" then
                TpNotify("tp_status_title", L("tp_need_select"), "x")
            end
        end,
    })

    ui.SpawnDropdown = ui.Section:Dropdown({
        Title = L("tp_spawn_dropdown"),
        Desc = L("tp_spawn_dropdown_desc"),
        Icon = "skull",
        Values = { { Title = L("tp_none"), Value = "" } },
        MenuWidth = 260,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = type(selected) == "table" and selected.Value or selected
            TeleportState.SelectedSpawn = tostring(v or "")
        end,
    })
    ui.SpawnBtn = ui.Section:Button({
        Title = L("tp_spawn_btn"),
        Desc = L("tp_spawn_btn_desc"),
        Icon = "navigation",
        Callback = function()
            if not alive() then
                return
            end
            local ok, err = Teleports.GoSpawn(TeleportState.SelectedSpawn)
            if not ok and err == "no_selection" then
                TpNotify("tp_status_title", L("tp_need_select"), "x")
            end
        end,
    })

    ui.GiverBtn = ui.Section:Button({
        Title = L("tp_giver_btn"),
        Desc = L("tp_giver_btn_desc"),
        Icon = "signpost",
        Callback = function()
            if not alive() then
                return
            end
            task.spawn(function()
                Teleports.GoQuestGiver()
            end)
        end,
    })

    SKXBindText(function()
        setSectionTitleSafe(ui.Section, L("tp_section_title"))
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
        setEl(ui.Tip, "tp_tip_title", "tp_tip_desc")
        setEl(ui.RefreshBtn, "tp_refresh_btn", "tp_refresh_btn_desc")
        setEl(ui.TweenToggle, "tp_tween_toggle", "tp_tween_toggle_desc")
        setEl(ui.SpeedSlider, "tp_speed_slider", "tp_speed_slider_desc")
        setEl(ui.LocDropdown, "tp_loc_dropdown", "tp_loc_dropdown_desc")
        setEl(ui.LocBtn, "tp_loc_btn", "tp_loc_btn_desc")
        setEl(ui.NpcDropdown, "tp_npc_dropdown", "tp_npc_dropdown_desc")
        setEl(ui.NpcBtn, "tp_npc_btn", "tp_npc_btn_desc")
        setEl(ui.SpawnDropdown, "tp_spawn_dropdown", "tp_spawn_dropdown_desc")
        setEl(ui.SpawnBtn, "tp_spawn_btn", "tp_spawn_btn_desc")
        setEl(ui.GiverBtn, "tp_giver_btn", "tp_giver_btn_desc")
        Teleports.RefreshPanels()
    end)

    task.spawn(function()
        if alive() then
            Teleports.RefreshTargets()
            Teleports.RefreshDropdowns()
            Teleports.RefreshPanels()
        end
    end)
end
end)()
end
