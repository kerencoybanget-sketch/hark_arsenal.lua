-- lang: Lua, file: shark_rrm.lua, target: Roblox Realistic Ragdoll MMA

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Camera     = workspace.CurrentCamera
local lp         = Players.LocalPlayer

local old = lp.PlayerGui:FindFirstChild("SharkHubRRM")
if old then old:Destroy() end

local char = lp.Character or lp.CharacterAdded:Wait()
local hum  = char:WaitForChild("Humanoid")
local hrp  = char:WaitForChild("HumanoidRootPart")
lp.CharacterAdded:Connect(function(c)
    char=c
    hum=c:WaitForChild("Humanoid")
    hrp=c:WaitForChild("HumanoidRootPart")
end)

local cfg = {
    autoPlay=false,
    autoBlock=false,
    oneHitKO=false,
    infiniteStamina=false,
}

-- nearest enemy
local function getEnemy()
    local best, bd = nil, math.huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local r = p.Character:FindFirstChild("HumanoidRootPart")
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health > 0 and hrp then
                local d = (hrp.Position - r.Position).Magnitude
                if d < bd then bd=d; best=p end
            end
        end
    end
    return best
end

-- find remote/bindable by name pattern inside game
local function findRemote(parent, pattern)
    for _, v in pairs(parent:GetDescendants()) do
        if (v:IsA("RemoteEvent") or v:IsA("RemoteFunction") or v:IsA("BindableEvent")) then
            if v.Name:lower():find(pattern) then return v end
        end
    end
    return nil
end

-- cache remotes after short wait
local punchRemote, blockRemote, staminaVal
task.delay(3, function()
    punchRemote = findRemote(game, "punch") or findRemote(game, "attack") or findRemote(game, "hit")
    blockRemote = findRemote(game, "block") or findRemote(game, "guard") or findRemote(game, "parry")
    -- stamina: IntValue or NumberValue named stamina/energy
    if char then
        for _, v in pairs(char:GetDescendants()) do
            if (v:IsA("NumberValue") or v:IsA("IntValue")) then
                local n=v.Name:lower()
                if n:find("stamina") or n:find("energy") or n:find("endurance") then
                    staminaVal=v; break
                end
            end
        end
    end
    -- also check player leaderstats / replicated storage
    for _, v in pairs(game:GetDescendants()) do
        if not staminaVal and (v:IsA("NumberValue") or v:IsA("IntValue")) then
            local n=v.Name:lower()
            if n=="stamina" or n=="energy" then staminaVal=v end
        end
    end
end)

lp.CharacterAdded:Connect(function(c)
    char=c; hum=c:WaitForChild("Humanoid"); hrp=c:WaitForChild("HumanoidRootPart")
    staminaVal=nil
    task.delay(3, function()
        for _, v in pairs(c:GetDescendants()) do
            if (v:IsA("NumberValue") or v:IsA("IntValue")) then
                local n=v.Name:lower()
                if n:find("stamina") or n:find("energy") or n:find("endurance") then
                    staminaVal=v; break
                end
            end
        end
    end)
end)

-- GUI
local sg=Instance.new("ScreenGui")
sg.Name="SharkHubRRM"; sg.ResetOnSpawn=false
sg.DisplayOrder=999; sg.IgnoreGuiInset=true; sg.Parent=lp.PlayerGui

local win=Instance.new("Frame")
win.Size=UDim2.new(0,240,0,280)
win.Position=UDim2.new(0,50,0,50)
win.BackgroundColor3=Color3.fromRGB(28,28,32)
win.BorderSizePixel=0; win.Active=true; win.Draggable=true; win.Parent=sg
Instance.new("UICorner").Parent=win

UIS.InputBegan:Connect(function(inp)
    if inp.KeyCode==Enum.KeyCode.Insert then win.Visible=not win.Visible end
end)

-- topbar
local topbar=Instance.new("Frame")
topbar.Size=UDim2.new(1,0,0,36)
topbar.BackgroundColor3=Color3.fromRGB(20,20,24)
topbar.BorderSizePixel=0; topbar.Parent=win
Instance.new("UICorner").Parent=topbar
local tbfix=Instance.new("Frame")
tbfix.Size=UDim2.new(1,0,0.5,0); tbfix.Position=UDim2.new(0,0,0.5,0)
tbfix.BackgroundColor3=Color3.fromRGB(20,20,24); tbfix.BorderSizePixel=0; tbfix.Parent=topbar
local logo=Instance.new("TextLabel")
logo.Size=UDim2.new(1,-30,1,0); logo.BackgroundTransparency=1
logo.Text="🦈 SHARK HUB  |  RRM"
logo.TextColor3=Color3.fromRGB(220,210,255)
logo.TextSize=12; logo.Font=Enum.Font.GothamBold; logo.Parent=topbar
local xbtn=Instance.new("TextButton")
xbtn.Size=UDim2.new(0,24,0,24); xbtn.Position=UDim2.new(1,-28,0,6)
xbtn.BackgroundColor3=Color3.fromRGB(180,50,50)
xbtn.Text="×"; xbtn.TextColor3=Color3.new(1,1,1)
xbtn.TextSize=16; xbtn.Font=Enum.Font.GothamBold
xbtn.BorderSizePixel=0; xbtn.Parent=topbar
Instance.new("UICorner").Parent=xbtn
xbtn.MouseButton1Click:Connect(function() win.Visible=false end)

-- content
local contentFrame=Instance.new("Frame")
contentFrame.Size=UDim2.new(1,-16,1,-44)
contentFrame.Position=UDim2.new(0,8,0,40)
contentFrame.BackgroundTransparency=1; contentFrame.Parent=win
local ul=Instance.new("UIListLayout")
ul.SortOrder=Enum.SortOrder.LayoutOrder; ul.Padding=UDim.new(0,6); ul.Parent=contentFrame

local function makeSep(text)
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,0,0,18); l.BackgroundTransparency=1
    l.Text="  "..text; l.TextColor3=Color3.fromRGB(80,70,130)
    l.TextSize=10; l.Font=Enum.Font.GothamBold
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.LayoutOrder=#contentFrame:GetChildren(); l.Parent=contentFrame
end

local function makeToggle(label, key, onCb, offCb)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,36)
    row.BackgroundColor3=Color3.fromRGB(34,34,40)
    row.BorderSizePixel=0; row.LayoutOrder=#contentFrame:GetChildren(); row.Parent=contentFrame
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel")
    lbl.Size=UDim2.new(1,-50,1,0); lbl.Position=UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency=1; lbl.Text=label
    lbl.TextColor3=Color3.fromRGB(180,175,210)
    lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Parent=row
    local cb=Instance.new("Frame")
    cb.Size=UDim2.new(0,20,0,20); cb.Position=UDim2.new(1,-28,0.5,-10)
    cb.BackgroundColor3=Color3.fromRGB(50,50,60); cb.BorderSizePixel=0; cb.Parent=row
    Instance.new("UICorner").Parent=cb
    local tick=Instance.new("TextLabel")
    tick.Size=UDim2.new(1,0,1,0); tick.BackgroundTransparency=1
    tick.Text=""; tick.TextColor3=Color3.fromRGB(100,220,100)
    tick.TextSize=14; tick.Font=Enum.Font.GothamBold; tick.Parent=cb
    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1; btn.Text=""; btn.Parent=row
    local on=false
    btn.MouseButton1Click:Connect(function()
        on=not on; cfg[key]=on
        cb.BackgroundColor3=on and Color3.fromRGB(80,60,160) or Color3.fromRGB(50,50,60)
        tick.Text=on and "✓" or ""
        row.BackgroundColor3=on and Color3.fromRGB(38,30,55) or Color3.fromRGB(34,34,40)
        if on and onCb then task.spawn(onCb) end
        if not on and offCb then offCb() end
    end)
end

makeSep("COMBAT")
makeToggle("Auto Play",        "autoPlay")
makeToggle("Auto Block",       "autoBlock")
makeToggle("1 Hit KO",         "oneHitKO")
makeSep("PLAYER")
makeToggle("Infinite Stamina", "infiniteStamina")

local hint=Instance.new("TextLabel")
hint.Size=UDim2.new(1,0,0,20); hint.BackgroundTransparency=1
hint.Text="[Insert] = toggle menu"
hint.TextColor3=Color3.fromRGB(80,70,130); hint.TextSize=10
hint.Font=Enum.Font.Gotham; hint.LayoutOrder=99; hint.Parent=contentFrame

-- LOGIC
local punchTick=0
local blockTick=0

RunService.Heartbeat:Connect(function(dt)
    punchTick=punchTick+dt
    blockTick=blockTick+dt

    local enemy = getEnemy()

    -- AUTO PLAY: fire punch remote + walk toward enemy
    if cfg.autoPlay and enemy and enemy.Character then
        local er = enemy.Character:FindFirstChild("HumanoidRootPart")
        if er and hrp and hum then
            -- walk toward enemy
            local dist = (hrp.Position - er.Position).Magnitude
            if dist > 4 then
                hum:MoveTo(er.Position)
            end
            -- fire punch remote every 0.3s
            if punchTick >= 0.3 then
                punchTick = 0
                if punchRemote then
                    pcall(function() punchRemote:FireServer() end)
                end
                -- also try clicking the punch button in PlayerGui
                local pg = lp.PlayerGui
                for _, gui in pairs(pg:GetDescendants()) do
                    if gui:IsA("TextButton") or gui:IsA("ImageButton") then
                        local n = gui.Name:lower()
                        if n:find("punch") or n:find("attack") or n:find("hit") or n:find("jab") then
                            pcall(function()
                                local fire = gui.MouseButton1Click
                                fire:Fire()
                            end)
                        end
                    end
                end
            end
        end
    end

    -- AUTO BLOCK: fire block remote every 0.5s when enemy nearby
    if cfg.autoBlock and enemy and enemy.Character then
        local er = enemy.Character:FindFirstChild("HumanoidRootPart")
        if er and hrp then
            local dist = (hrp.Position - er.Position).Magnitude
            if dist < 15 and blockTick >= 0.5 then
                blockTick = 0
                if blockRemote then
                    pcall(function() blockRemote:FireServer() end)
                end
                -- try block button
                local pg = lp.PlayerGui
                for _, gui in pairs(pg:GetDescendants()) do
                    if gui:IsA("TextButton") or gui:IsA("ImageButton") then
                        local n = gui.Name:lower()
                        if n:find("block") or n:find("guard") or n:find("parry") or n:find("defend") then
                            pcall(function() gui.MouseButton1Click:Fire() end)
                        end
                    end
                end
            end
        end
    end

    -- 1 HIT KO: set enemy humanoid health to 0.1 so next hit kills
    if cfg.oneHitKO and enemy and enemy.Character then
        local eh = enemy.Character:FindFirstChildOfClass("Humanoid")
        if eh and eh.Health > 1 then
            pcall(function() eh.Health = 1 end)
        end
    end

    -- INFINITE STAMINA
    if cfg.infiniteStamina then
        if staminaVal and staminaVal.Parent and staminaVal.Value < staminaVal.MaxValue * 0.9 then
            pcall(function() staminaVal.Value = staminaVal.MaxValue end)
        end
        -- juga cek via humanoid
        if hum then
            pcall(function()
                for _, v in pairs(char:GetDescendants()) do
                    if (v:IsA("NumberValue") or v:IsA("IntValue")) then
                        local n=v.Name:lower()
                        if (n:find("stamina") or n:find("energy")) and v.Value < 90 then
                            v.Value = 999
                        end
                    end
                end
            end)
        end
    end
end)
