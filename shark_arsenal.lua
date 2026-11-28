-- lang: Lua, file: shark_arsenal.lua, target: Roblox Arsenal

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Camera     = workspace.CurrentCamera
local lp         = Players.LocalPlayer

local old = lp.PlayerGui:FindFirstChild("SharkHub")
if old then old:Destroy() end

local char = lp.Character or lp.CharacterAdded:Wait()
local hum  = char:WaitForChild("Humanoid")
local hrp  = char:WaitForChild("HumanoidRootPart")
lp.CharacterAdded:Connect(function(c)
    char=c; hum=c:WaitForChild("Humanoid"); hrp=c:WaitForChild("HumanoidRootPart")
end)

local cfg = {
    aimbot=false, silentAim=false, norecoil=false,
    espBox=false, espTracer=false, espName=false, espDist=false,
    bhop=false, speed=false,
    fullbright=false, antiAfk=false,
    teamcheck=true,
    hitpart="Head",
    aimbotKey=Enum.UserInputType.MouseButton2,
    fov=120,
    showFov=true,
}

-- team check
local function sameTeam(p)
    if not cfg.teamcheck then return false end
    return lp.Team ~= nil and p.Team == lp.Team
end

-- target finder
local function getTarget()
    local best, bd = nil, math.huge
    local cx = Camera.ViewportSize.X/2
    local cy = Camera.ViewportSize.Y/2
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp and p.Character and not sameTeam(p) then
            local part = p.Character:FindFirstChild(cfg.hitpart)
            local hm   = p.Character:FindFirstChildOfClass("Humanoid")
            if part and hm and hm.Health > 0 then
                local pos, vis = Camera:WorldToViewportPoint(part.Position)
                if vis and pos.Z > 0 then
                    local d = math.sqrt((pos.X-cx)^2+(pos.Y-cy)^2)
                    local inFov = d <= (cfg.fov/2)
                    if inFov and d < bd then bd=d; best=p end
                end
            end
        end
    end
    return best
end

-- silent aim hook
local saHooked = false
local saOrigIndex
local function hookSilentAim()
    if saHooked then return end
    local ok, mt = pcall(getrawmetatable, Camera)
    if not ok then return end
    local ok2 = pcall(setreadonly, mt, false)
    if not ok2 then return end
    saOrigIndex = mt.__index
    mt.__newindex = function(self, k, v)
        if k == "CFrame" and cfg.silentAim then
            local t = getTarget()
            if t and t.Character then
                local part = t.Character:FindFirstChild(cfg.hitpart) or t.Character:FindFirstChild("Head")
                if part then
                    local orig = saOrigIndex(self,"CFrame")
                    v = CFrame.new(orig.Position, part.Position)
                end
            end
        end
        rawset(self, k, v)
    end
    saHooked = true
end
pcall(hookSilentAim)

-- ESP
local espData = {}
local function updateESP()
    for p, d in pairs(espData) do
        if not p or not p.Parent or not p.Character then
            for _, v in pairs(d) do pcall(function() v:Remove() end) end
            espData[p]=nil
        end
    end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp and p.Character and not sameTeam(p) then
            local root=p.Character:FindFirstChild("HumanoidRootPart")
            local head=p.Character:FindFirstChild("Head")
            local hm=p.Character:FindFirstChildOfClass("Humanoid")
            if root and head and hm and hm.Health>0 then
                if not espData[p] then
                    local box=Drawing.new("Square")
                    box.Color=Color3.fromRGB(220,60,60); box.Thickness=1; box.Filled=false
                    local tracer=Drawing.new("Line")
                    tracer.Color=Color3.fromRGB(220,60,60); tracer.Thickness=1
                    local name=Drawing.new("Text")
                    name.Color=Color3.fromRGB(255,255,255); name.Size=13; name.Center=true; name.Outline=true
                    local dist=Drawing.new("Text")
                    dist.Color=Color3.fromRGB(180,180,180); dist.Size=11; dist.Center=true; dist.Outline=true
                    espData[p]={box=box,tracer=tracer,name=name,dist=dist}
                end
                local d=espData[p]
                local top,tv=Camera:WorldToViewportPoint(head.Position+Vector3.new(0,0.7,0))
                local bot,_ =Camera:WorldToViewportPoint(root.Position-Vector3.new(0,2.5,0))
                local vis=tv and top.Z>0
                local bh=math.abs(top.Y-bot.Y); local bw=bh*0.5
                local distance=hrp and math.floor((hrp.Position-root.Position).Magnitude) or 0
                d.box.Visible=vis and cfg.espBox
                d.tracer.Visible=vis and cfg.espTracer
                d.name.Visible=vis and cfg.espName
                d.dist.Visible=vis and cfg.espDist
                if vis then
                    d.box.Size=Vector2.new(bw,bh)
                    d.box.Position=Vector2.new(top.X-bw/2,top.Y)
                    d.tracer.From=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y)
                    d.tracer.To=Vector2.new(top.X,bot.Y)
                    d.name.Text=p.DisplayName
                    d.name.Position=Vector2.new(top.X,top.Y-15)
                    d.dist.Text=distance.."m"
                    d.dist.Position=Vector2.new(top.X,bot.Y+2)
                end
            end
        end
    end
end

-- FOV circle
local fovCircle = Drawing.new("Circle")
fovCircle.Visible=false; fovCircle.Filled=false
fovCircle.Color=Color3.fromRGB(255,255,255); fovCircle.Thickness=1; fovCircle.NumSides=64
local function updateFovCircle()
    fovCircle.Visible = cfg.showFov
    fovCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    fovCircle.Radius = cfg.fov/2
end

-- GUI
local sg=Instance.new("ScreenGui")
sg.Name="SharkHub"; sg.ResetOnSpawn=false
sg.DisplayOrder=999; sg.IgnoreGuiInset=true; sg.Parent=lp.PlayerGui

local win=Instance.new("Frame")
win.Size=UDim2.new(0,280,0,370)
win.Position=UDim2.new(0,50,0,50)
win.BackgroundColor3=Color3.fromRGB(28,28,32)
win.BorderSizePixel=0; win.Active=true; win.Draggable=true; win.Parent=sg
Instance.new("UICorner").Parent=win

-- toggle menu with Insert
UIS.InputBegan:Connect(function(inp, gpe)
    if inp.KeyCode == Enum.KeyCode.Insert then
        win.Visible = not win.Visible
    end
end)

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
logo.Text="🦈 SHARK HUB  |  Arsenal"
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

local sidebar=Instance.new("Frame")
sidebar.Size=UDim2.new(0,80,1,-36); sidebar.Position=UDim2.new(0,0,0,36)
sidebar.BackgroundColor3=Color3.fromRGB(20,20,24)
sidebar.BorderSizePixel=0; sidebar.Parent=win
Instance.new("UICorner").Parent=sidebar
local sbfix=Instance.new("Frame")
sbfix.Size=UDim2.new(0.5,0,1,0); sbfix.Position=UDim2.new(0.5,0,0,0)
sbfix.BackgroundColor3=Color3.fromRGB(20,20,24); sbfix.BorderSizePixel=0; sbfix.Parent=sidebar

local content=Instance.new("Frame")
content.Size=UDim2.new(1,-88,1,-44)
content.Position=UDim2.new(0,84,0,40)
content.BackgroundTransparency=1; content.Parent=win

local tabs={"Combat","Visuals","Movement","Misc"}
local tabBtns,tabPages={},{}

local function setTab(name)
    for _,t in pairs(tabs) do
        tabBtns[t].BackgroundColor3=t==name and Color3.fromRGB(45,30,110) or Color3.fromRGB(20,20,24)
        tabBtns[t].TextColor3=t==name and Color3.fromRGB(220,210,255) or Color3.fromRGB(100,100,120)
        tabPages[t].Visible=(t==name)
    end
end

for i,name in ipairs(tabs) do
    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,-4,0,34); btn.Position=UDim2.new(0,2,0,(i-1)*40+8)
    btn.BackgroundColor3=Color3.fromRGB(20,20,24)
    btn.Text=name; btn.TextColor3=Color3.fromRGB(100,100,120)
    btn.TextSize=11; btn.Font=Enum.Font.GothamBold
    btn.BorderSizePixel=0; btn.Parent=sidebar
    Instance.new("UICorner").Parent=btn
    tabBtns[name]=btn

    local page=Instance.new("ScrollingFrame")
    page.Size=UDim2.new(1,0,1,0)
    page.BackgroundTransparency=1; page.BorderSizePixel=0
    page.ScrollBarThickness=3
    page.ScrollBarImageColor3=Color3.fromRGB(80,60,160)
    page.Visible=false; page.Parent=content
    local ul=Instance.new("UIListLayout")
    ul.SortOrder=Enum.SortOrder.LayoutOrder; ul.Padding=UDim.new(0,3); ul.Parent=page
    tabPages[name]=page
    btn.MouseButton1Click:Connect(function() setTab(name) end)
end

local function makeSep(page, text)
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,0,0,20); l.BackgroundTransparency=1
    l.Text="  "..text; l.TextColor3=Color3.fromRGB(80,70,130)
    l.TextSize=10; l.Font=Enum.Font.GothamBold
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.LayoutOrder=#page:GetChildren(); l.Parent=page
end

local function makeToggle(page, label, key, onCb, offCb)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,34)
    row.BackgroundColor3=Color3.fromRGB(34,34,40)
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.Parent=page
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel")
    lbl.Size=UDim2.new(1,-50,1,0); lbl.Position=UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency=1; lbl.Text=label
    lbl.TextColor3=Color3.fromRGB(180,175,210)
    lbl.TextSize=11; lbl.Font=Enum.Font.GothamBold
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

local function makeSelector(page, label, options, onSelect)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,34)
    row.BackgroundColor3=Color3.fromRGB(34,34,40)
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.Parent=page
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel")
    lbl.Size=UDim2.new(0.5,0,1,0); lbl.Position=UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency=1; lbl.Text=label
    lbl.TextColor3=Color3.fromRGB(180,175,210)
    lbl.TextSize=11; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Parent=row
    local idx=1
    local val=Instance.new("TextButton")
    val.Size=UDim2.new(0,90,0,22); val.Position=UDim2.new(1,-96,0.5,-11)
    val.BackgroundColor3=Color3.fromRGB(50,40,80)
    val.Text=options[1]; val.TextColor3=Color3.fromRGB(200,190,255)
    val.TextSize=10; val.Font=Enum.Font.GothamBold
    val.BorderSizePixel=0; val.Parent=row
    Instance.new("UICorner").Parent=val
    val.MouseButton1Click:Connect(function()
        idx=idx%#options+1; val.Text=options[idx]
        if onSelect then onSelect(options[idx]) end
    end)
end

local function makeFovSlider(page)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,46)
    row.BackgroundColor3=Color3.fromRGB(34,34,40)
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.Parent=page
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel")
    lbl.Size=UDim2.new(1,0,0,20); lbl.Position=UDim2.new(0,10,0,2)
    lbl.BackgroundTransparency=1
    lbl.Text="FOV: "..cfg.fov
    lbl.TextColor3=Color3.fromRGB(180,175,210)
    lbl.TextSize=11; lbl.Font=Enum.Font.GothamBold
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Parent=row
    local track=Instance.new("Frame")
    track.Size=UDim2.new(1,-20,0,6); track.Position=UDim2.new(0,10,0,30)
    track.BackgroundColor3=Color3.fromRGB(50,50,60); track.BorderSizePixel=0; track.Parent=row
    Instance.new("UICorner").Parent=track
    local fill=Instance.new("Frame")
    fill.Size=UDim2.new(cfg.fov/400,0,1,0)
    fill.BackgroundColor3=Color3.fromRGB(80,60,160); fill.BorderSizePixel=0; fill.Parent=track
    Instance.new("UICorner").Parent=fill
    local knob=Instance.new("TextButton")
    knob.Size=UDim2.new(0,14,0,14); knob.AnchorPoint=Vector2.new(0.5,0.5)
    knob.Position=UDim2.new(cfg.fov/400,0,0.5,0)
    knob.BackgroundColor3=Color3.fromRGB(140,100,255); knob.Text=""
    knob.BorderSizePixel=0; knob.Parent=track
    Instance.new("UICorner").Parent=knob
    local dragging=false
    knob.MouseButton1Down:Connect(function() dragging=true end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType==Enum.UserInputType.MouseMovement then
            local rel=i.Position.X - track.AbsolutePosition.X
            local pct=math.clamp(rel/track.AbsoluteSize.X,0,1)
            cfg.fov=math.floor(pct*400)
            fill.Size=UDim2.new(pct,0,1,0)
            knob.Position=UDim2.new(pct,0,0.5,0)
            lbl.Text="FOV: "..cfg.fov
        end
    end)
end

-- COMBAT TAB
local cp=tabPages["Combat"]
makeSep(cp,"AIM")
makeToggle(cp,"Aimbot","aimbot")
makeToggle(cp,"Silent Aim","silentAim")
makeToggle(cp,"No Recoil","norecoil")
makeSep(cp,"HIT PART")
makeSelector(cp,"Target",{"Head","Torso","HumanoidRootPart"},function(v) cfg.hitpart=v end)
makeSep(cp,"AIMBOT KEY")
makeSelector(cp,"Key",{"RMB","LMB","Q","F"},function(v)
    if v=="RMB" then cfg.aimbotKey=Enum.UserInputType.MouseButton2
    elseif v=="LMB" then cfg.aimbotKey=Enum.UserInputType.MouseButton1
    elseif v=="Q" then cfg.aimbotKey=Enum.KeyCode.Q
    elseif v=="F" then cfg.aimbotKey=Enum.KeyCode.F
    end
end)
makeSep(cp,"FOV")
makeToggle(cp,"Show FOV Circle","showFov")
makeFovSlider(cp)

-- VISUALS TAB
local vp=tabPages["Visuals"]
makeSep(vp,"ESP")
makeToggle(vp,"Box ESP","espBox")
makeToggle(vp,"Tracer ESP","espTracer")
makeToggle(vp,"Names ESP","espName")
makeToggle(vp,"Distance ESP","espDist")
makeSep(vp,"FILTER")
makeToggle(vp,"Team Check","teamcheck")

-- MOVEMENT TAB
local mp=tabPages["Movement"]
makeSep(mp,"MOVEMENT")
makeToggle(mp,"Bhop","bhop")
makeToggle(mp,"Speed Hack","speed",nil,function()
    if char then local h=char:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=16 end end
end)

-- MISC TAB
local xp=tabPages["Misc"]
makeSep(xp,"WORLD")
makeToggle(xp,"Full Bright","fullbright",
    function() game:GetService("Lighting").Brightness=10; game:GetService("Lighting").ClockTime=14 end,
    function() game:GetService("Lighting").Brightness=1; game:GetService("Lighting").ClockTime=12 end)
makeToggle(xp,"Anti AFK","antiAfk")
local hint=Instance.new("TextLabel")
hint.Size=UDim2.new(1,0,0,30); hint.BackgroundTransparency=1
hint.Text="[Insert] = toggle menu"
hint.TextColor3=Color3.fromRGB(80,70,130); hint.TextSize=10
hint.Font=Enum.Font.Gotham; hint.LayoutOrder=99; hint.Parent=xp

setTab("Combat")

-- AIMBOT HOLD
local aimbotActive=false
UIS.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then return end
    local hit=(inp.UserInputType==cfg.aimbotKey) or (inp.KeyCode==cfg.aimbotKey)
    if hit then aimbotActive=true end
end)
UIS.InputEnded:Connect(function(inp)
    local hit=(inp.UserInputType==cfg.aimbotKey) or (inp.KeyCode==cfg.aimbotKey)
    if hit then aimbotActive=false end
end)

-- HEARTBEAT
local htick=0
RunService.Heartbeat:Connect(function(dt)
    htick=htick+dt
    -- aimbot hold
    if cfg.aimbot and aimbotActive then
        local t=getTarget()
        if t and t.Character then
            local part=t.Character:FindFirstChild(cfg.hitpart) or t.Character:FindFirstChild("Head")
            if part then Camera.CFrame=CFrame.new(Camera.CFrame.Position, part.Position) end
        end
    end
    if cfg.bhop and hum and hum.FloorMaterial~=Enum.Material.Air then hum.Jump=true end
    if cfg.speed and hum then hum.WalkSpeed=80 end
    if htick>=0.05 then
        htick=0
        updateESP()
        updateFovCircle()
    end
end)
