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
View.robot=require(script.Parent:WaitForChild("Companion")).new(game:GetService("Players").LocalPlayer)
script.Destroying:Connect(function() View.robot:destroy() end)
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
    local p = neon(CFrame.lookAt((a+b)/2,b),v(width,width,(b-a).Magnitude),color)
    fade(p,seconds,{Size=v(.02,.02,p.Size.Z)})
end

local function pulse(point,color,radius)
    local p = neon(CFrame.new(point),v(.4,.4,.4),color)
    p.Shape = Enum.PartType.Ball
    p.Transparency = .55
    fade(p,.31,{Size=v(radius,radius,radius)})
end

function View.strike(data)
    local action = Field.combat[data.weapon] or Field.outside
    local color = Color3.fromHex(action.color)
    local origin,target = data.from,data.to
    if data.weapon==1 then
        local base = CFrame.lookAt(origin,target)
        local last
        for i=-5,5 do
            local point = (base*CFrame.Angles(0,i*.16,0)*CFrame.new(0,i*.19,-(target-origin).Magnitude)).Position
            if last then line(last,point,.18,color,.23) end
            last = point
        end
    elseif data.weapon>=2 then
        line(origin,target,.23,color,.3)
        line(origin,target,.085,white,.15)
    else
        line(origin,target,.28,color,.14)
    end
    pulse(target,color,4.5)
end

-- The eight existing airlocks all cross the same circular PvP boundary.
for gate=0,7 do
    local axis = CFrame.Angles(0,gate*math.pi/4,0)
    local dock=axis*CFrame.new(0,.78,-Field.dockCenter)
    local w,d=Field.dockWidth,Field.dockDepth
    for _,side in ipairs({-1,1}) do
        neon(dock*CFrame.new(0,0,d*side),v(w*2,.08,.42),Color3.fromHex("72F5D0"))
        neon(dock*CFrame.new(w*side,0,0),v(.42,.08,d*2),Color3.fromHex("72F5D0"))
    end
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

return View
