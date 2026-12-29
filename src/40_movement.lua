--[[
    Fragment 40_movement: movement logic + Movement tab.
    Features: WalkSpeed (UI restored, applied every frame), JumpPower, Infinite Jump,
    No-Clip, and Universal Fly Gui V3 style fly engine:
      - WASD movement via repeated Character:TranslateBy(Humanoid.MoveDirection)
        (tpwalk multiplier, 1..50) per Heartbeat;
      - BodyGyro on Torso (R6) / UpperTorso (R15) facing the camera + BodyVelocity;
      - Humanoid states disabled + PlatformStand + Animate disabled / tracks frozen;
      - UP/DOWN buttons move the character vertically while held.
    Fly panel UI lives in 42_flygui.lua.
    Status: verified in Xeno 2026-12-28 ([VERIFIED: 2026-12-28, Xeno]).
]]

local MoveState = {
    SpeedOn = false,
    SpeedValue = 60,
    JumpOn = false,
    JumpValue = 100,
    InfJump = false,
    NoClip = false,
    Fly = false,
    FlyMultiplier = 1,
    FlyUpHeld = false,
    FlyDownHeld = false,
    FlyGuiOpen = false,
    FlyGuiMinimized = false,
    AntiAfk = false,
    AntiFall = false,
}

local MOVE_SPEED_MIN = 16
local MOVE_SPEED_MAX = 300
local MOVE_JUMP_MIN = 50
local MOVE_JUMP_MAX = 500
local MOVE_FLY_MULT_MIN = 1
local MOVE_FLY_MULT_MAX = 50
local MOVE_FLY_VERTICAL_SPEED = 30

local MoveOriginals = {
    Speed = setmetatable({}, { __mode = "k" }),
    Jump = setmetatable({}, { __mode = "k" }),
}

local MoveSavedCollide = setmetatable({}, { __mode = "k" })
local MoveFlyRig = nil
local MoveStepConn = nil
local MoveBindConn = nil
local MoveJumpConn = nil
local MoveIdleConn = nil
local MoveLastSafeCFrame = nil
local FlyGuiRefreshHook = nil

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

local function MoveNotifyRefresh()
    if type(FlyGuiRefreshHook) == "function" then
        pcall(FlyGuiRefreshHook)
    end
end

------------------------------------------------------------------------
-- WalkSpeed (applied every frame so the game cannot reset it)
------------------------------------------------------------------------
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
        if math.abs((tonumber(hum.WalkSpeed) or 0) - target) > 0.001 then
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

local function MoveSetSpeedValue(value)
    local n = tonumber(value)
    if n then
        MoveState.SpeedValue = math.clamp(n, MOVE_SPEED_MIN, MOVE_SPEED_MAX)
    end
    if MoveState.SpeedOn then
        MoveApplySpeed()
    end
end

------------------------------------------------------------------------
-- JumpPower
------------------------------------------------------------------------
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
        local target = MoveState.JumpValue
        if hum.UseJumpPower ~= true or math.abs((tonumber(hum.JumpPower) or -1) - target) > 0.01 then
            pcall(function()
                hum.UseJumpPower = true
                hum.JumpPower = target
            end)
        end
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

------------------------------------------------------------------------
-- No-Clip
------------------------------------------------------------------------
local function MoveForceNoClip()
    local char = MoveGetCharacter()
    if not char then
        return
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            if MoveSavedCollide[d] == nil then
                MoveSavedCollide[d] = d.CanCollide
            end
            if d.CanCollide then
                pcall(function()
                    d.CanCollide = false
                end)
            end
        end
    end
end

local function MoveRestoreCollisions()
    local char = MoveGetCharacter()
    if not char then
        MoveSavedCollide = setmetatable({}, { __mode = "k" })
        return
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            local saved = MoveSavedCollide[d]
            if saved ~= nil then
                MoveSavedCollide[d] = nil
                if d.CanCollide ~= saved then
                    pcall(function()
                        d.CanCollide = saved
                    end)
                end
            end
        end
    end
end

local function MoveSetNoClip(on)
    MoveState.NoClip = on == true
    if MoveState.NoClip then
        MoveForceNoClip()
    else
        MoveRestoreCollisions()
    end
end

------------------------------------------------------------------------
-- Fly engine (Universal Fly Gui V3 style)
------------------------------------------------------------------------
local function MoveGetRigPart(char, hum, root)
    local isR6 = false
    pcall(function()
        isR6 = hum.RigType == Enum.HumanoidRigType.R6
    end)
    if isR6 then
        local torso = char:FindFirstChild("Torso")
        if torso and torso:IsA("BasePart") then
            return torso
        end
    else
        local upper = char:FindFirstChild("UpperTorso")
        if upper and upper:IsA("BasePart") then
            return upper
        end
    end
    local upper = char:FindFirstChild("UpperTorso")
    if upper and upper:IsA("BasePart") then
        return upper
    end
    local torso = char:FindFirstChild("Torso")
    if torso and torso:IsA("BasePart") then
        return torso
    end
    return root
end

local function MoveDestroyFlyRig()
    local rig = MoveFlyRig
    if not rig then
        return
    end
    MoveFlyRig = nil
    if rig.BG then
        pcall(function()
            rig.BG:Destroy()
        end)
    end
    if rig.BV then
        pcall(function()
            rig.BV:Destroy()
        end)
    end
end

local function MoveRestoreFlightState()
    local rig = MoveFlyRig
    MoveDestroyFlyRig()
    if not rig then
        return
    end
    local hum = rig.Hum
    if hum then
        if rig.SavedStates then
            for state, wasEnabled in pairs(rig.SavedStates) do
                pcall(function()
                    hum:SetStateEnabled(state, wasEnabled)
                end)
            end
        else
            local okStates, states = pcall(function()
                return Enum.HumanoidStateType:GetEnumItems()
            end)
            if okStates and states then
                for _, state in ipairs(states) do
                    if state ~= Enum.HumanoidStateType.Dead and state ~= Enum.HumanoidStateType.None then
                        pcall(function()
                            hum:SetStateEnabled(state, true)
                        end)
                    end
                end
            end
        end
        pcall(function()
            hum.PlatformStand = false
        end)
        pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.RunningNoPhysics)
        end)
    end
    if rig.Animate then
        pcall(function()
            rig.Animate.Disabled = rig.AnimateWasDisabled == true
        end)
    end
    if rig.Tracks then
        for _, track in ipairs(rig.Tracks) do
            pcall(function()
                track:AdjustSpeed(1)
            end)
        end
    end
    if rig.Root then
        pcall(function()
            rig.Root.AssemblyLinearVelocity = Vector3.zero
            rig.Root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
end

local function MoveCreateFlyRig(char, hum, root)
    MoveRestoreFlightState()
    local part = MoveGetRigPart(char, hum, root)
    if not part then
        return nil
    end
    local okBG, bg = pcall(function()
        local g = Instance.new("BodyGyro")
        g.Name = "SKXFlyGyro"
        g.P = 9e4
        g.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        g.CFrame = part.CFrame
        g.Parent = part
        return g
    end)
    local okBV, bv = pcall(function()
        local b = Instance.new("BodyVelocity")
        b.Name = "SKXFlyVelocity"
        b.Velocity = Vector3.new(0, 0.1, 0)
        b.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        b.Parent = part
        return b
    end)
    if not okBG or not okBV or not bg or not bv then
        if okBG and bg then
            pcall(function()
                bg:Destroy()
            end)
        end
        if okBV and bv then
            pcall(function()
                bv:Destroy()
            end)
        end
        log("fly rig create failed: " .. tostring(bg) .. " / " .. tostring(bv))
        return nil
    end

    -- Animate off, freeze currently playing tracks (same idea as Fly GUI V3)
    local animate = char:FindFirstChild("Animate")
    local animateWasDisabled = nil
    if animate then
        local okPrev, prev = pcall(function()
            return animate.Disabled
        end)
        if okPrev then
            animateWasDisabled = prev
            pcall(function()
                animate.Disabled = true
            end)
        end
    end
    local tracks = {}
    pcall(function()
        for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
            tracks[#tracks + 1] = track
            pcall(function()
                track:AdjustSpeed(0)
            end)
        end
    end)

    -- Disable humanoid states, remember previous values for restoration
    local savedStates = {}
    pcall(function()
        for _, state in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
            if state ~= Enum.HumanoidStateType.Dead and state ~= Enum.HumanoidStateType.None then
                local wasEnabled = true
                local okGet, en = pcall(function()
                    return hum:GetStateEnabled(state)
                end)
                if okGet then
                    wasEnabled = en == true
                end
                savedStates[state] = wasEnabled
                pcall(function()
                    hum:SetStateEnabled(state, false)
                end)
            end
        end
    end)

    pcall(function()
        hum.PlatformStand = true
    end)
    pcall(function()
        hum:ChangeState(Enum.HumanoidStateType.Swimming)
    end)

    MoveFlyRig = {
        Char = char,
        Hum = hum,
        Root = root,
        Part = part,
        BG = bg,
        BV = bv,
        SavedStates = savedStates,
        Animate = animate,
        AnimateWasDisabled = animateWasDisabled,
        Tracks = tracks,
    }
    return MoveFlyRig
end

local function MoveFlyStep(dt)
    if not MoveState.Fly then
        return
    end
    local char, hum, root = MoveGetCharacter()
    if not char or not hum or not root then
        MoveDestroyFlyRig()
        return
    end
    local rig = MoveFlyRig
    if
        not rig
        or rig.Char ~= char
        or rig.Hum ~= hum
        or rig.Root ~= root
        or not rig.BG
        or not rig.BV
        or rig.BG.Parent ~= rig.Part
        or rig.BV.Parent ~= rig.Part
    then
        rig = MoveCreateFlyRig(char, hum, root)
        if not rig then
            return
        end
    end

    if not hum.PlatformStand then
        pcall(function()
            hum.PlatformStand = true
        end)
    end

    -- TP-walk multiplier: repeat TranslateBy(MoveDirection) FlyMultiplier times per frame
    local md = hum.MoveDirection
    if md and md.Magnitude > 0 then
        local n = math.clamp(math.floor(tonumber(MoveState.FlyMultiplier) or 1), MOVE_FLY_MULT_MIN, MOVE_FLY_MULT_MAX)
        pcall(function()
            for _ = 1, n do
                char:TranslateBy(md)
            end
        end)
    end

    -- Face the camera; no residual drift
    local cam = workspace.CurrentCamera
    pcall(function()
        rig.BG.CFrame = cam and cam.CFrame or rig.Part.CFrame
        rig.BV.Velocity = Vector3.zero
    end)

    -- UP / DOWN hold buttons
    local vertical = 0
    if MoveState.FlyUpHeld then
        vertical = vertical + 1
    end
    if MoveState.FlyDownHeld then
        vertical = vertical - 1
    end
    if vertical ~= 0 and dt and dt > 0 then
        local delta = vertical * MOVE_FLY_VERTICAL_SPEED * math.min(dt, 0.1)
        pcall(function()
            root.CFrame = root.CFrame + Vector3.new(0, delta, 0)
        end)
    end
end

local function MoveSetFly(on)
    on = on == true
    if MoveState.Fly == on then
        if on then
            local char, hum, root = MoveGetCharacter()
            if
                char
                and hum
                and root
                and (
                    not MoveFlyRig
                    or MoveFlyRig.Char ~= char
                    or MoveFlyRig.Hum ~= hum
                    or MoveFlyRig.Root ~= root
                )
            then
                MoveCreateFlyRig(char, hum, root)
            end
        end
        MoveNotifyRefresh()
        return
    end
    MoveState.Fly = on
    MoveState.FlyUpHeld = false
    MoveState.FlyDownHeld = false
    local char, hum, root = MoveGetCharacter()
    if on then
        if char and hum and root then
            MoveCreateFlyRig(char, hum, root)
            log("fly: on (x" .. tostring(MoveState.FlyMultiplier) .. ")")
        else
            log("fly: on (character not found yet, will attach)")
        end
    else
        MoveRestoreFlightState()
        log("fly: off")
    end
    MoveNotifyRefresh()
end

local function MoveToggleFly()
    MoveSetFly(not MoveState.Fly)
end

local function MoveSetFlyMultiplier(value)
    local n = tonumber(value)
    if n then
        MoveState.FlyMultiplier = math.clamp(math.floor(n + 0.5), MOVE_FLY_MULT_MIN, MOVE_FLY_MULT_MAX)
    end
    MoveNotifyRefresh()
end

------------------------------------------------------------------------
-- Anti-AFK + Anti-Fall
------------------------------------------------------------------------
do
    local ok, conn = pcall(function()
        return LP.Idled:Connect(function()
            if not alive() or not MoveState.AntiAfk then
                return
            end
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end)
    end)
    if ok then
        MoveIdleConn = conn
    else
        log("anti-afk connect failed: " .. tostring(conn))
    end
end

local MOVE_ANTIFALL_MIN_HP_FRAC = 0.35

local function MoveAntiFallCheck()
    if not MoveState.AntiFall then
        MoveLastSafeCFrame = nil
        return
    end
    if MoveState.Fly then
        MoveLastSafeCFrame = nil
        return
    end
    local char, hum, root = MoveGetCharacter()
    if not char or not hum or not root or hum.Health <= 0 then
        MoveLastSafeCFrame = nil
        return
    end
    -- Never fight the auto farm's hover BodyVelocity: the farm owns the CFrame there.
    local farmAuto = false
    pcall(function()
        local farm = env.SKX and env.SKX.Farm
        farmAuto = farm ~= nil and farm.State ~= nil and farm.State.Auto == true
    end)
    if farmAuto then
        MoveLastSafeCFrame = nil
        return
    end
    local hasFarmFloat = false
    pcall(function()
        hasFarmFloat = root:FindFirstChild("SKX_FarmFloat") ~= nil
    end)
    if hasFarmFloat then
        MoveLastSafeCFrame = nil
        return
    end
    -- Low HP: do not yank the player anywhere ("teleport into the air" complaint);
    -- let the player move/escape normally and drop the stale safe point.
    local maxHp = tonumber(hum.MaxHealth) or 100
    if maxHp > 0 and hum.Health < maxHp * MOVE_ANTIFALL_MIN_HP_FRAC then
        MoveLastSafeCFrame = nil
        return
    end
    local okPhys, pos, vel = pcall(function()
        return root.Position, root.AssemblyLinearVelocity
    end)
    if not okPhys or not pos or not vel then
        return
    end
    local okFloor, floorMat = pcall(function()
        return hum.FloorMaterial
    end)
    local okState, state = pcall(function()
        return hum:GetState()
    end)
    local onGround = okFloor and floorMat ~= nil
        and floorMat ~= Enum.Material.Air and floorMat ~= Enum.Material.Water
    local swimming = okState and state == Enum.HumanoidStateType.Swimming
    -- Only remember a point when actually standing still on ground (or swimming);
    -- never store a mid-air/knockback CFrame.
    local steady = math.abs(tonumber(vel.Y) or 0) < 80
    if (onGround and steady and pos.Y > -100) or swimming then
        MoveLastSafeCFrame = root.CFrame
        return
    end
    if MoveLastSafeCFrame then
        local lastPos = MoveLastSafeCFrame.Position
        local dy = lastPos.Y - pos.Y
        -- Restore only when we are actually below the saved grounded point and
        -- never upward (no restoring into the air).
        if (dy > 90 or vel.Y < -320) and lastPos.Y > pos.Y then
            local target = MoveLastSafeCFrame
            pcall(function()
                root.CFrame = target
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end)
            log("movement: anti-fall returned to last grounded position")
        end
    end
end

------------------------------------------------------------------------
-- Infinite jump
------------------------------------------------------------------------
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

------------------------------------------------------------------------
-- Per-frame apply loops: RenderStepped (before physics) + Heartbeat
------------------------------------------------------------------------
do
    local okBind, bindConn = pcall(function()
        return RunService.RenderStepped:Connect(function()
            if not alive() then
                return
            end
            MoveApplySpeed()
            MoveApplyJump()
            if MoveState.NoClip then
                MoveForceNoClip()
            end
            MoveAntiFallCheck()
        end)
    end)
    if okBind then
        MoveBindConn = bindConn
    else
        log("movement renderstepped connect failed: " .. tostring(bindConn))
    end

    local ok, conn = pcall(function()
        return RunService.Heartbeat:Connect(function(dt)
            if not alive() then
                return
            end
            MoveApplySpeed()
            MoveApplyJump()
            if MoveState.NoClip then
                MoveForceNoClip()
            end
            MoveAntiFallCheck()
            if MoveState.Fly then
                MoveFlyStep(dt)
            end
        end)
    end)
    if ok then
        MoveStepConn = conn
    else
        log("movement heartbeat connect failed: " .. tostring(conn))
    end
end

SKXOnUnload(function()
    local wasSpeed = MoveState.SpeedOn
    local wasJump = MoveState.JumpOn
    MoveState.SpeedOn = false
    MoveState.JumpOn = false
    MoveState.InfJump = false
    MoveState.NoClip = false
    MoveState.Fly = false
    MoveState.FlyUpHeld = false
    MoveState.FlyDownHeld = false
    MoveState.AntiAfk = false
    MoveState.AntiFall = false
    MoveLastSafeCFrame = nil
    if MoveIdleConn then
        pcall(function()
            MoveIdleConn:Disconnect()
        end)
        MoveIdleConn = nil
    end
    if MoveJumpConn then
        pcall(function()
            MoveJumpConn:Disconnect()
        end)
        MoveJumpConn = nil
    end
    if MoveStepConn then
        pcall(function()
            MoveStepConn:Disconnect()
        end)
        MoveStepConn = nil
    end
    if MoveBindConn then
        pcall(function()
            MoveBindConn:Disconnect()
        end)
        MoveBindConn = nil
    end
    MoveRestoreFlightState()
    local char, hum, root = MoveGetCharacter()
    if hum then
        pcall(function()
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
    if char then
        MoveRestoreCollisions()
    end
    if root then
        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    FlyGuiRefreshHook = nil
end)

if env.SKX then
    env.SKX.Move = {
        State = MoveState,
        GetCharacter = MoveGetCharacter,
        ApplyAll = function()
            MoveApplySpeed()
            MoveApplyJump()
            if MoveState.NoClip then
                MoveForceNoClip()
            end
        end,
        SetSpeed = MoveSetSpeed,
        SetSpeedValue = MoveSetSpeedValue,
        SetJump = MoveSetJump,
        SetInfJump = function(on)
            MoveState.InfJump = on == true
        end,
        SetNoClip = MoveSetNoClip,
        SetFly = MoveSetFly,
        ToggleFly = MoveToggleFly,
        SetFlyMultiplier = MoveSetFlyMultiplier,
        SetAntiAfk = function(on)
            MoveState.AntiAfk = on == true
        end,
        SetAntiFall = function(on)
            MoveState.AntiFall = on == true
            if not MoveState.AntiFall then
                MoveLastSafeCFrame = nil
            end
        end,
        AntiFallCheck = MoveAntiFallCheck,
        LastSafeCFrame = function()
            return MoveLastSafeCFrame
        end,
        SetFlyHook = function(fn)
            FlyGuiRefreshHook = type(fn) == "function" and fn or nil
        end,
        RefreshHook = MoveNotifyRefresh,
    }
end

------------------------------------------------------------------------
-- Movement tab UI: Fly GUI launcher + Movement (WalkSpeed, JumpPower, InfJump, NoClip)
------------------------------------------------------------------------
local MoveTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.Movement
if MoveTab then
    local FlySection = MoveTab:Section({
        Title = L("move_flygui_title"),
        Icon = "wind",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })

    local FlyPara = FlySection:Paragraph({
        Title = L("move_flygui_title"),
        Desc = L("move_flygui_desc"),
    })

    local FlyOpenBtn = FlySection:Button({
        Title = L("move_flygui_open"),
        Desc = L("move_flygui_open_desc"),
        Icon = "wind",
        Callback = function()
            if not alive() then
                return
            end
            local move = env.SKX and env.SKX.Move
            if move and type(move.OpenFlyGui) == "function" then
                move.OpenFlyGui()
                log("fly gui: open")
            end
        end,
    })

    local MoveSection = MoveTab:Section({
        Title = L("move_section_title"),
        Icon = "compass",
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
        Value = { Min = MOVE_SPEED_MIN, Max = MOVE_SPEED_MAX, Default = 60 },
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
        Value = { Min = MOVE_JUMP_MIN, Max = MOVE_JUMP_MAX, Default = 100 },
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

    local AntiAfkToggle = MoveSection:Toggle({
        Title = L("move_antiafk_toggle"),
        Desc = L("move_antiafk_desc"),
        Value = false,
        Icon = "shield",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveState.AntiAfk = v == true
            log("anti-afk: " .. tostring(MoveState.AntiAfk))
        end,
    })

    local AntiFallToggle = MoveSection:Toggle({
        Title = L("move_antifall_toggle"),
        Desc = L("move_antifall_desc"),
        Value = false,
        Icon = "arrow-down",
        Callback = function(v)
            if not alive() then
                return
            end
            MoveState.AntiFall = v == true
            if not MoveState.AntiFall then
                MoveLastSafeCFrame = nil
            end
            log("anti-fall: " .. tostring(MoveState.AntiFall))
        end,
    })

    SKXBindText(function()
        setSectionTitleSafe(FlySection, L("move_flygui_title"))
        FlyPara:SetTitle(L("move_flygui_title"))
        FlyPara:SetDesc(L("move_flygui_desc"))
        FlyOpenBtn:SetTitle(L("move_flygui_open"))
        FlyOpenBtn:SetDesc(L("move_flygui_open_desc"))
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
        AntiAfkToggle:SetTitle(L("move_antiafk_toggle"))
        AntiAfkToggle:SetDesc(L("move_antiafk_desc"))
        AntiFallToggle:SetTitle(L("move_antifall_toggle"))
        AntiFallToggle:SetDesc(L("move_antifall_desc"))
    end)
end
