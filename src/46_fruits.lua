--[[
    Fragment 46_fruits: Fruits tab — Fruit Sniper (auto buy), auto eat, auto store,
    inventory / dealer stock viewer and a diagnostic dump.

    Game calls (all [UNVERIFIED] until confirmed in Xeno):
      CommF_ GetFruits, PurchaseRawFruit <name>, getInventoryFruits, LoadFruit <name>,
      StoreFruit <Base-Base> <tool>, Tool.EatRemote:InvokeServer(), player.Data.DevilFruit.Value.
]]

local FRUIT_NAMES = {
    "Rocket", "Spin", "Blade", "Spring", "Bomb", "Smoke", "Spike", "Flame", "Ice", "Sand",
    "Dark", "Eagle", "Diamond", "Light", "Rubber", "Ghost", "Magma", "Quake", "Buddha", "Love",
    "Creation", "Spider", "Sound", "Phoenix", "Portal", "Lightning", "Pain", "Blizzard",
    "Gravity", "Mammoth", "T-Rex", "Dough", "Shadow", "Gas", "Spirit", "Tiger", "Yeti",
    "Magnet", "Venom", "Kitsune", "Control", "Dragon",
}

local FRUIT_PRICES = {
    Rocket = 5000, Spin = 7500, Blade = 30000, Spring = 60000, Bomb = 80000, Smoke = 100000,
    Spike = 180000, Flame = 250000, Ice = 350000, Sand = 420000, Dark = 500000, Eagle = 550000,
    Diamond = 600000, Light = 650000, Rubber = 750000, Ghost = 940000, Magma = 960000,
    Quake = 1000000, Buddha = 1200000, Love = 1300000, Creation = 1400000, Spider = 1500000,
    Sound = 1700000, Phoenix = 1800000, Portal = 1900000, Lightning = 2100000, Pain = 2300000,
    Blizzard = 2400000, Gravity = 2500000, Mammoth = 2700000, ["T-Rex"] = 2700000,
    Dough = 2800000, Shadow = 2900000, Gas = 3200000, Spirit = 3400000, Tiger = 5000000,
    Yeti = 5000000, Magnet = 6000000, Venom = 6000000, Kitsune = 8000000, Control = 9000000,
    Dragon = 15000000,
}

local FruitState = {
    AutoBuy = false,
    BuyTargets = {},
    MaxPrice = 1000000,
    KeepBeli = 100000,
    AutoEat = false,
    EatTargets = {},
    EatFromStorage = true,
    AutoStore = false,
    NextBuyAt = 0,
    Busy = false,
    LastStock = nil,
    LastInventory = nil,
    LastStockAt = 0,
    LastInvAt = 0,
    LastAction = "",
    Log = {},
}

local FruitUI = {}
local Fruits = {}

local function FruitAddLog(text)
    text = tostring(text)
    FruitState.LastAction = text
    FruitState.Log[#FruitState.Log + 1] = text
    if #FruitState.Log > 12 then
        table.remove(FruitState.Log, 1)
    end
    log("fruits: " .. text)
end

local function FruitNormalize(name)
    local s = tostring(name or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    s = s:gsub("%s*fruit$", "")
    return s
end

function Fruits.Matches(gameName, display)
    if type(gameName) ~= "string" or type(display) ~= "string" then
        return false
    end
    local g = FruitNormalize(gameName)
    local d = FruitNormalize(display)
    if g == "" or d == "" then
        return false
    end
    if g == d or g == d .. "-" .. d then
        return true
    end
    local second = g:match("%-(.+)$")
    if second and second == d then
        return true
    end
    return false
end

function Fruits.RankIn(list, gameName)
    if type(list) ~= "table" or type(gameName) ~= "string" then
        return nil
    end
    for i = 1, #list do
        if Fruits.Matches(gameName, list[i]) then
            return i
        end
    end
    return nil
end

function Fruits.BaseName(name)
    local n = tostring(name or ""):gsub("%s*Fruit$", ""):gsub("%s+$", "")
    -- "Bomb-Bomb" / "T-Rex-T-Rex": drop the repeated half (split at any dash, compare halves).
    for i = 1, #n - 2 do
        if n:sub(i + 1, i + 1) == "-" then
            local left = n:sub(1, i)
            local right = n:sub(i + 2)
            if left ~= "" and left:lower() == right:lower() then
                return left
            end
        end
    end
    return n
end

local function FruitGetChar()
    local move = env.SKX and env.SKX.Move
    if move and type(move.GetCharacter) == "function" then
        return move.GetCharacter()
    end
    local char = LP and LP.Character
    if not char then
        return nil, nil, nil
    end
    return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function FruitDataValue(field, default)
    local ok, v = pcall(function()
        local data = LP and LP:FindFirstChild("Data")
        local obj = data and data:FindFirstChild(field)
        return obj and obj.Value
    end)
    if ok and v ~= nil then
        return v
    end
    return default
end

local function FruitBeli()
    return math.floor(tonumber(FruitDataValue("Beli", 0)) or 0)
end

local function FruitCurrent()
    local v = FruitDataValue("DevilFruit", "")
    return v ~= nil and tostring(v) or ""
end

local function FruitToolIsFruit(tool)
    if not tool then
        return false
    end
    local ok, res = pcall(function()
        if not tool:IsA("Tool") then
            return false
        end
        local tip = tool.ToolTip
        if type(tip) == "string" then
            local low = tip:lower()
            if low == "blox fruit" or low == "demon fruit" then
                return true
            end
        end
        local attr = tool:GetAttribute("WeaponType")
        if type(attr) == "string" and attr:lower() == "blox fruit" then
            return true
        end
        return false
    end)
    return ok and res == true
end

local function FruitHeldTools()
    local out = {}
    local sources = { LP and LP:FindFirstChild("Backpack"), LP and LP.Character }
    for _, src in ipairs(sources) do
        if src then
            local ok, kids = pcall(function()
                return src:GetChildren()
            end)
            if ok and kids then
                for _, t in ipairs(kids) do
                    if FruitToolIsFruit(t) then
                        out[#out + 1] = t
                    end
                end
            end
        end
    end
    return out
end

function Fruits.GroundTools()
    local out = {}
    local ok, kids = pcall(function()
        return workspace:GetChildren()
    end)
    if not ok or not kids then
        return out
    end
    for _, c in ipairs(kids) do
        if FruitToolIsFruit(c) then
            out[#out + 1] = c
        elseif c:IsA("Folder") and c.Name:lower():find("fruit", 1, true) then
            local cok, sub = pcall(function()
                return c:GetChildren()
            end)
            if cok and sub then
                for _, s in ipairs(sub) do
                    if FruitToolIsFruit(s) then
                        out[#out + 1] = s
                    elseif s:IsA("Model") then
                        for _, d in ipairs(s:GetChildren()) do
                            if FruitToolIsFruit(d) then
                                out[#out + 1] = d
                            end
                        end
                    end
                end
            end
        end
    end
    return out
end

local function FruitCommF()
    local ok, rf = pcall(function()
        local remotes = RS:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("CommF_")
    end)
    if ok and rf then
        return rf
    end
    return nil
end

local function FruitInvoke(label, ...)
    local args = { ... }
    local parts = {}
    for i = 1, #args do
        parts[i] = tostring(args[i])
    end
    local callText = tostring(label) .. (#parts > 0 and (" " .. table.concat(parts, " ")) or "")
    local rf = FruitCommF()
    if not rf then
        log("fruits: CommF_ missing for " .. callText)
        return false, "no_commf"
    end
    local ok, res = pcall(function()
        return rf:InvokeServer(table.unpack(args))
    end)
    if ok then
        log(("fruits: CommF_ %s -> %s"):format(callText, tostring(res)))
    else
        log(("fruits: CommF_ %s error: %s"):format(callText, tostring(res)))
    end
    return ok, res
end

local function FruitCollectEntries(list)
    local out = {}
    if type(list) ~= "table" then
        return out
    end
    for k, e in pairs(list) do
        local name, price, onSale = nil, nil, nil
        if type(e) == "table" then
            if type(e.Name) == "string" then
                name = e.Name
            elseif type(e.name) == "string" then
                name = e.name
            elseif type(e[1]) == "string" then
                name = e[1]
            end
            price = tonumber(e.Price or e.price or e.Cost or e[2])
            onSale = e.OnSale
            if onSale == nil then
                onSale = e.onSale
            end
        elseif type(e) == "string" then
            name = e
        elseif type(k) == "string" and k ~= "" then
            name = k
            price = tonumber(e)
        end
        if type(name) == "string" and name ~= "" then
            out[#out + 1] = { Name = name, Price = price, OnSale = onSale }
        end
    end
    return out
end

function Fruits.CollectEntries(list)
    return FruitCollectEntries(list)
end

local function FruitNamesShort(entries, withPrice)
    local seen, names = {}, {}
    for _, e in ipairs(entries) do
        local label = e.Name
        if withPrice and e.Price then
            label = label .. " (" .. tostring(math.floor(e.Price)) .. ")"
        end
        if not seen[e.Name] then
            seen[e.Name] = true
            names[#names + 1] = label
        end
    end
    if #names == 0 then
        return ""
    end
    if #names > 12 then
        local extra = #names - 12
        names = { table.unpack(names, 1, 12) }
        names[#names + 1] = ("+%d"):format(extra)
    end
    return table.concat(names, ", ")
end

local function FruitDisplayOf(gameName)
    local base = FruitNormalize(gameName)
    for _, n in ipairs(FRUIT_NAMES) do
        if Fruits.Matches(gameName, n) then
            return n
        end
    end
    return base ~= "" and base or tostring(gameName or "?")
end

function Fruits.PriceOf(display)
    return FRUIT_PRICES[display]
end

------------------------------------------------------------------------
-- Actions: buy / eat / store
------------------------------------------------------------------------
function Fruits.BuyTick()
    local st = FruitState
    if not st.AutoBuy or #st.BuyTargets == 0 then
        return
    end
    if st.Busy or os.clock() < st.NextBuyAt then
        return
    end
    st.NextBuyAt = os.clock() + 15
    local ok, stock = FruitInvoke("GetFruits")
    if not ok or type(stock) ~= "table" then
        return
    end
    st.LastStock = stock
    st.LastStockAt = os.clock()
    local entries = FruitCollectEntries(stock)
    for _, want in ipairs(st.BuyTargets) do
        for _, e in ipairs(entries) do
            if e.OnSale ~= false and Fruits.Matches(e.Name, want) then
                local price = e.Price or FRUIT_PRICES[want] or math.huge
                local beli = FruitBeli()
                if price <= st.MaxPrice and (beli - price) >= st.KeepBeli then
                    FruitAddLog(L("fr_log_bought", tostring(want), math.floor(price)))
                    FruitInvoke("PurchaseRawFruit", e.Name)
                    st.NextBuyAt = os.clock() + 30
                    return
                end
            end
        end
    end
end

function Fruits.EatTick()
    local st = FruitState
    if not st.AutoEat or #st.EatTargets == 0 or st.Busy then
        return
    end
    local cur = FruitCurrent()
    local curRank = Fruits.RankIn(st.EatTargets, cur) or math.huge
    if curRank == 1 then
        return
    end
    local pickName, pickRank, tool = nil, curRank, nil
    for _, t in ipairs(FruitHeldTools()) do
        local r = Fruits.RankIn(st.EatTargets, t.Name)
        if r and r < pickRank then
            pickName, pickRank, tool = t.Name, r, t
        end
    end
    local fromStorage = false
    local loadedName = nil
    if not tool and st.EatFromStorage then
        local ok, inv = FruitInvoke("getInventoryFruits")
        if ok and type(inv) == "table" then
            st.LastInventory = inv
            st.LastInvAt = os.clock()
            for _, e in ipairs(FruitCollectEntries(inv)) do
                local r = Fruits.RankIn(st.EatTargets, e.Name)
                if r and r < pickRank then
                    pickName, pickRank, fromStorage, loadedName = e.Name, r, true, e.Name
                end
            end
        end
    end
    if not pickName then
        return
    end
    st.Busy = true
    task.spawn(function()
        local okRun, errRun = pcall(function()
            if fromStorage then
                FruitAddLog(L("fr_log_loaded", tostring(pickName)))
                FruitInvoke("LoadFruit", loadedName or pickName)
                task.wait(1.5)
                if not alive() then
                    return
                end
                for _, t in ipairs(FruitHeldTools()) do
                    if Fruits.Matches(t.Name, pickName) then
                        tool = t
                        break
                    end
                end
            end
            if not tool or not tool.Parent then
                FruitAddLog(L("fr_log_not_found", tostring(pickName)))
                return
            end
            local _, hum = FruitGetChar()
            if not hum then
                return
            end
            pcall(function()
                hum:EquipTool(tool)
            end)
            task.wait(0.6)
            if not alive() then
                return
            end
            local eatRemote = tool:FindFirstChild("EatRemote")
            if not eatRemote then
                local kids = {}
                pcall(function()
                    for _, c in ipairs(tool:GetChildren()) do
                        kids[#kids + 1] = c.Name
                    end
                end)
                FruitAddLog(L("fr_log_no_eat", tostring(tool.Name), table.concat(kids, ",")))
                return
            end
            local invoked = false
            pcall(function()
                if eatRemote:IsA("RemoteEvent") then
                    eatRemote:FireServer()
                    invoked = true
                elseif eatRemote:IsA("RemoteFunction") then
                    eatRemote:InvokeServer()
                    invoked = true
                end
            end)
            if not invoked then
                pcall(function()
                    eatRemote:InvokeServer()
                    invoked = true
                end)
            end
            if invoked then
                FruitAddLog(L("fr_log_ate", tostring(pickName)))
            else
                FruitAddLog(L("fr_log_no_eat", tostring(tool.Name), "?"))

            end
        end)
        if not okRun then
            log("fruits: eat error: " .. tostring(errRun))
        end
        st.Busy = false
    end)
end

function Fruits.StoreTick()
    local st = FruitState
    if not st.AutoStore or st.Busy then
        return
    end
    local cur = FruitCurrent()
    local targets = {}
    for _, t in ipairs(FruitHeldTools()) do
        local isCurrent = cur ~= ""
            and (t.Name == cur or Fruits.Matches(t.Name, cur) or Fruits.Matches(cur, t.Name))
        local keep = st.AutoEat and Fruits.RankIn(st.EatTargets, t.Name) ~= nil
        if not isCurrent and not keep then
            targets[#targets + 1] = t
        end
    end
    if #targets == 0 then
        return
    end
    st.Busy = true
    task.spawn(function()
        local okRun, errRun = pcall(function()
            for _, t in ipairs(targets) do
                if not alive() or not st.AutoStore then
                    break
                end
                if t and t.Parent then
                    local base = Fruits.BaseName(t.Name)
                    FruitAddLog(L("fr_log_stored", tostring(t.Name)))
                    FruitInvoke("StoreFruit", base .. "-" .. base, t)
                    task.wait(1)
                end
            end
        end)
        if not okRun then
            log("fruits: store error: " .. tostring(errRun))
        end
        st.Busy = false
    end)
end

function Fruits.RefreshData()
    local ok, inv = FruitInvoke("getInventoryFruits")
    if ok and type(inv) == "table" then
        FruitState.LastInventory = inv
        FruitState.LastInvAt = os.clock()
    end
    local ok2, stock = FruitInvoke("GetFruits")
    if ok2 and type(stock) == "table" then
        FruitState.LastStock = stock
        FruitState.LastStockAt = os.clock()
    end
    if ok or ok2 then
        FruitAddLog(L("fr_log_refreshed"))
    end
    Fruits.RefreshPanels()
end

function Fruits.DumpText()
    local out = {}
    local function add(s)
        out[#out + 1] = tostring(s)
    end
    add("SKX FRUITS DUMP")
    add("time: " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("version: " .. tostring(env.SKX and env.SKX.Version))
    add("beli: " .. tostring(FruitBeli()))
    add("devil fruit: " .. tostring(FruitCurrent()))
    add("auto buy: " .. tostring(FruitState.AutoBuy) .. " targets=" .. table.concat(FruitState.BuyTargets, ", "))
    add("auto eat: " .. tostring(FruitState.AutoEat) .. " targets=" .. table.concat(FruitState.EatTargets, ", "))
    add("auto store: " .. tostring(FruitState.AutoStore))
    add("")
    add("=== held fruit tools ===")
    local held = FruitHeldTools()
    add("count: " .. #held)
    for _, t in ipairs(held) do
        local kids = {}
        pcall(function()
            for _, c in ipairs(t:GetChildren()) do
                kids[#kids + 1] = c.Name .. "[" .. c.ClassName .. "]"
            end
        end)
        add(("  - %s | ToolTip=%s | WeaponType=%s | children: %s"):format(
            tostring(t.Name),
            tostring(t.ToolTip),
            tostring(t:GetAttribute("WeaponType")),
            table.concat(kids, ", ")
        ))
    end
    add("")
    add("=== ground fruit tools (workspace) ===")
    local ground = Fruits.GroundTools()
    add("count: " .. #ground)
    for _, t in ipairs(ground) do
        local posText = "?"
        pcall(function()
            local handle = t:FindFirstChild("Handle") or t.PrimaryPart
            if handle then
                posText = tostring(handle.Position)
            end
        end)
        add(("  - %s | parent=%s | ToolTip=%s | pos=%s"):format(
            tostring(t.Name),
            tostring(t.Parent and t.Parent.Name),
            tostring(t.ToolTip),
            posText
        ))
    end
    add("")
    add("=== GetFruits (last stock) ===")
    if FruitState.LastStock ~= nil then
        add("age: " .. ("%.1f"):format(os.clock() - (FruitState.LastStockAt or 0)) .. "s")
        add(env.SKX.Serialize(FruitState.LastStock, { MaxDepth = 4, MaxItems = 80 }))
    else
        add("not fetched yet")
    end
    add("")
    add("=== getInventoryFruits (last storage) ===")
    if FruitState.LastInventory ~= nil then
        add("age: " .. ("%.1f"):format(os.clock() - (FruitState.LastInvAt or 0)) .. "s")
        add(env.SKX.Serialize(FruitState.LastInventory, { MaxDepth = 4, MaxItems = 80 }))
    else
        add("not fetched yet")
    end
    add("")
    add("=== recent actions ===")
    for _, line in ipairs(FruitState.Log) do
        add("  - " .. line)
    end
    return table.concat(out, "\n")
end

function Fruits.WriteDump()
    local text = Fruits.DumpText()
    local ok, res, size = env.SKX.WriteDump("SKX_diag_fruits.txt", text)
    return ok, res, size
end

function Fruits.RefreshPanels()
    local ui = FruitUI
    if not ui or not ui.StatusPara then
        return
    end
    local cur = FruitCurrent()
    local curText = cur ~= "" and cur or L("fr_none")
    local storage = FruitCollectEntries(FruitState.LastInventory)
    local stock = FruitCollectEntries(FruitState.LastStock)
    local held = FruitHeldTools()
    pcall(function()
        ui.StatusPara:SetTitle(L("fr_status_title"))
        ui.StatusPara:SetDesc(L("fr_status_tpl", curText, FruitBeli(), #held, #storage, #stock))
    end)
    if ui.InvPara then
        local heldNames, storageNames, stockNames = {}, {}, {}
        for _, t in ipairs(held) do
            heldNames[#heldNames + 1] = t.Name
        end
        local lines = {}
        if #heldNames > 0 then
            lines[#lines + 1] = L("fr_inv_held_tpl", table.concat(heldNames, ", "))
        end
        local storageShort = FruitNamesShort(storage, false)
        if storageShort ~= "" then
            lines[#lines + 1] = L("fr_inv_storage_tpl", storageShort)
        end
        local stockShort = FruitNamesShort(stock, true)
        if stockShort ~= "" then
            lines[#lines + 1] = L("fr_inv_stock_tpl", stockShort)
        end
        if #lines == 0 then
            lines[1] = L("fr_inv_empty")
        end
        pcall(function()
            ui.InvPara:SetTitle(L("fr_inv_title"))
            ui.InvPara:SetDesc(table.concat(lines, "\n"))
        end)
    end
    if ui.StoreConnectedPara then
        local logLines = {}
        for i = math.max(1, #FruitState.Log - 5), #FruitState.Log do
            logLines[#logLines + 1] = "- " .. FruitState.Log[i]
        end
        pcall(function()
            ui.StoreConnectedPara:SetTitle(L("fr_log_title"))
            ui.StoreConnectedPara:SetDesc(#logLines > 0 and table.concat(logLines, "\n") or L("fr_log_empty"))
        end)
    end
end

------------------------------------------------------------------------
-- Scheduler + unload
------------------------------------------------------------------------
SKXEvery(1.5, function()
    if not alive() then
        return
    end
    Fruits.BuyTick()
    Fruits.EatTick()
    Fruits.StoreTick()
end, { Name = "fruits_auto" })

SKXEvery(1, function()
    if alive() then
        Fruits.RefreshPanels()
    end
end, { Name = "fruits_panels" })

SKXOnUnload(function()
    FruitState.AutoBuy = false
    FruitState.AutoEat = false
    FruitState.AutoStore = false
end)

if env.SKX then
    env.SKX.Fruits = {
        State = FruitState,
        Names = FRUIT_NAMES,
        Prices = FRUIT_PRICES,
        Matches = Fruits.Matches,
        RankIn = Fruits.RankIn,
        BaseName = Fruits.BaseName,
        GroundTools = Fruits.GroundTools,
        CollectEntries = Fruits.CollectEntries,
        BuyTick = Fruits.BuyTick,
        EatTick = Fruits.EatTick,
        StoreTick = Fruits.StoreTick,
        RefreshData = Fruits.RefreshData,
        BuildDump = Fruits.DumpText,
        WriteDump = Fruits.WriteDump,
    }
end

------------------------------------------------------------------------
-- UI: Fruits tab
------------------------------------------------------------------------
local FruitsTab = env.SKX and env.SKX.Tabs and env.SKX.Tabs.Fruits
if FruitsTab then
    local ui = FruitUI

    local function fruitDropdownValues()
        local values = {}
        for _, name in ipairs(FRUIT_NAMES) do
            values[#values + 1] = { Title = name, Value = name }
        end
        return values
    end

    local function normalizeMulti(selected)
        local out = {}
        if type(selected) == "table" then
            for _, item in ipairs(selected) do
                local v = type(item) == "table" and (item.Value or item.Title) or item
                if type(v) == "string" and v ~= "" then
                    out[#out + 1] = v
                end
            end
        elseif type(selected) == "string" and selected ~= "" then
            out[1] = selected
        end
        return out
    end

    -- Status / inventory ---------------------------------------------------
    ui.StatusSection = FruitsTab:Section({
        Title = L("fr_status_title"),
        Icon = "apple",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.StatusPara = ui.StatusSection:Paragraph({
        Title = L("fr_status_title"),
        Desc = L("fr_status_tpl", L("fr_none"), 0, 0, 0, 0),
    })
    ui.RefreshBtn = ui.StatusSection:Button({
        Title = L("fr_btn_refresh"),
        Desc = L("fr_btn_refresh_desc"),
        Icon = "refresh-cw",
        Callback = function()
            if not alive() then
                return
            end
            task.spawn(function()
                Fruits.RefreshData()
            end)
        end,
    })
    ui.DumpBtn = ui.StatusSection:Button({
        Title = L("fr_btn_dump"),
        Desc = L("fr_btn_dump_desc"),
        Icon = "download",
        Callback = function()
            if not alive() then
                return
            end
            local ok, res, size = Fruits.WriteDump()
            pcall(function()
                WindUI:Notify({
                    Title = L("fr_dump_notify_title"),
                    Content = ok and L("fr_dump_ok", tostring(res), tonumber(size) or 0) or L("fr_dump_fail", tostring(res)),
                    Duration = 4,
                    Icon = ok and "download" or "x",
                })
            end)
        end,
    })
    ui.InvPara = ui.StatusSection:Paragraph({
        Title = L("fr_inv_title"),
        Desc = L("fr_inv_empty"),
    })

    -- Fruit Sniper (auto buy) ---------------------------------------------
    ui.BuySection = FruitsTab:Section({
        Title = L("fr_buy_section_title"),
        Icon = "shopping-cart",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.BuyTip = ui.BuySection:Paragraph({
        Title = L("fr_buy_tip_title"),
        Desc = L("fr_buy_tip_desc"),
    })
    ui.BuyToggle = ui.BuySection:Toggle({
        Title = L("fr_buy_toggle"),
        Desc = L("fr_buy_toggle_desc"),
        Value = false,
        Icon = "shopping-cart",
        Callback = function(v)
            if not alive() then
                return
            end
            FruitState.AutoBuy = v == true
            log("fruits: auto buy " .. (FruitState.AutoBuy and "ON" or "OFF"))
        end,
    })
    ui.BuyDropdown = ui.BuySection:Dropdown({
        Title = L("fr_buy_dropdown"),
        Desc = L("fr_buy_dropdown_desc"),
        Icon = "apple",
        Values = fruitDropdownValues(),
        Multi = true,
        AllowNone = true,
        MenuWidth = 220,
        Callback = function(selected)
            if not alive() then
                return
            end
            FruitState.BuyTargets = normalizeMulti(selected)
            log("fruits: buy targets -> " .. table.concat(FruitState.BuyTargets, ", "))
        end,
    })
    ui.MaxPriceSlider = ui.BuySection:Slider({
        Title = L("fr_buy_maxprice"),
        Desc = L("fr_buy_maxprice_desc"),
        Value = { Min = 10000, Max = 15000000, Default = 1000000 },
        Step = 10000,
        Callback = function(v)
            if not alive() then
                return
            end
            FruitState.MaxPrice = tonumber(v) or FruitState.MaxPrice
        end,
    })
    ui.KeepBeliSlider = ui.BuySection:Slider({
        Title = L("fr_buy_keepbeli"),
        Desc = L("fr_buy_keepbeli_desc"),
        Value = { Min = 0, Max = 10000000, Default = 100000 },
        Step = 10000,
        Callback = function(v)
            if not alive() then
                return
            end
            FruitState.KeepBeli = tonumber(v) or FruitState.KeepBeli
        end,
    })

    -- Auto eat ------------------------------------------------------------
    ui.EatSection = FruitsTab:Section({
        Title = L("fr_eat_section_title"),
        Icon = "utensils",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.EatToggle = ui.EatSection:Toggle({
        Title = L("fr_eat_toggle"),
        Desc = L("fr_eat_toggle_desc"),
        Value = false,
        Icon = "utensils",
        Callback = function(v)
            if not alive() then
                return
            end
            FruitState.AutoEat = v == true
            log("fruits: auto eat " .. (FruitState.AutoEat and "ON" or "OFF"))
        end,
    })
    ui.EatDropdown = ui.EatSection:Dropdown({
        Title = L("fr_eat_dropdown"),
        Desc = L("fr_eat_dropdown_desc"),
        Icon = "list",
        Values = fruitDropdownValues(),
        Multi = true,
        AllowNone = true,
        MenuWidth = 220,
        Callback = function(selected)
            if not alive() then
                return
            end
            FruitState.EatTargets = normalizeMulti(selected)
            log("fruits: eat targets -> " .. table.concat(FruitState.EatTargets, ", "))
        end,
    })
    ui.EatStorageToggle = ui.EatSection:Toggle({
        Title = L("fr_eat_storage_toggle"),
        Desc = L("fr_eat_storage_toggle_desc"),
        Value = true,
        Icon = "archive",
        Callback = function(v)
            if not alive() then
                return
            end
            FruitState.EatFromStorage = v == true
        end,
    })

    -- Auto store ----------------------------------------------------------
    ui.StoreSection = FruitsTab:Section({
        Title = L("fr_store_section_title"),
        Icon = "archive",
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
    ui.StoreToggle = ui.StoreSection:Toggle({
        Title = L("fr_store_toggle"),
        Desc = L("fr_store_toggle_desc"),
        Value = false,
        Icon = "archive",
        Callback = function(v)
            if not alive() then
                return
            end
            FruitState.AutoStore = v == true
            log("fruits: auto store " .. (FruitState.AutoStore and "ON" or "OFF"))
        end,
    })
    ui.StoreConnectedPara = ui.StoreSection:Paragraph({
        Title = L("fr_log_title"),
        Desc = L("fr_log_empty"),
    })

    SKXBindText(function()
        setSectionTitleSafe(ui.StatusSection, L("fr_status_title"))
        setSectionTitleSafe(ui.BuySection, L("fr_buy_section_title"))
        setSectionTitleSafe(ui.EatSection, L("fr_eat_section_title"))
        setSectionTitleSafe(ui.StoreSection, L("fr_store_section_title"))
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
        setEl(ui.RefreshBtn, "fr_btn_refresh", "fr_btn_refresh_desc")
        setEl(ui.DumpBtn, "fr_btn_dump", "fr_btn_dump_desc")
        setEl(ui.BuyTip, "fr_buy_tip_title", "fr_buy_tip_desc")
        setEl(ui.BuyToggle, "fr_buy_toggle", "fr_buy_toggle_desc")
        setEl(ui.BuyDropdown, "fr_buy_dropdown", "fr_buy_dropdown_desc")
        setEl(ui.MaxPriceSlider, "fr_buy_maxprice", "fr_buy_maxprice_desc")
        setEl(ui.KeepBeliSlider, "fr_buy_keepbeli", "fr_buy_keepbeli_desc")
        setEl(ui.EatToggle, "fr_eat_toggle", "fr_eat_toggle_desc")
        setEl(ui.EatDropdown, "fr_eat_dropdown", "fr_eat_dropdown_desc")
        setEl(ui.EatStorageToggle, "fr_eat_storage_toggle", "fr_eat_storage_toggle_desc")
        setEl(ui.StoreToggle, "fr_store_toggle", "fr_store_toggle_desc")
        setEl(ui.StoreConnectedPara, "fr_log_title", nil)
        Fruits.RefreshPanels()
    end)
end
