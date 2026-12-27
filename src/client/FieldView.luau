-- Cosmetic effects only. The server chooses all hits, event sites and loot.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Field = require(game:GetService("ReplicatedStorage"):WaitForChild("Field"))
local View = {}
local Orbit = require(script.Parent:WaitForChild("Orbit"))
task.defer(Orbit.start)
local Outposts = require(script.Parent:WaitForChild("Outposts"))
local Journal = require(script.Parent:WaitForChild("Journal"))
task.defer(Outposts.start,Journal.titles)
local v = Vector3.new
local amber = Color3.fromHex("FF9960")
local blue = Color3.fromHex("80D7FF")
local white = Color3.new(1,1,1)
local eventKind, tint

local function neon(frame,size,color)
    local p = Instance.new("Part")
    p.Name = "LastCoreFX"
    p.Anchored = true
    p.CanCollide,p.CanTouch,p.CanQuery = false,false,false
    p.CastShadow = false
    p.Material = Enum.Material.Neon
    p.Size,p.CFrame,p.Color = size,frame,color
    p.Parent = workspace
    return p
end

local function fade(part,seconds,goal)
    goal.Transparency = 1
    TweenService:Create(part,TweenInfo.new(seconds,Enum.EasingStyle.Quad),goal):Play()
    Debris:AddItem(part,seconds+.05)
end

local function line(a,b,width,color,seconds)
    local p = neon(CFrame.lookAt((a+b)/2,b),v(width,width,(b-a).Magnitude),color)
    fade(p,seconds,{Size=v(.02,.02,p.Size.Z)})
end

local function pulse(point,color,radius)
    local p = neon(CFrame.new(point),v(.4,.4,.4),color)
    p.Shape = Enum.PartType.Ball
    p.Transparency = .55
    fade(p,.31,{Size=v(radius,radius,radius)})
end

-- The release also plays on misses. Its origin is the hand, never an invented victim.
function View.release(char,id)
    if View.reduced then return end
    local hand=char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    local root=char:FindFirstChild("HumanoidRootPart")
    if not hand or not root then return end
    local grip=char:FindFirstChild("HeldRelic")
    grip=grip and grip:FindFirstChild("Grip")
    local origin=grip and grip.Position or hand.Position
    local cam=workspace.CurrentCamera
    if cam and (cam.CFrame.Position-origin).Magnitude>100 then return end
    local color=Color3.fromHex((Field.combat[id] or Field.combat[0]).color)
    if id==2 then
        pulse(grip and (grip.CFrame*v(0,2.85,0)) or origin,color,1.35)
    elseif id==3 then
        local dir=root.CFrame.LookVector
        for _,s in {-1,1} do line(origin+v(0,s*.33,0),origin+dir*1.65,.07,color,.14) end
    elseif id==0 then
        line(origin,origin+root.CFrame.LookVector*.75,.09,color,.09)
    end
end

function View.strike(data)
    local action = Field.combat[data.weapon] or Field.outside
    local color = Color3.fromHex(action.color)
    local origin,target = data.from,data.to
    if View.reduced then pulse(target,color,1.25) return end
    if (target-origin).Magnitude<.01 then return end
    if data.weapon==1 then
        local base = CFrame.lookAt(origin,target)
        local span = data.weapon==4 and 3 or 5
        local last
        for i=-span,span do
            local point = (base*CFrame.Angles(0,i*.16,0)*CFrame.new(0,i*.19,-(target-origin).Magnitude)).Position
            if last then line(last,point,data.weapon==4 and .14 or .18,color,.23) end
            last = point
        end
    elseif data.weapon==2 then
        line(origin,target,.12,color,.19)
        for i=0,5 do
            local a=i*math.pi/3
            local dir=v(math.cos(a),.3,math.sin(a))
            local shard=neon(CFrame.new(target)*CFrame.Angles(0,-a,.63),v(.19,.62,.19),color)
            fade(shard,.32,{Position=target+dir*1.8,Size=v(.03,1.18,.03)})
        end
    elseif data.weapon==3 then
        local base=CFrame.lookAt(origin,target)
        line(origin,target,.09,color,.16)
        for i=0,7 do
            local a=i*math.pi/4
            local b=a+math.pi/4
            local function rim(t) return target+base.RightVector*math.cos(t)+base.UpVector*math.sin(t) end
            line(rim(a),rim(b),.085,i%2==0 and color or white,.24)
        end
    elseif data.weapon==4 then
        local side=CFrame.lookAt(origin,target).RightVector
        for _,s in {-1,1} do
            local d=side*.63+v(0,s*.8,0)
            line(target-d,target+d,.11,s==1 and color or white,.13)
        end
    else
        line(origin,target,.28,color,.14)
    end
    pulse(target,color,data.weapon==4 and 1.7 or data.weapon==2 and 3.1 or 2.4)
end

-- The eight existing airlocks all cross the same circular PvP boundary.
for gate=0,7 do
    local axis = CFrame.Angles(0,gate*math.pi/4,0)
    for i=-3,3 do
        local angle = i*3/Field.radius
        local cf = axis*CFrame.Angles(0,angle,0)*CFrame.new(0,.76,-Field.radius)
        neon(cf,v(2.25,.04,.24),Color3.fromHex("FF665A"))
    end
end

local function meteor(point)
    local start = point + v(-62,100,21)
    local rock = neon(CFrame.new(start),v(1.2,1.2,1.2),amber)
    rock.Shape = Enum.PartType.Ball
    local a,b = Instance.new("Attachment"),Instance.new("Attachment")
    a.Position,b.Position = v(0,0,-.6),v(0,0,.6)
    a.Parent,b.Parent = rock,rock
    local trail = Instance.new("Trail")
    trail.Attachment0,trail.Attachment1 = a,b
    trail.Color = ColorSequence.new(white,amber)
    trail.Transparency = NumberSequence.new(.12,1)
    trail.Lifetime = .28
    trail.FaceCamera = true
    trail.Parent = rock
    TweenService:Create(rock,TweenInfo.new(.92,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=point}):Play()
    Debris:AddItem(rock,1.3)
    task.delay(.92,function()
        if rock.Parent then rock.Transparency = 1 end
        pulse(point,amber,7)
    end)
end

local function lightning(point)
    local last = point
    for i=1,10 do
        local nextPoint = point + v(math.random(-4,4),i*7,math.random(-4,4))
        line(last,nextPoint,.24,blue,.32)
        last = nextPoint
    end
    pulse(point,blue,6)
end

function View.weather(kind,nextCore)
    Orbit.nextCore=nextCore
    if eventKind==kind then return end
    eventKind=kind
    if tint then tint:Destroy() tint=nil end
    if not kind then return end
    tint=Instance.new("ColorCorrectionEffect")
    tint.Name="LastCoreWeather"
    tint.TintColor=Color3.fromHex(kind==1 and "FFD3B5" or "B7DBFF")
    tint.Contrast=.08
    tint.Parent=Lighting
end

function View.beacon(pack,kind)
    local beam=neon(pack.CFrame*CFrame.new(0,18,0),v(.36,36,.36),kind==1 and amber or blue)
    beam.Transparency=.36
    beam.Parent=pack
    task.spawn(function()
        while pack.Parent do
            if kind==1 then meteor(pack.Position) else lightning(pack.Position) end
            task.wait(math.random(6,11))
        end
    end)
end

-- Decorative motion is local, time-synchronised and limited to nearby rooms.
local moving,doors={},{}
local bladeOffset=CFrame.new(3.5,0,0)*CFrame.Angles(0,0,.4)
local toHub=bladeOffset:Inverse()
local function slide(part,base,amount)
    local side=if part.Name=="DoorLeft" then -1 else 1
    part.CFrame=base*CFrame.new(5.25*side*amount,0,0)
end
local function track(part)
    if not part:IsA("BasePart") then return end
    local tag=part.Name
    if tag=="DoorLeft" or tag=="DoorRight" then
        local base=part.CFrame
        local offset=if tag=="DoorLeft" then 2.59 else -2.59
        doors[part]={base=base,center=base:PointToWorldSpace(Vector3.new(offset,-3,0)),open=1}
        slide(part,base,1)
    elseif tag=="Rotor" or tag=="ScanLine" or tag=="Planet" or tag=="Beacon" or tag=="Claw"
        or tag=="FanBlade" or tag=="Bubble" then
        moving[part]=part.CFrame
    end
end
function View.reduceMotion(on)
    View.reduced=on
    if on then
        for part,base in moving do part.CFrame=base end
        for part,door in doors do
            door.open=1
            slide(part,door.base,1)
        end
    end
end
task.defer(function()
    local map=workspace:WaitForChild("LastCore")
    local art=map:WaitForChild("DistrictArt")
    for _,group in {art,map:WaitForChild("08_Workshops")} do
        for _,part in group:GetDescendants() do track(part) end
        group.DescendantAdded:Connect(track)
        group.DescendantRemoving:Connect(function(p) moving[p]=nil doors[p]=nil end)
    end
    while art.Parent do
        task.wait(.066)
        local camera=workspace.CurrentCamera
        if View.reduced or not camera then continue end
        local char=game:GetService("Players").LocalPlayer.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if root then
            for part,door in doors do
                local near=(door.center-root.Position).Magnitude<16 or
                    (door.center-camera.CFrame.Position).Magnitude<10
                local target=if near then 1 else 0
                if door.open~=target then
                    door.open=math.clamp(door.open+(near and .32 or -.2),0,1)
                    slide(part,door.base,door.open)
                end
            end
        end
        local time=workspace:GetServerTimeNow()
        for part,base in moving do
            if (base.Position-camera.CFrame.Position).Magnitude>95 then continue end
            if part.Name=="FanBlade" then
                -- Rotate around the hub, retaining the original blade pitch.
                part.CFrame=base*toHub*CFrame.Angles(0,0,(time*.8)%(2*math.pi))*bladeOffset
            elseif part.Name=="Bubble" then
                local rise=(time*.8+base.Y*1.33)%6
                part.CFrame=base+Vector3.new(0,5.25+rise-base.Y,0)
            elseif part.Name=="Rotor" then
                part.CFrame=base*CFrame.Angles(0,0,time%math.pi)
            elseif part.Name=="ScanLine" then
                part.CFrame=base*CFrame.new(0,0,2.7*math.sin(time*1.6))
            elseif part.Name=="Planet" then
                part.CFrame=base+Vector3.new(0,.52*math.sin(time),0)
            elseif part.Name=="Beacon" then
                part.CFrame=CFrame.Angles(0,(time*.19)%(2*math.pi),0)*base
            elseif part.Name=="Claw" then
                part.CFrame=base-Vector3.new(0,.55*(1+math.sin(time)),0)
            end
        end
    end
end)

function View.orbitalDrop(pack)
    local teal = Color3.fromHex("5EF0E0")
    local gold = Color3.fromHex("FFD064")
    local beam = neon(pack.CFrame * CFrame.new(0, 22, 0), v(0.42, 44, 0.42), teal)
    beam.Transparency = 0.34
    beam.Parent = pack
    if View.reduced then
        pulse(pack.Position, teal, 7)
        return
    end
    local targetPos = pack.Position
    local startPos = targetPos + v(0, 96, 0)
    local pod = neon(CFrame.new(startPos), v(3.2, 2.4, 2.4), teal)
    local canopy = neon(CFrame.new(startPos + v(0, 5.5, 0)), v(6.8, 0.35, 6.8), gold)
    canopy.Transparency = 0.25
    TweenService:Create(pod, TweenInfo.new(1.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = targetPos}):Play()
    TweenService:Create(canopy, TweenInfo.new(1.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = targetPos + v(0, 4.2, 0), Transparency = 1}):Play()
    Debris:AddItem(pod, 1.45)
    Debris:AddItem(canopy, 1.45)
    task.delay(1.35, function()
        pulse(targetPos, teal, 9.5)
        pulse(targetPos + v(0, 1.2, 0), gold, 5.5)
    end)
end

local activePingFolder
function View.ping(pos, label, color)
    if activePingFolder and activePingFolder.Parent then activePingFolder:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "LastCorePing"
    folder.Parent = workspace
    activePingFolder = folder
    local tone = color or Color3.fromHex("FFDB63")
    local beam = neon(CFrame.new(pos + v(0, 11, 0)), v(0.22, 22, 0.22), tone)
    beam.Transparency = 0.28
    beam.Parent = folder
    local anchor = neon(CFrame.new(pos + v(0, 0.25, 0)), v(2.4, 0.16, 2.4), tone)
    anchor.Shape = Enum.PartType.Cylinder
    anchor.CFrame = CFrame.new(pos + v(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
    anchor.Transparency = 0.35
    anchor.Parent = folder
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(146, 36)
    bb.StudsOffset = v(0, 4.2, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 320
    bb.Parent = anchor
    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromHex("081328")
    bg.BackgroundTransparency = 0.16
    bg.BorderSizePixel = 0
    bg.Parent = bb
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", bg)
    stroke.Color = tone
    stroke.Thickness = 1.5
    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.fromScale(1, 1)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamBold
    txt.TextSize = 13
    txt.TextColor3 = Color3.fromHex("F6FCFF")
    txt.Text = label or "Đánh dấu"
    txt.Parent = bg
    pulse(pos, tone, 5.5)
    Debris:AddItem(folder, 10)
    return folder, txt
end

return View
