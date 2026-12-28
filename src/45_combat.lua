--[[
    Fragment 45_combat: basic combat primitives for Blox Fruits.
    - nearest enemy scan via workspace.Enemies (Humanoid + HumanoidRootPart)
    - tool selection + Humanoid:EquipTool + Tool:Activate()
    - single attack / auto attack toggle (no movement, no Hitter yet)
    Status: verified in Xeno 2026-12-28 ([VERIFIED: 2026-12-28, Xeno]).
    Hitter (Modules.Net) is NOT used: require(Modules.Net) fails in Xeno (stage 1 dump).
]]

local CombatState = {
    AutoAttack = false,
    Range = 25,
    Attacks = 0,
    FastAttack = false,
    BringMobs = false,
    WeaponMode = "Auto",
    LastClickError = nil,
}

local function CombatGetCharacter()
    local move = env.SKX and env.SKX.Move
    if move and type(move.GetCharacter) == "function" then
        return move.GetCharacter()
    end
    local char = LP and LP.Character
    if not char then
        return nil, nil, nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    return char, hum, root
end

local function CombatGetEnemies()
    local list = {}
    local folder = workspace:FindFirstChild("Enemies")
    if not folder then
        return list
    end
    for _, model in ipairs(folder:GetChildren()) do
        local ok, hum = pcall(function()
            return model:FindFirstChildOfClass("Humanoid")
        end)
        if ok and hum and hum.Health > 0 then
            local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            if root then
                list[#list + 1] = {
                    Model = model,
                    Humanoid = hum,
                    Root = root,
                    Name = model.Name,
                }
            end
        end
    end
    return list
end

local function CombatScanEnemies(range)
    range = tonumber(range) or CombatState.Range
    local _, _, root = CombatGetCharacter()
    if not root then
        return 0, nil
    end
    local pos = root.Position
    local count = 0
    local nearest, nearestDist = nil, math.huge
    for _, enemy in ipairs(CombatGetEnemies()) do
        local ok, dist = pcall(function()
            return (enemy.Root.Position - pos).Magnitude
        end)
        if ok and type(dist) == "number" and dist <= range then
            count = count + 1
            if dist < nearestDist then
                nearestDist = dist
                nearest = enemy
                enemy.Distance = dist
            end
        end
    end
    return count, nearest
end

local CombatToolPriority = {
    ["Sword"] = 5,
    ["Melee"] = 4,
    ["Blox Fruit"] = 3,
    ["Gun"] = 2,
}

local function CombatToolKind(tool)
    local ok, kind = pcall(function()
        local attr = tool:GetAttribute("WeaponType") or tool:GetAttribute("ToolTip")
        if attr ~= nil then
            return attr
        end
        return tool.ToolTip
    end)
    if ok and type(kind) == "string" then
        return kind
    end
    return ""
end

local function CombatPickTool()
    local char = CombatGetCharacter()
    if not char then
        return nil
    end
    local equipped = char:FindFirstChildOfClass("Tool")
    local mode = tostring(CombatState.WeaponMode or "Auto")
    local backpack = LP and LP:FindFirstChild("Backpack")
    if mode ~= "Auto" then
        local want = mode:lower()
        if equipped and tostring(CombatToolKind(equipped)):lower() == want then
            return equipped
        end
        if backpack then
            for _, tool in ipairs(backpack:GetChildren()) do
                if tool:IsA("Tool") and tostring(CombatToolKind(tool)):lower() == want then
                    return tool
                end
            end
        end
        -- Requested weapon kind is not owned: fall back to the normal priority below.
    end
    if equipped then
        return equipped
    end
    local best, bestScore = nil, -1
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") then
                local score = CombatToolPriority[CombatToolKind(tool)] or 1
                if score > bestScore then
                    best, bestScore = tool, score
                end
            end
        end
    end
    return best
end

local function CombatFace(root, targetPos)
    if not root or not targetPos then
        return
    end
    local p = root.Position
    local flat = Vector3.new(targetPos.X, p.Y, targetPos.Z)
    if (flat - p).Magnitude < 0.1 then
        return
    end
    pcall(function()
        root.CFrame = CFrame.lookAt(p, flat)
    end)
end

local function CombatGetVirtualUser()
    local okGlobal, vu = pcall(function()
        return VirtualUser
    end)
    if okGlobal and vu then
        return vu
    end
    local okSvc, svc = pcall(function()
        return game:GetService("VirtualUser")
    end)
    if okSvc and svc then
        return svc
    end
    return nil
end

-- Tool:Activate() alone does not attack in Blox Fruits: the client listens for mouse
-- button input, so emulate a left click at the center of the screen via VirtualUser
-- (reference kaitun killMob: tool:Activate() + VirtualUser:Button1Down/Button1Up).
-- [UNVERIFIED] in Xeno (stage 8): expecting melee/fruit hits to register with the click.
local function CombatClick()
    local vu = CombatGetVirtualUser()
    if not vu then
        return false, "no VirtualUser"
    end
    local pos = Vector2.new(640, 360)
    local camera = workspace.CurrentCamera
    if camera then
        local okVp, vp = pcall(function()
            return camera.ViewportSize
        end)
        if okVp and vp then
            pos = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
        end
    end
    pcall(function()
        if type(vu.CaptureController) == "function" then
            vu:CaptureController()
        end
    end)
    local okDown = pcall(function()
        vu:Button1Down(pos)
    end)
    local okUp = pcall(function()
        vu:Button1Up(pos)
    end)
    if okDown and okUp then
        return true
    end
    local okClick = pcall(function()
        vu:ClickButton1(pos)
    end)
    if okClick then
        return true
    end
    return false, tostring(okDown and "Button1Up failed" or "Button1Down failed")
end

local function CombatAttackTool(tool, hum)
    if not tool then
        return false, "no_tool"
    end
    if not hum then
        return false, "no_char"
    end
    local char = hum.Parent
    if tool.Parent ~= char then
        local okEquip, equipErr = pcall(function()
            hum:EquipTool(tool)
        end)
        if not okEquip then
            return false, "equip failed: " .. tostring(equipErr)
        end
        -- Let the client register the newly equipped tool before activating it.
        pcall(function()
            task.wait(0.05)
        end)
    end
    local okActivate, activateErr = pcall(function()
        tool:Activate()
    end)
    if not okActivate then
        return false, tostring(activateErr)
    end
    local clickOk, clickErr = CombatClick()
    if clickOk then
        CombatState.LastClickError = nil
    else
        -- Activation itself succeeded; keep the attack result but remember the click error.
        CombatState.LastClickError = tostring(clickErr)
    end
    return true, tool.Name
end

local function CombatAttackNearest(range)
    local char, hum, root = CombatGetCharacter()
    if not char or not hum or not root then
        return false, "no_char"
    end
    range = tonumber(range) or CombatState.Range
    local _, enemy = CombatScanEnemies(range)
    if not enemy then
        return false, "no_enemy", range
    end
    local tool = CombatPickTool()
    if not tool then
        return false, "no_tool"
    end
    CombatFace(root, enemy.Root.Position)
    local ok, toolName = CombatAttackTool(tool, hum)
    if not ok then
        return false, toolName
    end
    CombatState.Attacks = CombatState.Attacks + 1
    return true, enemy.Name, toolName, enemy.Distance or 0
end

function CombatBringMobs(info)
    if not info or not info.Model or not info.Root then
        return 0
    end
    local okPos, targetPos = pcall(function()
        return info.Root.Position
    end)
    if not okPos or typeof(targetPos) ~= "Vector3" then
        return 0
    end
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then
        return 0
    end
    local sim = SKXGlobal("sethiddenproperty")
    if type(sim) == "function" then
        pcall(sim, LP, "SimulationRadius", math.huge)
    end
    local moved = 0
    local okKids, kids = pcall(function()
        return enemies:GetChildren()
    end)
    if not okKids or not kids then
        return 0
    end
    for _, m in ipairs(kids) do
        if m ~= info.Model and m.Name == info.Model.Name then
            local mr, mh = nil, nil
            pcall(function()
                mr = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                mh = m:FindFirstChildOfClass("Humanoid")
            end)
            if mr and mh and mh.Health > 0 then
                local near = false
                pcall(function()
                    near = (mr.Position - targetPos).Magnitude <= 250
                end)
                if near then
                    local okMove = pcall(function()
                        mr.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
                        mr.AssemblyLinearVelocity = Vector3.zero
                        mr.CanCollide = false
                    end)
                    if okMove then
                        moved = moved + 1
                    end
                end
            end
        end
    end
    return moved
end

SKXEvery(0.4, function()
    if not alive() or not CombatState.AutoAttack or CombatState.FastAttack then
        return
    end
    CombatAttackNearest(CombatState.Range)
end, { Name = "combat_auto_attack" })

SKXEvery(0.1, function()
    if not alive() or not CombatState.AutoAttack or not CombatState.FastAttack then
        return
    end
    CombatAttackNearest(CombatState.Range)
end, { Name = "combat_fast_attack" })

SKXOnUnload(function()
    CombatState.AutoAttack = false
    CombatState.FastAttack = false
    CombatState.BringMobs = false
end)

if env.SKX then
    env.SKX.Combat = {
        State = CombatState,
        GetCharacter = CombatGetCharacter,
        GetEnemies = CombatGetEnemies,
        ScanEnemies = CombatScanEnemies,
        PickTool = CombatPickTool,
        ToolKind = CombatToolKind,
        AttackTool = CombatAttackTool,
        Click = CombatClick,
        AttackNearest = CombatAttackNearest,
        BringMobs = CombatBringMobs,
        BringMobsTo = CombatBringMobs,
        SetAutoAttack = function(on)
            CombatState.AutoAttack = on == true
        end,
        SetFastAttack = function(on)
            CombatState.FastAttack = on == true
        end,
        SetBringMobs = function(on)
            CombatState.BringMobs = on == true
        end,
        SetWeaponMode = function(mode)
            CombatState.WeaponMode = tostring(mode or "Auto")
        end,
    }
end

------------------------------------------------------------------------
-- Combat section on the Farm tab
------------------------------------------------------------------------
local CombatStatusPara
local CombatRefreshStatus

local FarmTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.Farm
if FarmTab then
    local CombatSection = FarmTab:Section({
        Title = L("combat_section_title"),
        Icon = "skull",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })

    local CombatTipPara = CombatSection:Paragraph({
        Title = L("combat_tip_title"),
        Desc = L("combat_tip_desc"),
    })

    local CombatAutoToggle = CombatSection:Toggle({
        Title = L("combat_auto_toggle"),
        Desc = L("combat_auto_desc"),
        Value = false,
        Icon = "mouse-pointer-click",
        Callback = function(v)
            if not alive() then
                return
            end
            CombatState.AutoAttack = v == true
            log("auto attack: " .. tostring(CombatState.AutoAttack))
        end,
    })

    local CombatRangeSlider = CombatSection:Slider({
        Title = L("combat_range_slider"),
        Desc = L("combat_range_slider_desc"),
        Value = { Min = 5, Max = 60, Default = 25 },
        Step = 1,
        Callback = function(v)
            if not alive() then
                return
            end
            CombatState.Range = tonumber(v) or CombatState.Range
            if CombatRefreshStatus then
                CombatRefreshStatus()
            end
        end,
    })

    local CombatFastToggle = CombatSection:Toggle({
        Title = L("combat_fast_toggle"),
        Desc = L("combat_fast_desc"),
        Value = false,
        Icon = "zap",
        Callback = function(v)
            if not alive() then
                return
            end
            CombatState.FastAttack = v == true
            log("fast attack: " .. tostring(CombatState.FastAttack))
        end,
    })

    local CombatBringToggle = CombatSection:Toggle({
        Title = L("combat_bring_toggle"),
        Desc = L("combat_bring_desc"),
        Value = false,
        Icon = "users",
        Callback = function(v)
            if not alive() then
                return
            end
            CombatState.BringMobs = v == true
            log("bring mobs: " .. tostring(CombatState.BringMobs))
        end,
    })

    local CombatWeaponDropdown = CombatSection:Dropdown({
        Title = L("combat_weapon_dropdown"),
        Desc = L("combat_weapon_dropdown_desc"),
        Icon = "swords",
        Values = {
            { Title = L("combat_weapon_auto"), Value = "Auto" },
            { Title = L("combat_weapon_melee"), Value = "Melee" },
            { Title = L("combat_weapon_sword"), Value = "Sword" },
            { Title = L("combat_weapon_fruit"), Value = "Blox Fruit" },
            { Title = L("combat_weapon_gun"), Value = "Gun" },
        },
        Value = { Title = L("combat_weapon_auto"), Value = "Auto" },
        MenuWidth = 200,
        Callback = function(selected)
            if not alive() then
                return
            end
            local v = type(selected) == "table" and selected.Value or selected
            CombatState.WeaponMode = tostring(v or "Auto")
            log("weapon mode -> " .. CombatState.WeaponMode)
        end,
    })

    local CombatAttackBtn = CombatSection:Button({
        Title = L("combat_attack_btn"),
        Desc = L("combat_attack_btn_desc"),
        Icon = "mouse-pointer-click",
        Callback = function()
            if not alive() then
                return
            end
            local ok, a, b, c = CombatAttackNearest(CombatState.Range)
            if ok then
                log(("attack nearest: %s with %s (%.1f)"):format(tostring(a), tostring(b), tonumber(c) or 0))
                pcall(function()
                    WindUI:Notify({
                        Title = L("combat_notify_title"),
                        Content = L("combat_attacked_tpl", tostring(a), tostring(b), tonumber(c) or 0),
                        Duration = 3,
                        Icon = "mouse-pointer-click",
                    })
                end)
            else
                local msg
                if a == "no_enemy" then
                    msg = L("combat_no_enemy", tonumber(b) or CombatState.Range)
                elseif a == "no_tool" then
                    msg = L("combat_no_tool")
                elseif a == "no_char" then
                    msg = L("combat_no_char")
                else
                    msg = L("combat_attack_error", tostring(b or a))
                end
                log("attack nearest failed: " .. msg)
                pcall(function()
                    WindUI:Notify({
                        Title = L("combat_notify_title"),
                        Content = msg,
                        Duration = 4,
                        Icon = "x",
                    })
                end)
            end
            if CombatRefreshStatus then
                CombatRefreshStatus()
            end
        end,
    })

    CombatStatusPara = CombatSection:Paragraph({
        Title = L("combat_status_title"),
        Desc = "",
    })

    CombatRefreshStatus = function()
        if not CombatStatusPara then
            return
        end
        local tool = CombatPickTool()
        local toolName = tool and tool.Name or L("combat_none")
        local count, nearest = CombatScanEnemies(CombatState.Range)
        local nearestName = nearest and nearest.Name or L("combat_none")
        pcall(function()
            CombatStatusPara:SetTitle(L("combat_status_title"))
            CombatStatusPara:SetDesc(L("combat_status_tpl", toolName, count, nearestName))
        end)
    end

    SKXEvery(1, function()
        if not alive() then
            return
        end
        if CombatRefreshStatus then
            CombatRefreshStatus()
        end
    end, { Name = "combat_status" })

    SKXBindText(function()
        setSectionTitleSafe(CombatSection, L("combat_section_title"))
        CombatTipPara:SetTitle(L("combat_tip_title"))
        CombatTipPara:SetDesc(L("combat_tip_desc"))
        CombatAutoToggle:SetTitle(L("combat_auto_toggle"))
        CombatAutoToggle:SetDesc(L("combat_auto_desc"))
        CombatRangeSlider:SetTitle(L("combat_range_slider"))
        CombatRangeSlider:SetDesc(L("combat_range_slider_desc"))
        CombatFastToggle:SetTitle(L("combat_fast_toggle"))
        CombatFastToggle:SetDesc(L("combat_fast_desc"))
        CombatBringToggle:SetTitle(L("combat_bring_toggle"))
        CombatBringToggle:SetDesc(L("combat_bring_desc"))
        CombatWeaponDropdown:SetTitle(L("combat_weapon_dropdown"))
        CombatWeaponDropdown:SetDesc(L("combat_weapon_dropdown_desc"))
        CombatAttackBtn:SetTitle(L("combat_attack_btn"))
        CombatAttackBtn:SetDesc(L("combat_attack_btn_desc"))
        if CombatRefreshStatus then
            CombatRefreshStatus()
        end
    end)
end
