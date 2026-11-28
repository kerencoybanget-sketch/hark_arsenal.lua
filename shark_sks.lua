-- lang: Lua, file: shark_sks.lua, target: Roblox Silent Killer Simulator
-- v4: full features, clean UI, all wrapped in pcall

local _ok, _err = pcall(function()

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local WS         = game:GetService("Workspace")
local lp         = Players.LocalPlayer
local pg         = lp:WaitForChild("PlayerGui")
local Camera     = WS.CurrentCamera
local Lighting   = game:GetService("Lighting")

-- cleanup
pcall(function()
    for _, g in pairs({game:GetService("CoreGui"), pg}) do
        local old = g:FindFirstChild("SharkSKS")
        if old then old:Destroy() end
    end
end)

-- state
local cfg = {
    silentAim=false, saTarget="Head", saWallCheck=true, saFOV=120,
    autoSkip=false,
    bringAll=false, autoClean=false, autoSell=false, autoPullLever=false,
    espTarget=false, espGuard=false, espBody=false, espCCTV=false, espLoot=false,
    chams=false, fullbright=false, noFog=false,
    infStamina=false, speedHack=false, speedVal=60,
    jumpHack=false, jumpVal=80, noclip=false,
    fly=false, flySpeed=60, antiAfk=false,
}

local char, hum, hrp
local function setupChar(c)
    char = c
    pcall(function() hum = c:WaitForChild("Humanoid", 3) end)
    pcall(function() hrp = c:WaitForChild("HumanoidRootPart", 3) end)
end
pcall(function() setupChar(lp.Character or lp.CharacterAdded:Wait()) end)
lp.CharacterAdded:Connect(function(c) pcall(function() setupChar(c) end) end)

-- utils
local function getChar(p) return p and p.Character end
local function inFOV(pos)
    local ok2, vp, on = pcall(function() return Camera:WorldToViewportPoint(pos) end)
    if not ok2 or not on then return false end
    local c = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    return (Vector2.new(vp.X, vp.Y) - c).Magnitude <= cfg.saFOV
end
local function nearest()
    local best, bd = nil, math.huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp then pcall(function()
            local c = getChar(p); if not c then return end
            local h = c:FindFirstChild("Humanoid"); if not h or h.Health <= 0 then return end
            local r = c:FindFirstChild("HumanoidRootPart"); if not r then return end
            if not inFOV(r.Position) then return end
            local vp = Camera:WorldToViewportPoint(r.Position)
            local d = (Vector2.new(vp.X, vp.Y) - Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)).Magnitude
            if d < bd then bd=d; best=p end
        end) end
    end
    return best
end

-- silent aim
local saConn
local function startSA()
    saConn = UIS.InputBegan:Connect(function(inp, gpe)
        if gpe or inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        pcall(function()
            local t = nearest(); if not t or not getChar(t) then return end
            local part = getChar(t):FindFirstChild(cfg.saTarget) or getChar(t):FindFirstChild("HumanoidRootPart")
            if not part then return end
            local orig = Camera.CFrame
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, part.Position)
            task.defer(function() pcall(function() Camera.CFrame = orig end) end)
        end)
    end)
end
local function stopSA() if saConn then saConn:Disconnect(); saConn=nil end end

-- fly
local function startFly()
    if not hrp or hrp:FindFirstChild("SKFlyV") then return end
    local bv=Instance.new("BodyVelocity"); bv.Name="SKFlyV"; bv.MaxForce=Vector3.new(1e5,1e5,1e5); bv.Velocity=Vector3.zero; bv.Parent=hrp
    local bg=Instance.new("BodyGyro"); bg.Name="SKFlyG"; bg.MaxTorque=Vector3.new(1e5,1e5,1e5); bg.D=100; bg.Parent=hrp
end
local function stopFly()
    pcall(function()
        if hrp then
            local bv=hrp:FindFirstChild("SKFlyV"); local bg=hrp:FindFirstChild("SKFlyG")
            if bv then bv:Destroy() end; if bg then bg:Destroy() end
        end
    end)
end

-- noclip
local ncConn
local function startNC()
    ncConn = RunService.Stepped:Connect(function()
        pcall(function()
            if char then for _,p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end
        end)
    end)
end
local function stopNC()
    if ncConn then ncConn:Disconnect(); ncConn=nil end
    pcall(function() if char then for _,p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=true end end end end)
end

-- chams
local chamList = {}
local function setCham(on)
    for _, s in pairs(chamList) do pcall(function() s:Destroy() end) end; chamList={}
    if not on then return end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= lp then pcall(function()
            if not getChar(p) then return end
            for _, part in pairs(getChar(p):GetDescendants()) do
                if part:IsA("BasePart") then
                    local s=Instance.new("SelectionBox"); s.Name="SKCham"
                    s.Adornee=part; s.Color3=Color3.fromRGB(220,40,40)
                    s.LineThickness=0.04; s.SurfaceTransparency=0.6
                    s.SurfaceColor3=Color3.fromRGB(220,40,40); s.Parent=part
                    table.insert(chamList,s)
                end
            end
        end) end
    end
end

-- ESP
local espList = {}
local function clearESP()
    for _,b in pairs(espList) do pcall(function() b:Destroy() end) end; espList={}
end
local function addESP(part, txt, col)
    pcall(function()
        local bb=Instance.new("BillboardGui"); bb.Size=UDim2.new(0,120,0,24)
        bb.StudsOffset=Vector3.new(0,2.5,0); bb.AlwaysOnTop=true; bb.Parent=part
        local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,0,1,0)
        lb.BackgroundTransparency=1; lb.Text=txt; lb.TextColor3=col
        lb.TextSize=12; lb.Font=Enum.Font.GothamBold; lb.TextStrokeTransparency=0; lb.Parent=bb
        table.insert(espList,bb)
    end)
end

-- lighting backup
local origBr=Lighting.Brightness; local origAmb=Lighting.Ambient
local origFE=Lighting.FogEnd; local origFS=Lighting.FogStart

-- scan helpers
local function scan(tags)
    local r={}
    for _,v in pairs(WS:GetDescendants()) do
        if v:IsA("Model") then
            local n=v.Name:lower()
            for _,t in pairs(tags) do if n:find(t) then table.insert(r,v); break end end
        end
    end
    return r
end
local function namematch(v, tags)
    local n=v.Name:lower()
    for _,t in pairs(tags) do if n:find(t) then return true end end
    return false
end
local function nearestTruck()
    if not hrp then return end
    local best,bd=nil,math.huge
    for _,v in pairs(WS:GetDescendants()) do
        if (v:IsA("Model") or v:IsA("BasePart")) and namematch(v,{"truck","sell","crate","body"}) then
            local pos=v:IsA("Model") and (v.PrimaryPart and v.PrimaryPart.Position or v:GetModelCF().Position) or v.Position
            local d=(hrp.Position-pos).Magnitude; if d<bd then bd=d; best=v end
        end
    end
    return best
end
local function bringToTruck(body)
    pcall(function()
        local truck=nearestTruck(); if not truck then return end
        local pos=truck:IsA("Model") and (truck.PrimaryPart and truck.PrimaryPart.Position or truck:GetModelCF().Position) or truck.Position
        local root=body:FindFirstChild("HumanoidRootPart") or body:FindFirstChildOfClass("BasePart")
        if root then root.CFrame=CFrame.new(pos+Vector3.new(0,2,0)) end
    end)
end
local function pullLever()
    pcall(function()
        for _,v in pairs(WS:GetDescendants()) do
            if (v:IsA("BasePart") or v:IsA("Model")) and namematch(v,{"lever","hideout","switch"}) then
                local part=v:IsA("Model") and (v.PrimaryPart or v:FindFirstChildOfClass("BasePart")) or v
                if part and hrp and (hrp.Position-part.Position).Magnitude < 25 then
                    local pp=v:FindFirstChildOfClass("ProximityPrompt") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ProximityPrompt",true))
                    if pp then pcall(function() pp:InputHoldBegin() end) end
                    local cd=v:FindFirstChildOfClass("ClickDetector") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ClickDetector",true))
                    if cd then pcall(function() fireClickDetector(cd) end) end
                end
            end
        end
    end)
end

-- ══════════════════════════════════════════
-- GUI
-- ══════════════════════════════════════════
local sg=Instance.new("ScreenGui"); sg.Name="SharkSKS"; sg.ResetOnSpawn=false
sg.DisplayOrder=9999; sg.IgnoreGuiInset=true
local cg=pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not cg then sg.Parent=pg end

local W,H = 480, 400
local ACCENT   = Color3.fromRGB(180, 30, 30)
local BG       = Color3.fromRGB(13, 13, 18)
local BG2      = Color3.fromRGB(8,  8, 13)
local ROW      = Color3.fromRGB(20, 20, 28)
local ROW_ON   = Color3.fromRGB(28, 12, 12)
local TEXT     = Color3.fromRGB(195, 195, 215)
local SUBTEXT  = Color3.fromRGB(90, 90, 110)
local SIDEBAR  = 110
local TOPBAR   = 34

local main=Instance.new("Frame"); main.Size=UDim2.new(0,W,0,H)
main.Position=UDim2.new(0.5,-W/2,0.5,-H/2); main.BackgroundColor3=BG
main.BorderSizePixel=0; main.Active=true; main.Draggable=true; main.ZIndex=10; main.Parent=sg
local cr=Instance.new("UICorner"); cr.CornerRadius=UDim.new(0,8); cr.Parent=main
local str=Instance.new("UIStroke"); str.Color=ACCENT; str.Thickness=1.2; str.Parent=main

-- topbar
local top=Instance.new("Frame"); top.Size=UDim2.new(1,0,0,TOPBAR); top.BackgroundColor3=BG2
top.BorderSizePixel=0; top.ZIndex=11; top.Parent=main
local cr2=Instance.new("UICorner"); cr2.CornerRadius=UDim.new(0,8); cr2.Parent=top
-- patch bottom corners
local patch=Instance.new("Frame"); patch.Size=UDim2.new(1,0,0,8); patch.Position=UDim2.new(0,0,1,-8)
patch.BackgroundColor3=BG2; patch.BorderSizePixel=0; patch.ZIndex=11; patch.Parent=top

local logo=Instance.new("TextLabel"); logo.Size=UDim2.new(1,-36,1,0); logo.Position=UDim2.new(0,12,0,0)
logo.BackgroundTransparency=1; logo.Text="🔫  SHARK HUB  ·  Silent Killer"
logo.TextColor3=Color3.fromRGB(220,55,55); logo.TextSize=11; logo.Font=Enum.Font.GothamBold
logo.TextXAlignment=Enum.TextXAlignment.Left; logo.ZIndex=12; logo.Parent=top

local xbtn=Instance.new("TextButton"); xbtn.Size=UDim2.new(0,20,0,20); xbtn.Position=UDim2.new(1,-26,0.5,-10)
xbtn.BackgroundColor3=Color3.fromRGB(140,25,25); xbtn.Text="✕"; xbtn.TextColor3=Color3.new(1,1,1)
xbtn.TextSize=11; xbtn.Font=Enum.Font.GothamBold; xbtn.BorderSizePixel=0; xbtn.ZIndex=13; xbtn.Parent=top
Instance.new("UICorner").Parent=xbtn
xbtn.MouseButton1Click:Connect(function() main.Visible=false end)

-- sidebar
local sb=Instance.new("Frame"); sb.Size=UDim2.new(0,SIDEBAR,1,-TOPBAR); sb.Position=UDim2.new(0,0,0,TOPBAR)
sb.BackgroundColor3=BG2; sb.BorderSizePixel=0; sb.ZIndex=11; sb.Parent=main
local cr3=Instance.new("UICorner"); cr3.CornerRadius=UDim.new(0,8); cr3.Parent=sb
local sbPatch=Instance.new("Frame"); sbPatch.Size=UDim2.new(0,8,1,0); sbPatch.Position=UDim2.new(1,-8,0,0)
sbPatch.BackgroundColor3=BG2; sbPatch.BorderSizePixel=0; sbPatch.ZIndex=11; sbPatch.Parent=sb

local sbList=Instance.new("UIListLayout"); sbList.SortOrder=Enum.SortOrder.LayoutOrder; sbList.Padding=UDim.new(0,2); sbList.Parent=sb
local sbPad=Instance.new("UIPadding"); sbPad.PaddingTop=UDim.new(0,8); sbPad.PaddingLeft=UDim.new(0,6); sbPad.PaddingRight=UDim.new(0,6); sbPad.Parent=sb

-- content
local content=Instance.new("Frame"); content.Size=UDim2.new(1,-SIDEBAR-6,1,-TOPBAR-6)
content.Position=UDim2.new(0,SIDEBAR+6,0,TOPBAR+4); content.BackgroundTransparency=1; content.ZIndex=11; content.Parent=main

-- hint bar
local hint=Instance.new("Frame"); hint.Size=UDim2.new(1,0,0,18); hint.Position=UDim2.new(0,0,1,-18)
hint.BackgroundColor3=BG2; hint.BorderSizePixel=0; hint.ZIndex=11; hint.Parent=main
local hintL=Instance.new("TextLabel"); hintL.Size=UDim2.new(1,-12,1,0); hintL.Position=UDim2.new(0,8,0,0)
hintL.BackgroundTransparency=1; hintL.Text="[Insert] show/hide  ·  [V] shift lock"
hintL.TextColor3=SUBTEXT; hintL.TextSize=9; hintL.Font=Enum.Font.Gotham; hintL.TextXAlignment=Enum.TextXAlignment.Left
hintL.ZIndex=12; hintL.Parent=hint

-- pages + tabs
local pages={} local tabBtns={}
local function makePage(name)
    local sf=Instance.new("ScrollingFrame"); sf.Name=name; sf.Size=UDim2.new(1,0,1,-20)
    sf.BackgroundTransparency=1; sf.BorderSizePixel=0; sf.ScrollBarThickness=2
    sf.ScrollBarImageColor3=ACCENT; sf.CanvasSize=UDim2.new(0,0,0,0)
    sf.AutomaticCanvasSize=Enum.AutomaticSize.Y; sf.Visible=false; sf.ZIndex=12; sf.Parent=content
    local ul=Instance.new("UIListLayout"); ul.SortOrder=Enum.SortOrder.LayoutOrder; ul.Padding=UDim.new(0,4); ul.Parent=sf
    local pad=Instance.new("UIPadding"); pad.PaddingRight=UDim.new(0,6); pad.PaddingTop=UDim.new(0,2); pad.Parent=sf
    pages[name]=sf; return sf
end
local function selectTab(name)
    for n,p in pairs(pages) do p.Visible=(n==name) end
    for n,b in pairs(tabBtns) do
        b.BackgroundColor3 = n==name and ACCENT or Color3.fromRGB(18,18,26)
        b.TextColor3 = n==name and Color3.new(1,1,1) or SUBTEXT
    end
end
local function makeTab(icon, label, name)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(1,0,0,32); b.LayoutOrder=#sb:GetChildren()
    b.BackgroundColor3=Color3.fromRGB(18,18,26); b.Text=icon.."  "..label
    b.TextColor3=SUBTEXT; b.TextSize=10; b.Font=Enum.Font.GothamBold
    b.TextXAlignment=Enum.TextXAlignment.Left; b.BorderSizePixel=0; b.ZIndex=12; b.Parent=sb
    Instance.new("UICorner").Parent=b; tabBtns[name]=b
    b.MouseButton1Click:Connect(function() selectTab(name) end)
end

local pCombat=makePage("Combat"); local pBodies=makePage("Bodies")
local pESP=makePage("ESP"); local pPlayer=makePage("Player")
makeTab("🎯","Combat","Combat"); makeTab("💀","Bodies","Bodies")
makeTab("👁","ESP","ESP"); makeTab("🧍","Player","Player")
selectTab("Combat")

-- ── widget builders ──────────────────────
local function sep(page, label)
    local f=Instance.new("Frame"); f.Size=UDim2.new(1,0,0,20); f.BackgroundTransparency=1
    f.LayoutOrder=#page:GetChildren(); f.ZIndex=13; f.Parent=page
    local ln=Instance.new("Frame"); ln.Size=UDim2.new(1,0,0,1); ln.Position=UDim2.new(0,0,0.5,0)
    ln.BackgroundColor3=Color3.fromRGB(40,18,18); ln.BorderSizePixel=0; ln.ZIndex=14; ln.Parent=f
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(0,0,1,0); lb.AutomaticSize=Enum.AutomaticSize.X
    lb.Position=UDim2.new(0,6,0,0); lb.BackgroundColor3=BG
    lb.Text="  "..label.."  "; lb.TextColor3=ACCENT; lb.TextSize=9; lb.Font=Enum.Font.GothamBold; lb.ZIndex=15; lb.Parent=f
end

local function toggle(page, label, sublabel, key, cb)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,36); row.BackgroundColor3=ROW
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,-52,0,20); lb.Position=UDim2.new(0,10,0,6)
    lb.BackgroundTransparency=1; lb.Text=label; lb.TextColor3=TEXT; lb.TextSize=11
    lb.Font=Enum.Font.GothamBold; lb.TextXAlignment=Enum.TextXAlignment.Left; lb.ZIndex=14; lb.Parent=row
    if sublabel and sublabel~="" then
        local sl=Instance.new("TextLabel"); sl.Size=UDim2.new(1,-52,0,14); sl.Position=UDim2.new(0,10,0,22)
        sl.BackgroundTransparency=1; sl.Text=sublabel; sl.TextColor3=SUBTEXT; sl.TextSize=9
        sl.Font=Enum.Font.Gotham; sl.TextXAlignment=Enum.TextXAlignment.Left; sl.ZIndex=14; sl.Parent=row
    end
    local pill=Instance.new("Frame"); pill.Size=UDim2.new(0,36,0,18); pill.Position=UDim2.new(1,-44,0.5,-9)
    pill.BackgroundColor3=Color3.fromRGB(35,22,22); pill.BorderSizePixel=0; pill.ZIndex=14; pill.Parent=row
    Instance.new("UICorner").Parent=pill
    local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,12,0,12); knob.Position=UDim2.new(0,3,0.5,-6)
    knob.BackgroundColor3=Color3.fromRGB(100,70,70); knob.BorderSizePixel=0; knob.ZIndex=15; knob.Parent=pill
    Instance.new("UICorner").Parent=knob
    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1
    btn.Text=""; btn.ZIndex=16; btn.Parent=row
    local on=false
    btn.MouseButton1Click:Connect(function()
        on=not on; cfg[key]=on
        pill.BackgroundColor3=on and ACCENT or Color3.fromRGB(35,22,22)
        knob.BackgroundColor3=on and Color3.new(1,1,1) or Color3.fromRGB(100,70,70)
        knob.Position=on and UDim2.new(1,-15,0.5,-6) or UDim2.new(0,3,0.5,-6)
        row.BackgroundColor3=on and ROW_ON or ROW
        if cb then pcall(function() cb(on) end) end
    end)
end

local function slider(page, label, key, mn, mx, def)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,50); row.BackgroundColor3=ROW
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,-50,0,22); lb.Position=UDim2.new(0,10,0,4)
    lb.BackgroundTransparency=1; lb.Text=label; lb.TextColor3=TEXT; lb.TextSize=11; lb.Font=Enum.Font.GothamBold
    lb.TextXAlignment=Enum.TextXAlignment.Left; lb.ZIndex=14; lb.Parent=row
    local vl=Instance.new("TextLabel"); vl.Size=UDim2.new(0,40,0,22); vl.Position=UDim2.new(1,-48,0,4)
    vl.BackgroundTransparency=1; vl.Text=tostring(def); vl.TextColor3=ACCENT; vl.TextSize=11
    vl.Font=Enum.Font.GothamBold; vl.TextXAlignment=Enum.TextXAlignment.Right; vl.ZIndex=14; vl.Parent=row
    local track=Instance.new("Frame"); track.Size=UDim2.new(1,-20,0,4); track.Position=UDim2.new(0,10,0,36)
    track.BackgroundColor3=Color3.fromRGB(30,16,16); track.BorderSizePixel=0; track.ZIndex=14; track.Parent=row
    Instance.new("UICorner").Parent=track
    local pct=(def-mn)/(mx-mn)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(pct,0,1,0); fill.BackgroundColor3=ACCENT
    fill.BorderSizePixel=0; fill.ZIndex=15; fill.Parent=track; Instance.new("UICorner").Parent=fill
    local knob=Instance.new("TextButton"); knob.Size=UDim2.new(0,12,0,12); knob.Position=UDim2.new(pct,-6,0.5,-6)
    knob.BackgroundColor3=Color3.new(1,1,1); knob.Text=""; knob.BorderSizePixel=0; knob.ZIndex=16; knob.Parent=track
    Instance.new("UICorner").Parent=knob
    cfg[key]=def; local drag=false
    knob.MouseButton1Down:Connect(function() drag=true end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    UIS.InputChanged:Connect(function(i)
        if drag and i.UserInputType==Enum.UserInputType.MouseMovement then
            local rel=math.clamp((i.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
            local val=math.floor(mn+rel*(mx-mn)); cfg[key]=val
            fill.Size=UDim2.new(rel,0,1,0); knob.Position=UDim2.new(rel,-6,0.5,-6); vl.Text=tostring(val)
        end
    end)
end

local function btn(page, label, color, cb)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(1,0,0,32)
    b.BackgroundColor3=color or ACCENT; b.Text=label; b.TextColor3=Color3.new(1,1,1)
    b.TextSize=11; b.Font=Enum.Font.GothamBold; b.BorderSizePixel=0
    b.LayoutOrder=#page:GetChildren(); b.ZIndex=13; b.Parent=page
    Instance.new("UICorner").Parent=b; b.MouseButton1Click:Connect(function() pcall(cb) end)
end

local function dropdown(page, label, key, opts)
    local row=Instance.new("Frame"); row.Size=UDim2.new(1,0,0,36); row.BackgroundColor3=ROW
    row.BorderSizePixel=0; row.LayoutOrder=#page:GetChildren(); row.ZIndex=13; row.Parent=page
    Instance.new("UICorner").Parent=row
    local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(0.55,0,1,0); lb.Position=UDim2.new(0,10,0,0)
    lb.BackgroundTransparency=1; lb.Text=label; lb.TextColor3=TEXT; lb.TextSize=11
    lb.Font=Enum.Font.GothamBold; lb.TextXAlignment=Enum.TextXAlignment.Left; lb.ZIndex=14; lb.Parent=row
    local idx=1; cfg[key]=opts[idx]
    local vb=Instance.new("TextButton"); vb.Size=UDim2.new(0,96,0,24); vb.Position=UDim2.new(1,-102,0.5,-12)
    vb.BackgroundColor3=Color3.fromRGB(35,18,18); vb.Text=opts[idx]; vb.TextColor3=TEXT
    vb.TextSize=10; vb.Font=Enum.Font.GothamBold; vb.BorderSizePixel=0; vb.ZIndex=14; vb.Parent=row
    Instance.new("UICorner").Parent=vb
    vb.MouseButton1Click:Connect(function()
        idx=idx%#opts+1; cfg[key]=opts[idx]; vb.Text=opts[idx]
    end)
end

-- ── populate ─────────────────────────────
-- COMBAT
sep(pCombat, "Silent Aim")
toggle(pCombat, "Silent Aim", "Redirect shot to nearest target", "silentAim", function(v) if v then startSA() else stopSA() end end)
dropdown(pCombat, "Target Bone", "saTarget", {"Head","Torso","HumanoidRootPart"})
toggle(pCombat, "Wall Check", "Skip targets behind walls", "saWallCheck")
slider(pCombat, "FOV Radius", "saFOV", 40, 300, 120)
sep(pCombat, "Misc")
toggle(pCombat, "Auto Skip KillCam", "Press skip automatically", "autoSkip")

-- BODIES
sep(pBodies, "Body Management")
btn(pBodies, "Bring Nearest Body", Color3.fromRGB(100,25,25), function()
    local bodies=scan({"body","dead","corpse","victim","target"})
    if #bodies>0 and hrp then
        local best,bd=nil,math.huge
        for _,b in pairs(bodies) do
            local r=b:FindFirstChild("HumanoidRootPart") or b:FindFirstChildOfClass("BasePart")
            if r then local d=(hrp.Position-r.Position).Magnitude; if d<bd then bd=d; best=b end end
        end
        if best then bringToTruck(best) end
    end
end)
btn(pBodies, "Bring ALL Bodies", Color3.fromRGB(120,20,20), function()
    for _,b in pairs(scan({"body","dead","corpse","victim","target"})) do bringToTruck(b) end
end)
toggle(pBodies, "Auto Bring Bodies", "Every 3s bring all bodies to truck", "bringAll")
toggle(pBodies, "Auto Clean Blood", "Hide blood/stain decals", "autoClean", function(v)
    if v then for _,p in pairs(WS:GetDescendants()) do
        if (p:IsA("BasePart") or p:IsA("Decal")) then
            local n=p.Name:lower()
            if n:find("blood") or n:find("splat") or n:find("stain") then p.Transparency=1 end
        end
    end end
end)
sep(pBodies, "Hideout")
toggle(pBodies, "Hideout Auto Sell", "Trigger sell zone every 5s", "autoSell")
btn(pBodies, "Pull Lever", Color3.fromRGB(80,45,15), pullLever)
toggle(pBodies, "Auto Pull Lever", "Pull lever every 4s if nearby", "autoPullLever")

-- ESP
sep(pESP, "Target Tags")
toggle(pESP, "Target ESP", "$1,800 contract target", "espTarget")
toggle(pESP, "Guard ESP", "Security / Police NPCs", "espGuard")
toggle(pESP, "Dead Body ESP", "Bodies on the floor", "espBody")
toggle(pESP, "CCTV ESP", "Surveillance cameras", "espCCTV")
toggle(pESP, "Loot ESP", "Weapons & pickups", "espLoot")
sep(pESP, "Visual FX")
toggle(pESP, "Chams", "Enemy outline via SelectionBox", "chams", function(v) setCham(v) end)
toggle(pESP, "Fullbright", "Max environment lighting", "fullbright", function(v)
    if v then Lighting.Brightness=10; Lighting.Ambient=Color3.new(1,1,1); Lighting.OutdoorAmbient=Color3.new(1,1,1)
    else Lighting.Brightness=origBr; Lighting.Ambient=origAmb end
end)
toggle(pESP, "No Fog", "Remove all fog", "noFog", function(v)
    if v then Lighting.FogEnd=1e6; Lighting.FogStart=1e6
    else Lighting.FogEnd=origFE; Lighting.FogStart=origFS end
end)

-- PLAYER
sep(pPlayer, "Stats")
toggle(pPlayer, "Infinite Stamina", "Keeps stamina attribute maxed", "infStamina")
sep(pPlayer, "Movement")
toggle(pPlayer, "Speed Hack", "", "speedHack")
slider(pPlayer, "Walk Speed", "speedVal", 16, 200, 60)
toggle(pPlayer, "Jump Hack", "", "jumpHack")
slider(pPlayer, "Jump Height", "jumpVal", 50, 300, 80)
toggle(pPlayer, "Noclip", "No collision every frame", "noclip", function(v) if v then startNC() else stopNC() end end)
toggle(pPlayer, "Fly", "WASD + Space/Ctrl", "fly", function(v) if v then startFly() else stopFly() end end)
slider(pPlayer, "Fly Speed", "flySpeed", 20, 250, 60)
sep(pPlayer, "Misc")
toggle(pPlayer, "Anti-AFK", "Micro-move every 30s", "antiAfk")

-- ── heartbeat ────────────────────────────
local t={} for i=1,10 do t[i]=0 end

RunService.Heartbeat:Connect(function(dt)
    for i=1,10 do t[i]=t[i]+dt end

    -- stats
    pcall(function()
        if hum then
            if cfg.speedHack  then hum.WalkSpeed=cfg.speedVal end
            if cfg.jumpHack   then hum.JumpPower=cfg.jumpVal end
            if cfg.infStamina then
                if hum:GetAttribute("Stamina") ~= nil then
                    hum:SetAttribute("Stamina", hum:GetAttribute("MaxStamina") or 100)
                end
            end
        end
    end)

    -- fly
    pcall(function()
        if cfg.fly and hrp then
            local bv=hrp:FindFirstChild("SKFlyV")
            local bg=hrp:FindFirstChild("SKFlyG")
            if not bv then startFly(); bv=hrp:FindFirstChild("SKFlyV"); bg=hrp:FindFirstChild("SKFlyG") end
            if bv and bg then
                local cf=Camera.CFrame; local dir=Vector3.zero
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
    end)

    -- skip killcam 0.5s
    if cfg.autoSkip and t[1]>=0.5 then t[1]=0
        pcall(function()
            for _,g in pairs(pg:GetDescendants()) do
                if g:IsA("TextButton") or g:IsA("ImageButton") then
                    local n=g.Name:lower()
                    if n:find("skip") or n:find("respawn") or n:find("continue") then
                        pcall(function() g.MouseButton1Click:Fire() end)
                    end
                end
            end
        end)
    end

    -- bring bodies 3s
    if cfg.bringAll and t[2]>=3 then t[2]=0
        pcall(function()
            for _,b in pairs(scan({"body","dead","corpse","victim"})) do bringToTruck(b) end
        end)
    end

    -- clean blood 2s
    if cfg.autoClean and t[3]>=2 then t[3]=0
        pcall(function()
            for _,p in pairs(WS:GetDescendants()) do
                if p:IsA("BasePart") or p:IsA("Decal") then
                    local n=p.Name:lower()
                    if n:find("blood") or n:find("splat") or n:find("stain") then p.Transparency=1 end
                end
            end
        end)
    end

    -- auto sell 5s
    if cfg.autoSell and t[4]>=5 then t[4]=0
        pcall(function()
            for _,v in pairs(WS:GetDescendants()) do
                if namematch(v,{"sell","crate","hideout"}) then
                    local pp=v:FindFirstChildOfClass("ProximityPrompt") or (v:IsA("Model") and v:FindFirstChildWhichIsA("ProximityPrompt",true))
                    if pp then pcall(function() pp:InputHoldBegin() end) end
                end
            end
        end)
    end

    -- lever 4s
    if cfg.autoPullLever and t[5]>=4 then t[5]=0; pcall(pullLever) end

    -- anti-afk 30s
    if cfg.antiAfk and t[6]>=30 then t[6]=0
        pcall(function()
            if hrp then
                local orig=hrp.CFrame; hrp.CFrame=orig*CFrame.new(0,0,0.1)
                task.defer(function() pcall(function() if hrp then hrp.CFrame=orig end end) end)
            end
        end)
    end

    -- esp 0.5s
    if t[7]>=0.5 then t[7]=0
        pcall(clearESP)
        pcall(function()
            for _,v in pairs(WS:GetDescendants()) do
                if not v:IsA("Model") then continue end
                local root=v:FindFirstChild("HumanoidRootPart") or v:FindFirstChildOfClass("BasePart")
                if not root then continue end
                if cfg.espTarget and namematch(v,{"target","assassin","victim","vip"}) then
                    addESP(root,"🎯 TARGET $1,800",Color3.fromRGB(255,70,70)) end
                if cfg.espGuard and namematch(v,{"guard","security","police","officer"}) then
                    addESP(root,"🛡 GUARD",Color3.fromRGB(80,130,255)) end
                if cfg.espBody and namematch(v,{"body","dead","corpse"}) then
                    addESP(root,"💀 BODY",Color3.fromRGB(180,180,180)) end
                if cfg.espCCTV and namematch(v,{"cctv","camera","cam","surveillance"}) then
                    addESP(root,"📷 CCTV",Color3.fromRGB(255,200,0)) end
                if cfg.espLoot and namematch(v,{"loot","item","pickup","weapon","gun","knife"}) then
                    addESP(root,"📦 LOOT",Color3.fromRGB(0,220,100)) end
            end
        end)
    end
end)

-- keybinds
UIS.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode==Enum.KeyCode.Insert then main.Visible=not main.Visible end
    if inp.KeyCode==Enum.KeyCode.V then
        cfg.shiftLock=not cfg.shiftLock
        pcall(function()
            local pm=require(lp.PlayerScripts:WaitForChild("PlayerModule"))
            pm:GetControls():Enable(not cfg.shiftLock)
        end)
    end
end)

print("[SharkHub] SKS v4 loaded")

end) -- end main pcall

if not _ok then warn("[SharkHub] FATAL: ".._err) end
