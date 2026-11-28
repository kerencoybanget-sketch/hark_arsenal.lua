-- lang: Lua, file: shark_miegadoan.lua, target: Roblox Mie Gadoan Tycoon

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local TweenS     = game:GetService("TweenService")
local lp         = Players.LocalPlayer
local pg         = lp:WaitForChild("PlayerGui")
local Camera     = workspace.CurrentCamera

for _, g in pairs({game:GetService("CoreGui"), pg}) do
    local old = g:FindFirstChild("SharkMieGadoan")
    if old then old:Destroy() end
end

local char, hum, hrp
local function setupChar(c)
    char=c; hum=c:WaitForChild("Humanoid"); hrp=c:WaitForChild("HumanoidRootPart")
end
setupChar(lp.Character or lp.CharacterAdded:Wait())
lp.CharacterAdded:Connect(setupChar)

local re = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 10)

local cfg = {
    autoServe=false, autoQuest=false, autoOffline=false, autoUpgrade=false,
    autoHire=false, autoRestock=false, autoTutorial=false,
    speedHack=false, speedVal=24,
    jumpHack=false, jumpVal=50,
    fly=false, flySpeed=60,
    noclip=false, fullbright=false, antiAfk=false,
    espCustomer=false, espOrder=false,
    teleportCustomer=false,
}

-- ===== LOGIC =====
local function fireRemote(name, ...)
    if re then
        local r = re:FindFirstChild(name)
        if r then pcall(function() r:FireServer(...) end) end
    end
end

local function clickButtons(patterns)
    for _, g in pairs(pg:GetDescendants()) do
        if g:IsA("TextButton") or g:IsA("ImageButton") then
            local n = g.Name:lower()
            for _, p in pairs(patterns) do
                if n:find(p) then pcall(function() g.MouseButton1Click:Fire() end); break end
            end
        end
    end
end

local function getNearestCustomer()
    local best, bd = nil, math.huge
    if not hrp then return end
    for _, v in pairs(workspace:GetDescendants()) do
        local n = v.Name:lower()
        if v:IsA("Model") and (n:find("customer") or n:find("pelanggan") or n:find("npc") or n:find("guest")) then
            local r = v:FindFirstChild("HumanoidRootPart") or v:FindFirstChildOfClass("Part")
            if r then
                local d = (hrp.Position - r.Position).Magnitude
                if d < bd then bd=d; best=v end
            end
        end
    end
    return best
end

-- fly vars
local flyBody
local function startFly()
    if not hrp then return end
    if hrp:FindFirstChild("FlyVelocity") then return end
    local bv = Instance.new("BodyVelocity")
    bv.Name="FlyVelocity"; bv.MaxForce=Vector3.new(1e5,1e5,1e5)
    bv.Velocity=Vector3.zero; bv.Parent=hrp
    local bg = Instance.new("BodyGyro")
    bg.Name="FlyGyro"; bg.MaxTorque=Vector3.new(1e5,1e5,1e5)
    bg.D=100; bg.Parent=hrp
    flyBody={bv,bg}
end
local function stopFly()
    if hrp then
        local bv=hrp:FindFirstChild("FlyVelocity")
        local bg=hrp:FindFirstChild("FlyGyro")
        if bv then bv:Destroy() end
        if bg then bg:Destroy() end
    end
    flyBody=nil
end

local noclipConn
local function startNoclip()
    noclipConn = RunService.Stepped:Connect(function()
        if char then
            for _, p in pairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide=false end
            end
        end
    end)
end
local function stopNoclip()
    if noclipConn then noclipConn:Disconnect(); noclipConn=nil end
    if char then
        for _, p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide=true end
        end
    end
end

-- fullbright
local lighting = game:GetService("Lighting")
local origBrightness = lighting.Brightness
local origAmbient = lighting.Ambient

-- ===== GUI =====
local sg = Instance.new("ScreenGui")
sg.Name="SharkMieGadoan"; sg.ResetOnSpawn=false
sg.DisplayOrder=9999; sg.IgnoreGuiInset=true
sg.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local ok=pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not ok then sg.Parent=pg end

-- main container
local main = Instance.new("Frame")
main.Name="Main"
main.Size=UDim2.new(0,520,0,400)
main.Position=UDim2.new(0.5,-260,0.5,-200)
main.BackgroundColor3=Color3.fromRGB(14,14,18)
main.BorderSizePixel=0; main.Active=true; main.Draggable=true
main.ZIndex=10; main.Parent=sg
Instance.new("UICorner").Parent=main
local ms=Instance.new("UIStroke"); ms.Color=Color3.fromRGB(0,120,255); ms.Thickness=1.5; ms.Parent=main

-- topbar
local topbar=Instance.new("Frame")
topbar.Size=UDim2.new(1,0,0,36); topbar.BackgroundColor3=Color3.fromRGB(10,10,14)
topbar.BorderSizePixel=0; topbar.ZIndex=11; topbar.Parent=main
local tbc=Instance.new("UICorner"); tbc.CornerRadius=UDim.new(0,10); tbc.Parent=topbar
local tbf=Instance.new("Frame"); tbf.Size=UDim2.new(1,0,0,10); tbf.Position=UDim2.new(0,0,1,-10)
tbf.BackgroundColor3=Color3.fromRGB(10,10,14); tbf.BorderSizePixel=0; tbf.ZIndex=11; tbf.Parent=topbar

local topLogo=Instance.new("TextLabel")
topLogo.Size=UDim2.new(1,-40,1,0); topLogo.Position=UDim2.new(0,12,0,0)
topLogo.BackgroundTransparency=1; topLogo.Text="🍜  SHARK HUB  —  Mie Gadoan Tycoon"
topLogo.TextColor3=Color3.fromRGB(0,160,255); topLogo.TextSize=12
topLogo.Font=Enum.Font.GothamBold; topLogo.TextXAlignment=Enum.TextXAlignment.Left
topLogo.ZIndex=12; topLogo.Parent=topbar

local xbtn=Instance.new("TextButton")
xbtn.Size=UDim2.new(0,22,0,22); xbtn.Position=UDim2.new(1,-28,0.5,-11)
xbtn.BackgroundColor3=Color3.fromRGB(160,40,40); xbtn.Text="×"
xbtn.TextColor3=Color3.new(1,1,1); xbtn.TextSize=16; xbtn.Font=Enum.Font.GothamBold
xbtn.BorderSizePixel=0; xbtn.ZIndex=13; xbtn.Parent=topbar
Instance.new("UICorner").Parent=xbtn
xbtn.MouseButton1Click:Connect(function() main.Visible=false end)

-- sidebar
local sidebar=Instance.new("Frame")
sidebar.Size=UDim2.new(0,130,1,-36); sidebar.Position=UDim2.new(0,0,0,36)
sidebar.BackgroundColor3=Color3.fromRGB(10,10,14); sidebar.BorderSizePixel=0
sidebar.ZIndex=11; sidebar.Parent=main
local sbc=Instance.new("UICorner"); sbc.CornerRadius=UDim.new(0,10); sbc.Parent=sidebar
local sbf=Instance.new("Frame"); sbf.Size=UDim2.new(0,10,1,0); sbf.Position=UDim2.new(1,-10,0,0)
sbf.BackgroundColor3=Color3.fromRGB(10,10,14); sbf.BorderSizePixel=0; sbf.ZIndex=11; sbf.Parent=sidebar
local sul=Instance.new("UIListLayout"); sul.SortOrder=Enum.SortOrder.LayoutOrder
sul.Padding=UDim.new(0,2); sul.Parent=sidebar
local sp=Instance.new("UIPadding"); sp.PaddingTop=UDim.new(0,8); sp.PaddingLeft=UDim.new(0,6)
sp.PaddingRight=UDim.new(0,6); sp.Parent=sidebar

-- content area
local contentArea=Instance.new("Frame")
contentArea.Size=UDim2.new(1,-138,1,-44); contentArea.Position=UDim2.new(0,134,0,40)
contentArea.BackgroundTransparency=1; contentArea.ZIndex=11; contentArea.Parent=main

local pages={}
local activeTab=nil

local function makePage(name)
    local p=Instance.new("ScrollingFrame")
    p.Name=name; p.Size=UDim2.new(1,0,1,0)
    p.BackgroundTransparency=1; p.BorderSizePixel=0
    p.ScrollBarThickness=3; p.ScrollBarImageColor3=Color3.fromRGB(0,120,255)
    p.CanvasSize=UDim2.new(0,0,0,0); p.AutomaticCanvasSize=Enum.AutomaticSize.Y
    p.Visible=false; p.ZIndex=12; p.Parent=contentArea
    local ul=Instance.new("UIListLayout"); ul.SortOrder=Enum.SortOrder.LayoutOrder
    ul.Padding=UDim.new(0,6); ul.Parent=p
    local pad=Instance.new("UIPadding"); pad.PaddingRight=UDim.new(0,8); pad.Parent=p
    pages[name]=p
    return p
end

local tabBtns={}
local function makeTab(icon, label, pageName)
    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,0,0,36); btn.BackgroundColor3=Color3.fromRGB(14,14,18)
    btn.Text="  "..icon.."  "..label; btn.TextColor3=Color3.fromRGB(140,150,180)
    btn.TextSize=11; btn.Font=Enum.Font.GothamBold
    btn.TextXAlignment=Enum.TextXAlignment.Left
    btn.BorderSizePixel=0; btn.ZIndex=12; btn.LayoutOrder=#sidebar:GetChildren(); btn.Parent=sidebar
    Instance.new("UICorner").Parent=btn
    tabBtns[pageName]=btn
    btn.MouseButton1Click:Connect(function()
        for n,p in pairs(pages) do p.Visible=(n==pageName) end
        for n,b in pairs(tabBtns) do
            b.BackgroundColor3 = n==pageName and Color3.fromRGB(0,80,180) or Color3.fromRGB(14,14,18)
            b.TextColor3 = n==pageName and Color3.new(1,1,1) or Color3.fromRGB(140,150,180)
        end
        activeTab=pageName
    end)
    return btn
end

-- pages
local pAuto    = makePage("Auto")
local pChar    = makePage("Character")
local pVisuals = makePage("Visuals")
local pMisc    = makePage("Misc")

makeTab("⚡","Auto",    "Auto")
makeTab("🧍","Character","Character")
makeTab("👁","Visuals",  "Visuals")
makeTab("⚙","Misc",     "Misc")

-- open first tab
pages["Auto"].Visible=true
tabBtns["Auto"].BackgroundColor3=Color3.fromRGB(0,80,180)
tabBtns["Auto"].TextColor3=Color3.new(1,1,1)
activeTab="Auto"

-- ===== WIDGET BUILDERS =====
local function addSep(page, label)
    local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,22)
    f.BackgroundTransparency=1; f.LayoutOrder=#page:GetChildren(); f.ZIndex=13; f.Parent=page
    local ln=Instance.new("Frame"); ln.Size=UDim2.new(1,0,0,1); ln.Position=UDim2.new(0,0,0.5,0)
    ln.BackgroundColor3=Color3.fromRGB(30,40,70); ln.BorderSizePixel=0; ln.ZIndex=14; ln.Parent=f
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(0,0,1,0); lbl.AutomaticSize=Enum.AutomaticSize.X
    lbl.Position=UDim2.new(0,8,0,0); lbl.BackgroundColor3=Color3.fromRGB(14,14,18)
    lbl.Text="  "..label.."  "; lbl.TextColor3=Color3.fromRGB(0,140,255)
    lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.ZIndex=15; lbl.Parent=f
end

local function addToggle(page, label, key, callback)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,38)
    row.BackgroundColor3=Color3.fromRGB(18,20,28); row.BorderSizePixel=0
    row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row

    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-54,1,0)
    lbl.Position=UDim2.new(0,12,0,0); lbl.BackgroundTransparency=1
    lbl.Text=label; lbl.TextColor3=Color3.fromRGB(190,195,220)
    lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=14; lbl.Parent=row

    local pill=Instance.new("Frame"); pill.Size=UDim2.new(0,38,0,20)
    pill.Position=UDim2.new(1,-46,0.5,-10)
    pill.BackgroundColor3=Color3.fromRGB(35,40,55); pill.BorderSizePixel=0
    pill.ZIndex=14; pill.Parent=row
    Instance.new("UICorner").Parent=pill

    local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,14,0,14)
    knob.Position=UDim2.new(0,3,0.5,-7)
    knob.BackgroundColor3=Color3.fromRGB(100,110,140); knob.BorderSizePixel=0
    knob.ZIndex=15; knob.Parent=pill
    Instance.new("UICorner").Parent=knob

    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundTransparency=1; btn.Text=""; btn.ZIndex=16; btn.Parent=row

    local on=false
    btn.MouseButton1Click:Connect(function()
        on=not on; cfg[key]=on
        if on then
            pill.BackgroundColor3=Color3.fromRGB(0,100,220)
            knob.BackgroundColor3=Color3.new(1,1,1)
            knob.Position=UDim2.new(1,-17,0.5,-7)
            row.BackgroundColor3=Color3.fromRGB(14,22,42)
        else
            pill.BackgroundColor3=Color3.fromRGB(35,40,55)
            knob.BackgroundColor3=Color3.fromRGB(100,110,140)
            knob.Position=UDim2.new(0,3,0.5,-7)
            row.BackgroundColor3=Color3.fromRGB(18,20,28)
        end
        if callback then callback(on) end
    end)
end

local function addSlider(page, label, key, min, max, default)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,54)
    row.BackgroundColor3=Color3.fromRGB(18,20,28); row.BorderSizePixel=0
    row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row

    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-50,0,24)
    lbl.Position=UDim2.new(0,12,0,4); lbl.BackgroundTransparency=1
    lbl.Text=label; lbl.TextColor3=Color3.fromRGB(190,195,220)
    lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=14; lbl.Parent=row

    local valLbl=Instance.new("TextLabel"); valLbl.Size=UDim2.new(0,42,0,24)
    valLbl.Position=UDim2.new(1,-50,0,4); valLbl.BackgroundTransparency=1
    valLbl.Text=tostring(default); valLbl.TextColor3=Color3.fromRGB(0,160,255)
    valLbl.TextSize=12; valLbl.Font=Enum.Font.GothamBold
    valLbl.TextXAlignment=Enum.TextXAlignment.Right; valLbl.ZIndex=14; valLbl.Parent=row

    local track=Instance.new("Frame"); track.Size=UDim2.new(1,-24,0,5)
    track.Position=UDim2.new(0,12,0,38); track.BackgroundColor3=Color3.fromRGB(30,35,55)
    track.BorderSizePixel=0; track.ZIndex=14; track.Parent=row
    Instance.new("UICorner").Parent=track

    local pct=(default-min)/(max-min)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(pct,0,1,0)
    fill.BackgroundColor3=Color3.fromRGB(0,100,220); fill.BorderSizePixel=0
    fill.ZIndex=15; fill.Parent=track
    Instance.new("UICorner").Parent=fill

    local knob=Instance.new("TextButton"); knob.Size=UDim2.new(0,13,0,13)
    knob.Position=UDim2.new(pct,-6,0.5,-6)
    knob.BackgroundColor3=Color3.new(1,1,1); knob.Text=""
    knob.BorderSizePixel=0; knob.ZIndex=16; knob.Parent=track
    Instance.new("UICorner").Parent=knob

    cfg[key]=default
    local dragging=false
    knob.MouseButton1Down:Connect(function() dragging=true end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType==Enum.UserInputType.MouseMovement then
            local rel=math.clamp((i.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
            local val=math.floor(min+rel*(max-min))
            cfg[key]=val; fill.Size=UDim2.new(rel,0,1,0)
            knob.Position=UDim2.new(rel,-6,0.5,-6); valLbl.Text=tostring(val)
        end
    end)
end

local function addButton(page, label, color, callback)
    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,0,0,36)
    btn.BackgroundColor3=color or Color3.fromRGB(0,80,180)
    btn.Text=label; btn.TextColor3=Color3.new(1,1,1)
    btn.TextSize=12; btn.Font=Enum.Font.GothamBold
    btn.BorderSizePixel=0; btn.LayoutOrder=#page:GetChildren()
    btn.ZIndex=13; btn.Parent=page
    Instance.new("UICorner").Parent=btn
    btn.MouseButton1Click:Connect(callback)
end

-- ===== POPULATE PAGES =====
-- AUTO
addSep(pAuto, "Gameplay")
addToggle(pAuto, "Auto Serve Customer",  "autoServe")
addToggle(pAuto, "Auto Claim Quest",     "autoQuest")
addToggle(pAuto, "Auto Offline Income",  "autoOffline")
addToggle(pAuto, "Auto Buy Upgrade",     "autoUpgrade")
addToggle(pAuto, "Auto Hire Koki",       "autoHire")
addToggle(pAuto, "Auto Restock",         "autoRestock")
addSep(pAuto, "Utility")
addToggle(pAuto, "Auto Skip Tutorial",   "autoTutorial")
addToggle(pAuto, "Anti AFK",             "antiAfk")
addButton(pAuto, "Teleport to Customer", Color3.fromRGB(0,100,60), function()
    local c=getNearestCustomer()
    if c and hrp then
        local r=c:FindFirstChild("HumanoidRootPart") or c:FindFirstChildOfClass("Part")
        if r then hrp.CFrame=r.CFrame+Vector3.new(0,3,0) end
    end
end)

-- CHARACTER
addSep(pChar, "Movement")
addToggle(pChar, "Speed Hack", "speedHack")
addSlider(pChar, "Walk Speed", "speedVal", 16, 150, 24)
addToggle(pChar, "Jump Hack",  "jumpHack")
addSlider(pChar, "Jump Power", "jumpVal",  50, 300, 50)
addSep(pChar, "Advanced")
addToggle(pChar, "Fly",     "fly",     function(v) if v then startFly() else stopFly() end end)
addSlider(pChar, "Fly Speed","flySpeed",20, 200, 60)
addToggle(pChar, "Noclip",  "noclip",  function(v) if v then startNoclip() else stopNoclip() end end)

-- VISUALS
addSep(pVisuals, "ESP")
addToggle(pVisuals, "Customer ESP",  "espCustomer")
addToggle(pVisuals, "Order ESP",     "espOrder")
addSep(pVisuals, "Environment")
addToggle(pVisuals, "Full Bright",   "fullbright", function(v)
    if v then
        lighting.Brightness=10; lighting.Ambient=Color3.new(1,1,1)
        lighting.OutdoorAmbient=Color3.new(1,1,1)
    else
        lighting.Brightness=origBrightness; lighting.Ambient=origAmbient
    end
end)

-- MISC
addSep(pMisc, "Info")
local statusLbl=Instance.new("TextLabel"); statusLbl.Size=UDim2.new(1,0,0,30)
statusLbl.BackgroundColor3=Color3.fromRGB(14,18,28); statusLbl.BorderSizePixel=0
statusLbl.Text="Rp --"; statusLbl.TextColor3=Color3.fromRGB(0,200,100)
statusLbl.TextSize=14; statusLbl.Font=Enum.Font.GothamBold
statusLbl.LayoutOrder=0; statusLbl.ZIndex=13; statusLbl.Parent=pMisc
Instance.new("UICorner").Parent=statusLbl

-- insert toggle
UIS.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then main.Visible=not main.Visible end
end)

-- hint
local hintF=Instance.new("Frame"); hintF.Size=UDim2.new(1,0,0,22)
hintF.Position=UDim2.new(0,0,1,-22); hintF.BackgroundColor3=Color3.fromRGB(10,10,14)
hintF.BorderSizePixel=0; hintF.ZIndex=11; hintF.Parent=main
local hintL=Instance.new("TextLabel"); hintL.Size=UDim2.new(1,0,1,0)
hintL.BackgroundTransparency=1; hintL.Text="[ Insert ] hide/show  |  Shark Hub"
hintL.TextColor3=Color3.fromRGB(50,60,100); hintL.TextSize=10; hintL.Font=Enum.Font.Gotham
hintL.ZIndex=12; hintL.Parent=hintF

-- ===== HEARTBEAT =====
local espDrawings={}
local function clearEsp()
    for _,d in pairs(espDrawings) do pcall(function() d:Remove() end) end
    espDrawings={}
end

local tServe,tQuest,tOffline,tUpgrade,tHire,tRestock,tTutorial,tAfk,tEsp,tStatus=
    0,0,0,0,0,0,0,0,0,0

local afkRemote
task.delay(2,function()
    afkRemote=re and re:FindFirstChild("Tutorial")
end)

RunService.Heartbeat:Connect(function(dt)
    tServe=tServe+dt; tQuest=tQuest+dt; tOffline=tOffline+dt
    tUpgrade=tUpgrade+dt; tHire=tHire+dt; tRestock=tRestock+dt
    tTutorial=tTutorial+dt; tAfk=tAfk+dt; tEsp=tEsp+dt; tStatus=tStatus+dt

    -- speed
    if cfg.speedHack and hum then hum.WalkSpeed=cfg.speedVal end
    if cfg.jumpHack  and hum then hum.JumpPower=cfg.jumpVal  end

    -- fly
    if cfg.fly and hrp then
        local bv=hrp:FindFirstChild("FlyVelocity")
        local bg=hrp:FindFirstChild("FlyGyro")
        if not bv then startFly(); bv=hrp:FindFirstChild("FlyVelocity"); bg=hrp:FindFirstChild("FlyGyro") end
        if bv and bg then
            local cf=Camera.CFrame
            local dir=Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then dir=dir+cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then dir=dir-cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then dir=dir-cf.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then dir=dir+cf.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then dir=dir+Vector3.new(0,1,0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir=dir-Vector3.new(0,1,0) end
            bv.Velocity=dir.Magnitude>0 and dir.Unit*cfg.flySpeed or Vector3.zero
            bg.CFrame=cf
        end
    end

    -- auto serve
    if cfg.autoServe and tServe>=0.4 then
        tServe=0
        clickButtons({"serve","layani","antar","order","sajikan","deliver"})
        fireRemote("Serve"); fireRemote("ServeCustomer"); fireRemote("Order")
    end

    -- auto quest
    if cfg.autoQuest and tQuest>=2 then
        tQuest=0
        fireRemote("ClaimQuest"); fireRemote("Quest")
        clickButtons({"claim","quest","misi","reward","hadiah"})
    end

    -- auto offline
    if cfg.autoOffline and tOffline>=5 then
        tOffline=0
        fireRemote("OfflineIncome"); fireRemote("Earned")
    end

    -- auto upgrade
    if cfg.autoUpgrade and tUpgrade>=3 then
        tUpgrade=0
        fireRemote("Upgrade"); fireRemote("Buy")
        clickButtons({"upgrade","beli","buy","peralatan","equipment"})
    end

    -- auto hire
    if cfg.autoHire and tHire>=5 then
        tHire=0
        fireRemote("Hire"); fireRemote("HireWorker")
        clickButtons({"hire","rekrut","koki","worker","staff"})
    end

    -- auto restock
    if cfg.autoRestock and tRestock>=4 then
        tRestock=0
        fireRemote("Restock"); fireRemote("Buy")
        clickButtons({"restock","stok","bahan","refill","supply"})
    end

    -- auto tutorial
    if cfg.autoTutorial and tTutorial>=1 then
        tTutorial=0
        fireRemote("Tutorial")
        clickButtons({"lanjut","next","skip","tutorial","continue"})
    end

    -- anti afk
    if cfg.antiAfk and tAfk>=30 then
        tAfk=0
        if hum then
            local orig=hrp.CFrame
            hrp.CFrame=orig*CFrame.new(0,0,0.1)
            task.defer(function() if hrp then hrp.CFrame=orig end end)
        end
    end

    -- status money
    if tStatus>=1 then
        tStatus=0
        local ls=lp:FindFirstChild("leaderstats")
        local uang=ls and ls:FindFirstChild("Uang")
        if uang then
            statusLbl.Text="💰 Rp "..tostring(uang.Value)
        end
    end

    -- ESP
    if tEsp>=0.15 then
        tEsp=0
        clearEsp()
        if cfg.espCustomer or cfg.espOrder then
            for _,v in pairs(workspace:GetDescendants()) do
                local n=v.Name:lower()
                if v:IsA("Model") and (n:find("customer") or n:find("pelanggan") or n:find("npc") or n:find("guest")) then
                    local root=v:FindFirstChild("HumanoidRootPart") or v:FindFirstChildOfClass("Part")
                    if root then
                        local vp,onScreen=Camera:WorldToViewportPoint(root.Position)
                        if onScreen and cfg.espCustomer then
                            local dot=Drawing.new("Circle"); dot.Radius=6
                            dot.Position=Vector2.new(vp.X,vp.Y)
                            dot.Color=Color3.fromRGB(255,200,0); dot.Filled=true
                            dot.Visible=true; dot.ZIndex=5
                            table.insert(espDrawings,dot)
                            local txt=Drawing.new("Text"); txt.Text=v.Name
                            txt.Position=Vector2.new(vp.X+8,vp.Y-6)
                            txt.Color=Color3.fromRGB(255,220,100); txt.Size=13
                            txt.Font=2; txt.Outline=true; txt.Visible=true
                            table.insert(espDrawings,txt)
                        end
                        if cfg.espOrder then
                            local order=v:FindFirstChild("Order") or v:FindFirstChild("Pesanan")
                            if order then
                                local vp2,on2=Camera:WorldToViewportPoint(root.Position+Vector3.new(0,2.5,0))
                                if on2 then
                                    local ot=Drawing.new("Text")
                                    ot.Text="📋 "..tostring(order.Value)
                                    ot.Position=Vector2.new(vp2.X,vp2.Y)
                                    ot.Color=Color3.fromRGB(100,220,255); ot.Size=12
                                    ot.Font=2; ot.Outline=true; ot.Visible=true
                                    table.insert(espDrawings,ot)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)
