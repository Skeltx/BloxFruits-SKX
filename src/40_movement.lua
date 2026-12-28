--[[
    Fragment 40_movement: client-side movement features + Movement tab.
    Features: WalkSpeed, JumpPower, Infinite Jump, No-Clip, Fly.
    Status: built, syntax OK, waiting for Xeno verification ([UNVERIFIED]).
]]

local MoveState = {
    SpeedOn = false,
    SpeedValue = 60,
    JumpOn = false,
    JumpValue = 100,
    InfJump = false,
    NoClip = false,
    Fly = false,
    FlySpeed = 100,
}

local MoveOriginals = {
    Speed = setmetatable({}, { __mode = "k" }),
    Jump = setmetatable({}, { __mode = "k" }),
}

local function MoveGetCharacter()
    local char = LP and LP.Character
    if not char then
        local chars = workspace:FindFirstChild("Characters")
        char = chars and chars:FindFirstChild(LP and LP.Name or "")
    end
    if not char then
        return nil, nil, nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root and char.PrimaryPart then
        root = char.PrimaryPart
    end
    return char, hum, root
end

local function MoveApplySpeed()
    local _, hum = MoveGetCharacter()
    if not hum then
        return
    end
    if MoveState.SpeedOn then
        if MoveOriginals.Speed[hum] == nil then
            MoveOriginals.Speed[hum] = hum.WalkSpeed
        end
        local target = MoveState.SpeedValue
        if math.abs(hum.WalkSpeed - target) > 0.01 then
            pcall(function()
                hum.WalkSpeed = target
            end)
        end
    else
        local saved = MoveOriginals.Speed[hum]
        if saved ~= nil then
            MoveOriginals.Speed[hum] = nil
            pcall(function()
                hum.WalkSpeed = saved
            end)
        end
    end
end

local function MoveSetSpeed(on)
    MoveState.SpeedOn = on == true
    MoveApplySpeed()
end

local function MoveApplyJump()
    local _, hum = MoveGetCharacter()
    if not hum then
        return
    end
    if MoveState.JumpOn then
        if MoveOriginals.Jump[hum] == nil then
            MoveOriginals.Jump[hum] = {
                UseJumpPower = hum.UseJumpPower,
                JumpPower = hum.JumpPower,
            }
        end
        pcall(function()
            hum.UseJumpPower = true
            if math.abs(hum.JumpPower - MoveState.JumpValue) > 0.01 then
                hum.JumpPower = MoveState.JumpValue
            end
        end)
    else
        local saved = MoveOriginals.Jump[hum]
        if saved ~= nil then
            MoveOriginals.Jump[hum] = nil
            pcall(function()
                hum.UseJumpPower = saved.UseJumpPower
                hum.JumpPower = saved.JumpPower
            end)
        end
    end
end

local function MoveSetJump(on)
    MoveState.JumpOn = on == true
    MoveApplyJump()
end

local function MoveSetNoClip(on)
    MoveState.NoClip = on == true
    if not MoveState.NoClip then
        local char = MoveGetCharacter()
        if char then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") then
                    pcall(function()
                        d.CanCollide = true
                    end)
                end
            end
        end
    end
end

local function MoveApplyNoClip()
    if not MoveState.NoClip then
        return
    end
    local char = MoveGetCharacter()
    if not char then
        return
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and d.CanCollide then
            pcall(function()
                d.CanCollide = false
            end)
        end
    end
end

local function MoveStopRoot(root)
    if not root then
        return
    end
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function MoveSetFly(on)
    MoveState.Fly = on == true
    local _, hum, root = MoveGetCharacter()
    if hum then
        pcall(function()
            hum.PlatformStand = MoveState.Fly
        end)
    end
    if MoveState.Fly then
        MoveStopRoot(root)
    end
end

local function MoveFlyStep(dt)
    if not MoveState.Fly then
        return
    end
    local _, hum, root = MoveGetCharacter()
    if not hum or not root then
        return
    end
    if not hum.PlatformStand then
        pcall(function()
            hum.PlatformStand = true
        end)
    end
    local move = Vector3.zero
    local cam = workspace.CurrentCamera
    if cam then
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local flatLook = Vector3.new(look.X, 0, look.Z)
        local flatRight = Vector3.new(right.X, 0, right.Z)
        if flatLook.Magnitude > 0.001 then
            flatLook = flatLook.Unit
        else
            flatLook = Vector3.new(0, 0, -1)
        end
        if flatRight.Magnitude > 0.001 then
            flatRight = flatRight.Unit
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            move = move + flatLook
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            move = move - flatLook
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            move = move + flatRight
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            move = move - flatRight
        end
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        move = move + Vector3.new(0, 1, 0)
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        move = move - Vector3.new(0, 1, 0)
    end
    if move.Magnitude > 0 then
        local delta = move.Unit * MoveState.FlySpeed * dt
        pcall(function()
            root.CFrame = root.CFrame + delta
        end)
    end
    MoveStopRoot(root)
end

SKXEvery(0.01, function(dt)
    if not alive() then
        return
    end
    MoveFlyStep(dt)
end, { Name = "move_fly" })

SKXEvery(0.1, function()
    if not alive() then
        return
    end
    MoveApplySpeed()
    MoveApplyJump()
    MoveApplyNoClip()
end, { Name = "move_apply" })

local MoveJumpConn = nil
do
    local ok, conn = pcall(function()
        return UserInputService.JumpRequest:Connect(function()
            if not alive() or not MoveState.InfJump or MoveState.Fly then
                return
            end
            local _, hum, root = MoveGetCharacter()
            if not hum or not root then
                return
            end
            pcall(function()
                local v = root.AssemblyLinearVelocity
                local jumpV = math.max(tonumber(hum.JumpPower) or 50, 50)
                root.AssemblyLinearVelocity = Vector3.new(v.X, jumpV, v.Z)
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end)
        end)
    end)
    if ok then
        MoveJumpConn = conn
    else
        log("inf jump connect failed: " .. tostring(conn))
    end
end

SKXOnUnload(function()
    local wasSpeed = MoveState.SpeedOn
    local wasJump = MoveState.JumpOn
    local wasNoClip = MoveState.NoClip
    MoveState.SpeedOn = false
    MoveState.JumpOn = false
    MoveState.InfJump = false
    MoveState.NoClip = false
    MoveState.Fly = false
    if MoveJumpConn then
        pcall(function()
            MoveJumpConn:Disconnect()
        end)
        MoveJumpConn = nil
    end
    local char, hum, root = MoveGetCharacter()
    if hum then
        pcall(function()
            hum.PlatformStand = false
            if wasSpeed then
                local savedSpeed = MoveOriginals.Speed[hum]
                hum.WalkSpeed = savedSpeed ~= nil and savedSpeed or 16
            end
            if wasJump then
                local savedJump = MoveOriginals.Jump[hum]
                if savedJump then
                    hum.UseJumpPower = savedJump.UseJumpPower
                    hum.JumpPower = savedJump.JumpPower
                else
                    hum.JumpPower = 50
                end
            end
            MoveOriginals.Speed[hum] = nil
            MoveOriginals.Jump[hum] = nil
        end)
    end
    if wasNoClip and char then
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                pcall(function()
                    d.CanCollide = true
                end)
            end
        end
    end
    if root then
        MoveStopRoot(root)
    end
end)

if env.SKX then
    env.SKX.Move = {
        State = MoveState,
        GetCharacter = MoveGetCharacter,
        ApplyAll = function()
            MoveApplySpeed()
            MoveApplyJump()
            MoveApplyNoClip()
        end,
        SetSpeed = MoveSetSpeed,
        SetJump = MoveSetJump,
        SetInfJump = function(on)
            MoveState.InfJump = on == true
        end,
        SetNoClip = MoveSetNoClip,
        SetFly = MoveSetFly,
    }
end

------------------------------------------------------------------------
-- Movement tab UI
------------------------------------------------------------------------
local MoveTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.Movement
if MoveTab then
    local MoveSection = MoveTab:Section({
        Title = L("move_section_title"),
        Icon = "wind",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })

    local MoveTipPara = MoveSection:Paragraph({
        Title = L("move_tip_title"),
        Desc = L("move_tip_desc"),
    })

    local SpeedToggle = MoveSection:Toggle({
        Title = L("move_speed_toggle"),
        Desc = L("move_speed_toggle_desc"),
        Value = false,
        Icon = "move",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveSetSpeed(v == true)
            log(("walkspeed: %s (%s)"):format(tostring(MoveState.SpeedOn), tostring(MoveState.SpeedValue)))
        end,
    })

    local SpeedSlider = MoveSection:Slider({
        Title = L("move_speed_slider"),
        Desc = L("move_speed_slider_desc"),
        Value = { Min = 16, Max = 300, Default = 60 },
        Step = 1,
        Callback = function(v)
            if not alive() then
                return
            end
            MoveState.SpeedValue = tonumber(v) or MoveState.SpeedValue
            if MoveState.SpeedOn then
                MoveApplySpeed()
            end
        end,
    })

    local JumpToggle = MoveSection:Toggle({
        Title = L("move_jump_toggle"),
        Desc = L("move_jump_toggle_desc"),
        Value = false,
        Icon = "move",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveSetJump(v == true)
            log(("jumppower: %s (%s)"):format(tostring(MoveState.JumpOn), tostring(MoveState.JumpValue)))
        end,
    })

    local JumpSlider = MoveSection:Slider({
        Title = L("move_jump_slider"),
        Desc = L("move_jump_slider_desc"),
        Value = { Min = 50, Max = 500, Default = 100 },
        Step = 5,
        Callback = function(v)
            if not alive() then
                return
            end
            MoveState.JumpValue = tonumber(v) or MoveState.JumpValue
            if MoveState.JumpOn then
                MoveApplyJump()
            end
        end,
    })

    local InfJumpToggle = MoveSection:Toggle({
        Title = L("move_infjump_toggle"),
        Desc = L("move_infjump_desc"),
        Value = false,
        Icon = "refresh-cw",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveState.InfJump = v == true
            log("inf jump: " .. tostring(MoveState.InfJump))
        end,
    })

    local NoClipToggle = MoveSection:Toggle({
        Title = L("move_noclip_toggle"),
        Desc = L("move_noclip_desc"),
        Value = false,
        Icon = "compass",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveSetNoClip(v == true)
            log("noclip: " .. tostring(MoveState.NoClip))
        end,
    })

    local FlyToggle = MoveSection:Toggle({
        Title = L("move_fly_toggle"),
        Desc = L("move_fly_toggle_desc"),
        Value = false,
        Icon = "wind",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveSetFly(v == true)
            log("fly: " .. tostring(MoveState.Fly))
        end,
    })

    local FlySlider = MoveSection:Slider({
        Title = L("move_fly_slider"),
        Desc = L("move_fly_slider_desc"),
        Value = { Min = 25, Max = 300, Default = 100 },
        Step = 5,
        Callback = function(v)
            if not alive() then
                return
            end
            MoveState.FlySpeed = tonumber(v) or MoveState.FlySpeed
        end,
    })

    SKXBindText(function()
        setSectionTitleSafe(MoveSection, L("move_section_title"))
        MoveTipPara:SetTitle(L("move_tip_title"))
        MoveTipPara:SetDesc(L("move_tip_desc"))
        SpeedToggle:SetTitle(L("move_speed_toggle"))
        SpeedToggle:SetDesc(L("move_speed_toggle_desc"))
        SpeedSlider:SetTitle(L("move_speed_slider"))
        SpeedSlider:SetDesc(L("move_speed_slider_desc"))
        JumpToggle:SetTitle(L("move_jump_toggle"))
        JumpToggle:SetDesc(L("move_jump_toggle_desc"))
        JumpSlider:SetTitle(L("move_jump_slider"))
        JumpSlider:SetDesc(L("move_jump_slider_desc"))
        InfJumpToggle:SetTitle(L("move_infjump_toggle"))
        InfJumpToggle:SetDesc(L("move_infjump_desc"))
        NoClipToggle:SetTitle(L("move_noclip_toggle"))
        NoClipToggle:SetDesc(L("move_noclip_desc"))
        FlyToggle:SetTitle(L("move_fly_toggle"))
        FlyToggle:SetDesc(L("move_fly_toggle_desc"))
        FlySlider:SetTitle(L("move_fly_slider"))
        FlySlider:SetDesc(L("move_fly_slider_desc"))
    end)
end
