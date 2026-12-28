--[[
    Fragment 48_esp: ESP tab — mobs (workspace.Enemies), players, fruits on the ground.

    Rendering uses the executor `Drawing` library ([VERIFIED: 2026-12-28, Xeno] that
    Drawing is available in Xeno v1.4.0) + Camera:WorldToViewportPoint.
    Game object paths: workspace.Enemies ([VERIFIED] on Marine Starter, 7 Trainees),
    workspace fruit tools (ToolTip "Blox Fruit") — [UNVERIFIED] until the fruits dump.
]]

if true then (function()
local EspState = {
    Mobs = false,
    Players = false,
    Fruits = false,
    MaxDist = 2500,
    Count = 0,
}

local EspTracked = {}
local EspRenderConn = nil
local EspBuildAt = 0
local EspUI = {}
local Esp = {}

local ESP_COLORS = {
    mob = Color3.fromRGB(255, 80, 80),
    player = Color3.fromRGB(80, 200, 255),
    fruit = Color3.fromRGB(255, 215, 0),
}

local function EspUsableDrawing(d)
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

local function EspGetDrawing()
    local ok, d = pcall(function()
        return Drawing
    end)
    if ok then
        local usable = EspUsableDrawing(d)
        if usable then
            return usable
        end
    end
    local g = SKXGlobal("Drawing")
    local usableG = EspUsableDrawing(g)
    if usableG then
        return usableG
    end
    ok, d = pcall(function()
        return env.Drawing
    end)
    if ok then
        return EspUsableDrawing(d)
    end
    return nil
end

function Esp.DrawingAvailable()
    return EspGetDrawing() ~= nil
end

local function EspNewText(color)
    local D = EspGetDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Text")
    end)
    if not ok or not obj then
        return nil
    end
    -- Set each property separately: if one is unsupported by the executor,
    -- the label must still be created.
    pcall(function()
        obj.Text = ""
    end)
    pcall(function()
        obj.Color = color
    end)
    pcall(function()
        obj.Size = 14
    end)
    pcall(function()
        obj.Center = true
    end)
    pcall(function()
        obj.Outline = true
    end)
    pcall(function()
        obj.OutlineColor = Color3.fromRGB(0, 0, 0)
    end)
    pcall(function()
        obj.Visible = false
    end)
    return obj
end

local function EspRemoveDrawing(rec)
    if not rec or not rec.Drawing then
        return
    end
    pcall(function()
        rec.Drawing.Visible = false
    end)
    local ok = pcall(function()
        rec.Drawing:Remove()
    end)
    if not ok then
        pcall(function()
            rec.Drawing:Destroy()
        end)
    end
    rec.Drawing = nil
end

function Esp.DestroyAll()
    for inst, rec in pairs(EspTracked) do
        EspRemoveDrawing(rec)
        EspTracked[inst] = nil
    end
    EspState.Count = 0
end

local function EspRootOf(inst, kind)
    if not inst or not inst.Parent then
        return nil
    end
    local ok, pos = pcall(function()
        if kind == "fruit" then
            local handle = inst:FindFirstChild("Handle") or inst.PrimaryPart
            if handle then
                return handle.Position
            end
            return nil
        end
        local root = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart
        return root and root.Position
    end)
    if ok and pos then
        return pos
    end
    return nil
end

function Esp.Collect()
    local out = {}
    local cam = workspace.CurrentCamera
    if not cam then
        return out
    end
    local camPos = cam.CFrame.Position
    local maxDist = tonumber(EspState.MaxDist) or 2500

    local function add(kind, inst, label, extra)
        if not inst then
            return
        end
        local pos = EspRootOf(inst, kind)
        if not pos then
            return
        end
        local okd, dist = pcall(function()
            return (pos - camPos).Magnitude
        end)
        dist = okd and dist or 0
        if dist > maxDist then
            return
        end
        out[#out + 1] = {
            Kind = kind,
            Inst = inst,
            Pos = pos,
            Label = label .. " (" .. tostring(math.floor(dist)) .. ")",
            Color = ESP_COLORS[kind],
            Extra = extra,
        }
    end

    if EspState.Mobs then
        local ok, folder = pcall(function()
            return workspace:FindFirstChild("Enemies")
        end)
        if ok and folder then
            local kok, kids = pcall(function()
                return folder:GetChildren()
            end)
            if kok and kids then
                for _, model in ipairs(kids) do
                    local hok, hum = pcall(function()
                        return model:FindFirstChildOfClass("Humanoid")
                    end)
                    if hok and hum and hum.Health > 0 then
                        add("mob", model, tostring(model.Name))
                    end
                end
            end
        end
    end

    if EspState.Players then
        local ok, players = pcall(function()
            return game:GetService("Players"):GetPlayers()
        end)
        if ok and players then
            for _, p in ipairs(players) do
                if p ~= LP then
                    local char = p.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if char and hum and hum.Health > 0 then
                        add("player", char, tostring(p.Name) .. " " .. tostring(math.floor(hum.Health)) .. "hp")
                    end
                end
            end
        end
    end

    if EspState.Fruits then
        local fruits = env.SKX and env.SKX.Fruits
        if fruits and type(fruits.GroundTools) == "function" then
            local ok, tools = pcall(fruits.GroundTools)
            if ok and type(tools) == "table" then
                for _, tool in ipairs(tools) do
                    add("fruit", tool, tostring(tool.Name))
                end
            end
        end
    end
    return out
end

local function EspStep()
    if not alive() then
        return
    end
    local anyOn = EspState.Mobs or EspState.Players or EspState.Fruits
    if not anyOn then
        if next(EspTracked) ~= nil then
            Esp.DestroyAll()
        end
        return
    end
    local now = os.clock()
    if now - EspBuildAt >= 0.4 then
        EspBuildAt = now
        local targets = Esp.Collect()
        local seen = {}
        for _, tgt in ipairs(targets) do
            seen[tgt.Inst] = true
            local rec = EspTracked[tgt.Inst]
            if rec and rec.Kind ~= tgt.Kind then
                EspRemoveDrawing(rec)
                EspTracked[tgt.Inst] = nil
                rec = nil
            end
            if not rec then
                local drawing = EspNewText(tgt.Color)
                if drawing then
                    rec = { Drawing = drawing, Kind = tgt.Kind, Label = tgt.Label }
                    EspTracked[tgt.Inst] = rec
                end
            end
            if rec then
                rec.Label = tgt.Label
            end
        end
        for inst, rec in pairs(EspTracked) do
            if not seen[inst] then
                EspRemoveDrawing(rec)
                EspTracked[inst] = nil
            end
        end
    end
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end
    local camPos = camera.CFrame.Position
    local maxDist = tonumber(EspState.MaxDist) or 2500
    local count = 0
    for inst, rec in pairs(EspTracked) do
        if rec.Drawing then
            local pos = EspRootOf(inst, rec.Kind)
            if pos then
                local okd, dist = pcall(function()
                    return (pos - camPos).Magnitude
                end)
                dist = okd and dist or math.huge
                if dist <= maxDist then
                    local pok, sp = pcall(function()
                        return camera:WorldToViewportPoint(pos)
                    end)
                    if pok and sp and sp.Z > 0 then
                        local dok = pcall(function()
                            rec.Drawing.Position = Vector2.new(sp.X, sp.Y)
                            rec.Drawing.Text = rec.Label
                            rec.Drawing.Visible = true
                        end)
                        if dok then
                            count = count + 1
                        end
                    else
                        pcall(function()
                            rec.Drawing.Visible = false
                        end)
                    end
                else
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
    EspState.Count = count
end

do
    local okConn, conn = pcall(function()
        return RunService.RenderStepped:Connect(EspStep)
    end)
    if okConn then
        EspRenderConn = conn
    else
        log("esp: renderstepped connect failed: " .. tostring(conn))
    end
end

function Esp.StatusText()
    local on = {}
    if EspState.Mobs then
        on[#on + 1] = L("esp_mobs_toggle")
    end
    if EspState.Players then
        on[#on + 1] = L("esp_players_toggle")
    end
    if EspState.Fruits then
        on[#on + 1] = L("esp_fruits_toggle")
    end
    local drawingText = Esp.DrawingAvailable() and "OK" or L("esp_no_drawing")
    return L("esp_status_tpl", #on > 0 and table.concat(on, ", ") or L("esp_off"), tonumber(EspState.MaxDist) or 0, EspState.Count or 0, drawingText)
end

function Esp.RefreshPanels()
    if EspUI and EspUI.StatusPara then
        pcall(function()
            EspUI.StatusPara:SetTitle(L("esp_status_title"))
            EspUI.StatusPara:SetDesc(Esp.StatusText())
        end)
    end
end

SKXEvery(0.5, function()
    if alive() then
        Esp.RefreshPanels()
    end
end, { Name = "esp_panels" })

SKXOnUnload(function()
    EspState.Mobs = false
    EspState.Players = false
    EspState.Fruits = false
    Esp.DestroyAll()
    if EspRenderConn then
        pcall(function()
            EspRenderConn:Disconnect()
        end)
        EspRenderConn = nil
    end
end)

if env.SKX then
    env.SKX.ESP = {
        State = EspState,
        Collect = Esp.Collect,
        DestroyAll = Esp.DestroyAll,
        DrawingAvailable = Esp.DrawingAvailable,
        StatusText = Esp.StatusText,
    }
end

------------------------------------------------------------------------
-- UI: ESP tab
------------------------------------------------------------------------
local EspTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.ESP
if EspTab then
    local ui = EspUI
    ui.Section = EspTab:Section({
        Title = L("esp_section_title"),
        Icon = "eye",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.Tip = ui.Section:Paragraph({
        Title = L("esp_tip_title"),
        Desc = L("esp_tip_desc"),
    })
    ui.MobsToggle = ui.Section:Toggle({
        Title = L("esp_mobs_toggle"),
        Desc = L("esp_mobs_desc"),
        Value = false,
        Icon = "skull",
        Callback = function(v)
            if not alive() then
                return
            end
            EspState.Mobs = v == true
            log("esp: mobs " .. (EspState.Mobs and "ON" or "OFF"))
        end,
    })
    ui.PlayersToggle = ui.Section:Toggle({
        Title = L("esp_players_toggle"),
        Desc = L("esp_players_desc"),
        Value = false,
        Icon = "users",
        Callback = function(v)
            if not alive() then
                return
            end
            EspState.Players = v == true
            log("esp: players " .. (EspState.Players and "ON" or "OFF"))
        end,
    })
    ui.FruitsToggle = ui.Section:Toggle({
        Title = L("esp_fruits_toggle"),
        Desc = L("esp_fruits_desc"),
        Value = false,
        Icon = "apple",
        Callback = function(v)
            if not alive() then
                return
            end
            EspState.Fruits = v == true
            log("esp: fruits " .. (EspState.Fruits and "ON" or "OFF"))
        end,
    })
    ui.DistSlider = ui.Section:Slider({
        Title = L("esp_dist_slider"),
        Desc = L("esp_dist_desc"),
        Value = { Min = 100, Max = 5000, Default = 2500 },
        Step = 50,
        Callback = function(v)
            if not alive() then
                return
            end
            EspState.MaxDist = tonumber(v) or EspState.MaxDist
        end,
    })
    ui.StatusPara = ui.Section:Paragraph({
        Title = L("esp_status_title"),
        Desc = "",
    })

    SKXBindText(function()
        setSectionTitleSafe(ui.Section, L("esp_section_title"))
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
        setEl(ui.Tip, "esp_tip_title", "esp_tip_desc")
        setEl(ui.MobsToggle, "esp_mobs_toggle", "esp_mobs_desc")
        setEl(ui.PlayersToggle, "esp_players_toggle", "esp_players_desc")
        setEl(ui.FruitsToggle, "esp_fruits_toggle", "esp_fruits_desc")
        setEl(ui.DistSlider, "esp_dist_slider", "esp_dist_desc")
        Esp.RefreshPanels()
    end)
end

end)()
end
