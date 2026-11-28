-- lang: Lua, file: shark_sks.lua, target: Roblox Silent Killer Simulator

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local WS         = game:GetService("Workspace")
local lp         = Players.LocalPlayer
local pg         = lp:WaitForChild("PlayerGui")
local Camera     = WS.CurrentCamera
local lighting   = game:GetService("Lighting")

for _, g in pairs({game:GetService("CoreGui"), pg}) do
    local old = g:FindFirstChild("SharkSKS") if old then old:Destroy() end
end

local char, hum, hrp
local function setupChar(c)
    char=c
    pcall(function() hum=c:WaitForChild("Humanoid",3) end)
    pcall(function() hrp=c:WaitForChild("HumanoidRootPart",3) end)
end
pcall(function() setupChar(lp.Character or lp.CharacterAdded:Wait()) end)
lp.CharacterAdded:Connect(function(c) pcall(function() setupChar(c) end) end)

local cfg = {
    silentAim=false, saTarget="Head", saWallCheck=true, saFOV=120,
    autoSkipKillcam=false,
    bringNearest=false, bringAll=false, autoCleanBlood=false,
    autoSell=false, autoPullLever=false,
    espTarget=false, espGuard=false, espBody=false, espCCTV=false, espLoot=false, espCrew=false,
    chams=false, fullbright=false, noFog=false,
    infStamina=false,
    speedHack=false, speedVal=24,
    jumpHack=false, jumpVal=50,
    noclip=false, fly=false, flySpeed=60,
    thirdPerson=false, shiftLock=false, antiAfk=false,
}

local function getChar(p) return p and p.Character end
local function getHRP(p) local c=getChar(p); return c and c:FindFirstChild("HumanoidRootPart") end

local function isOccluded(origin, target)
    local dir = (target - origin)
    local ray = Ray.new(origin, dir)
    local hit = WS:FindPartOnRayWithIgnoreList(ray, {char}, false, true)
    return hit ~= nil
end

local function inFOV(pos)
    local vp, onScreen = Camera:WorldToViewportPoint(pos)
    if not onScreen then return false end
    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    local dist = (Vector2.new(vp.X, vp.Y) - center).Magnitude
    return dist <= cfg.saFOV
end

local function getNearestPlayer()
    local best, bd = nil, math.huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp and getChar(p) then
            local h = getChar(p):FindFirstChild("Humanoid")
            if h and h.Health > 0 then
                local root = getHRP(p)
                if root and inFOV(root.Position) then
                    if cfg.saWallCheck and isOccluded(Camera.CFrame.Position, root.Position) then continue end
                    local vp = Camera:WorldToViewportPoint(root.Position)
                    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
                    local d = (Vector2.new(vp.X, vp.Y) - center).Magnitude
                    if d < bd then bd=d; best=p end
                end
            end
        end
    end
    return best
end

local saConn
local function startSilentAim()
    saConn = UIS.InputBegan:Connect(function(inp, gpe)
        if gpe then return end
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            local target = getNearestPlayer()
            if target and getChar(target) then
                local part = getChar(target):FindFirstChild(cfg.saTarget) or getChar(target):FindFirstChild("HumanoidRootPart")
                if part then
                    local cam = Camera
                    local orig = cam.CFrame
                    cam.CFrame = CFrame.new(cam.CFrame.Position, part.Position)
                    task.defer(function() cam.CFrame = orig end)
                end
            end
        end
    end)
end
local function stopSilentAim() if saConn then saConn:Disconnect(); saConn=nil end end

local function startFly()
    if not hrp or hrp:FindFirstChild("FlyVel") then return end
    local bv=Instance.new("BodyVelocity"); bv.Name="FlyVel"; bv.MaxForce=Vector3.new(1e5,1e5,1e5); bv.Velocity=Vector3.zero; bv.Parent=hrp
    local bg=Instance.new("BodyGyro"); bg.Name="FlyGyr"; bg.MaxTorque=Vector3.new(1e5,1e5,1e5); bg.D=100; bg.Parent=hrp
end
local function stopFly()
    if hrp then
        local bv=hrp:FindFirstChild("FlyVel"); local bg=hrp:FindFirstChild("FlyGyr")
        if bv then bv:Destroy() end; if bg then bg:Destroy() end
    end
end

local noclipConn
local function startNoclip()
    noclipConn=RunService.Stepped:Connect(function()
        if char then for _,p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end
    end)
end
local function stopNoclip()
    if noclipConn then noclipConn:Disconnect(); noclipConn=nil end
    if char then for _,p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=true end end end
end

local origBright=lighting.Brightness; local origAmb=lighting.Ambient
local origFogEnd=lighting.FogEnd; local origFogStart=lighting.FogStart

local chamParts={}
local function applyChams(on)
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp and getChar(p) then
            for _, part in pairs(getChar(p):GetDescendants()) do
                if part:IsA("BasePart") then
                    if on then
                        local sel=Instance.new("SelectionBox"); sel.Name="SharkCham"
                        sel.Adornee=part; sel.Color3=Color3.fromRGB(255,50,50)
                        sel.LineThickness=0.05; sel.SurfaceTransparency=0.5
                        sel.SurfaceColor3=Color3.fromRGB(255,50,50)
                        sel.Parent=part; table.insert(chamParts,sel)
                    else
                        for _,s in pairs(part:GetChildren()) do if s.Name=="SharkCham" then s:Destroy() end end
                    end
                end
            end
        end
    end
end

local espBoards={}
local function clearESP()
    for _,b in pairs(espBoards) do pcall(function() b:Destroy() end) end; espBoards={}
end
local function addESPBoard(part, label, color)
    local bb=Instance.new("BillboardGui"); bb.Size=UDim2.new(0,130,0,28)
    bb.StudsOffset=Vector3.new(0,2.5,0); bb.AlwaysOnTop=true; bb.Parent=part
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,1,0)
    lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=color
    lbl.TextSize=13; lbl.Font=Enum.Font.GothamBold; lbl.TextStrokeTransparency=0; lbl.Parent=bb
    table.insert(espBoards,bb)
end

local function getNPCsByTag(tags)
    local result={}
    for _,v in pairs(WS:GetDescendants()) do
        if v:IsA("Model") then
            local n=v.Name:lower()
            for _,t in pairs(tags) do if n:find(t) then table.insert(result,v); break end end
        end
    end
    return result
end

local function findNearestTruck()
    if not hrp then return end
    local best,bd=nil,math.huge
    for _,v in pairs(WS:GetDescendants()) do
        local n=v.Name:lower()
        if (v:IsA("Model") or v:IsA("BasePart")) and (n:find("truck") or n:find("sell") or n:find("crate") or n:find("body")) then
            local pos = v:IsA("Model") and (v.PrimaryPart and v.PrimaryPart.Position or v:GetModelCF().Position) or v.Position
            local d=(hrp.Position-pos).Magnitude
            if d<bd then bd=d; best=v end
        end
    end
    return best
end

local function bringBodyToTruck(body)
    if not hrp then return end
    local truck=findNearestTruck()
    if not truck then return end
    local pos = truck:IsA("Model") and (truck.PrimaryPart and truck.PrimaryPart.Position or truck:GetModelCF().Position) or truck.Position
    local root=body:FindFirstChild("HumanoidRootPart") or body:FindFirstChildOfClass("BasePart")
    if root then root.CFrame=CFrame.new(pos+Vector3.new(0,2,0)) end
end

local function trySkipKillcam()
    for _,g in pairs(pg:GetDescendants()) do
        if (g:IsA("TextButton") or g:IsA("ImageButton")) then
            local n=g.Name:lower()
            if n:find("skip") or n:find("respawn") or n:find("continue") or n:find("killcam") then
                pcall(function() g.MouseButton1Click:Fire() end)
            end
        end
    end
end

local function tryPullLever()
    for _,v in pairs(WS:GetDescendants()) do
        local n=v.Name:lower()
        if (v:IsA("BasePart") or v:IsA("Model")) and (n:find("lever") or n:find("hideout") or n:find("switch")) then
            local part=v:IsA("Model") and (v.PrimaryPart or v:FindFirstChildOfClass("BasePart")) or v
            if part and hrp and (hrp.Position-part.Position).Magnitude < 20 then
                local pp=v:FindFirstChildOfClass("ProximityPrompt") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ProximityPrompt",true))
                if pp then pcall(function() pp:InputHoldBegin() end) end
                local cd=v:FindFirstChildOfClass("ClickDetector") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ClickDetector",true))
                if cd then pcall(function() fireClickDetector(cd) end) end
            end
        end
    end
end

-- GUI
local sg=Instance.new("ScreenGui"); sg.Name="SharkSKS"; sg.ResetOnSpawn=false
sg.DisplayOrder=9999; sg.IgnoreGuiInset=true; sg.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local ok2=pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not ok2 then sg.Parent=pg end

local main=Instance.new("Frame"); main.Name="Main"; main.Size=UDim2.new(0,540,0,420)
main.Position=UDim2.new(0.5,-270,0.5,-210); main.BackgroundColor3=Color3.fromRGB(12,12,16)
main.BorderSizePixel=0; main.Active=true; main.Draggable=true; main.ZIndex=10; main.Parent=sg
Instance.new("UICorner").Parent=main
local ms=Instance.new("UIStroke"); ms.Color=Color3.fromRGB(180,30,30); ms.Thickness=1.5; ms.Parent=main

local topbar=Instance.new("Frame"); topbar.Size=UDim2.new(1,0,0,36)
topbar.BackgroundColor3=Color3.fromRGB(8,8,12); topbar.BorderSizePixel=0; topbar.ZIndex=11; topbar.Parent=main
Instance.new("UICorner").Parent=topbar
local tbf=Instance.new("Frame"); tbf.Size=UDim2.new(1,0,0,10); tbf.Position=UDim2.new(0,0,1,-10)
tbf.BackgroundColor3=Color3.fromRGB(8,8,12); tbf.BorderSizePixel=0; tbf.ZIndex=11; tbf.Parent=topbar
local topLogo=Instance.new("TextLabel"); topLogo.Size=UDim2.new(1,-40,1,0); topLogo.Position=UDim2.new(0,12,0,0)
topLogo.BackgroundTransparency=1; topLogo.Text="🔫  SHARK HUB  —  Silent Killer Simulator"
topLogo.TextColor3=Color3.fromRGB(220,60,60); topLogo.TextSize=12; topLogo.Font=Enum.Font.GothamBold
topLogo.TextXAlignment=Enum.TextXAlignment.Left; topLogo.ZIndex=12; topLogo.Parent=topbar
local xbtn=Instance.new("TextButton"); xbtn.Size=UDim2.new(0,22,0,22); xbtn.Position=UDim2.new(1,-28,0.5,-11)
xbtn.BackgroundColor3=Color3.fromRGB(160,30,30); xbtn.Text="×"; xbtn.TextColor3=Color3.new(1,1,1)
xbtn.TextSize=16; xbtn.Font=Enum.Font.GothamBold; xbtn.BorderSizePixel=0; xbtn.ZIndex=13; xbtn.Parent=topbar
Instance.new("UICorner").Parent=xbtn; xbtn.MouseButton1Click:Connect(function() main.Visible=false end)

local sidebar=Instance.new("Frame"); sidebar.Size=UDim2.new(0,130,1,-36); sidebar.Position=UDim2.new(0,0,0,36)
sidebar.BackgroundColor3=Color3.fromRGB(8,8,12); sidebar.BorderSizePixel=0; sidebar.ZIndex=11; sidebar.Parent=main
Instance.new("UICorner").Parent=sidebar
local sbf2=Instance.new("Frame"); sbf2.Size=UDim2.new(0,10,1,0); sbf2.Position=UDim2.new(1,-10,0,0)
sbf2.BackgroundColor3=Color3.fromRGB(8,8,12); sbf2.BorderSizePixel=0; sbf2.ZIndex=11; sbf2.Parent=sidebar
local sul=Instance.new("UIListLayout"); sul.SortOrder=Enum.SortOrder.LayoutOrder; sul.Padding=UDim.new(0,2); sul.Parent=sidebar
local sp=Instance.new("UIPadding"); sp.PaddingTop=UDim.new(0,8); sp.PaddingLeft=UDim.new(0,6); sp.PaddingRight=UDim.new(0,6); sp.Parent=sidebar

local contentArea=Instance.new("Frame"); contentArea.Size=UDim2.new(1,-138,1,-44); contentArea.Position=UDim2.new(0,134,0,40)
contentArea.BackgroundTransparency=1; contentArea.ZIndex=11; contentArea.Parent=main

local pages={}; local tabBtns={}
local function makePage(name)
    local p=Instance.new("ScrollingFrame"); p.Name=name; p.Size=UDim2.new(1,0,1,0)
    p.BackgroundTransparency=1; p.BorderSizePixel=0; p.ScrollBarThickness=3
    p.ScrollBarImageColor3=Color3.fromRGB(180,30,30); p.CanvasSize=UDim2.new(0,0,0,0)
    p.AutomaticCanvasSize=Enum.AutomaticSize.Y; p.Visible=false; p.ZIndex=12; p.Parent=contentArea
    local ul=Instance.new("UIListLayout"); ul.SortOrder=Enum.SortOrder.LayoutOrder; ul.Padding=UDim.new(0,6); ul.Parent=p
    local pad=Instance.new("UIPadding"); pad.PaddingRight=UDim.new(0,8); pad.Parent=p
    pages[name]=p; return p
end
local function makeTab(icon,label,pageName)
    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,0,36); btn.BackgroundColor3=Color3.fromRGB(12,12,16)
    btn.Text="  "..icon.."  "..label; btn.TextColor3=Color3.fromRGB(140,150,180); btn.TextSize=11
    btn.Font=Enum.Font.GothamBold; btn.TextXAlignment=Enum.TextXAlignment.Left
    btn.BorderSizePixel=0; btn.ZIndex=12; btn.Parent=sidebar
    Instance.new("UICorner").Parent=btn; tabBtns[pageName]=btn
    btn.MouseButton1Click:Connect(function()
        for n,p in pairs(pages) do p.Visible=(n==pageName) end
        for n,b in pairs(tabBtns) do
            b.BackgroundColor3=n==pageName and Color3.fromRGB(160,30,30) or Color3.fromRGB(12,12,16)
            b.TextColor3=n==pageName and Color3.new(1,1,1) or Color3.fromRGB(140,150,180)
        end
    end)
end

local pCombat  = makePage("Combat")
local pBodies  = makePage("Bodies")
local pESP     = makePage("ESP")
local pPlayer  = makePage("Player")

makeTab("🎯","Combat", "Combat")
makeTab("💀","Bodies", "Bodies")
makeTab("👁","ESP",    "ESP")
makeTab("🧍","Player", "Player")

pages["Combat"].Visible=true
tabBtns["Combat"].BackgroundColor3=Color3.fromRGB(160,30,30)
tabBtns["Combat"].TextColor3=Color3.new(1,1,1)

local ACCENT = Color3.fromRGB(180,30,30)
local function addSep(page,label)
    local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,22); f.BackgroundTransparency=1; f.LayoutOrder=#page:GetChildren(); f.ZIndex=13; f.Parent=page
    local ln=Instance.new("Frame"); ln.Size=UDim2.new(1,0,0,1); ln.Position=UDim2.new(0,0,0.5,0); ln.BackgroundColor3=Color3.fromRGB(50,20,20); ln.BorderSizePixel=0; ln.ZIndex=14; ln.Parent=f
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(0,0,1,0); lbl.AutomaticSize=Enum.AutomaticSize.X; lbl.Position=UDim2.new(0,8,0,0)
    lbl.BackgroundColor3=Color3.fromRGB(12,12,16); lbl.Text="  "..label.."  "; lbl.TextColor3=ACCENT; lbl.TextSize=10; lbl.Font=Enum.Font.GothamBold; lbl.ZIndex=15; lbl.Parent=f
end
local function addToggle(page,label,key,callback)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,38); row.BackgroundColor3=Color3.fromRGB(18,18,24); row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-54,1,0); lbl.Position=UDim2.new(0,12,0,0); lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=Color3.fromRGB(190,195,220); lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold; lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=14; lbl.Parent=row
    local pill=Instance.new("Frame"); pill.Size=UDim2.new(0,38,0,20); pill.Position=UDim2.new(1,-46,0.5,-10); pill.BackgroundColor3=Color3.fromRGB(40,25,25); pill.BorderSizePixel=0; pill.ZIndex=14; pill.Parent=row
    Instance.new("UICorner").Parent=pill
    local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,14,0,14); knob.Position=UDim2.new(0,3,0.5,-7); knob.BackgroundColor3=Color3.fromRGB(120,80,80); knob.BorderSizePixel=0; knob.ZIndex=15; knob.Parent=pill
    Instance.new("UICorner").Parent=knob
    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1; btn.Text=""; btn.ZIndex=16; btn.Parent=row
    local on=false
    btn.MouseButton1Click:Connect(function()
        on=not on; cfg[key]=on
        pill.BackgroundColor3=on and Color3.fromRGB(160,30,30) or Color3.fromRGB(40,25,25)
        knob.BackgroundColor3=on and Color3.new(1,1,1) or Color3.fromRGB(120,80,80)
        knob.Position=on and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)
        row.BackgroundColor3=on and Color3.fromRGB(28,14,14) or Color3.fromRGB(18,18,24)
        if callback then callback(on) end
    end)
end
local function addSlider(page,label,key,mn,mx,def)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,54); row.BackgroundColor3=Color3.fromRGB(18,18,24); row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-50,0,24); lbl.Position=UDim2.new(0,12,0,4); lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=Color3.fromRGB(190,195,220); lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold; lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=14; lbl.Parent=row
    local valLbl=Instance.new("TextLabel"); valLbl.Size=UDim2.new(0,42,0,24); valLbl.Position=UDim2.new(1,-50,0,4); valLbl.BackgroundTransparency=1; valLbl.Text=tostring(def); valLbl.TextColor3=ACCENT; valLbl.TextSize=12; valLbl.Font=Enum.Font.GothamBold; valLbl.TextXAlignment=Enum.TextXAlignment.Right; valLbl.ZIndex=14; valLbl.Parent=row
    local track=Instance.new("Frame"); track.Size=UDim2.new(1,-24,0,5); track.Position=UDim2.new(0,12,0,38); track.BackgroundColor3=Color3.fromRGB(35,20,20); track.BorderSizePixel=0; track.ZIndex=14; track.Parent=row
    Instance.new("UICorner").Parent=track
    local pct=(def-mn)/(mx-mn)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(pct,0,1,0); fill.BackgroundColor3=ACCENT; fill.BorderSizePixel=0; fill.ZIndex=15; fill.Parent=track
    Instance.new("UICorner").Parent=fill
    local knob=Instance.new("TextButton"); knob.Size=UDim2.new(0,13,0,13); knob.Position=UDim2.new(pct,-6,0.5,-6); knob.BackgroundColor3=Color3.new(1,1,1); knob.Text=""; knob.BorderSizePixel=0; knob.ZIndex=16; knob.Parent=track
    Instance.new("UICorner").Parent=knob
    cfg[key]=def; local dragging=false
    knob.MouseButton1Down:Connect(function() dragging=true end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end end)
    UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType==Enum.UserInputType.MouseMovement then
            local rel=math.clamp((i.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
            local val=math.floor(mn+rel*(mx-mn)); cfg[key]=val
            fill.Size=UDim2.new(rel,0,1,0); knob.Position=UDim2.new(rel,-6,0.5,-6); valLbl.Text=tostring(val)
        end
    end)
end
local function addButton(page,label,color,callback)
    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,0,36)
    btn.BackgroundColor3=color or ACCENT; btn.Text=label; btn.TextColor3=Color3.new(1,1,1)
    btn.TextSize=12; btn.Font=Enum.Font.GothamBold; btn.BorderSizePixel=0
    btn.LayoutOrder=#page:GetChildren(); btn.ZIndex=13; btn.Parent=page
    Instance.new("UICorner").Parent=btn; btn.MouseButton1Click:Connect(callback)
end
local function addDropdown(page,label,key,opts)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,38); row.BackgroundColor3=Color3.fromRGB(18,18,24); row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(0.5,0,1,0); lbl.Position=UDim2.new(0,12,0,0); lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=Color3.fromRGB(190,195,220); lbl.TextSize=12; lbl.Font=Enum.Font.GothamBold; lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.ZIndex=14; lbl.Parent=row
    local idx=1
    local vbtn=Instance.new("TextButton"); vbtn.Size=UDim2.new(0,100,0,26); vbtn.Position=UDim2.new(1,-108,0.5,-13)
    vbtn.BackgroundColor3=Color3.fromRGB(40,20,20); vbtn.Text=opts[idx]; vbtn.TextColor3=Color3.new(1,1,1)
    vbtn.TextSize=11; vbtn.Font=Enum.Font.GothamBold; vbtn.BorderSizePixel=0; vbtn.ZIndex=14; vbtn.Parent=row
    Instance.new("UICorner").Parent=vbtn
    cfg[key]=opts[idx]
    vbtn.MouseButton1Click:Connect(function()
        idx=idx%#opts+1; cfg[key]=opts[idx]; vbtn.Text=opts[idx]
    end)
end

pcall(function()
    if Drawing and Drawing.new then
        local c=Drawing.new("Circle"); c.Radius=cfg.saFOV; c.Color=Color3.fromRGB(255,255,255)
        c.Filled=false; c.Visible=false; c.Thickness=1; c.ZIndex=5
        c.Position=Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
        RunService.RenderStepped:Connect(function()
            c.Position=Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
            c.Radius=cfg.saFOV; c.Visible=cfg.silentAim
        end)
    end
end)

-- populate tabs
addSep(pCombat,"Aimbot")
addToggle(pCombat,"Silent Aim","silentAim",function(v) if v then startSilentAim() else stopSilentAim() end end)
addDropdown(pCombat,"SA Target","saTarget",{"Head","Torso","HumanoidRootPart"})
addToggle(pCombat,"Wall Check","saWallCheck")
addSlider(pCombat,"FOV Radius","saFOV",40,300,120)
addSep(pCombat,"Misc")
addToggle(pCombat,"Auto Skip KillCam","autoSkipKillcam")

addSep(pBodies,"Body Management")
addButton(pBodies,"Bring Nearest Body",Color3.fromRGB(100,30,30),function()
    local bodies=getNPCsByTag({"body","dead","corpse","victim","target"})
    if #bodies>0 and hrp then
        local best,bd=nil,math.huge
        for _,b in pairs(bodies) do
            local r=b:FindFirstChild("HumanoidRootPart") or b:FindFirstChildOfClass("BasePart")
            if r then local d=(hrp.Position-r.Position).Magnitude; if d<bd then bd=d; best=b end end
        end
        if best then bringBodyToTruck(best) end
    end
end)
addButton(pBodies,"Bring ALL Bodies",Color3.fromRGB(120,20,20),function()
    for _,b in pairs(getNPCsByTag({"body","dead","corpse","victim","target"})) do bringBodyToTruck(b) end
end)
addToggle(pBodies,"Auto Bring Bodies","bringAll")
addToggle(pBodies,"Auto Clean Blood","autoCleanBlood",function(v)
    if v then
        for _,p in pairs(WS:GetDescendants()) do
            if p:IsA("BasePart") or p:IsA("Decal") then
                local n=p.Name:lower()
                if n:find("blood") or n:find("splat") or n:find("stain") then p.Transparency=1 end
            end
        end
    end
end)
addSep(pBodies,"Hideout")
addToggle(pBodies,"Hideout Auto Sell","autoSell")
addButton(pBodies,"Pull Lever",Color3.fromRGB(80,40,20),function() tryPullLever() end)
addToggle(pBodies,"Auto Pull Lever","autoPullLever")

addSep(pESP,"Targets")
addToggle(pESP,"Target ESP ($1,800)","espTarget")
addToggle(pESP,"Guard ESP","espGuard")
addToggle(pESP,"Dead Body ESP","espBody")
addToggle(pESP,"CCTV ESP","espCCTV")
addToggle(pESP,"Loot ESP","espLoot")
addToggle(pESP,"Crew ESP","espCrew")
addSep(pESP,"Visuals")
addToggle(pESP,"Chams","chams",function(v) applyChams(v) end)
addToggle(pESP,"Fullbright","fullbright",function(v)
    if v then lighting.Brightness=10; lighting.Ambient=Color3.new(1,1,1); lighting.OutdoorAmbient=Color3.new(1,1,1)
    else lighting.Brightness=origBright; lighting.Ambient=origAmb end
end)
addToggle(pESP,"No Fog","noFog",function(v)
    if v then lighting.FogEnd=1e6; lighting.FogStart=1e6
    else lighting.FogEnd=origFogEnd; lighting.FogStart=origFogStart end
end)

addSep(pPlayer,"Movement")
addToggle(pPlayer,"Infinite Stamina","infStamina")
addToggle(pPlayer,"Speed Hack","speedHack")
addSlider(pPlayer,"Walk Speed","speedVal",16,150,24)
addToggle(pPlayer,"Jump Hack","jumpHack")
addSlider(pPlayer,"Jump Height","jumpVal",50,300,50)
addToggle(pPlayer,"Noclip","noclip",function(v) if v then startNoclip() else stopNoclip() end end)
addToggle(pPlayer,"Fly","fly",function(v) if v then startFly() else stopFly() end end)
addSlider(pPlayer,"Fly Speed","flySpeed",20,200,60)
addSep(pPlayer,"Camera & Misc")
addToggle(pPlayer,"Force 3rd Person","thirdPerson",function(v)
    lp.CameraMode=v and Enum.CameraMode.Classic or Enum.CameraMode.LockFirstPerson
end)
addToggle(pPlayer,"Shift Lock","shiftLock",function(v)
    pcall(function()
        local pm=require(Players.LocalPlayer.PlayerScripts:WaitForChild("PlayerModule"))
        local ctrl=pm:GetControls(); if ctrl then ctrl:Enable(not v) end
    end)
end)
addToggle(pPlayer,"Anti-AFK","antiAfk")

local hintF=Instance.new("Frame"); hintF.Size=UDim2.new(1,0,0,22); hintF.Position=UDim2.new(0,0,1,-22)
hintF.BackgroundColor3=Color3.fromRGB(8,8,12); hintF.BorderSizePixel=0; hintF.ZIndex=11; hintF.Parent=main
local hintL=Instance.new("TextLabel"); hintL.Size=UDim2.new(1,0,1,0); hintL.BackgroundTransparency=1
hintL.Text="[ Insert ] hide/show  |  [ V ] Shift Lock"
hintL.TextColor3=Color3.fromRGB(60,30,30); hintL.TextSize=10; hintL.Font=Enum.Font.Gotham; hintL.ZIndex=12; hintL.Parent=hintF

UIS.InputBegan:Connect(function(inp,gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then main.Visible=not main.Visible end
    if inp.KeyCode==Enum.KeyCode.V then
        cfg.shiftLock=not cfg.shiftLock
        pcall(function()
            local pm=require(lp.PlayerScripts:WaitForChild("PlayerModule"))
            local ctrl=pm:GetControls(); if ctrl then ctrl:Enable(not cfg.shiftLock) end
        end)
    end
end)

local t={} for i=1,12 do t[i]=0 end
local function espTagMatch(v, tags)
    local n=v.Name:lower(); for _,tag in pairs(tags) do if n:find(tag) then return true end end; return false
end

RunService.Heartbeat:Connect(function(dt)
    for i=1,12 do t[i]=t[i]+dt end

    pcall(function()
        if hum then
            if cfg.speedHack then hum.WalkSpeed=cfg.speedVal end
            if cfg.jumpHack then hum.JumpPower=cfg.jumpVal end
            if cfg.infStamina then
                if hum:GetAttribute("Stamina") ~= nil then
                    hum:SetAttribute("Stamina", hum:GetAttribute("MaxStamina") or 100)
                end
            end
        end
    end)

    pcall(function()
    if cfg.fly and hrp then
        local bv=hrp:FindFirstChild("FlyVel"); local bg=hrp:FindFirstChild("FlyGyr")
        if not bv then startFly(); bv=hrp:FindFirstChild("FlyVel"); bg=hrp:FindFirstChild("FlyGyr") end
        if bv and bg then
            local cf=Camera.CFrame; local dir=Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then dir=dir+cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then dir=dir-cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then dir=dir-cf.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then dir=dir+cf.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then dir=dir+Vector3.new(0,1,0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir=dir-Vector3.new(0,1,0) end
            bv.Velocity=dir.Magnitude>0 and dir.Unit*cfg.flySpeed or Vector3.zero; bg.CFrame=cf
        end
    end

    end) -- end fly pcall

    if cfg.autoSkipKillcam and t[1]>=0.5 then t[1]=0; pcall(trySkipKillcam) end

    if cfg.bringAll and t[2]>=3 then t[2]=0
        pcall(function() for _,b in pairs(getNPCsByTag({"body","dead","corpse","victim"})) do bringBodyToTruck(b) end end)
    end

    if cfg.autoCleanBlood and t[3]>=2 then t[3]=0
        pcall(function()
            for _,p in pairs(WS:GetDescendants()) do
                if (p:IsA("BasePart") or p:IsA("Decal")) then
                    local n=p.Name:lower()
                    if n:find("blood") or n:find("splat") or n:find("stain") then p.Transparency=1 end
                end
            end
        end)
    end

    if cfg.autoSell and t[4]>=5 then t[4]=0
        pcall(function()
            for _,v in pairs(WS:GetDescendants()) do
                local n=v.Name:lower()
                if n:find("sell") or n:find("crate") or n:find("hideout") then
                    local pp=v:FindFirstChildOfClass("ProximityPrompt") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ProximityPrompt",true))
                    if pp then pcall(function() pp:InputHoldBegin() end) end
                end
            end
        end)
    end
    if cfg.autoPullLever and t[5]>=4 then t[5]=0; pcall(tryPullLever) end

    if cfg.antiAfk and t[6]>=30 then t[6]=0
        pcall(function()
            if hrp then local orig=hrp.CFrame; hrp.CFrame=orig*CFrame.new(0,0,0.1); task.defer(function() if hrp then hrp.CFrame=orig end end) end
        end)
    end

    if t[7]>=0.4 then t[7]=0; pcall(clearESP)
        pcall(function()
            for _,v in pairs(WS:GetDescendants()) do
                if v:IsA("Model") then
                    local root=v:FindFirstChild("HumanoidRootPart") or v:FindFirstChildOfClass("BasePart")
                    if not root then continue end
                    if cfg.espTarget and espTagMatch(v,{"target","assassin","victim","vip"}) then
                        addESPBoard(root,"🎯 TARGET $1,800",Color3.fromRGB(255,80,80))
                    end
                    if cfg.espGuard and espTagMatch(v,{"guard","security","police","officer"}) then
                        addESPBoard(root,"🛡 GUARD",Color3.fromRGB(80,120,255))
                    end
                    if cfg.espBody and espTagMatch(v,{"body","dead","corpse"}) then
                        addESPBoard(root,"💀 BODY",Color3.fromRGB(180,180,180))
                    end
                    if cfg.espCCTV and espTagMatch(v,{"cctv","camera","cam","surveillance"}) then
                        addESPBoard(root,"📷 CCTV",Color3.fromRGB(255,200,0))
                    end
                    if cfg.espLoot and espTagMatch(v,{"loot","item","pickup","weapon","gun","knife"}) then
                        addESPBoard(root,"📦 LOOT",Color3.fromRGB(0,220,100))
                    end
                    if cfg.espCrew and espTagMatch(v,{"crew","ally","partner","teammate"}) then
                        addESPBoard(root,"🤝 CREW",Color3.fromRGB(100,255,200))
                    end
                end
            end
        end)
    end
end)

print("[SharkHub] Silent Killer Simulator loaded")
