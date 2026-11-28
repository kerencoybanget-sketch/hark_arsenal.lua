-- lang: Lua, file: shark_lt2.lua, target: Roblox Lumber Tycoon 2

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

-- cleanup
for _, g in pairs({game:GetService("CoreGui"), pg}) do
    local old = g:FindFirstChild("SharkHubLT2")
    if old then old:Destroy() end
end

-- find money value
local moneyVal
local function findMoney()
    local targets = {
        lp:FindFirstChild("leaderstats"),
        lp:FindFirstChild("PlayerData"),
        lp:FindFirstChild("Data"),
    }
    for _, folder in pairs(targets) do
        if folder then
            for _, v in pairs(folder:GetChildren()) do
                local n = v.Name:lower()
                if n:find("money") or n:find("cash") or n:find("dollar") or n:find("wood") then
                    if v:IsA("NumberValue") or v:IsA("IntValue") then
                        return v
                    end
                end
            end
        end
    end
    for _, v in pairs(game:GetDescendants()) do
        if (v:IsA("NumberValue") or v:IsA("IntValue")) then
            local n = v.Name:lower()
            if (n == "money" or n == "cash" or n == "dollars") and
               v:IsDescendantOf(lp) then
                return v
            end
        end
    end
end

task.defer(function()
    task.wait(3)
    moneyVal = findMoney()
    if moneyVal then
        print("[SharkHub] Money found:", moneyVal:GetFullName(), "=", moneyVal.Value)
    else
        print("[SharkHub] Money value not found yet, retrying...")
        task.wait(5)
        moneyVal = findMoney()
    end
end)

local cfg = { infiniteMoney = false, moneyAmount = 999999 }

-- GUI
local sg = Instance.new("ScreenGui")
sg.Name = "SharkHubLT2"
sg.ResetOnSpawn = false
sg.DisplayOrder = 9999
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not ok then sg.Parent = pg end

local WIN_W, WIN_H = 240, 200
local win = Instance.new("Frame")
win.Name = "Main"
win.Size = UDim2.new(0,WIN_W,0,WIN_H)
win.Position = UDim2.new(0.5,-WIN_W/2,0.5,-WIN_H/2)
win.BackgroundColor3 = Color3.fromRGB(16,16,20)
win.BorderSizePixel = 0
win.Active = true
win.Draggable = true
win.ZIndex = 10
win.Parent = sg
Instance.new("UICorner").Parent = win
local ws = Instance.new("UIStroke")
ws.Color = Color3.fromRGB(80,160,80); ws.Thickness = 1.5; ws.Parent = win

local top = Instance.new("Frame")
top.Size = UDim2.new(1,0,0,38)
top.BackgroundColor3 = Color3.fromRGB(11,11,15)
top.BorderSizePixel = 0; top.ZIndex = 11; top.Parent = win
local tc = Instance.new("UICorner"); tc.CornerRadius=UDim.new(0,10); tc.Parent=top
local tfill = Instance.new("Frame")
tfill.Size=UDim2.new(1,0,0,10); tfill.Position=UDim2.new(0,0,1,-10)
tfill.BackgroundColor3=Color3.fromRGB(11,11,15); tfill.BorderSizePixel=0; tfill.ZIndex=11; tfill.Parent=top

local logo = Instance.new("TextLabel")
logo.Size=UDim2.new(1,-40,1,0); logo.Position=UDim2.new(0,10,0,0)
logo.BackgroundTransparency=1; logo.Text="🪵  SHARK HUB  |  LT2"
logo.TextColor3=Color3.fromRGB(100,220,100); logo.TextSize=12
logo.Font=Enum.Font.GothamBold; logo.TextXAlignment=Enum.TextXAlignment.Left
logo.ZIndex=12; logo.Parent=top

local xbtn = Instance.new("TextButton")
xbtn.Size=UDim2.new(0,22,0,22); xbtn.Position=UDim2.new(1,-28,0.5,-11)
xbtn.BackgroundColor3=Color3.fromRGB(160,40,40); xbtn.Text="×"
xbtn.TextColor3=Color3.new(1,1,1); xbtn.TextSize=16; xbtn.Font=Enum.Font.GothamBold
xbtn.BorderSizePixel=0; xbtn.ZIndex=13; xbtn.Parent=top
Instance.new("UICorner").Parent=xbtn
xbtn.MouseButton1Click:Connect(function() win.Visible=false end)

local content = Instance.new("Frame")
content.Size=UDim2.new(1,-16,1,-52); content.Position=UDim2.new(0,8,0,46)
content.BackgroundTransparency=1; content.ZIndex=10; content.Parent=win
local ul=Instance.new("UIListLayout"); ul.SortOrder=Enum.SortOrder.LayoutOrder
ul.Padding=UDim.new(0,8); ul.Parent=content

local statusLbl = Instance.new("TextLabel")
statusLbl.Size=UDim2.new(1,0,0,22); statusLbl.BackgroundTransparency=1
statusLbl.Text="scanning money value..."
statusLbl.TextColor3=Color3.fromRGB(150,150,150); statusLbl.TextSize=11
statusLbl.Font=Enum.Font.Gotham; statusLbl.LayoutOrder=0; statusLbl.ZIndex=11
statusLbl.Parent=content

local row = Instance.new("Frame")
row.Size=UDim2.new(1,0,0,42); row.BackgroundColor3=Color3.fromRGB(22,26,22)
row.BorderSizePixel=0; row.LayoutOrder=1; row.ZIndex=11; row.Parent=content
Instance.new("UICorner").Parent=row

local lbl = Instance.new("TextLabel")
lbl.Size=UDim2.new(1,-54,1,0); lbl.Position=UDim2.new(0,12,0,0)
lbl.BackgroundTransparency=1; lbl.Text="Infinite Money"
lbl.TextColor3=Color3.fromRGB(180,220,180); lbl.TextSize=13
lbl.Font=Enum.Font.GothamBold; lbl.TextXAlignment=Enum.TextXAlignment.Left
lbl.ZIndex=12; lbl.Parent=row

local pill = Instance.new("Frame")
pill.Size=UDim2.new(0,36,0,20); pill.Position=UDim2.new(1,-44,0.5,-10)
pill.BackgroundColor3=Color3.fromRGB(45,55,45); pill.BorderSizePixel=0
pill.ZIndex=12; pill.Parent=row
Instance.new("UICorner").Parent=pill

local knob = Instance.new("Frame")
knob.Size=UDim2.new(0,14,0,14); knob.Position=UDim2.new(0,3,0.5,-7)
knob.BackgroundColor3=Color3.fromRGB(120,150,120); knob.BorderSizePixel=0
knob.ZIndex=13; knob.Parent=pill
Instance.new("UICorner").Parent=knob

local btn = Instance.new("TextButton")
btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1
btn.Text=""; btn.ZIndex=14; btn.Parent=row

local on = false
btn.MouseButton1Click:Connect(function()
    on = not on; cfg.infiniteMoney = on
    if on then
        pill.BackgroundColor3=Color3.fromRGB(40,160,60)
        knob.BackgroundColor3=Color3.fromRGB(220,255,220)
        knob.Position=UDim2.new(1,-17,0.5,-7)
        row.BackgroundColor3=Color3.fromRGB(18,32,18)
    else
        pill.BackgroundColor3=Color3.fromRGB(45,55,45)
        knob.BackgroundColor3=Color3.fromRGB(120,150,120)
        knob.Position=UDim2.new(0,3,0.5,-7)
        row.BackgroundColor3=Color3.fromRGB(22,26,22)
    end
end)

local setBtn = Instance.new("TextButton")
setBtn.Size=UDim2.new(1,0,0,38); setBtn.BackgroundColor3=Color3.fromRGB(30,100,40)
setBtn.Text="Set $999,999 NOW"; setBtn.TextColor3=Color3.new(1,1,1)
setBtn.TextSize=13; setBtn.Font=Enum.Font.GothamBold
setBtn.BorderSizePixel=0; setBtn.LayoutOrder=2; setBtn.ZIndex=11; setBtn.Parent=content
Instance.new("UICorner").Parent=setBtn

setBtn.MouseButton1Click:Connect(function()
    if not moneyVal then moneyVal = findMoney() end
    if moneyVal then
        pcall(function() moneyVal.Value = cfg.moneyAmount end)
        statusLbl.Text = "set $"..tostring(cfg.moneyAmount).." ✓"
        statusLbl.TextColor3 = Color3.fromRGB(80,220,80)
    else
        statusLbl.Text = "money value not found!"
        statusLbl.TextColor3 = Color3.fromRGB(220,80,80)
    end
end)

local hint = Instance.new("TextLabel")
hint.Size=UDim2.new(1,0,0,16); hint.BackgroundTransparency=1
hint.Text="[ Insert ] = show / hide"
hint.TextColor3=Color3.fromRGB(50,80,50); hint.TextSize=10
hint.Font=Enum.Font.Gotham; hint.LayoutOrder=3; hint.ZIndex=11; hint.Parent=content

UIS.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then win.Visible=not win.Visible end
end)

local tick = 0
RunService.Heartbeat:Connect(function(dt)
    tick = tick + dt
    if tick >= 2 then
        tick = 0
        if not moneyVal then moneyVal = findMoney() end
        if moneyVal then
            statusLbl.Text = "money: $"..tostring(moneyVal.Value)
            statusLbl.TextColor3 = Color3.fromRGB(100,200,100)
        end
        if cfg.infiniteMoney and moneyVal then
            pcall(function()
                if moneyVal.Value < cfg.moneyAmount then
                    moneyVal.Value = cfg.moneyAmount
                end
            end)
        end
    end
end)
