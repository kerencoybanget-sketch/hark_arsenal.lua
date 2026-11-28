-- lang: Lua, file: shark_sks.lua, target: Roblox Silent Killer Simulator
-- v6: fixed silent aim, bodies, optimized heartbeat, clean UI

local _G_ok, _G_err = pcall(function()

-- ═══════════════════════════════════════════════
-- SERVICES
-- ═══════════════════════════════════════════════
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local WS         = game:GetService("Workspace")
local lp         = Players.LocalPlayer
local pg         = lp:WaitForChild("PlayerGui", 10) or lp:FindFirstChildOfClass("PlayerGui") or lp.PlayerGui
local Light      = game:GetService("Lighting")
local Cam; task.spawn(function() Cam = WS.CurrentCamera or WS:WaitForChild("Camera", 10) end)
task.wait(0.1); if not Cam then Cam = WS.CurrentCamera end

-- cleanup
pcall(function()
    game:GetService("CoreGui"):FindFirstChild("SharkSKS") and game:GetService("CoreGui").SharkSKS:Destroy()
    pg:FindFirstChild("SharkSKS") and pg.SharkSKS:Destroy()
end)

-- ═══════════════════════════════════════════════
-- STATE
-- ═══════════════════════════════════════════════
local cfg = {
    sa=false, sabone="Head", safov=120,
    skip=false,
    bringall=false, clean=false, sell=false, lever=false,
    espT=false, espG=false, espB=false, espL=false,
    chams=false, bright=false, nofog=false,
    stamina=false,
    speed=false, spd=60,
    jump=false, jmp=80,
    nc=false, fly=false, flyspd=60,
    afk=false,
}

local char, hum, hrp
local function grab(c)
    char=c
    hum=c:FindFirstChildOfClass("Humanoid")
    hrp=c:FindFirstChild("HumanoidRootPart")
    if not hum then task.spawn(function() hum=c:WaitForChild("Humanoid",5) end) end
    if not hrp then task.spawn(function() hrp=c:WaitForChild("HumanoidRootPart",5) end) end
end
pcall(function() grab(lp.Character or lp.CharacterAdded:Wait()) end)
lp.CharacterAdded:Connect(function(c) pcall(grab,c) end)

-- ═══════════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════════
local function dist2d(pos)
    if not Cam then Cam = WS.CurrentCamera end
    if not Cam then return 9e9 end
    local vp, vis = Cam:WorldToViewportPoint(pos)
    if not vis then return 9e9 end
    local cx,cy = Cam.ViewportSize.X/2, Cam.ViewportSize.Y/2
    return math.sqrt((vp.X-cx)^2 + (vp.Y-cy)^2)
end

local function getNearestEnemy()
    local best, bd = nil, cfg.safov
    for _, p in pairs(Players:GetPlayers()) do
        if p == lp then continue end
        local c = p.Character; if not c then continue end
        local h = c:FindFirstChildOfClass("Humanoid"); if not h or h.Health <= 0 then continue end
        local r = c:FindFirstChild("HumanoidRootPart"); if not r then continue end
        local d = dist2d(r.Position)
        if d < bd then bd=d; best=p end
    end
    return best
end

-- ═══════════════════════════════════════════════
-- SILENT AIM
-- ═══════════════════════════════════════════════
local saConn
local function saStart()
    saConn = UIS.InputBegan:Connect(function(inp, gpe)
        if gpe or inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        local enemy = getNearestEnemy(); if not enemy then return end
        local c = enemy.Character; if not c then return end
        local part = c:FindFirstChild(cfg.sabone) or c:FindFirstChild("HumanoidRootPart")
        if not part then return end
        local orig = Cam.CFrame
        Cam.CFrame = CFrame.new(Cam.CFrame.Position, part.Position)
        task.defer(function() Cam.CFrame = orig end)
    end)
end
local function saStop() if saConn then saConn:Disconnect(); saConn=nil end end

-- ═══════════════════════════════════════════════
-- FLY
-- ═══════════════════════════════════════════════
local function flyStart()
    if not hrp or hrp:FindFirstChild("SKbv") then return end
    local bv=Instance.new("BodyVelocity"); bv.Name="SKbv"
    bv.MaxForce=Vector3.new(1e5,1e5,1e5); bv.Velocity=Vector3.zero; bv.Parent=hrp
    local bg=Instance.new("BodyGyro"); bg.Name="SKbg"
    bg.MaxTorque=Vector3.new(1e5,1e5,1e5); bg.D=100; bg.Parent=hrp
end
local function flyStop()
    pcall(function()
        if not hrp then return end
        for _,n in pairs({"SKbv","SKbg"}) do
            local x=hrp:FindFirstChild(n); if x then x:Destroy() end
        end
    end)
end

-- ═══════════════════════════════════════════════
-- NOCLIP
-- ═══════════════════════════════════════════════
local ncConn
local function ncStart()
    ncConn = RunService.Stepped:Connect(function()
        if not char then return end
        for _,p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide=false end
        end
    end)
end
local function ncStop()
    if ncConn then ncConn:Disconnect(); ncConn=nil end
    pcall(function()
        if not char then return end
        for _,p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide=true end
        end
    end)
end

-- ═══════════════════════════════════════════════
-- CHAMS
-- ═══════════════════════════════════════════════
local chamObjs={}
local function chamSet(on)
    for _,s in pairs(chamObjs) do pcall(function() s:Destroy() end) end; chamObjs={}
    if not on then return end
    for _,p in pairs(Players:GetPlayers()) do
        if p==lp or not p.Character then continue end
        for _,part in pairs(p.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                local s=Instance.new("SelectionBox")
                s.Adornee=part; s.Color3=Color3.fromRGB(220,40,40)
                s.LineThickness=0.04; s.SurfaceTransparency=0.7
                s.SurfaceColor3=Color3.fromRGB(220,40,40); s.Parent=part
                chamObjs[#chamObjs+1]=s
            end
        end
    end
end

-- ═══════════════════════════════════════════════
-- ESP  (BillboardGui, no Drawing)
-- ═══════════════════════════════════════════════
local espObjs={}
local function espClear()
    for _,b in pairs(espObjs) do pcall(function() b:Destroy() end) end; espObjs={}
end
local function espAdd(part,txt,col)
    local bb=Instance.new("BillboardGui")
    bb.Size=UDim2.new(0,110,0,22); bb.StudsOffset=Vector3.new(0,2.4,0)
    bb.AlwaysOnTop=true; bb.Parent=part
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,0,1,0)
    lb.BackgroundTransparency=1; lb.Text=txt; lb.TextColor3=col
    lb.TextSize=12; lb.Font=Enum.Font.GothamBold; lb.TextStrokeTransparency=0; lb.Parent=bb
    espObjs[#espObjs+1]=bb
end

-- ═══════════════════════════════════════════════
-- BODIES / WORLD SCAN
-- ═══════════════════════════════════════════════
local origBr=Light.Brightness; local origAmb=Light.Ambient
local origFE=Light.FogEnd; local origFS=Light.FogStart

local function nameHas(obj, ...)
    local n=obj.Name:lower()
    for _,t in pairs({...}) do if n:find(t,1,true) then return true end end
    return false
end

local function findTruck()
    if not hrp then return nil end
    local best,bd=nil,math.huge
    for _,v in pairs(WS:GetDescendants()) do
        if nameHas(v,"truck","sell","crate","body_drop","deposit") then
            local pos
            if v:IsA("BasePart") then pos=v.Position
            elseif v:IsA("Model") and v.PrimaryPart then pos=v.PrimaryPart.Position
            else continue end
            local d=(hrp.Position-pos).Magnitude
            if d<bd then bd=d; best={obj=v,pos=pos} end
        end
    end
    return best
end

local function bringBody(body)
    local truck=findTruck(); if not truck then return end
    local root=body:FindFirstChild("HumanoidRootPart") or body:FindFirstChildOfClass("BasePart")
    if root then
        root.CFrame=CFrame.new(truck.pos+Vector3.new(0,3,0))
    end
end

local function getAllBodies()
    local r={}
    for _,v in pairs(WS:GetDescendants()) do
        if v:IsA("Model") and nameHas(v,"body","dead","corpse","victim","npc","target") then
            local h=v:FindFirstChildOfClass("Humanoid")
            if h and h.Health<=0 then r[#r+1]=v end
        end
    end
    return r
end

local function doLever()
    for _,v in pairs(WS:GetDescendants()) do
        if nameHas(v,"lever","switch","hideout","door") then
            local part=v:IsA("Model") and (v.PrimaryPart or v:FindFirstChildOfClass("BasePart")) or (v:IsA("BasePart") and v)
            if not part or not hrp then continue end
            if (hrp.Position-part.Position).Magnitude > 20 then continue end
            local pp=v:FindFirstChildOfClass("ProximityPrompt") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ProximityPrompt",true))
            if pp then pcall(function() pp:InputHoldBegin() task.delay(0.1,function() pp:InputHoldEnd() end) end) end
            local cd=v:FindFirstChildOfClass("ClickDetector") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ClickDetector",true))
            if cd then pcall(function() fireClickDetector(cd) end) end
        end
    end
end

-- ═══════════════════════════════════════════════
-- GUI
-- ═══════════════════════════════════════════════
local W,H,SB,TB = 460,390,108,32

local C = {
    bg     = Color3.fromRGB(11,11,16),
    bg2    = Color3.fromRGB(7,7,12),
    row    = Color3.fromRGB(18,18,26),
    rowOn  = Color3.fromRGB(25,10,10),
    acc    = Color3.fromRGB(185,30,30),
    accDim = Color3.fromRGB(55,15,15),
    txt    = Color3.fromRGB(200,200,218),
    sub    = Color3.fromRGB(85,85,105),
    white  = Color3.new(1,1,1),
}

local sg=Instance.new("ScreenGui"); sg.Name="SharkSKS"; sg.ResetOnSpawn=false
sg.DisplayOrder=9999; sg.IgnoreGuiInset=true; sg.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local ok2=pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not ok2 then sg.Parent=pg end

-- root frame
local root=Instance.new("Frame"); root.Size=UDim2.new(0,W,0,H)
root.Position=UDim2.new(0.5,-W/2,0.5,-H/2); root.BackgroundColor3=C.bg
root.BorderSizePixel=0; root.Active=true; root.Draggable=true; root.ZIndex=10; root.Parent=sg
local cr=Instance.new("UICorner"); cr.CornerRadius=UDim.new(0,8); cr.Parent=root
local str=Instance.new("UIStroke"); str.Color=C.acc; str.Thickness=1.2; str.Parent=root

-- topbar
local top=Instance.new("Frame"); top.Size=UDim2.new(1,0,0,TB)
top.BackgroundColor3=C.bg2; top.BorderSizePixel=0; top.ZIndex=11; top.Parent=root
local tCr=Instance.new("UICorner"); tCr.CornerRadius=UDim.new(0,8); tCr.Parent=top
local tFix=Instance.new("Frame"); tFix.Size=UDim2.new(1,0,0,8); tFix.Position=UDim2.new(0,0,1,-8)
tFix.BackgroundColor3=C.bg2; tFix.BorderSizePixel=0; tFix.ZIndex=11; tFix.Parent=top

local redBar=Instance.new("Frame"); redBar.Size=UDim2.new(0,3,0.6,0); redBar.Position=UDim2.new(0,0,0.2,0)
redBar.BackgroundColor3=C.acc; redBar.BorderSizePixel=0; redBar.ZIndex=12; redBar.Parent=top

local tLogo=Instance.new("TextLabel"); tLogo.Size=UDim2.new(1,-38,1,0); tLogo.Position=UDim2.new(0,10,0,0)
tLogo.BackgroundTransparency=1; tLogo.Text="🔫  SHARK HUB  ·  Silent Killer Sim"
tLogo.TextColor3=Color3.fromRGB(215,55,55); tLogo.TextSize=11; tLogo.Font=Enum.Font.GothamBold
tLogo.TextXAlignment=Enum.TextXAlignment.Left; tLogo.ZIndex=12; tLogo.Parent=top

local xBtn=Instance.new("TextButton"); xBtn.Size=UDim2.new(0,20,0,20); xBtn.Position=UDim2.new(1,-26,0.5,-10)
xBtn.BackgroundColor3=Color3.fromRGB(130,22,22); xBtn.Text="✕"; xBtn.TextColor3=C.white
xBtn.TextSize=10; xBtn.Font=Enum.Font.GothamBold; xBtn.BorderSizePixel=0; xBtn.ZIndex=13; xBtn.Parent=top
Instance.new("UICorner").Parent=xBtn
xBtn.MouseButton1Click:Connect(function() root.Visible=false end)

-- sidebar
local sb=Instance.new("Frame"); sb.Size=UDim2.new(0,SB,1,-TB); sb.Position=UDim2.new(0,0,0,TB)
sb.BackgroundColor3=C.bg2; sb.BorderSizePixel=0; sb.ZIndex=11; sb.Parent=root
local sbCr=Instance.new("UICorner"); sbCr.CornerRadius=UDim.new(0,8); sbCr.Parent=sb
local sbFix=Instance.new("Frame"); sbFix.Size=UDim2.new(0,8,1,0); sbFix.Position=UDim2.new(1,-8,0,0)
sbFix.BackgroundColor3=C.bg2; sbFix.BorderSizePixel=0; sbFix.ZIndex=11; sbFix.Parent=sb
local sbList=Instance.new("UIListLayout"); sbList.SortOrder=Enum.SortOrder.LayoutOrder; sbList.Padding=UDim.new(0,2); sbList.Parent=sb
local sbPad=Instance.new("UIPadding"); sbPad.PaddingTop=UDim.new(0,10); sbPad.PaddingLeft=UDim.new(0,5); sbPad.PaddingRight=UDim.new(0,5); sbPad.Parent=sb

-- content area
local ca=Instance.new("Frame"); ca.Size=UDim2.new(1,-SB-4,1,-TB-20); ca.Position=UDim2.new(0,SB+4,0,TB+2)
ca.BackgroundTransparency=1; ca.ZIndex=11; ca.Parent=root

-- hint
local hint=Instance.new("TextLabel"); hint.Size=UDim2.new(1,-SB,0,18); hint.Position=UDim2.new(0,SB,1,-18)
hint.BackgroundTransparency=1; hint.Text="[Insert] show/hide  ·  [V] shift lock"
hint.TextColor3=C.sub; hint.TextSize=9; hint.Font=Enum.Font.Gotham; hint.ZIndex=11; hint.Parent=root

-- ── tabs & pages ──────────────────────────────
local pages={} local tabs={}

local function makePage(name)
    local sf=Instance.new("ScrollingFrame"); sf.Name=name; sf.Size=UDim2.new(1,0,1,0)
    sf.BackgroundTransparency=1; sf.BorderSizePixel=0; sf.ScrollBarThickness=2
    sf.ScrollBarImageColor3=C.acc; sf.CanvasSize=UDim2.new(0,0,0,0)
    sf.AutomaticCanvasSize=Enum.AutomaticSize.Y; sf.Visible=false; sf.ZIndex=12; sf.Parent=ca
    local ul=Instance.new("UIListLayout"); ul.SortOrder=Enum.SortOrder.LayoutOrder; ul.Padding=UDim.new(0,3); ul.Parent=sf
    local pad=Instance.new("UIPadding"); pad.PaddingRight=UDim.new(0,5); pad.PaddingTop=UDim.new(0,2); pad.Parent=sf
    pages[name]=sf
end

local function pickTab(name)
    for n,p in pairs(pages) do p.Visible=(n==name) end
    for n,tb in pairs(tabs) do
        local on=(n==name)
        tb.f.BackgroundColor3  = on and C.acc     or C.row
        tb.ic.TextColor3       = on and C.white    or C.sub
        tb.tx.TextColor3       = on and C.white    or C.sub
        tb.bar.BackgroundColor3= on and C.white    or C.acc
    end
end

local function makeTab(icon,label,name)
    local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,36); f.BackgroundColor3=C.row
    f.BorderSizePixel=0; f.ZIndex=12; f.Parent=sb
    Instance.new("UICorner").Parent=f

    local bar=Instance.new("Frame"); bar.Size=UDim2.new(0,3,0.5,0); bar.Position=UDim2.new(0,0,0.25,0)
    bar.BackgroundColor3=C.acc; bar.BorderSizePixel=0; bar.ZIndex=13; bar.Parent=f
    Instance.new("UICorner").Parent=bar

    local ic=Instance.new("TextLabel"); ic.Size=UDim2.new(0,24,1,0); ic.Position=UDim2.new(0,8,0,0)
    ic.BackgroundTransparency=1; ic.Text=icon; ic.TextSize=15; ic.Font=Enum.Font.GothamBold
    ic.TextColor3=C.sub; ic.ZIndex=13; ic.Parent=f

    local tx=Instance.new("TextLabel"); tx.Size=UDim2.new(1,-36,1,0); tx.Position=UDim2.new(0,34,0,0)
    tx.BackgroundTransparency=1; tx.Text=label; tx.TextSize=10; tx.Font=Enum.Font.GothamBold
    tx.TextColor3=C.sub; tx.TextXAlignment=Enum.TextXAlignment.Left; tx.ZIndex=13; tx.Parent=f

    local hit=Instance.new("TextButton"); hit.Size=UDim2.new(1,0,1,0); hit.BackgroundTransparency=1
    hit.Text=""; hit.ZIndex=14; hit.Parent=f
    hit.MouseButton1Click:Connect(function() pickTab(name) end)
    tabs[name]={f=f,ic=ic,tx=tx,bar=bar}
end

makePage("Combat"); makePage("Bodies"); makePage("ESP"); makePage("Player")
makeTab("🎯","Combat","Combat"); makeTab("💀","Bodies","Bodies")
makeTab("👁 ","ESP","ESP"); makeTab("🧍","Player","Player")
pickTab("Combat")

-- ── widget builders ───────────────────────────
local function sep(page, label)
    local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,22); f.BackgroundTransparency=1
    f.LayoutOrder=#page:GetChildren(); f.ZIndex=13; f.Parent=page
    local ln=Instance.new("Frame"); ln.Size=UDim2.new(1,0,0,1); ln.Position=UDim2.new(0,0,0.5,0)
    ln.BackgroundColor3=Color3.fromRGB(38,16,16); ln.BorderSizePixel=0; ln.ZIndex=14; ln.Parent=f
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(0,0,1,0); lb.AutomaticSize=Enum.AutomaticSize.X
    lb.Position=UDim2.new(0,4,0,0); lb.BackgroundColor3=C.bg
    lb.Text="  "..label.."  "; lb.TextColor3=C.acc; lb.TextSize=9; lb.Font=Enum.Font.GothamBold; lb.ZIndex=15; lb.Parent=f
end

local function tog(page, label, sub, key, cb)
    local h = (sub and sub~="") and 40 or 32
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,h); row.BackgroundColor3=C.row
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row

    local lbar=Instance.new("Frame"); lbar.Size=UDim2.new(0,3,0.55,0); lbar.Position=UDim2.new(0,0,0.225,0)
    lbar.BackgroundColor3=C.acc; lbar.BorderSizePixel=0; lbar.Visible=false; lbar.ZIndex=14; lbar.Parent=row
    Instance.new("UICorner").Parent=lbar

    local lb=Instance.new("TextLabel"); lb.Position=UDim2.new(0,10,0,sub and sub~="" and 4 or 0)
    lb.Size=UDim2.new(1,-54,0,sub and sub~="" and 18 or h)
    lb.BackgroundTransparency=1; lb.Text=label; lb.TextColor3=C.txt; lb.TextSize=11
    lb.Font=Enum.Font.GothamBold; lb.TextXAlignment=Enum.TextXAlignment.Left; lb.ZIndex=14; lb.Parent=row

    if sub and sub~="" then
        local sl=Instance.new("TextLabel"); sl.Position=UDim2.new(0,10,0,22); sl.Size=UDim2.new(1,-54,0,14)
        sl.BackgroundTransparency=1; sl.Text=sub; sl.TextColor3=C.sub; sl.TextSize=9
        sl.Font=Enum.Font.Gotham; sl.TextXAlignment=Enum.TextXAlignment.Left; sl.ZIndex=14; sl.Parent=row
    end

    -- pill
    local pill=Instance.new("Frame"); pill.Size=UDim2.new(0,34,0,16); pill.Position=UDim2.new(1,-42,0.5,-8)
    pill.BackgroundColor3=C.accDim; pill.BorderSizePixel=0; pill.ZIndex=14; pill.Parent=row
    Instance.new("UICorner").Parent=pill
    local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,10,0,10); knob.Position=UDim2.new(0,3,0.5,-5)
    knob.BackgroundColor3=Color3.fromRGB(90,60,60); knob.BorderSizePixel=0; knob.ZIndex=15; knob.Parent=pill
    Instance.new("UICorner").Parent=knob

    local hit=Instance.new("TextButton"); hit.Size=UDim2.new(1,0,1,0); hit.BackgroundTransparency=1
    hit.Text=""; hit.ZIndex=16; hit.Parent=row
    local on=false
    hit.MouseButton1Click:Connect(function()
        on=not on; cfg[key]=on
        pill.BackgroundColor3     = on and C.acc    or C.accDim
        knob.BackgroundColor3     = on and C.white  or Color3.fromRGB(90,60,60)
        knob.Position             = on and UDim2.new(1,-13,0.5,-5) or UDim2.new(0,3,0.5,-5)
        row.BackgroundColor3      = on and C.rowOn  or C.row
        lbar.Visible              = on
        lb.TextColor3             = on and C.white  or C.txt
        if cb then task.spawn(function() pcall(cb,on) end) end
    end)
end

local function sld(page,label,key,mn,mx,def)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,48); row.BackgroundColor3=C.row
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,-48,0,20); lb.Position=UDim2.new(0,10,0,4)
    lb.BackgroundTransparency=1; lb.Text=label; lb.TextColor3=C.txt; lb.TextSize=11; lb.Font=Enum.Font.GothamBold
    lb.TextXAlignment=Enum.TextXAlignment.Left; lb.ZIndex=14; lb.Parent=row
    local vl=Instance.new("TextLabel"); vl.Size=UDim2.new(0,38,0,20); vl.Position=UDim2.new(1,-44,0,4)
    vl.BackgroundTransparency=1; vl.Text=tostring(def); vl.TextColor3=C.acc; vl.TextSize=11
    vl.Font=Enum.Font.GothamBold; vl.TextXAlignment=Enum.TextXAlignment.Right; vl.ZIndex=14; vl.Parent=row
    local track=Instance.new("Frame"); track.Size=UDim2.new(1,-20,0,4); track.Position=UDim2.new(0,10,0,34)
    track.BackgroundColor3=C.accDim; track.BorderSizePixel=0; track.ZIndex=14; track.Parent=row
    Instance.new("UICorner").Parent=track
    local pct=(def-mn)/(mx-mn)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(pct,0,1,0); fill.BackgroundColor3=C.acc
    fill.BorderSizePixel=0; fill.ZIndex=15; fill.Parent=track; Instance.new("UICorner").Parent=fill
    local knob=Instance.new("TextButton"); knob.Size=UDim2.new(0,12,0,12); knob.Position=UDim2.new(pct,-6,0.5,-6)
    knob.BackgroundColor3=C.white; knob.Text=""; knob.BorderSizePixel=0; knob.ZIndex=16; knob.Parent=track
    Instance.new("UICorner").Parent=knob
    cfg[key]=def; local drag=false
    knob.MouseButton1Down:Connect(function() drag=true end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    game:GetService("RunService").RenderStepped:Connect(function()
        if not drag then return end
        local mx2=track.AbsolutePosition.X+track.AbsoluteSize.X
        local mn2=track.AbsolutePosition.X
        local rel=math.clamp((UIS:GetMouseLocation().X-mn2)/(mx2-mn2),0,1)
        local val=math.floor(mn+rel*(mx-mn)); cfg[key]=val
        fill.Size=UDim2.new(rel,0,1,0); knob.Position=UDim2.new(rel,-6,0.5,-6); vl.Text=tostring(val)
    end)
end

local function pbtn(page,label,col,cb)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(1,0,0,30)
    b.BackgroundColor3=col or C.acc; b.Text=label; b.TextColor3=C.white
    b.TextSize=11; b.Font=Enum.Font.GothamBold; b.BorderSizePixel=0
    b.LayoutOrder=#page:GetChildren(); b.ZIndex=13; b.Parent=page
    Instance.new("UICorner").Parent=b
    b.MouseButton1Click:Connect(function() task.spawn(function() pcall(cb) end) end)
end

local function dd(page,label,key,opts)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,32); row.BackgroundColor3=C.row
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(0.52,0,1,0); lb.Position=UDim2.new(0,10,0,0)
    lb.BackgroundTransparency=1; lb.Text=label; lb.TextColor3=C.txt; lb.TextSize=11
    lb.Font=Enum.Font.GothamBold; lb.TextXAlignment=Enum.TextXAlignment.Left; lb.ZIndex=14; lb.Parent=row
    local idx=1; cfg[key]=opts[idx]
    local vb=Instance.new("TextButton"); vb.Size=UDim2.new(0,90,0,22); vb.Position=UDim2.new(1,-96,0.5,-11)
    vb.BackgroundColor3=C.accDim; vb.Text=opts[idx]; vb.TextColor3=C.txt
    vb.TextSize=10; vb.Font=Enum.Font.GothamBold; vb.BorderSizePixel=0; vb.ZIndex=14; vb.Parent=row
    Instance.new("UICorner").Parent=vb
    vb.MouseButton1Click:Connect(function()
        idx=idx%#opts+1; cfg[key]=opts[idx]; vb.Text=opts[idx]
    end)
end

-- ═══════════════════════════════════════════════
-- POPULATE TABS
-- ═══════════════════════════════════════════════
local pC=pages.Combat; local pB=pages.Bodies; local pE=pages.ESP; local pP=pages.Player

-- COMBAT
sep(pC,"Silent Aim")
tog(pC,"Silent Aim","Snap shot to nearest enemy","sa",function(v) if v then saStart() else saStop() end end)
dd(pC,"Target Bone","sabone",{"Head","Torso","HumanoidRootPart"})
sld(pC,"FOV Radius","safov",30,300,120)
sep(pC,"Misc")
tog(pC,"Auto Skip KillCam","","skip")

-- BODIES
sep(pB,"Manual")
pbtn(pB,"Bring Nearest Body →",Color3.fromRGB(100,22,22),function()
    local bodies=getAllBodies(); if #bodies==0 or not hrp then return end
    local best,bd=nil,math.huge
    for _,b in pairs(bodies) do
        local r=b:FindFirstChild("HumanoidRootPart") or b:FindFirstChildOfClass("BasePart")
        if r then local d=(hrp.Position-r.Position).Magnitude; if d<bd then bd=d; best=b end end
    end
    if best then bringBody(best) end
end)
pbtn(pB,"Bring ALL Bodies →",Color3.fromRGB(120,18,18),function()
    for _,b in pairs(getAllBodies()) do bringBody(b) end
end)
sep(pB,"Auto")
tog(pB,"Auto Bring Bodies","Every 3s",        "bringall")
tog(pB,"Auto Clean Blood","Hide blood decals","clean",function(v)
    if not v then return end
    for _,p in pairs(WS:GetDescendants()) do
        if p:IsA("BasePart") or p:IsA("Decal") then
            local n=p.Name:lower()
            if n:find("blood",1,true) or n:find("splat",1,true) or n:find("stain",1,true) then p.Transparency=1 end
        end
    end
end)
tog(pB,"Auto Sell","Trigger sell zones every 5s","sell")
pbtn(pB,"Pull Lever",Color3.fromRGB(80,45,15),doLever)
tog(pB,"Auto Pull Lever","Every 4s if nearby","lever")

-- ESP
sep(pE,"Tags")
tog(pE,"Target ESP","Contract target","espT")
tog(pE,"Guard ESP","Security NPCs","espG")
tog(pE,"Dead Body ESP","Bodies on floor","espB")
tog(pE,"Loot ESP","Weapons & pickups","espL")
sep(pE,"Visual")
tog(pE,"Chams","Enemy outline highlight","chams",function(v) chamSet(v) end)
tog(pE,"Fullbright","Max ambient lighting","bright",function(v)
    if v then Light.Brightness=10; Light.Ambient=Color3.new(1,1,1); Light.OutdoorAmbient=Color3.new(1,1,1)
    else Light.Brightness=origBr; Light.Ambient=origAmb end
end)
tog(pE,"No Fog","Remove all fog","nofog",function(v)
    if v then Light.FogEnd=1e6; Light.FogStart=1e6
    else Light.FogEnd=origFE; Light.FogStart=origFS end
end)

-- PLAYER
sep(pP,"Stats")
tog(pP,"Infinite Stamina","Locks stamina attribute to max","stamina")
sep(pP,"Movement")
tog(pP,"Speed Hack","","speed")
sld(pP,"Walk Speed","spd",16,200,60)
tog(pP,"Jump Hack","","jump")
sld(pP,"Jump Height","jmp",50,300,80)
tog(pP,"Noclip","No collision per frame","nc",function(v) if v then ncStart() else ncStop() end end)
tog(pP,"Fly","WASD + Space / Ctrl","fly",function(v) if v then flyStart() else flyStop() end end)
sld(pP,"Fly Speed","flyspd",20,250,60)
sep(pP,"Misc")
tog(pP,"Anti-AFK","Micro nudge every 30s","afk")

-- ═══════════════════════════════════════════════
-- HEARTBEAT  (throttled, no spam)
-- ═══════════════════════════════════════════════
local T={0,0,0,0,0,0,0}

RunService.Heartbeat:Connect(function(dt)
    for i=1,7 do T[i]=T[i]+dt end

    -- stats (every frame, cheap)
    pcall(function()
        if hum then
            if cfg.speed  then hum.WalkSpeed = cfg.spd end
            if cfg.jump   then hum.JumpPower = cfg.jmp end
            if cfg.stamina then
                local cur=hum:GetAttribute("Stamina")
                local max=hum:GetAttribute("MaxStamina")
                if cur then hum:SetAttribute("Stamina", max or 100) end
            end
        end
    end)

    -- fly (every frame)
    pcall(function()
        if cfg.fly and hrp then
            local bv=hrp:FindFirstChild("SKbv"); local bg=hrp:FindFirstChild("SKbg")
            if not bv then flyStart(); bv=hrp:FindFirstChild("SKbv"); bg=hrp:FindFirstChild("SKbg") end
            if bv and bg then
                local cf=Cam.CFrame; local d=Vector3.zero
                if UIS:IsKeyDown(Enum.KeyCode.W) then d=d+cf.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.S) then d=d-cf.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.A) then d=d-cf.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.D) then d=d+cf.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.Space) then d=d+Vector3.new(0,1,0) end
                if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then d=d-Vector3.new(0,1,0) end
                bv.Velocity = d.Magnitude>0 and d.Unit*cfg.flyspd or Vector3.zero
                bg.CFrame = cf
            end
        end
    end)

    -- skip killcam 0.5s
    if cfg.skip and T[1]>=0.5 then T[1]=0
        pcall(function()
            for _,g in pairs(pg:GetDescendants()) do
                if g:IsA("TextButton") then
                    local n=g.Name:lower()
                    if n:find("skip",1,true) or n:find("respawn",1,true) or n:find("continue",1,true) then
                        g.MouseButton1Click:Fire()
                    end
                end
            end
        end)
    end

    -- bring bodies 3s
    if cfg.bringall and T[2]>=3 then T[2]=0
        pcall(function()
            for _,b in pairs(getAllBodies()) do bringBody(b) end
        end)
    end

    -- clean blood 2.5s
    if cfg.clean and T[3]>=2.5 then T[3]=0
        pcall(function()
            for _,p in pairs(WS:GetDescendants()) do
                if p:IsA("BasePart") or p:IsA("Decal") then
                    local n=p.Name:lower()
                    if n:find("blood",1,true) or n:find("splat",1,true) or n:find("stain",1,true) then p.Transparency=1 end
                end
            end
        end)
    end

    -- auto sell 5s
    if cfg.sell and T[4]>=5 then T[4]=0
        pcall(function()
            for _,v in pairs(WS:GetDescendants()) do
                if nameHas(v,"sell","crate","hideout","deposit") then
                    local pp=v:FindFirstChildOfClass("ProximityPrompt") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ProximityPrompt",true))
                    if pp and hrp then
                        local part=v:IsA("BasePart") and v or (v:IsA("Model") and (v.PrimaryPart or v:FindFirstChildOfClass("BasePart")))
                        if part and (hrp.Position-part.Position).Magnitude < 15 then
                            pcall(function() pp:InputHoldBegin() task.delay(0.2,function() pp:InputHoldEnd() end) end)
                        end
                    end
                end
            end
        end)
    end

    -- lever 4s
    if cfg.lever and T[5]>=4 then T[5]=0; pcall(doLever) end

    -- anti-afk 30s
    if cfg.afk and T[6]>=30 then T[6]=0
        pcall(function()
            if hrp then
                local orig=hrp.CFrame; hrp.CFrame=orig*CFrame.new(0,0,0.1)
                task.delay(0.1,function() pcall(function() if hrp then hrp.CFrame=orig end end) end)
            end
        end)
    end

    -- esp 0.6s
    if T[7]>=0.6 then T[7]=0
        pcall(espClear)
        pcall(function()
            for _,v in pairs(WS:GetDescendants()) do
                if not v:IsA("Model") then continue end
                local root=v:FindFirstChild("HumanoidRootPart") or v:FindFirstChildOfClass("BasePart")
                if not root then continue end
                if cfg.espT and nameHas(v,"target","assassin","vip") then
                    espAdd(root,"🎯 TARGET $1,800",Color3.fromRGB(255,65,65)) end
                if cfg.espG and nameHas(v,"guard","security","police","officer") then
                    espAdd(root,"🛡 GUARD",Color3.fromRGB(80,130,255)) end
                if cfg.espB and nameHas(v,"body","dead","corpse") then
                    espAdd(root,"💀 BODY",Color3.fromRGB(180,180,180)) end
                if cfg.espL and nameHas(v,"loot","weapon","gun","knife","item","pickup") then
                    espAdd(root,"📦 LOOT",Color3.fromRGB(0,215,100)) end
            end
        end)
    end
end)

-- keybinds
UIS.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then root.Visible=not root.Visible end
    if inp.KeyCode==Enum.KeyCode.V then
        pcall(function()
            local pm=require(lp.PlayerScripts:WaitForChild("PlayerModule"))
            local ctrl=pm:GetControls()
            if ctrl then
                cfg.shiftlock=not (cfg.shiftlock or false)
                ctrl:Enable(not cfg.shiftlock)
            end
        end)
    end
end)

print("[SharkHub] SKS v6 OK")

end) -- main pcall

if not _G_ok then warn("[SharkHub] FATAL: ".._G_err) end
