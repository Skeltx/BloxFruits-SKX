--[[
    Fragment 42_flygui: modern restyle of the Universal Fly Gui V3 panel.
    Layout matches Fly Gui V3 (XNEO / XNEOFF/FlyGuiV3): compact 2-row panel
      row 1: [UP]  [+]  [speed value]
      row 2: [DOWN] [-] [FLY]
    plus the V3 title, minimize and close controls (in a modern header bar) and
    drag by the header. Mechanics are in 40_movement.lua: WASD = tpwalk with
    speed multiplier (1..50), FLY toggles flight, UP/DOWN move vertically while
    held, close hides the panel (reopen from Movement tab -> "Open Fly GUI").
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
local FLY_GUI_HEADER_H = 34
local FLY_GUI_BODY_H = 72
local FLY_GUI_FULL_H = FLY_GUI_HEADER_H + FLY_GUI_BODY_H
local FLY_GUI_PAD = 10
local FLY_GUI_ROW_H = 30
local FLY_GUI_GAP = 6
local FLY_GUI_ROW1_Y = 2
local FLY_GUI_ROW2_Y = FLY_GUI_ROW1_Y + FLY_GUI_ROW_H + FLY_GUI_GAP
local FLY_GUI_COL1_W = 56
local FLY_GUI_COL2_W = 40
local FLY_GUI_COL1_X = FLY_GUI_PAD
local FLY_GUI_COL2_X = FLY_GUI_COL1_X + FLY_GUI_COL1_W + FLY_GUI_GAP
local FLY_GUI_COL3_X = FLY_GUI_COL2_X + FLY_GUI_COL2_W + FLY_GUI_GAP
local FLY_GUI_COL3_W = FLY_GUI_WIDTH - FLY_GUI_PAD - FLY_GUI_COL3_X
local FLY_GUI_SPEED_MIN = 1
local FLY_GUI_SPEED_MAX = 50

local FLY_GUI_COLORS = {
    Bg = Color3.fromRGB(15, 17, 26),
    Card = Color3.fromRGB(24, 27, 40),
    CardHover = Color3.fromRGB(33, 38, 56),
    Btn = Color3.fromRGB(34, 38, 56),
    BtnHover = Color3.fromRGB(48, 55, 80),
    Accent = Color3.fromRGB(99, 102, 241),
    AccentHover = Color3.fromRGB(129, 140, 248),
    On = Color3.fromRGB(52, 211, 153),
    Text = Color3.fromRGB(241, 245, 249),
    Muted = Color3.fromRGB(148, 163, 184),
    Dim = Color3.fromRGB(100, 116, 139),
    Stroke = Color3.fromRGB(255, 255, 255),
    Danger = Color3.fromRGB(190, 50, 70),
}

local FlyGuiRefresh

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
    flyGuiCorner(button, radius or 9)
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

local function flyGuiHover(button, getBase, getHover, getTransparency)
    flyGuiConnect(button.MouseEnter, function()
        if getTransparency then
            button.BackgroundTransparency = 0
        end
        button.BackgroundColor3 = getHover()
    end)
    flyGuiConnect(button.MouseLeave, function()
        if getTransparency then
            button.BackgroundTransparency = 1
        end
        button.BackgroundColor3 = getBase()
    end)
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

local function flyGuiBindHold(button, stateKey, baseColor)
    local C = FLY_GUI_COLORS
    local function setHeld(on)
        on = on == true
        if MoveState[stateKey] ~= on then
            MoveState[stateKey] = on
            if FlyGuiRefresh then
                FlyGuiRefresh()
            end
        end
    end
    flyGuiConnect(button.MouseButton1Down, function()
        if alive() then
            setHeld(true)
        end
    end)
    flyGuiConnect(button.MouseButton1Up, function()
        setHeld(false)
    end)
    flyGuiConnect(button.MouseLeave, function()
        setHeld(false)
    end)
    flyGuiConnect(button.InputBegan, function(input)
        if input and input.UserInputType == Enum.UserInputType.Touch and alive() then
            setHeld(true)
        end
    end)
    flyGuiConnect(button.InputEnded, function(input)
        if input and input.UserInputType == Enum.UserInputType.Touch then
            setHeld(false)
        end
    end)
    if baseColor then
        button.BackgroundColor3 = baseColor
    end
end

local function FlyGuiBuild()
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
    main.Active = true
    main.Parent = root
    flyGuiCorner(main, 16)
    flyGuiStroke(main, C.Stroke, 0.88, 1)

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.BackgroundTransparency = 1
    header.Position = UDim2.fromOffset(0, 0)
    header.Size = UDim2.new(1, 0, 0, FLY_GUI_HEADER_H)
    header.Parent = main

    local dragArea = Instance.new("Frame")
    dragArea.Name = "DragArea"
    dragArea.BackgroundTransparency = 1
    dragArea.Active = true
    dragArea.Position = UDim2.fromOffset(0, 0)
    dragArea.Size = UDim2.new(1, -64, 0, FLY_GUI_HEADER_H)
    dragArea.Parent = header

    local dot = Instance.new("Frame")
    dot.Name = "StatusDot"
    dot.BackgroundColor3 = C.Dim
    dot.BorderSizePixel = 0
    dot.Position = UDim2.fromOffset(14, 12)
    dot.Size = UDim2.fromOffset(9, 9)
    dot.Parent = dragArea
    flyGuiCorner(dot, 99)

    local titleLabel = flyGuiText(
        dragArea,
        "Title",
        L("flygui_title"),
        UDim2.fromOffset(30, 0),
        UDim2.new(1, -40, 0, FLY_GUI_HEADER_H),
        12,
        true,
        C.Text,
        Enum.TextXAlignment.Left
    )

    local minBtn = flyGuiButton(header, "Minimize", "-", UDim2.new(1, -56, 0, 5), UDim2.fromOffset(24, 24), 8)
    minBtn.BackgroundTransparency = 1
    minBtn.TextColor3 = C.Muted
    minBtn.TextSize = 16
    flyGuiHover(
        minBtn,
        function()
            return C.CardHover
        end,
        function()
            return C.CardHover
        end,
        true
    )
    flyGuiConnect(minBtn.MouseEnter, function()
        minBtn.TextColor3 = C.Text
    end)
    flyGuiConnect(minBtn.MouseLeave, function()
        minBtn.TextColor3 = C.Muted
    end)

    local closeBtn = flyGuiButton(header, "Close", "×", UDim2.new(1, -28, 0, 5), UDim2.fromOffset(24, 24), 8)
    closeBtn.BackgroundTransparency = 1
    closeBtn.TextColor3 = C.Muted
    closeBtn.TextSize = 17
    flyGuiConnect(closeBtn.MouseEnter, function()
        closeBtn.BackgroundTransparency = 0
        closeBtn.BackgroundColor3 = C.Danger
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

    -- Row 1: UP | + | speed
    local upBtn = flyGuiButton(
        body,
        "UpButton",
        L("flygui_up"),
        UDim2.fromOffset(FLY_GUI_COL1_X, FLY_GUI_ROW1_Y),
        UDim2.fromOffset(FLY_GUI_COL1_W, FLY_GUI_ROW_H),
        9
    )
    local plusBtn = flyGuiButton(
        body,
        "PlusButton",
        "+",
        UDim2.fromOffset(FLY_GUI_COL2_X, FLY_GUI_ROW1_Y),
        UDim2.fromOffset(FLY_GUI_COL2_W, FLY_GUI_ROW_H),
        9
    )
    plusBtn.BackgroundColor3 = C.Btn
    plusBtn.TextSize = 16

    local speedCard = Instance.new("Frame")
    speedCard.Name = "SpeedCard"
    speedCard.BackgroundColor3 = C.Card
    speedCard.BorderSizePixel = 0
    speedCard.Position = UDim2.fromOffset(FLY_GUI_COL3_X, FLY_GUI_ROW1_Y)
    speedCard.Size = UDim2.fromOffset(FLY_GUI_COL3_W, FLY_GUI_ROW_H)
    speedCard.Parent = body
    flyGuiCorner(speedCard, 9)

    local speedLabel = flyGuiText(
        speedCard,
        "Label",
        L("flygui_speed"),
        UDim2.fromOffset(10, 0),
        UDim2.new(1, -56, 0, FLY_GUI_ROW_H),
        11,
        false,
        C.Muted,
        Enum.TextXAlignment.Left
    )
    local speedValue = flyGuiText(
        speedCard,
        "Value",
        tostring(MoveState.FlyMultiplier or 1),
        UDim2.new(1, -46, 0, 0),
        UDim2.fromOffset(38, FLY_GUI_ROW_H),
        14,
        true,
        C.Text,
        Enum.TextXAlignment.Right
    )

    -- Row 2: DOWN | - | FLY
    local downBtn = flyGuiButton(
        body,
        "DownButton",
        L("flygui_down"),
        UDim2.fromOffset(FLY_GUI_COL1_X, FLY_GUI_ROW2_Y),
        UDim2.fromOffset(FLY_GUI_COL1_W, FLY_GUI_ROW_H),
        9
    )
    local minusBtn = flyGuiButton(
        body,
        "MinusButton",
        "−",
        UDim2.fromOffset(FLY_GUI_COL2_X, FLY_GUI_ROW2_Y),
        UDim2.fromOffset(FLY_GUI_COL2_W, FLY_GUI_ROW_H),
        9
    )
    minusBtn.BackgroundColor3 = C.Btn
    minusBtn.TextSize = 16

    local flyBtn = flyGuiButton(
        body,
        "FlyButton",
        L("flygui_fly"),
        UDim2.fromOffset(FLY_GUI_COL3_X, FLY_GUI_ROW2_Y),
        UDim2.fromOffset(FLY_GUI_COL3_W, FLY_GUI_ROW_H),
        9
    )
    flyBtn.TextSize = 13
    local flyBtnStroke = flyGuiStroke(flyBtn, C.Stroke, 0.9, 1)

    FlyGui.Root = root
    FlyGui.Main = main
    FlyGui.Body = body
    FlyGui.Dot = dot
    FlyGui.TitleLabel = titleLabel
    FlyGui.SpeedLabel = speedLabel
    FlyGui.SpeedValue = speedValue
    FlyGui.UpBtn = upBtn
    FlyGui.DownBtn = downBtn
    FlyGui.PlusBtn = plusBtn
    FlyGui.MinusBtn = minusBtn
    FlyGui.FlyBtn = flyBtn
    FlyGui.FlyBtnStroke = flyBtnStroke
    FlyGui.MinBtn = minBtn
    FlyGui.CloseBtn = closeBtn

    --------------------------------------------------------------------
    -- Hover colors
    --------------------------------------------------------------------
    flyGuiHover(
        plusBtn,
        function()
            return C.Btn
        end,
        function()
            return C.BtnHover
        end
    )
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
        flyBtn,
        function()
            return MoveState.Fly and C.Accent or C.Card
        end,
        function()
            return MoveState.Fly and C.AccentHover or C.CardHover
        end
    )
    flyGuiHover(
        upBtn,
        function()
            return MoveState.FlyUpHeld and C.Accent or C.Card
        end,
        function()
            return MoveState.FlyUpHeld and C.Accent or C.CardHover
        end
    )
    flyGuiHover(
        downBtn,
        function()
            return MoveState.FlyDownHeld and C.Accent or C.Card
        end,
        function()
            return MoveState.FlyDownHeld and C.Accent or C.CardHover
        end
    )

    --------------------------------------------------------------------
    -- Callbacks
    --------------------------------------------------------------------
    flyGuiConnect(flyBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        MoveToggleFly()
    end)

    flyGuiConnect(plusBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        local value = math.clamp((tonumber(MoveState.FlyMultiplier) or 1) + 1, FLY_GUI_SPEED_MIN, FLY_GUI_SPEED_MAX)
        if env.SKX and env.SKX.Move and type(env.SKX.Move.SetFlyMultiplier) == "function" then
            env.SKX.Move.SetFlyMultiplier(value)
        else
            MoveState.FlyMultiplier = value
            if FlyGuiRefresh then
                FlyGuiRefresh()
            end
        end
        log("flygui speed: x" .. tostring(value))
    end)

    flyGuiConnect(minusBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        local value = math.clamp((tonumber(MoveState.FlyMultiplier) or 1) - 1, FLY_GUI_SPEED_MIN, FLY_GUI_SPEED_MAX)
        if env.SKX and env.SKX.Move and type(env.SKX.Move.SetFlyMultiplier) == "function" then
            env.SKX.Move.SetFlyMultiplier(value)
        else
            MoveState.FlyMultiplier = value
            if FlyGuiRefresh then
                FlyGuiRefresh()
            end
        end
        log("flygui speed: x" .. tostring(value))
    end)

    flyGuiBindHold(upBtn, "FlyUpHeld", C.Card)
    flyGuiBindHold(downBtn, "FlyDownHeld", C.Card)

    flyGuiConnect(minBtn.MouseButton1Click, function()
        if not alive() then
            return
        end
        MoveState.FlyGuiMinimized = not MoveState.FlyGuiMinimized
        if FlyGuiRefresh then
            FlyGuiRefresh()
        end
    end)

    flyGuiConnect(closeBtn.MouseButton1Click, function()
        MoveState.FlyGuiOpen = false
        MoveState.FlyUpHeld = false
        MoveState.FlyDownHeld = false
        root.Enabled = false
        log("flygui: closed")
    end)

    -- Drag by the header (title area)
    local dragActive = false
    local dragStartMouse = Vector2.new()
    local dragStartPos = UDim2.new()
    flyGuiConnect(dragArea.InputBegan, function(input)
        if
            input
            and (
                input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch
            )
        then
            dragActive = true
            dragStartMouse = input.Position
            dragStartPos = main.Position
        end
    end)
    flyGuiConnect(UserInputService.InputChanged, function(input)
        if not dragActive or not input then
            return
        end
        if
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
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
        if
            input
            and (
                input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch
            )
        then
            dragActive = false
            if MoveState.FlyUpHeld or MoveState.FlyDownHeld then
                MoveState.FlyUpHeld = false
                MoveState.FlyDownHeld = false
                if FlyGuiRefresh then
                    FlyGuiRefresh()
                end
            end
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

    FlyGui.TitleLabel.Text = L("flygui_title")
    FlyGui.SpeedLabel.Text = L("flygui_speed")
    FlyGui.SpeedValue.Text = tostring(MoveState.FlyMultiplier or 1)

    FlyGui.UpBtn.Text = L("flygui_up")
    FlyGui.DownBtn.Text = L("flygui_down")
    FlyGui.FlyBtn.Text = L("flygui_fly")

    FlyGui.FlyBtn.BackgroundColor3 = flying and C.Accent or C.Card
    FlyGui.FlyBtnStroke.Color = flying and C.AccentHover or C.Stroke
    FlyGui.FlyBtnStroke.Transparency = flying and 0.45 or 0.9
    FlyGui.Dot.BackgroundColor3 = flying and C.On or C.Dim

    FlyGui.UpBtn.BackgroundColor3 = MoveState.FlyUpHeld and C.Accent or C.Card
    FlyGui.DownBtn.BackgroundColor3 = MoveState.FlyDownHeld and C.Accent or C.Card

    FlyGui.MinBtn.Text = minimized and "+" or "-"
    FlyGui.CloseBtn.Text = "×"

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
        MoveState.FlyUpHeld = false
        MoveState.FlyDownHeld = false
        if FlyGui.Root then
            FlyGui.Root.Enabled = false
        end
    end

    env.SKX.Move.RefreshFlyGui = FlyGuiRefresh

    local ok, built = pcall(FlyGuiBuild)
    if ok and built then
        env.SKX.Move.OpenFlyGui()
    else
        log("flygui init failed: " .. tostring(built))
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
    MoveState.FlyGuiOpen = false
    MoveState.FlyUpHeld = false
    MoveState.FlyDownHeld = false
    FlyGui.Root = nil
    FlyGui.Main = nil
    FlyGui.Body = nil
    FlyGui.Ready = false
end)
