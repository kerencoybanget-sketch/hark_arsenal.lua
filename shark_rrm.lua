-- lang: Lua, file: shark_rrm.lua, target: Roblox Realistic Ragdoll MMA

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local lp         = Players.LocalPlayer
local pg         = lp:WaitForChild("PlayerGui")

-- cleanup
local old = pg:FindFirstChild("SharkHubRRM")
if old then old:Destroy() end

local char, hum, hrp
local function setupChar(c)
    char = c
    hum  = c:WaitForChild("Humanoid")
    hrp  = c:WaitForChild("HumanoidRootPart")
end
setupChar(lp.Character or lp.CharacterAdded:Wait())
lp.CharacterAdded:Connect(setupChar)

local cfg = {
    autoPlay        = false,
    autoBlock       = false,
    oneHitKO        = false,
    infiniteStamina = false,
}

-- remote + stamina scan
local punchRemote, blockRemote, staminaVal

local function scanRemotes()
    punchRemote = nil; blockRemote = nil
    for _, v in pairs(game:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") or v:IsA("BindableEvent") then
            local n = v.Name:lower()
            if not punchRemote and (n:find("punch") or n:find("attack") or n:find("hit") or n:find("jab") or n:find("swing")) then
                punchRemote = v
            end
            if not blockRemote and (n:find("block") or n:find("guard") or n:find("parry") or n:find("defend")) then
                blockRemote = v
            end
        end
    end
end

local function scanStamina(c)
    staminaVal = nil
    for _, v in pairs(c:GetDescendants()) do
        if (v:IsA("NumberValue") or v:IsA("IntValue")) then
            local n = v.Name:lower()
            if n:find("stamina") or n:find("energy") or n:find("endurance") then
                staminaVal = v; break
            end
        end
    end
    if not staminaVal then
        for _, v in pairs(game:GetDescendants()) do
            if (v:IsA("NumberValue") or v:IsA("IntValue")) then
                local n = v.Name:lower()
                if n:find("stamina") or n:find("energy") then
                    staminaVal = v; break
                end
            end
        end
    end
end

task.delay(3, function()
    scanRemotes()
    if char then scanStamina(char) end
end)

lp.CharacterAdded:Connect(function(c)
    setupChar(c)
    task.delay(3, function()
        scanRemotes()
        scanStamina(c)
    end)
end)

-- helper
local function getEnemy()
    local best, bd = nil, math.huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local r = p.Character:FindFirstChild("HumanoidRootPart")
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health > 0 and hrp then
                local d = (hrp.Position - r.Position).Magnitude
                if d < bd then bd = d; best = p end
            end
        end
    end
    return best
end

local function fireButtons(pg, patterns)
    for _, g in pairs(pg:GetDescendants()) do
        if g:IsA("TextButton") or g:IsA("ImageButton") then
            local n = g.Name:lower()
            for _, pat in pairs(patterns) do
                if n:find(pat) then
                    pcall(function() g.MouseButton1Click:Fire() end)
                    break
                end
            end
        end
    end
end

-- =========================================================
-- GUI
-- =========================================================
local sg = Instance.new("ScreenGui")
sg.Name           = "SharkHubRRM"
sg.ResetOnSpawn   = false
sg.DisplayOrder   = 999
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent         = pg

local WIN_W, WIN_H = 240, 310

local win = Instance.new("Frame")
win.Name                = "MainWindow"
win.Size                = UDim2.new(0, WIN_W, 0, WIN_H)
win.Position            = UDim2.new(0.5, -WIN_W/2, 0.5, -WIN_H/2)
win.BackgroundColor3    = Color3.fromRGB(18, 18, 22)
win.BorderSizePixel     = 0
win.Active              = true
win.Draggable           = true
win.ZIndex              = 10
win.Parent              = sg
local wc = Instance.new("UICorner"); wc.CornerRadius = UDim.new(0,10); wc.Parent = win

-- border glow
local border = Instance.new("UIStroke")
border.Color     = Color3.fromRGB(90, 60, 180)
border.Thickness = 1.5
border.Parent    = win

-- topbar
local top = Instance.new("Frame")
top.Size             = UDim2.new(1, 0, 0, 38)
top.BackgroundColor3 = Color3.fromRGB(13, 13, 17)
top.BorderSizePixel  = 0
top.ZIndex           = 11
top.Parent           = win
local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0,10); tc.Parent = top
-- fill bottom-round of topbar
local tfill = Instance.new("Frame")
tfill.Size             = UDim2.new(1, 0, 0, 10)
tfill.Position         = UDim2.new(0, 0, 1, -10)
tfill.BackgroundColor3 = Color3.fromRGB(13, 13, 17)
tfill.BorderSizePixel  = 0
tfill.ZIndex           = 11
tfill.Parent           = top

local logo = Instance.new("TextLabel")
logo.Size               = UDim2.new(1, -44, 1, 0)
logo.Position           = UDim2.new(0, 10, 0, 0)
logo.BackgroundTransparency = 1
logo.Text               = "🦈  SHARK HUB  |  RRM"
logo.TextColor3         = Color3.fromRGB(210, 195, 255)
logo.TextSize           = 12
logo.Font               = Enum.Font.GothamBold
logo.TextXAlignment     = Enum.TextXAlignment.Left
logo.ZIndex             = 12
logo.Parent             = top

local xbtn = Instance.new("TextButton")
xbtn.Size               = UDim2.new(0, 22, 0, 22)
xbtn.Position           = UDim2.new(1, -28, 0.5, -11)
xbtn.BackgroundColor3   = Color3.fromRGB(160, 40, 40)
xbtn.Text               = "×"
xbtn.TextColor3         = Color3.new(1,1,1)
xbtn.TextSize           = 16
xbtn.Font               = Enum.Font.GothamBold
xbtn.BorderSizePixel    = 0
xbtn.ZIndex             = 13
xbtn.Parent             = top
local xc = Instance.new("UICorner"); xc.CornerRadius = UDim.new(0,6); xc.Parent = xbtn
xbtn.MouseButton1Click:Connect(function() win.Visible = false end)

-- content
local content = Instance.new("Frame")
content.Size                = UDim2.new(1, -16, 1, -48)
content.Position            = UDim2.new(0, 8, 0, 44)
content.BackgroundTransparency = 1
content.ZIndex              = 10
content.Parent              = win
local ul = Instance.new("UIListLayout")
ul.SortOrder = Enum.SortOrder.LayoutOrder
ul.Padding   = UDim.new(0, 6)
ul.Parent    = content

local toggles = {}

local function makeSep(label)
    local f = Instance.new("Frame")
    f.Size             = UDim2.new(1, 0, 0, 20)
    f.BackgroundTransparency = 1
    f.LayoutOrder      = #content:GetChildren()
    f.ZIndex           = 11
    f.Parent           = content

    local line = Instance.new("Frame")
    line.Size             = UDim2.new(0.35, 0, 0, 1)
    line.Position         = UDim2.new(0, 0, 0.5, 0)
    line.BackgroundColor3 = Color3.fromRGB(55, 45, 90)
    line.BorderSizePixel  = 0
    line.ZIndex           = 12
    line.Parent           = f

    local line2 = Instance.new("Frame")
    line2.Size             = UDim2.new(0.35, 0, 0, 1)
    line2.Position         = UDim2.new(0.65, 0, 0.5, 0)
    line2.BackgroundColor3 = Color3.fromRGB(55, 45, 90)
    line2.BorderSizePixel  = 0
    line2.ZIndex           = 12
    line2.Parent           = f

    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(0.3, 0, 1, 0)
    lbl.Position           = UDim2.new(0.35, 0, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text               = label
    lbl.TextColor3         = Color3.fromRGB(100, 80, 180)
    lbl.TextSize           = 10
    lbl.Font               = Enum.Font.GothamBold
    lbl.ZIndex             = 12
    lbl.Parent             = f
end

local function makeToggle(label, key)
    local row = Instance.new("Frame")
    row.Size             = UDim2.new(1, 0, 0, 38)
    row.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
    row.BorderSizePixel  = 0
    row.LayoutOrder      = #content:GetChildren()
    row.ZIndex           = 11
    row.Parent           = content
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0,8); rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(1, -54, 1, 0)
    lbl.Position           = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text               = label
    lbl.TextColor3         = Color3.fromRGB(185, 178, 215)
    lbl.TextSize           = 12
    lbl.Font               = Enum.Font.GothamBold
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.ZIndex             = 12
    lbl.Parent             = row

    -- pill toggle
    local pill = Instance.new("Frame")
    pill.Size             = UDim2.new(0, 36, 0, 20)
    pill.Position         = UDim2.new(1, -44, 0.5, -10)
    pill.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    pill.BorderSizePixel  = 0
    pill.ZIndex           = 12
    pill.Parent           = row
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(1,0); pc.Parent = pill

    local knob = Instance.new("Frame")
    knob.Size             = UDim2.new(0, 14, 0, 14)
    knob.Position         = UDim2.new(0, 3, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(130, 120, 160)
    knob.BorderSizePixel  = 0
    knob.ZIndex           = 13
    knob.Parent           = pill
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1,0); kc.Parent = knob

    local btn = Instance.new("TextButton")
    btn.Size               = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text               = ""
    btn.ZIndex             = 14
    btn.Parent             = row

    local on = false
    local function setState(v)
        on = v; cfg[key] = v
        if v then
            pill.BackgroundColor3 = Color3.fromRGB(80, 55, 170)
            knob.BackgroundColor3 = Color3.fromRGB(220, 210, 255)
            knob.Position         = UDim2.new(1, -17, 0.5, -7)
            row.BackgroundColor3  = Color3.fromRGB(30, 24, 48)
        else
            pill.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
            knob.BackgroundColor3 = Color3.fromRGB(130, 120, 160)
            knob.Position         = UDim2.new(0, 3, 0.5, -7)
            row.BackgroundColor3  = Color3.fromRGB(26, 26, 32)
        end
    end
    btn.MouseButton1Click:Connect(function() setState(not on) end)
    toggles[key] = setState
    return setState
end

makeSep("COMBAT")
makeToggle("Auto Play",        "autoPlay")
makeToggle("Auto Block",       "autoBlock")
makeToggle("1 Hit KO",         "oneHitKO")
makeSep("PLAYER")
makeToggle("Infinite Stamina", "infiniteStamina")

local hint = Instance.new("TextLabel")
hint.Size               = UDim2.new(1, 0, 0, 18)
hint.BackgroundTransparency = 1
hint.Text               = "[ Insert ] = show / hide"
hint.TextColor3         = Color3.fromRGB(70, 60, 110)
hint.TextSize           = 10
hint.Font               = Enum.Font.Gotham
hint.LayoutOrder        = 99
hint.ZIndex             = 11
hint.Parent             = content

-- insert toggle
UIS.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.Insert then
        win.Visible = not win.Visible
    end
end)

-- =========================================================
-- LOGIC
-- =========================================================
local punchTick = 0
local blockTick  = 0

RunService.Heartbeat:Connect(function(dt)
    punchTick = punchTick + dt
    blockTick  = blockTick  + dt

    local enemy = getEnemy()
    local er = enemy and enemy.Character and enemy.Character:FindFirstChild("HumanoidRootPart")

    -- AUTO PLAY
    if cfg.autoPlay and er and hrp and hum then
        local dist = (hrp.Position - er.Position).Magnitude
        if dist > 4 then hum:MoveTo(er.Position) end
        if punchTick >= 0.25 then
            punchTick = 0
            if punchRemote then pcall(function() punchRemote:FireServer() end) end
            fireButtons(pg, {"punch","attack","hit","jab","swing","strike"})
        end
    end

    -- AUTO BLOCK
    if cfg.autoBlock and er and hrp then
        local dist = (hrp.Position - er.Position).Magnitude
        if dist < 18 and blockTick >= 0.4 then
            blockTick = 0
            if blockRemote then pcall(function() blockRemote:FireServer() end) end
            fireButtons(pg, {"block","guard","parry","defend","shield"})
        end
    end

    -- 1 HIT KO
    if cfg.oneHitKO and enemy and enemy.Character then
        local eh = enemy.Character:FindFirstChildOfClass("Humanoid")
        if eh and eh.Health > 1 then
            pcall(function() eh.Health = 1 end)
        end
    end

    -- INFINITE STAMINA
    if cfg.infiniteStamina then
        pcall(function()
            if staminaVal and staminaVal.Parent then
                local mx = (staminaVal.MaxValue ~= nil and staminaVal.MaxValue > 0)
                    and staminaVal.MaxValue or 100
                if staminaVal.Value < mx * 0.95 then staminaVal.Value = mx end
            end
            if char then
                for _, v in pairs(char:GetDescendants()) do
                    if (v:IsA("NumberValue") or v:IsA("IntValue")) then
                        local n = v.Name:lower()
                        if (n:find("stamina") or n:find("energy") or n:find("endurance"))
                            and v.Value < 90 then
                            v.Value = 999
                        end
                    end
                end
            end
        end)
    end
end)
