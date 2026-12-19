-- Cosmetic effects only. The server chooses all hits, event sites and loot.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Field = require(game:GetService("ReplicatedStorage"):WaitForChild("Field"))
local View = {}
local Orbit = require(script.Parent:WaitForChild("Orbit"))
task.defer(Orbit.start)
local Outposts = require(script.Parent:WaitForChild("Outposts"))
View.award = Outposts.award
local Journal=require(script.Parent:WaitForChild("Journal"))
local map=workspace:WaitForChild("LastCore")
for n=65,72 do
    local letter=string.char(n)
    local key="Gallery_"..letter
    local function refresh()
        local level=map:GetAttribute(key) or 0
        Outposts.visit(letter,level,Journal.titles[level] or "")
    end
    map:GetAttributeChangedSignal(key):Connect(refresh)
    refresh()
end
task.defer(Outposts.start)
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
    if (a-b).Magnitude<.01 then return end
    local p = neon(CFrame.lookAt((a+b)/2,b),v(width,width,(b-a).Magnitude),color)
    fade(p,seconds,{Size=v(.02,.02,p.Size.Z)})
end

local function pulse(point,color,radius)
    local p = neon(CFrame.new(point),v(.4,.4,.4),color)
    p.Shape = Enum.PartType.Ball
    p.Transparency = .55
    fade(p,.31,{Size=v(radius,radius,radius)})
end

function View.strike(data,muzzle)
    local action = Field.combat[data.weapon] or Field.outside
    local color = Color3.fromHex(action.color)
    local origin,target = muzzle or data.from,data.to
    if (target-origin).Magnitude<.01 then return end
    if View.reduced then return end
    if data.weapon==1 or data.weapon==4 then
        local base = CFrame.lookAt(origin,target)
        local span = data.weapon==4 and 3 or 5
        local last
        for i=-span,span do
            local point = (base*CFrame.Angles(0,i*.16,0)*CFrame.new(0,i*.19,-(target-origin).Magnitude)).Position
            if last then line(last,point,data.weapon==4 and .14 or .18,color,.23) end
            last = point
        end
    elseif data.weapon==2 then
        line(origin,target,.22,color,.19)
        local frame=CFrame.lookAt(target,origin)
        for i=0,4 do
            local tip=frame*CFrame.Angles(0,0,i*math.pi*.4)*v(0,1.5,-.65)
            line(target,tip,.17,white,.27)
        end
    elseif data.weapon==3 then
        line(origin,target,.11,color,.22)
        line(target,target+(origin-target).Unit*math.min(3,(origin-target).Magnitude),.21,white,.1)
    else
        line(origin,target,.28,color,.14)
    end
    pulse(target,color,if data.down then 5.5 elseif data.weapon==4 then 2.1 else 3.2)
    if data.down or data.lunar then
        for i=0,7 do
            local d=CFrame.Angles(0,i*math.pi/4,0)*v(0,if i%2==1 then 1.4 else .45,-2.8)
            line(target+d*.3,target+d,.12,if data.down then amber else color,.26)
        end
    end
end

-- Only cosmetic parts move. The collidable feet, reactor, prompts and hit
-- locations never follow the animation. Rebuild the cache after streaming.
local machine,limbs,lastPhase
function View.guardian(x,t)
    if not x or x.id~=1 or View.reduced then
        if limbs then
            for p,cf in pairs(limbs) do if p.Parent then p.CFrame=cf end end
            machine,limbs,lastPhase=nil,nil,nil
        end
        return
    end
    if not machine or not machine.Parent then
        local map=workspace:FindFirstChild("LastCore")
        local frontier=map and map:FindFirstChild("Frontier")
        local model=frontier and frontier:FindFirstChild("Planet_1")
        if not model or not model:FindFirstChild("Land") then return end
        machine,limbs=model,{}
        for _,p in ipairs(machine:GetChildren()) do
            if p.Name=="Gauntlet" or p.Name=="Vent" or p.Name=="Elbow" then limbs[p]=p.CFrame end
        end
    end
    if x.phase=="idle" and lastPhase=="idle" then return end
    lastPhase=x.phase
    local core=machine:FindFirstChild("Weak")
    local prompt=core and core:FindFirstChild("Strike")
    if prompt then prompt.Enabled=x.phase=="open" and not x.spent end
    local left=(x.untilTime or t)-t
    local lift,slam=0,0
    if x.phase=="warn" then
        lift=math.clamp((Field.windup-left)/.65,0,1)*math.clamp((left-.06)/.25,0,1)
        slam=math.clamp((.22-left)/.22,0,1)^2
    elseif x.phase=="open" then
        slam=math.clamp(1-(Field.exposure-left)/.72,0,1)^2
    elseif x.phase=="rest" then slam=.75 end
    for part,base in pairs(limbs) do
        if not part.Parent then limbs[part]=nil continue end
        local elbow=part.Name=="Elbow"
        local h=(if elbow then .45 else 1)
        local pivot=CFrame.new(base.Position.X,23,base.Position.Z-3)
        local swing=pivot*CFrame.Angles(-lift*h*1.08,0,0)*pivot:Inverse()
        part.CFrame=swing*base+v(0,-6.6*h*slam,2.5*h*slam)
    end
end
function View.impact(x)
    if View.reduced or not x or not x.marks then return end
    for _,spot in ipairs(x.marks) do
        line(x.weak+v(0,23,0),spot,.34,amber,.16)
        pulse(spot,amber,7)
    end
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
    elseif tag=="Rotor" or tag=="ScanLine" or tag=="Planet" or tag=="Beacon" or tag=="Claw" then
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
    local art=workspace:WaitForChild("LastCore"):WaitForChild("DistrictArt")
    for _,part in art:GetDescendants() do track(part) end
    art.DescendantAdded:Connect(track)
    art.DescendantRemoving:Connect(function(p) moving[p]=nil doors[p]=nil end)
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
            if part.Name=="Rotor" then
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

return View
