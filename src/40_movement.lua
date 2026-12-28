--[[
    Fragment 40_movement: movement logic + Movement tab.
    Features: JumpPower, Infinite Jump, No-Clip, fly engine (BodyVelocity + BodyGyro).
    WalkSpeed UI was replaced by Fly GUI (see 42_flygui.lua); the internal WalkSpeed
    API is kept and now reapplied every frame (fix for the game resetting it).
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
    FlySpeed = 50,
    FlyKeybind = Enum.KeyCode.F,
    FlyListening = false,
    FlyUpHeld = false,
    FlyDownHeld = false,
    FlyGuiMinimized = false,
    FlyGuiOpen = false,
}

local MoveOriginals = {
    Speed = setmetatable({}, { __mode = "k" }),
    Jump = setmetatable({}, { __mode = "k" }),
}

local MoveSavedCollide = setmetatable({}, { __mode = "k" })
local MoveFlyRig = nil
local MoveStepConn = nil
local MoveBindConn = nil
local MoveJumpConn = nil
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

-- Load persisted Fly GUI preferences (config is loaded in 15_config before this fragment).
do
    local cfg = env.SKX and env.SKX.Config
    if cfg and type(cfg.GetFlyPrefs) == "function" then
        local ok, speed, keybind = pcall(cfg.GetFlyPrefs)
        if ok then
            if type(speed) == "number" then
                MoveState.FlySpeed = math.clamp(math.floor(speed + 0.5), 10, 300)
            end
            if type(keybind) == "string" and keybind ~= "" then
                local okKey, keyCode = pcall(function()
                    return Enum.KeyCode[keybind]
                end)
                if okKey and keyCode ~= nil and keyCode ~= Enum.KeyCode.Unknown then
                    MoveState.FlyKeybind = keyCode
                end
            end
        end
    end
end

local function MoveApplyPrefs(speed, keybind)
    if speed ~= nil then
        local n = tonumber(speed)
        if n then
            MoveState.FlySpeed = math.clamp(math.floor(n + 0.5), 10, 300)
        end
    end
    if type(keybind) == "string" and keybind ~= "" then
        local okKey, keyCode = pcall(function()
            return Enum.KeyCode[keybind]
        end)
        if okKey and keyCode ~= nil and keyCode ~= Enum.KeyCode.Unknown then
            MoveState.FlyKeybind = keyCode
        end
    end
    MoveState.FlyListening = false
    MoveNotifyRefresh()
end

------------------------------------------------------------------------
-- WalkSpeed (API only; per-frame apply so the game cannot reset it)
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
        MoveState.SpeedValue = math.clamp(n, 16, 300)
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
-- No-Clip (shared collision state for No-Clip toggle and Fly)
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
    elseif not MoveState.Fly then
        MoveRestoreCollisions()
    end
end

------------------------------------------------------------------------
-- Fly engine (BodyVelocity + BodyGyro + PlatformStand + noclip)
------------------------------------------------------------------------
local function MoveStopRoot(root)
    if not root then
        return
    end
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function MoveDestroyFlyRig()
    local rig = MoveFlyRig
    if not rig then
        return
    end
    MoveFlyRig = nil
    if rig.BV then
        pcall(function()
            rig.BV:Destroy()
        end)
    end
    if rig.BG then
        pcall(function()
            rig.BG:Destroy()
        end)
    end
end

local function MoveCreateFlyRig(char, hum, root)
    MoveDestroyFlyRig()
    local okBV, bv = pcall(function()
        local b = Instance.new("BodyVelocity")
        b.Name = "SKXFlyVelocity"
        b.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        b.Velocity = Vector3.zero
        b.Parent = root
        return b
    end)
    local okBG, bg = pcall(function()
        local g = Instance.new("BodyGyro")
        g.Name = "SKXFlyGyro"
        g.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        g.P = 1e4
        g.CFrame = root.CFrame
        g.Parent = root
        return g
    end)
    if not okBV or not okBG or not bv or not bg then
        log("fly rig create failed: " .. tostring(bv) .. " / " .. tostring(bg))
        if okBV and typeof(bv) == "Instance" then
            pcall(function()
                bv:Destroy()
            end)
        end
        if okBG and typeof(bg) == "Instance" then
            pcall(function()
                bg:Destroy()
            end)
        end
        return nil
    end
    pcall(function()
        hum.PlatformStand = true
    end)
    MoveFlyRig = {
        Char = char,
        Hum = hum,
        Root = root,
        BV = bv,
        BG = bg,
    }
    return MoveFlyRig
end

local function MoveFlyStep()
    if not MoveState.Fly then
        return
    end
    local char, hum, root = MoveGetCharacter()
    if not char or not hum or not root then
        MoveDestroyFlyRig()
        return
    end
    local rig = MoveFlyRig
    if not rig or rig.Root ~= root or rig.Hum ~= hum or not rig.BV or not rig.BG then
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
    local camera = workspace.CurrentCamera
    local camCF = camera and camera.CFrame or root.CFrame
    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then
        move = move + camCF.LookVector
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then
        move = move - camCF.LookVector
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then
        move = move + camCF.RightVector
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then
        move = move - camCF.RightVector
    end
    local vertical = 0
    if MoveState.FlyUpHeld or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        vertical = vertical + 1
    end
    if MoveState.FlyDownHeld or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        vertical = vertical - 1
    end
    if vertical ~= 0 then
        move = move + Vector3.new(0, vertical, 0)
    end
    local target = Vector3.zero
    if move.Magnitude > 0.001 then
        target = move.Unit * MoveState.FlySpeed
    end
    pcall(function()
        rig.BV.Velocity = rig.BV.Velocity:Lerp(target, 0.35)
    end)
    pcall(function()
        rig.BG.CFrame = CFrame.new(root.Position) * camCF.Rotation
    end)
    MoveForceNoClip()
end

local function MoveSetFly(on)
    on = on == true
    if MoveState.Fly == on then
        if on then
            local char, hum, root = MoveGetCharacter()
            if char and hum and root and (not MoveFlyRig or MoveFlyRig.Root ~= root) then
                MoveCreateFlyRig(char, hum, root)
                MoveStopRoot(root)
            end
        end
        MoveNotifyRefresh()
        return
    end
    MoveState.Fly = on
    MoveState.FlyListening = false
    MoveState.FlyUpHeld = false
    MoveState.FlyDownHeld = false
    local char, hum, root = MoveGetCharacter()
    if on then
        if char and hum and root then
            MoveCreateFlyRig(char, hum, root)
            MoveStopRoot(root)
            log("fly: on (speed=" .. tostring(MoveState.FlySpeed) .. ")")
        else
            log("fly: on (character not found yet, will attach)")
        end
    else
        MoveDestroyFlyRig()
        if hum then
            pcall(function()
                hum.PlatformStand = false
            end)
        end
        if root then
            MoveStopRoot(root)
        end
        if not MoveState.NoClip and char then
            MoveRestoreCollisions()
        end
        if hum then
            pcall(function()
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end)
        end
        log("fly: off")
    end
    MoveNotifyRefresh()
end

local function MoveToggleFly()
    MoveSetFly(not MoveState.Fly)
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
        end)
    end)
    if okBind then
        MoveBindConn = bindConn
    else
        log("movement renderstepped connect failed: " .. tostring(bindConn))
    end

    local ok, conn = pcall(function()
        return RunService.Heartbeat:Connect(function()
            if not alive() then
                return
            end
            MoveApplySpeed()
            MoveApplyJump()
            if MoveState.NoClip then
                MoveForceNoClip()
            end
            if MoveState.Fly then
                MoveFlyStep()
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
    MoveState.FlyListening = false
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
    MoveDestroyFlyRig()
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
            hum:ChangeState(Enum.HumanoidStateType.Running)
            MoveOriginals.Speed[hum] = nil
            MoveOriginals.Jump[hum] = nil
        end)
    end
    if char then
        MoveRestoreCollisions()
    end
    if root then
        MoveStopRoot(root)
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
        end,
        ApplyPrefs = MoveApplyPrefs,
        SetSpeed = MoveSetSpeed,
        SetSpeedValue = MoveSetSpeedValue,
        SetJump = MoveSetJump,
        SetInfJump = function(on)
            MoveState.InfJump = on == true
        end,
        SetNoClip = MoveSetNoClip,
        SetFly = MoveSetFly,
        ToggleFly = MoveToggleFly,
        SetFlyHook = function(fn)
            FlyGuiRefreshHook = type(fn) == "function" and fn or nil
        end,
        RefreshHook = MoveNotifyRefresh,
    }
end

------------------------------------------------------------------------
-- Movement tab UI: Fly GUI launcher + JumpPower / Infinite Jump / No-Clip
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

    SKXBindText(function()
        setSectionTitleSafe(FlySection, L("move_flygui_title"))
        FlyPara:SetTitle(L("move_flygui_title"))
        FlyPara:SetDesc(L("move_flygui_desc"))
        FlyOpenBtn:SetTitle(L("move_flygui_open"))
        FlyOpenBtn:SetDesc(L("move_flygui_open_desc"))
        setSectionTitleSafe(MoveSection, L("move_section_title"))
        JumpToggle:SetTitle(L("move_jump_toggle"))
        JumpToggle:SetDesc(L("move_jump_toggle_desc"))
        JumpSlider:SetTitle(L("move_jump_slider"))
        JumpSlider:SetDesc(L("move_jump_slider_desc"))
        InfJumpToggle:SetTitle(L("move_infjump_toggle"))
        InfJumpToggle:SetDesc(L("move_infjump_desc"))
        NoClipToggle:SetTitle(L("move_noclip_toggle"))
        NoClipToggle:SetDesc(L("move_noclip_desc"))
    end)
end
