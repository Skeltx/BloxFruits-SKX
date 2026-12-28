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
    Boxes = false,
    Tracers = false,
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

local function EspNewSquare(color)
    local D = EspGetDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Square")
    end)
    if not ok or not obj then
        return nil
    end
    pcall(function()
        obj.Color = color
    end)
    pcall(function()
        obj.Thickness = 2
    end)
    pcall(function()
        obj.Filled = false
    end)
    pcall(function()
        obj.Transparency = 1
    end)
    pcall(function()
        obj.Visible = false
    end)
    return obj
end

local function EspNewLine(color)
    local D = EspGetDrawing()
    if not D then
        return nil
    end
    local ok, obj = pcall(function()
        return D.new("Line")
    end)
    if not ok or not obj then
        return nil
    end
    pcall(function()
        obj.Color = color
    end)
    pcall(function()
        obj.Thickness = 1
    end)
    pcall(function()
        obj.Transparency = 1
    end)
    pcall(function()
        obj.Visible = false
    end)
    return obj
end

local function EspRemoveObj(rec, key)
    local obj = rec and rec[key]
    if not obj then
        return
    end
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
    rec[key] = nil
end

local function EspRemoveDrawing(rec)
    if not rec then
        return
    end
    EspRemoveObj(rec, "Drawing")
    EspRemoveObj(rec, "Box")
    EspRemoveObj(rec, "Tracer")
end

-- Screen-space box around the target's 3D bounding box. Falls back to a box
-- centered on the projected point if GetBoundingBox is unavailable.
local function EspProjectBox(camera, inst, kind, sp)
    local ok, cf, size = pcall(function()
        if kind == "fruit" then
            local handle = inst:FindFirstChild("Handle") or inst.PrimaryPart
            if handle and handle.Size then
                return handle.CFrame, handle.Size
            end
        end
        return inst:GetBoundingBox()
    end)
    if not ok or not cf or not size or not cf.PointToWorldSpace then
        local fallbackPos = Vector2.new(sp.X - 30, sp.Y - 45)
        return fallbackPos, Vector2.new(60, 80)
    end
    local hx, hy, hz = (size.X or 0) * 0.5, (size.Y or 0) * 0.5, (size.Z or 0) * 0.5
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    local any = false
    for _, sx in ipairs({ -1, 1 }) do
        for _, sy in ipairs({ -1, 1 }) do
            for _, sz in ipairs({ -1, 1 }) do
                local world = cf:PointToWorldSpace(Vector3.new(sx * hx, sy * hy, sz * hz))
                local pok, v = pcall(function()
                    return camera:WorldToViewportPoint(world)
                end)
                if pok and v and v.Z > 0 then
                    any = true
                    if v.X < minX then minX = v.X end
                    if v.Y < minY then minY = v.Y end
                    if v.X > maxX then maxX = v.X end
                    if v.Y > maxY then maxY = v.Y end
                end
            end
        end
    end
    if not any then
        return nil, nil
    end
    local w = math.max(maxX - minX, 10)
    local h = math.max(maxY - minY, 16)
    return Vector2.new(minX, minY), Vector2.new(w, h)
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
                    rec = { Drawing = drawing, Kind = tgt.Kind, Label = tgt.Label, Color = tgt.Color }
                    EspTracked[tgt.Inst] = rec
                end
            end
            if rec then
                rec.Label = tgt.Label
                rec.Color = tgt.Color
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
    local viewport = nil
    local vpok, vp = pcall(function()
        return camera.ViewportSize
    end)
    if vpok and vp then
        viewport = vp
    end
    local origin = Vector2.new((viewport and viewport.X or 1280) * 0.5, (viewport and viewport.Y or 720))
    local count = 0
    for inst, rec in pairs(EspTracked) do
        -- Create/remove the box and tracer drawings according to the current toggles.
        if EspState.Boxes then
            if not rec.Box then
                rec.Box = EspNewSquare(rec.Color or ESP_COLORS[rec.Kind])
            end
        elseif rec.Box then
            EspRemoveObj(rec, "Box")
        end
        if EspState.Tracers then
            if not rec.Tracer then
                rec.Tracer = EspNewLine(rec.Color or ESP_COLORS[rec.Kind])
            end
        elseif rec.Tracer then
            EspRemoveObj(rec, "Tracer")
        end
        local pos = EspRootOf(inst, rec.Kind)
        local visible = false
        local sp = nil
        if pos then
            local okd, dist = pcall(function()
                return (pos - camPos).Magnitude
            end)
            dist = okd and dist or math.huge
            if dist <= maxDist then
                local pok, res = pcall(function()
                    return camera:WorldToViewportPoint(pos)
                end)
                if pok and res and res.Z > 0 then
                    sp = res
                    visible = true
                end
            end
        end
        if visible and sp then
            local labelPos = Vector2.new(sp.X, sp.Y)
            if rec.Box then
                local bp, bs = EspProjectBox(camera, inst, rec.Kind, sp)
                if bp and bs then
                    local bok = pcall(function()
                        rec.Box.Position = bp
                        rec.Box.Size = bs
                        rec.Box.Visible = true
                    end)
                    if bok then
                        labelPos = Vector2.new(bp.X + bs.X * 0.5, bp.Y - 8)
                    else
                        pcall(function()
                            rec.Box.Visible = false
                        end)
                    end
                else
                    pcall(function()
                        rec.Box.Visible = false
                    end)
                end
            end
            if rec.Tracer then
                pcall(function()
                    rec.Tracer.From = origin
                    rec.Tracer.To = Vector2.new(sp.X, sp.Y)
                    rec.Tracer.Visible = true
                end)
            end
            if rec.Drawing then
                local dok = pcall(function()
                    rec.Drawing.Position = labelPos
                    rec.Drawing.Text = rec.Label
                    rec.Drawing.Visible = true
                end)
                if dok then
                    count = count + 1
                end
            end
        else
            pcall(function()
                if rec.Drawing then
                    rec.Drawing.Visible = false
                end
                if rec.Box then
                    rec.Box.Visible = false
                end
                if rec.Tracer then
                    rec.Tracer.Visible = false
                end
            end)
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
    if EspState.Boxes then
        on[#on + 1] = L("esp_boxes_toggle")
    end
    if EspState.Tracers then
        on[#on + 1] = L("esp_tracers_toggle")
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
    EspState.Boxes = false
    EspState.Tracers = false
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
        UI = EspUI,
        Collect = Esp.Collect,
        Step = EspStep,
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
    ui.BoxesToggle = ui.Section:Toggle({
        Title = L("esp_boxes_toggle"),
        Desc = L("esp_boxes_desc"),
        Value = false,
        Icon = "square",
        Callback = function(v)
            if not alive() then
                return
            end
            EspState.Boxes = v == true
            log("esp: boxes " .. (EspState.Boxes and "ON" or "OFF"))
        end,
    })
    ui.TracersToggle = ui.Section:Toggle({
        Title = L("esp_tracers_toggle"),
        Desc = L("esp_tracers_desc"),
        Value = false,
        Icon = "move-up-right",
        Callback = function(v)
            if not alive() then
                return
            end
            EspState.Tracers = v == true
            log("esp: tracers " .. (EspState.Tracers and "ON" or "OFF"))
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
        setEl(ui.BoxesToggle, "esp_boxes_toggle", "esp_boxes_desc")
        setEl(ui.TracersToggle, "esp_tracers_toggle", "esp_tracers_desc")
        setEl(ui.DistSlider, "esp_dist_slider", "esp_dist_desc")
        Esp.RefreshPanels()
    end)
end

end)()
end
