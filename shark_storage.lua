-- lang: Lua, file: shark_storage.lua, target: Roblox Storage Hunters

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local TweenS     = game:GetService("TweenService")
local lp         = Players.LocalPlayer
local pg         = lp:WaitForChild("PlayerGui")
local Camera     = workspace.CurrentCamera

-- cleanup
for _, g in pairs({game:GetService("CoreGui"), pg}) do
    local old = g:FindFirstChild("SharkHubStorage")
    if old then old:Destroy() end
end

local char, hum, hrp
local function setupChar(c)
    char = c
    hum  = c:WaitForChild("Humanoid")
    hrp  = c:WaitForChild("HumanoidRootPart")
end
setupChar(lp.Character or lp.CharacterAdded:Wait())
lp.CharacterAdded:Connect(setupChar)

local cfg = {
    autoBid      = false,
    autoSell     = false,
    itemEsp      = false,
    autoLoot     = false,
    speedHack    = false,
    speedVal     = 32,
}

-- ===== LOGIC HELPERS =====

local function findRemote(patterns)
    for _, v in pairs(game:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            local n = v.Name:lower()
            for _, p in pairs(patterns) do
                if n:find(p) then return v end
            end
        end
    end
end

local function findValue(patterns)
    for _, v in pairs(game:GetDescendants()) do
        if v:IsA("NumberValue") or v:IsA("IntValue") then
            local n = v.Name:lower()
            for _, p in pairs(patterns) do
                if n:find(p) then return v end
            end
        end
    end
end

local bidRemote, sellRemote, lootRemote
local moneyVal

task.delay(4, function()
    bidRemote  = findRemote({"bid","auction","offer"})
    sellRemote = findRemote({"sell","cash","vendor"})
    lootRemote = findRemote({"loot","collect","pickup","grab","take"})
    moneyVal   = findValue({"money","cash","coin","gold","dollar","balance"})
end)

-- ESP drawings
local espDrawings = {}

local function clearEsp()
    for _, d in pairs(espDrawings) do
        pcall(function() d:Remove() end)
    end
    espDrawings = {}
end

local ITEM_KEYWORDS = {
    "item","prop","loot","treasure","valuable","rare","epic","legendary",
    "furniture","appliance","electronic","jewelry","collectible","antique"
}

local function isLootPart(v)
    if not (v:IsA("Model") or v:IsA("Part") or v:IsA("MeshPart")) then return false end
    local n = v.Name:lower()
    for _, kw in pairs(ITEM_KEYWORDS) do
        if n:find(kw) then return true end
    end
    -- check if has a value tag
    if v:FindFirstChild("Value") or v:FindFirstChild("Price") or
       v:FindFirstChild("Worth") or v:FindFirstChild("Rarity") then
        return true
    end
    return false
end

local function getItemColor(v)
    local rarity = v:FindFirstChild("Rarity")
    if rarity then
        local r = tostring(rarity.Value):lower()
        if r:find("legendary") then return Color3.fromRGB(255,165,0) end
        if r:find("epic")      then return Color3.fromRGB(160,80,255) end
        if r:find("rare")      then return Color3.fromRGB(80,120,255) end
        if r:find("uncommon")  then return Color3.fromRGB(80,220,80)  end
    end
    return Color3.fromRGB(220,220,80)
end

local function updateEsp()
    clearEsp()
    if not cfg.itemEsp then return end
    for _, v in pairs(workspace:GetDescendants()) do
        if isLootPart(v) then
            local pos
            if v:IsA("Model") then
                pos = v:GetModelCFrame().Position
            else
                pos = v.Position
            end
            local vp, onScreen = Camera:WorldToViewportPoint(pos)
            if onScreen then
                local col = getItemColor(v)
                local dot = Drawing.new("Circle")
                dot.Radius   = 5
                dot.Position = Vector2.new(vp.X, vp.Y)
                dot.Color    = col
                dot.Filled   = true
                dot.Visible  = true
                dot.ZIndex   = 5
                table.insert(espDrawings, dot)

                local name = v.Name
                local valTag = v:FindFirstChild("Value") or v:FindFirstChild("Price") or v:FindFirstChild("Worth")
                local suffix = valTag and (" $"..tostring(valTag.Value)) or ""
                local txt = Drawing.new("Text")
                txt.Text     = name..suffix
                txt.Position = Vector2.new(vp.X+8, vp.Y-6)
                txt.Color    = col
                txt.Size     = 13
                txt.Font     = 2
                txt.Outline  = true
                txt.Visible  = true
                txt.ZIndex   = 5
                table.insert(espDrawings, txt)
            end
        end
    end
end

-- ===== GUI =====
local sg = Instance.new("ScreenGui")
sg.Name           = "SharkHubStorage"
sg.ResetOnSpawn   = false
sg.DisplayOrder   = 9999
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local ok = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not ok then sg.Parent = pg end

local WIN_W, WIN_H = 250, 370
local win = Instance.new("Frame")
win.Name             = "Main"
win.Size             = UDim2.new(0,WIN_W,0,WIN_H)
win.Position         = UDim2.new(0.5,-WIN_W/2,0.5,-WIN_H/2)
win.BackgroundColor3 = Color3.fromRGB(16,16,20)
win.BorderSizePixel  = 0
win.Active           = true
win.Draggable        = true
win.ZIndex           = 10
win.Parent           = sg
Instance.new("UICorner").Parent = win
local ws = Instance.new("UIStroke")
ws.Color = Color3.fromRGB(80,180,100); ws.Thickness = 1.5; ws.Parent = win

-- topbar
local top = Instance.new("Frame")
top.Size             = UDim2.new(1,0,0,38)
top.BackgroundColor3 = Color3.fromRGB(11,11,15)
top.BorderSizePixel  = 0
top.ZIndex           = 11
top.Parent           = win
local tpc = Instance.new("UICorner"); tpc.CornerRadius=UDim.new(0,10); tpc.Parent=top
local tfill = Instance.new("Frame")
tfill.Size=UDim2.new(1,0,0,10); tfill.Position=UDim2.new(0,0,1,-10)
tfill.BackgroundColor3=Color3.fromRGB(11,11,15); tfill.BorderSizePixel=0; tfill.ZIndex=11; tfill.Parent=top

local logo = Instance.new("TextLabel")
logo.Size=UDim2.new(1,-40,1,0); logo.Position=UDim2.new(0,10,0,0)
logo.BackgroundTransparency=1; logo.Text="📦  SHARK HUB  |  STORAGE"
logo.TextColor3=Color3.fromRGB(100,230,120); logo.TextSize=11
logo.Font=Enum.Font.GothamBold; logo.TextXAlignment=Enum.TextXAlignment.Left
logo.ZIndex=12; logo.Parent=top

local xbtn = Instance.new("TextButton")
xbtn.Size=UDim2.new(0,22,0,22); xbtn.Position=UDim2.new(1,-28,0.5,-11)
xbtn.BackgroundColor3=Color3.fromRGB(160,40,40); xbtn.Text="×"
xbtn.TextColor3=Color3.new(1,1,1); xbtn.TextSize=16; xbtn.Font=Enum.Font.GothamBold
xbtn.BorderSizePixel=0; xbtn.ZIndex=13; xbtn.Parent=top
Instance.new("UICorner").Parent=xbtn
xbtn.MouseButton1Click:Connect(function() win.Visible=false end)

-- content
local content = Instance.new("Frame")
content.Size=UDim2.new(1,-16,1,-52); content.Position=UDim2.new(0,8,0,46)
content.BackgroundTransparency=1; content.ZIndex=10; content.Parent=win
local ul=Instance.new("UIListLayout"); ul.SortOrder=Enum.SortOrder.LayoutOrder
ul.Padding=UDim.new(0,6); ul.Parent=content

local function makeSep(label)
    local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,20)
    f.BackgroundTransparency=1; f.LayoutOrder=#content:GetChildren()
    f.ZIndex=11; f.Parent=content
    for _,xpos in pairs({0, 0.65}) do
        local ln=Instance.new("Frame"); ln.Size=UDim2.new(0.3,0,0,1)
        ln.Position=UDim2.new(xpos,0,0.5,0)
        ln.BackgroundColor3=Color3.fromRGB(40,80,50); ln.BorderSizePixel=0
        ln.ZIndex=12; ln.Parent=f
    end
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(0.35,0,1,0)
    lbl.Position=UDim2.new(0.3,0,0,0); lbl.BackgroundTransparency=1
    lbl.Text=label; lbl.TextColor3=Color3.fromRGB(80,180,100)
    lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.ZIndex=12; lbl.Parent=f
end

local function makeToggle(label, key, callback)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,38)
    row.BackgroundColor3=Color3.fromRGB(22,24,22); row.BorderSizePixel=0
    row.LayoutOrder=#content:GetChildren(); row.ZIndex=11; row.Parent=content
    Instance.new("UICorner").Parent=row

    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-54,1,0)
    lbl.Position=UDim2.new(0,12,0,0); lbl.BackgroundTransparency=1
    lbl.Text=label; lbl.TextColor3=Color3.fromRGB(180,210,180)
    lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=12; lbl.Parent=row

    local pill=Instance.new("Frame"); pill.Size=UDim2.new(0,36,0,20)
    pill.Position=UDim2.new(1,-44,0.5,-10)
    pill.BackgroundColor3=Color3.fromRGB(45,50,45); pill.BorderSizePixel=0
    pill.ZIndex=12; pill.Parent=row
    Instance.new("UICorner").Parent=pill

    local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,14,0,14)
    knob.Position=UDim2.new(0,3,0.5,-7)
    knob.BackgroundColor3=Color3.fromRGB(120,140,120); knob.BorderSizePixel=0
    knob.ZIndex=13; knob.Parent=pill
    Instance.new("UICorner").Parent=knob

    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundTransparency=1; btn.Text=""; btn.ZIndex=14; btn.Parent=row

    local on=false
    btn.MouseButton1Click:Connect(function()
        on=not on; cfg[key]=on
        if on then
            pill.BackgroundColor3=Color3.fromRGB(40,160,60)
            knob.BackgroundColor3=Color3.fromRGB(220,255,220)
            knob.Position=UDim2.new(1,-17,0.5,-7)
            row.BackgroundColor3=Color3.fromRGB(20,32,22)
        else
            pill.BackgroundColor3=Color3.fromRGB(45,50,45)
            knob.BackgroundColor3=Color3.fromRGB(120,140,120)
            knob.Position=UDim2.new(0,3,0.5,-7)
            row.BackgroundColor3=Color3.fromRGB(22,24,22)
        end
        if callback then callback(on) end
    end)
end

local function makeSlider(label, key, min, max, default)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,52)
    row.BackgroundColor3=Color3.fromRGB(22,24,22); row.BorderSizePixel=0
    row.LayoutOrder=#content:GetChildren(); row.ZIndex=11; row.Parent=content
    Instance.new("UICorner").Parent=row

    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-50,0,22)
    lbl.Position=UDim2.new(0,12,0,4); lbl.BackgroundTransparency=1
    lbl.Text=label; lbl.TextColor3=Color3.fromRGB(180,210,180)
    lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=12; lbl.Parent=row

    local valLbl=Instance.new("TextLabel"); valLbl.Size=UDim2.new(0,40,0,22)
    valLbl.Position=UDim2.new(1,-48,0,4); valLbl.BackgroundTransparency=1
    valLbl.Text=tostring(default); valLbl.TextColor3=Color3.fromRGB(80,200,100)
    valLbl.TextSize=12; valLbl.Font=Enum.Font.GothamBold
    valLbl.TextXAlignment=Enum.TextXAlignment.Right; valLbl.ZIndex=12; valLbl.Parent=row

    local track=Instance.new("Frame"); track.Size=UDim2.new(1,-24,0,6)
    track.Position=UDim2.new(0,12,0,36); track.BackgroundColor3=Color3.fromRGB(40,50,40)
    track.BorderSizePixel=0; track.ZIndex=12; track.Parent=row
    Instance.new("UICorner").Parent=track

    local fill=Instance.new("Frame")
    local pct=(default-min)/(max-min)
    fill.Size=UDim2.new(pct,0,1,0); fill.BackgroundColor3=Color3.fromRGB(40,160,60)
    fill.BorderSizePixel=0; fill.ZIndex=13; fill.Parent=track
    Instance.new("UICorner").Parent=fill

    local knob=Instance.new("TextButton"); knob.Size=UDim2.new(0,14,0,14)
    knob.Position=UDim2.new(pct,-7,0.5,-7)
    knob.BackgroundColor3=Color3.fromRGB(220,255,220); knob.Text=""
    knob.BorderSizePixel=0; knob.ZIndex=14; knob.Parent=track
    Instance.new("UICorner").Parent=knob

    local dragging=false
    knob.MouseButton1Down:Connect(function() dragging=true end)
    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
    end)
    UIS.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType==Enum.UserInputType.MouseMovement then
            local trackPos = track.AbsolutePosition
            local trackW   = track.AbsoluteSize.X
            local rel = math.clamp((inp.Position.X - trackPos.X)/trackW, 0, 1)
            local val = math.floor(min + rel*(max-min))
            cfg[key] = val
            fill.Size = UDim2.new(rel,0,1,0)
            knob.Position = UDim2.new(rel,-7,0.5,-7)
            valLbl.Text = tostring(val)
        end
    end)
end

makeSep("AUCTION")
makeToggle("Auto Bid",   "autoBid")
makeSep("LOOT")
makeToggle("Auto Loot",  "autoLoot")
makeToggle("Item ESP",   "itemEsp", function(v) if not v then clearEsp() end end)
makeSep("SELL")
makeToggle("Auto Sell",  "autoSell")
makeSep("MOVEMENT")
makeToggle("Speed Hack", "speedHack")
makeSlider("Walk Speed", "speedVal", 16, 120, 32)

local hint=Instance.new("TextLabel"); hint.Size=UDim2.new(1,0,0,18)
hint.BackgroundTransparency=1; hint.Text="[ Insert ] = show / hide"
hint.TextColor3=Color3.fromRGB(50,80,55); hint.TextSize=10
hint.Font=Enum.Font.Gotham; hint.LayoutOrder=99; hint.ZIndex=11; hint.Parent=content

UIS.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then win.Visible=not win.Visible end
end)

-- ===== HEARTBEAT =====
local bidTick, sellTick, lootTick, espTick = 0,0,0,0

RunService.Heartbeat:Connect(function(dt)
    bidTick=bidTick+dt; sellTick=sellTick+dt
    lootTick=lootTick+dt; espTick=espTick+dt

    -- speed
    if cfg.speedHack and hum then
        hum.WalkSpeed = cfg.speedVal
    end

    -- auto bid
    if cfg.autoBid and bidTick>=0.5 then
        bidTick=0
        if bidRemote then pcall(function() bidRemote:FireServer(99999) end) end
        if char then
            for _,g in pairs(pg:GetDescendants()) do
                if (g:IsA("TextButton") or g:IsA("ImageButton")) then
                    local n=g.Name:lower()
                    if n:find("bid") or n:find("auction") or n:find("offer") then
                        pcall(function() g.MouseButton1Click:Fire() end)
                    end
                end
            end
        end
    end

    -- auto sell
    if cfg.autoSell and sellTick>=1 then
        sellTick=0
        if sellRemote then pcall(function() sellRemote:FireServer() end) end
        for _,g in pairs(pg:GetDescendants()) do
            if (g:IsA("TextButton") or g:IsA("ImageButton")) then
                local n=g.Name:lower()
                if n:find("sell") or n:find("vendor") or n:find("cash") then
                    pcall(function() g.MouseButton1Click:Fire() end)
                end
            end
        end
    end

    -- auto loot
    if cfg.autoLoot and lootTick>=0.3 and hrp then
        lootTick=0
        if lootRemote then pcall(function() lootRemote:FireServer() end) end
        for _,v in pairs(workspace:GetDescendants()) do
            if isLootPart(v) then
                local pos
                if v:IsA("Model") then pos=v:GetModelCFrame().Position
                else pos=v.Position end
                if (hrp.Position-pos).Magnitude < 20 then
                    pcall(function()
                        for _,g in pairs(pg:GetDescendants()) do
                            if g:IsA("TextButton") or g:IsA("ImageButton") then
                                local n=g.Name:lower()
                                if n:find("loot") or n:find("collect") or n:find("pickup") or n:find("grab") then
                                    g.MouseButton1Click:Fire()
                                end
                            end
                        end
                    end)
                end
            end
        end
    end

    -- item esp
    if cfg.itemEsp and espTick>=0.1 then
        espTick=0
        updateEsp()
    end
end)
