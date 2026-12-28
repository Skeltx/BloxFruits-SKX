--[[
    Fragment 42_flygui: modern floating Fly GUI overlay (own UI).
    Replaces the outdated bright Fly GUI V4 look: dark glass card, Fly on/off,
    speed +/- (10..300, default 50), hold Up/Down, keybind (default F, rebindable),
    drag by header, minimize and close. Works with SKX.Move fly engine.
    Status: built, syntax OK, waiting for Xeno verification ([UNVERIFIED]).
]]

local FlyGui = {
    Root = nil,
    Main = nil,
    Body = nil,
    Connections = {},
    Ready = false,
}

local FLY_GUI_WIDTH = 236
local FLY_GUI_HEADER_H = 42
local FLY_GUI_BODY_H = 218
local FLY_GUI_FULL_H = FLY_GUI_HEADER_H + FLY_GUI_BODY_H
local FLY_GUI_SPEED_MIN = 10
local FLY_GUI_SPEED_MAX = 300
local FLY_GUI_SPEED_STEP = 5
local FLY_GUI_DEFAULT_SPEED = 50
local FLY_GUI_DEFAULT_KEYBIND = "F"

local FLY_GUI_COLORS = {
    Bg = Color3.fromRGB(15, 17, 26),
    Card = Color3.fromRGB(24, 27, 40),
    CardHover = Color3.fromRGB(33, 38, 56),
    Btn = Color3.fromRGB(34, 38, 56),
    BtnHover = Color3.fromRGB(48, 55, 80),
    Accent = Color3.fromRGB(99, 102, 241),
    AccentHover = Color3.fromRGB(129, 140, 248),
    On = Color3.fromRGB(52, 211, 153),
    Cyan = Color3.fromRGB(56, 189, 248),
    Text = Color3.fromRGB(241, 245, 249),
    Muted = Color3.fromRGB(148, 163, 184),
    Dim = Color3.fromRGB(100, 116, 139),
    Stroke = Color3.fromRGB(255, 255, 255),
}

local function flyGuiCorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 10)
    corner.Parent = parent
    return corner
end

local function flyGuiStroke(parent, color, transparency, thickness)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color or FLY_GUI_COLORS.Stroke
    stroke.Transparency = transparency or 0.9
    stroke.Thickness = thickness or 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = parent
    return stroke
end

local function flyGuiText(parent, name, text, position, size, textSize, bold, color, alignX)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.Position = position
    label.Size = size
    label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    label.Text = text or ""
    label.TextSize = textSize or 12
    label.TextColor3 = color or FLY_GUI_COLORS.Text
    label.TextXAlignment = alignX or Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Parent = parent
    return label
end

local function flyGuiButton(parent, name, text, position, size, radius)
    local button = Instance.new("TextButton")
    button.Name = name
    button.AutoButtonColor = false
    button.BackgroundColor3 = FLY_GUI_COLORS.Card
    button.BorderSizePixel = 0
    button.Position = position
    button.Size = size
    button.Font = Enum.Font.GothamBold
    button.Text = text or ""
    button.TextSize = 12
    button.TextColor3 = FLY_GUI_COLORS.Text
    button.Parent = parent
    flyGuiCorner(button, radius or 10)
    return button
end

local function flyGuiTrack(conn)
    if conn then
        FlyGui.Connections[#FlyGui.Connections + 1] = conn
    end
    return conn
end

local function flyGuiConnect(signal, fn)
    if signal == nil then
        return nil
    end
    local ok, conn = pcall(function()
        return signal:Connect(fn)
    end)
    if ok and conn then
        return flyGuiTrack(conn)
    end
    return nil
end

local function flyGuiParent()
    local gethuiFn = SKXGlobal("gethui")
    if type(gethuiFn) == "function" then
        local ok, res = pcall(gethuiFn)
        if ok and res then
            return res
        end
    end
    local okCore, core = pcall(function()
        return game:GetService("CoreGui")
    end)
    if okCore and core then
        return core
    end
    local okPg, pg = pcall(function()
        return LP:WaitForChild("PlayerGui", 5)
    end)
    if okPg and pg then
        return pg
    end
    return nil
end

local FlyGuiRefresh
local FlyGuiBuild

local function flyGuiBindHold(button, stateKey)
    local C = FLY_GUI_COLORS
    local function update(on)
        MoveState[stateKey] = on == true
        button.BackgroundColor3 = on and C.Accent or C.Card
    end
    flyGuiConnect(button.MouseEnter, function()
        if not MoveState[stateKey] then
            button.BackgroundColor3 = C.CardHover
        end
    end)
    flyGuiConnect(button.MouseLeave, function()
        update(false)
        button.BackgroundColor3 = C.Card
    end)
    flyGuiConnect(button.MouseButton1Down, function()
        if alive() then
            update(true)
        end
    end)
    flyGuiConnect(button.MouseButton1Up, function()
        update(false)
    end)
    flyGuiConnect(button.InputBegan, function(input)
        if input and input.UserInputType == Enum.UserInputType.Touch and alive() then
            update(true)
        end
    end)
    flyGuiConnect(button.InputEnded, function(input)
        if input and input.UserInputType == Enum.UserInputType.Touch then
            update(false)
        end
    end)
end

local function flyGuiHover(button, getBase, getHover)
    flyGuiConnect(button.MouseEnter, function()
        button.BackgroundColor3 = getHover()
    end)
    flyGuiConnect(button.MouseLeave, function()
        button.BackgroundColor3 = getBase()
    end)
end

FlyGuiBuild = function()
    if FlyGui.Ready then
        return true
    end
    local parent = flyGuiParent()
    if not parent then
        log("flygui: gui parent not found")
        return false
    end
    local C = FLY_GUI_COLORS

    local root = Instance.new("ScreenGui")
    root.Name = "SKXFlyGui"
    root.ResetOnSpawn = false
    root.DisplayOrder = 1000
    root.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    root.Enabled = false
    root.Parent = parent

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.BackgroundColor3 = C.Bg
    main.BackgroundTransparency = 0.04
    main.BorderSizePixel = 0
    main.Position = UDim2.new(0, 24, 0.42, 0)
    main.Size = UDim2.fromOffset(FLY_GUI_WIDTH, FLY_GUI_FULL_H)
    main.Parent = root
    flyGuiCorner(main, 16)
    flyGuiStroke(main, C.Stroke, 0.88, 1)

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.BackgroundTransparency = 1
    header.Active = true
    header.Position = UDim2.fromOffset(0, 0)
    header.Size = UDim2.new(1, 0, 0, FLY_GUI_HEADER_H)
    header.Parent = main

    local accentLine = Instance.new("Frame")
    accentLine.Name = "AccentLine"
    accentLine.BackgroundColor3 = C.Accent
    accentLine.BorderSizePixel = 0
    accentLine.Position = UDim2.new(0, 14, 0, FLY_GUI_HEADER_H - 1)
    accentLine.Size = UDim2.new(1, -28, 0, 2)
    accentLine.ZIndex = 2
    accentLine.Parent = main
    flyGuiCorner(accentLine, 1)
    local accentGradient = Instance.new("UIGradient")
    accentGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.Accent),
        ColorSequenceKeypoint.new(1, C.Cyan),
    })
    accentGradient.Rotation = 0
    accentGradient.Parent = accentLine

    local dot = Instance.new("Frame")
    dot.Name = "StatusDot"
    dot.BackgroundColor3 = C.Dim
    dot.BorderSizePixel = 0
    dot.Position = UDim2.fromOffset(16, 16)
    dot.Size = UDim2.fromOffset(9, 9)
    dot.Parent = header
    flyGuiCorner(dot, 99)

    local titleLabel = flyGuiText(
        header,
        "Title",
        L("flygui_title"),
        UDim2.fromOffset(32, 0),
        UDim2.new(1, -96, 0, FLY_GUI_HEADER_H),
        12,
        true,
        C.Text,
        Enum.TextXAlignment.Left
    )

    local minBtn = flyGuiButton(header, "Minimize", "-", UDim2.new(1, -62, 0, 8), UDim2.fromOffset(26, 26), 8)
    minBtn.BackgroundTransparency = 1
    minBtn.TextColor3 = C.Muted
    minBtn.TextSize = 16
    minBtn.ZIndex = 3
    flyGuiConnect(minBtn.MouseEnter, function()
        minBtn.BackgroundTransparency = 0
        minBtn.BackgroundColor3 = C.CardHover
        minBtn.TextColor3 = C.Text
    end)
    flyGuiConnect(minBtn.MouseLeave, function()
        minBtn.BackgroundTransparency = 1
        minBtn.TextColor3 = C.Muted
    end)

    local closeBtn = flyGuiButton(header, "Close", "×", UDim2.new(1, -34, 0, 8), UDim2.fromOffset(26, 26), 8)
    closeBtn.BackgroundTransparency = 1
    closeBtn.TextColor3 = C.Muted
    closeBtn.TextSize = 17
    closeBtn.ZIndex = 3
    flyGuiConnect(closeBtn.MouseEnter, function()
        closeBtn.BackgroundTransparency = 0
        closeBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 70)
        closeBtn.TextColor3 = C.Text
    end)
    flyGuiConnect(closeBtn.MouseLeave, function()
        closeBtn.BackgroundTransparency = 1
        closeBtn.TextColor3 = C.Muted
    end)

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundTransparency = 1
    body.Position = UDim2.fromOffset(0, FLY_GUI_HEADER_H)
    body.Size = UDim2.new(1, 0, 0, FLY_GUI_BODY_H)
    body.Parent = main

    local flyBtn = flyGuiButton(
        body,
        "FlyButton",
        L("flygui_fly_off"),
        UDim2.fromOffset(12, 0),
        UDim2.new(1, -24, 0, 44),
        12
    )
    flyBtn.TextSize = 14
    local flyBtnStroke = flyGuiStroke(flyBtn, C.Stroke, 0.9, 1)
    flyGuiHover(
        flyBtn,
        function()
            return MoveState.Fly and C.Accent or C.Card
        end,
        function()
            return MoveState.Fly and C.AccentHover or C.CardHover
        end
    )

    local speedCard = Instance.new("Frame")
    speedCard.Name = "SpeedCard"
    speedCard.BackgroundColor3 = C.Card
    speedCard.BorderSizePixel = 0
    speedCard.Position = UDim2.fromOffset(12, 54)
    speedCard.Size = UDim2.new(1, -24, 0, 40)
    speedCard.Parent = body
    flyGuiCorner(speedCard, 12)

    local speedLabel = flyGuiText(
        speedCard,
        "Label",
        L("flygui_speed"),
        UDim2.fromOffset(12, 0),
        UDim2.fromOffset(70, 40),
        12,
        false,
        C.Muted,
        Enum.TextXAlignment.Left
    )

    local minusBtn = flyGuiButton(speedCard, "Minus", "-", UDim2.new(1, -112, 0, 5), UDim2.fromOffset(30, 30), 9)
    minusBtn.BackgroundColor3 = C.Btn
    minusBtn.TextSize = 16
    local plusBtn = flyGuiButton(speedCard, "Plus", "+", UDim2.new(1, -34, 0, 5), UDim2.fromOffset(30, 30), 9)
    plusBtn.BackgroundColor3 = C.Btn
    plusBtn.TextSize = 16
    flyGuiHover(
        minusBtn,
        function()
            return C.Btn
        end,
        function()
            return C.BtnHover
        end
    )
    flyGuiHover(
        plusBtn,
        function()
            return C.Btn
        end,
        function()
            return C.BtnHover
        end
    )

    local speedValue = flyGuiText(
        speedCard,
        "Value",
        tostring(MoveState.FlySpeed),
        UDim2.new(1, -82, 0, 0),
        UDim2.fromOffset(44, 40),
        14,
        true,
        C.Text,
        Enum.TextXAlignment.Center
    )

    local upBtn = flyGuiButton(
        body,
        "UpButton",
        L("flygui_up"),
        UDim2.fromOffset(12, 104),
        UDim2.new(0.5, -16, 0, 40),
        12
    )
    local downBtn = flyGuiButton(
        body,
        "DownButton",
        L("flygui_down"),
        UDim2.new(0.5, 4, 0, 104),
        UDim2.new(0.5, -16, 0, 40),
        12
    )

    local keyLabel = flyGuiText(
        body,
        "KeyLabel",
        L("flygui_key"),
        UDim2.fromOffset(14, 154),
        UDim2.fromOffset(64, 30),
        12,
        false,
        C.Muted,
        Enum.TextXAlignment.Left
    )
    local keyBtn = flyGuiButton(body, "KeyButton", FLY_GUI_DEFAULT_KEYBIND, UDim2.fromOffset(80, 154), UDim2.fromOffset(74, 30), 9)
    keyBtn.BackgroundColor3 = C.Btn
    keyBtn.TextSize = 12
    local resetBtn = flyGuiButton(body, "ResetButton", L("flygui_reset"), UDim2.new(1, -70, 0, 154), UDim2.fromOffset(58, 30), 9)
    resetBtn.BackgroundColor3 = C.Card
    resetBtn.TextColor3 = C.Muted
    resetBtn.TextSize = 11
    flyGuiHover(
        keyBtn,
        function()
            return MoveState.FlyListening and C.Accent or C.Btn
        end,
        function()
            return MoveState.FlyListening and C.AccentHover or C.BtnHover
        end
    )
    flyGuiHover(
        resetBtn,
        function()
            return C.Card
        end,
        function()
            return C.CardHover
        end
    )

    local hint = flyGuiText(
        body,
        "Hint",
        L("flygui_hint"),
        UDim2.fromOffset(12, 190),
        UDim2.new(1, -24, 0, 20),
        10,
        false,
        C.Dim,
        Enum.TextXAlignment.Center
    )

    FlyGui.Root = root
    FlyGui.Main = main
    FlyGui.Body = body
    FlyGui.Dot = dot
    FlyGui.TitleLabel = titleLabel
    FlyGui.FlyBtn = flyBtn
    FlyGui.FlyBtnStroke = flyBtnStroke
    FlyGui.SpeedLabel = speedLabel
    FlyGui.SpeedValue = speedValue
    FlyGui.UpBtn = upBtn
    FlyGui.DownBtn = downBtn
    FlyGui.KeyLabel = keyLabel
    FlyGui.KeyBtn = keyBtn
    FlyGui.ResetBtn = resetBtn
    FlyGui.Hint = hint
    FlyGui.MinBtn = minBtn
    FlyGui.CloseBtn = closeBtn

    --------------------------------------------------------------------
    -- Callbacks
    --------------------------------------------------------------------
    flyGuiConnect(flyBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        MoveState.FlyListening = false
        MoveToggleFly()
    end)

    local function stepSpeed(delta)
        if not alive() then
            return
        end
        local value = math.clamp(
            MoveState.FlySpeed + delta,
            FLY_GUI_SPEED_MIN,
            FLY_GUI_SPEED_MAX
        )
        MoveState.FlySpeed = value
        if env.SKX and env.SKX.Config and type(env.SKX.Config.SetFlyPrefs) == "function" then
            pcall(env.SKX.Config.SetFlyPrefs, value, nil)
        end
        FlyGuiRefresh()
    end
    flyGuiConnect(minusBtn.MouseButton1Click, function()
        stepSpeed(-FLY_GUI_SPEED_STEP)
    end)
    flyGuiConnect(plusBtn.MouseButton1Click, function()
        stepSpeed(FLY_GUI_SPEED_STEP)
    end)

    flyGuiBindHold(upBtn, "FlyUpHeld")
    flyGuiBindHold(downBtn, "FlyDownHeld")

    flyGuiConnect(keyBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        MoveState.FlyListening = not MoveState.FlyListening
        log("flygui keybind listen: " .. tostring(MoveState.FlyListening))
        FlyGuiRefresh()
    end)

    flyGuiConnect(resetBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        MoveState.FlyListening = false
        MoveState.FlyKeybind = Enum.KeyCode.F
        if env.SKX and env.SKX.Config and type(env.SKX.Config.SetFlyPrefs) == "function" then
            pcall(env.SKX.Config.SetFlyPrefs, nil, FLY_GUI_DEFAULT_KEYBIND)
        end
        FlyGuiRefresh()
    end)

    flyGuiConnect(minBtn.MouseButton1Click, function()
        MoveState.FlyGuiMinimized = not MoveState.FlyGuiMinimized
        FlyGuiRefresh()
    end)

    flyGuiConnect(closeBtn.MouseButton1Click, function()
        MoveState.FlyGuiOpen = false
        MoveState.FlyListening = false
        MoveState.FlyUpHeld = false
        MoveState.FlyDownHeld = false
        root.Enabled = false
    end)

    -- Drag by header
    local dragActive = false
    local dragStartMouse = Vector2.new()
    local dragStartPos = UDim2.new()
    flyGuiConnect(header.InputBegan, function(input)
        if input and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragActive = true
            dragStartMouse = input.Position
            dragStartPos = main.Position
        end
    end)
    flyGuiConnect(UserInputService.InputChanged, function(input)
        if not dragActive or not input then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStartMouse
            main.Position = UDim2.new(
                dragStartPos.X.Scale,
                dragStartPos.X.Offset + delta.X,
                dragStartPos.Y.Scale,
                dragStartPos.Y.Offset + delta.Y
            )
        end
    end)
    flyGuiConnect(UserInputService.InputEnded, function(input)
        if input and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragActive = false
            if MoveState.FlyUpHeld or MoveState.FlyDownHeld then
                MoveState.FlyUpHeld = false
                MoveState.FlyDownHeld = false
                FlyGuiRefresh()
            end
        end
    end)

    -- Keybind capture / fly toggle
    flyGuiConnect(UserInputService.InputBegan, function(input, gameProcessed)
        if not alive() or not input then
            return
        end
        if MoveState.FlyListening then
            local keyCode = input.KeyCode
            if keyCode ~= Enum.KeyCode.Unknown then
                if keyCode == Enum.KeyCode.Escape then
                    MoveState.FlyListening = false
                else
                    MoveState.FlyKeybind = keyCode
                    MoveState.FlyListening = false
                    if env.SKX and env.SKX.Config and type(env.SKX.Config.SetFlyPrefs) == "function" then
                        pcall(env.SKX.Config.SetFlyPrefs, nil, keyCode.Name)
                    end
                    log("fly keybind: " .. tostring(keyCode.Name))
                end
                FlyGuiRefresh()
            end
            return
        end
        if gameProcessed then
            return
        end
        if input.KeyCode == MoveState.FlyKeybind then
            MoveToggleFly()
        end
    end)

    FlyGui.Ready = true
    return true
end

FlyGuiRefresh = function()
    if not FlyGui.Ready then
        return
    end
    local C = FLY_GUI_COLORS
    local flying = MoveState.Fly == true
    local minimized = MoveState.FlyGuiMinimized == true
    local listening = MoveState.FlyListening == true

    FlyGui.TitleLabel.Text = L("flygui_title")
    FlyGui.FlyBtn.Text = flying and L("flygui_fly_on") or L("flygui_fly_off")
    FlyGui.FlyBtn.BackgroundColor3 = flying and C.Accent or C.Card
    FlyGui.FlyBtnStroke.Color = flying and C.AccentHover or C.Stroke
    FlyGui.FlyBtnStroke.Transparency = flying and 0.45 or 0.9
    FlyGui.Dot.BackgroundColor3 = flying and C.On or C.Dim

    FlyGui.SpeedLabel.Text = L("flygui_speed")
    FlyGui.SpeedValue.Text = tostring(MoveState.FlySpeed)

    FlyGui.UpBtn.Text = L("flygui_up")
    FlyGui.DownBtn.Text = L("flygui_down")
    FlyGui.UpBtn.BackgroundColor3 = MoveState.FlyUpHeld and C.Accent or C.Card
    FlyGui.DownBtn.BackgroundColor3 = MoveState.FlyDownHeld and C.Accent or C.Card

    FlyGui.KeyLabel.Text = L("flygui_key")
    local keyName = "F"
    if MoveState.FlyKeybind then
        local ok, name = pcall(function()
            return MoveState.FlyKeybind.Name
        end)
        if ok and type(name) == "string" and name ~= "" then
            keyName = name
        end
    end
    FlyGui.KeyBtn.Text = listening and L("flygui_listen") or keyName
    FlyGui.KeyBtn.BackgroundColor3 = listening and C.Accent or C.Btn
    FlyGui.ResetBtn.Text = L("flygui_reset")
    FlyGui.Hint.Text = L("flygui_hint")

    FlyGui.MinBtn.Text = minimized and "+" or "-"
    FlyGui.Body.Visible = not minimized
    local targetHeight = minimized and FLY_GUI_HEADER_H or FLY_GUI_FULL_H
    if FlyGui.Main.Size.Y.Offset ~= targetHeight then
        FlyGui.Main.Size = UDim2.fromOffset(FLY_GUI_WIDTH, targetHeight)
    end
end

if env.SKX and env.SKX.Move then
    env.SKX.Move.SetFlyHook(FlyGuiRefresh)

    env.SKX.Move.OpenFlyGui = function()
        if not FlyGui.Ready then
            local ok, res = pcall(FlyGuiBuild)
            if not ok or not res then
                log("flygui build failed: " .. tostring(res))
                return false
            end
        end
        if FlyGui.Root then
            FlyGui.Root.Enabled = true
        end
        MoveState.FlyGuiOpen = true
        MoveState.FlyGuiMinimized = false
        FlyGuiRefresh()
        return true
    end

    env.SKX.Move.CloseFlyGui = function()
        if not FlyGui.Ready then
            return
        end
        MoveState.FlyGuiOpen = false
        MoveState.FlyListening = false
        MoveState.FlyUpHeld = false
        MoveState.FlyDownHeld = false
        if FlyGui.Root then
            FlyGui.Root.Enabled = false
        end
    end

    env.SKX.Move.RefreshFlyGui = FlyGuiRefresh

    local built, buildErr = pcall(FlyGuiBuild)
    if built and buildErr then
        env.SKX.Move.OpenFlyGui()
    else
        log("flygui init failed: " .. tostring(buildErr))
    end

    SKXBindText(function()
        FlyGuiRefresh()
    end)
end

SKXOnUnload(function()
    for i = #FlyGui.Connections, 1, -1 do
        pcall(function()
            FlyGui.Connections[i]:Disconnect()
        end)
    end
    FlyGui.Connections = {}
    if FlyGui.Root then
        pcall(function()
            FlyGui.Root:Destroy()
        end)
    end
    FlyGui.Root = nil
    FlyGui.Main = nil
    FlyGui.Body = nil
    FlyGui.Ready = false
end)
