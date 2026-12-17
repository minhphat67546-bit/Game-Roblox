-- Solar escape. A camera-relative cube keeps the stars at infinity; only
-- the home planet and its satellite recede. Collision geometry stays fixed.
local Orbit={}
local V=Vector3.new
local hex=Color3.fromHex
local pi=math.pi
local up=V(0,1,0)
local faces={
    {"North",V(0,0,-1),up},{"South",V(0,0,1),up},
    {"East",V(1,0,0),up},{"West",V(-1,0,0),up},
    {"Top",up,V(0,0,1)},{"Bottom",-up,V(0,0,-1)},
}
local function heading(angle,elevation)
    return V(math.sin(angle)*math.cos(elevation),math.sin(elevation),-math.cos(angle)*math.cos(elevation))
end

-- The first minute gives the strongest sense of departure. The Earth
-- stays visible for late exploration and never jumps back at event resets.
function Orbit.flight(elapsed)
    local k=1-math.exp(-math.max(0,elapsed)/172)
    return 440+480*k,.40-.16*k,.06+.17*k
end

local function part(parent,name,cf,size,tone,material)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanQuery=false
    p.CanTouch=false
    p.CastShadow=false
    p.Material=material or Enum.Material.Metal
    p.Color=hex(tone)
    p.Size=size
    p.CFrame=cf
    p.Parent=parent
    return p
end

local function deck()
    local island=workspace:WaitForChild("LastCore"):WaitForChild("01_Island")
    local hide={SeaSurface=true,Current=true,Foam=true}
    local steel={Reef="202939",Crag="2F394A",Bedrock="202939",OuterGround="414D60",InnerVerge="354353",RingRoad="313744"}
    local function finish(p)
        if not p:IsA("BasePart") then return end
        if hide[p.Name] then
            p.LocalTransparencyModifier=1
        elseif steel[p.Name] then
            p.Color=hex(steel[p.Name])
            p.Material=Enum.Material.Metal
        end
    end
    island.DescendantAdded:Connect(finish)
    for _,p in island:GetDescendants() do finish(p) end
    local hull=Instance.new("Model")
    hull.Name="LastCoreHull"
    local function disc(radius,y,h,color,material)
        local p=part(hull,"Hull",CFrame.new(0,y,0)*CFrame.Angles(0,0,pi/2),V(h,2*radius,2*radius),color,material)
        p.Shape=Enum.PartType.Cylinder
    end
    disc(277,-38,23,"161E30")
    disc(320,-27,11,"2D4058")
    disc(353,-20,6,"192538")
    disc(355,-16,1.7,"54CDEB",Enum.Material.Neon)
    disc(355,-13,4.5,"354357")
    disc(345,-10,2,"1F2B40")
    for i=0,95 do
        local cf=CFrame.Angles(0,i*2*pi/96,0)
        local stripe=i%12==0
        part(hull,"Panel",cf*CFrame.new(0,-8.9,-302),V(16,.35,84),i%2==0 and "384860" or "2C3950")
        part(hull,"Pulse",cf*CFrame.new(0,-10.64,-349),V(19,.4,1.4),stripe and "FFB55F" or "59DAFF",Enum.Material.Neon)
        if i%3==0 then
            part(hull,"Conduit",cf*CFrame.new(0,-8.55,-302),V(.7,.25,80),"518AA9",Enum.Material.Neon)
        end
    end
    hull.Parent=workspace
end

local function rect(parent,x,y,w,h,color)
    local f=Instance.new("Frame")
    f.BorderSizePixel=0
    f.BackgroundColor3=hex(color)
    f.Position=UDim2.fromScale(x,y)
    f.Size=UDim2.fromScale(w,h)
    f.Parent=parent
    return f
end

local function circle(parent,x,y,size,color)
    local f=rect(parent,x-size/2,y-size/2,size,size,color)
    Instance.new("UICorner",f).CornerRadius=UDim.new(1,0)
    return f
end

-- Native UI fallback for clients with restricted image permissions or memory.
local function fallback(gui,name,color)
    if not color then
        local rng=Random.new(string.byte(name)*31+#name)
        for _=1,112 do
            local d=rng:NextNumber(.0009,.003)
            rect(gui,rng:NextNumber(),rng:NextNumber(),d,d,"D7E7FF").BackgroundTransparency=rng:NextNumber(.05,.59)
        end
        return
    end
    local diameter=if name=="Earth" then .81 elseif name=="Saturn" then .39 elseif name=="Sun" then .38 else .89
    local planet=circle(gui,.5,.5,diameter,color)
    local grad=Instance.new("UIGradient",planet)
    grad.Rotation=33
    grad.Color=ColorSequence.new(hex("FFFFFF"),hex(name=="Sun" and "F89D52" or "14243D"))
    if name=="Earth" then
        local edge=Instance.new("UIStroke",planet)
        edge.Color=hex("60BFFF") edge.Thickness=5
        for _,a in {{.3,.32,.25},{.38,.46,.19},{.68,.44,.31},{.56,.6,.16}} do
            circle(planet,a[1],a[2],a[3],"386067")
        end
        for _,a in {{.56,.35},{.68,.4},{.37,.52},{.62,.63}} do
            circle(planet,a[1],a[2],.10,"E94B23")
            circle(planet,a[1],a[2],.046,"FFCF71")
        end
    elseif name=="Saturn" then
        local ring=rect(gui,.07,.4,.86,.2,"FFDAAA")
        ring.BackgroundTransparency=1
        Instance.new("UICorner",ring).CornerRadius=UDim.new(.5,0)
        local line=Instance.new("UIStroke",ring)
        line.Thickness=8 line.Color=hex("DDB48F")
    end
end

local function paint(gui,source)
    local chunks=source:GetChildren()
    table.sort(chunks,function(a,b) return a.Name<b.Name end)
    local encoded={}
    for i,chunk in ipairs(chunks) do encoded[i]=chunk.Value end
    local codec=game:GetService("EncodingService")
    local bytes=codec:Base64Decode(buffer.fromstring(table.concat(encoded)))
    local raw=codec:DecompressBuffer(bytes,Enum.CompressionAlgorithm.Zstd)
    local side=math.sqrt(buffer.len(raw)/4)
    local size=Vector2.new(side,side)
    local image=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
    image:WritePixelsBuffer(Vector2.zero,size,raw)
    local label=Instance.new("ImageLabel")
    label.BackgroundTransparency=1
    label.Size=UDim2.fromScale(1,1)
    label.ImageContent=Content.fromObject(image)
    label.Parent=gui
end

function Orbit.start()
    local lighting=game:GetService("Lighting")
    local art=game:GetService("ReplicatedStorage"):WaitForChild("OrbitArt")
    local run=game:GetService("RunService")
    local sky=Instance.new("Model")
    sky.Name="LastCoreOrbit"
    sky.WorldPivot=CFrame.identity
    local jobs={}
    local function plane(name,dir,vertical,distance,size,color,roll)
        local cf=CFrame.lookAt(dir*distance,V(0,0,0),vertical)*CFrame.Angles(0,0,roll or 0)
        local p=part(sky,name,cf,V(size,size,.1),"030612",Enum.Material.SmoothPlastic)
        if color then p.Transparency=1 end
        local gui=Instance.new("SurfaceGui")
        gui.Face=Enum.NormalId.Front
        gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
        gui.CanvasSize=Vector2.new(1024,1024)
        gui.LightInfluence=0
        gui.MaxDistance=4000
        gui.Parent=p
        table.insert(jobs,{gui=gui,name=name,color=color})
        return p
    end
    local function body(name,az,el,distance,size,color,roll)
        return plane(name,heading(az,el),up,distance,size,color,roll)
    end
    local earth=body("Earth",.06,.40,440,418,"3985D2")
    local moon=body("Moon",-.57,.54,680,84,"B4BACE")
    local sun=lighting:GetSunDirection()
    plane("Sun",sun,up,925,575,"FFF1A5")
    local az=math.atan2(sun.X,-sun.Z)
    local toward=if az<0 then 1 else -1
    body("Mercury",az+.21*toward,.32,850,27,"AEA4A0")
    body("Venus",az+.38*toward,.40,850,60,"FFD3A6")
    body("Mars",.9,.27,850,92,"E66C42")
    body("Jupiter",-2.49,.31,850,261,"DDB089")
    body("Saturn",2.22,.38,850,486,"EDC890",-.33)
    body("Uranus",2.84,.20,850,86,"72E5ED")
    body("Neptune",-2.95,.48,850,69,"6387FC")
    for _,face in faces do plane(face[1],face[2],face[3],1010,2021) end
    local start=os.clock()
    local function follow()
        local camera=workspace.CurrentCamera
        if not camera then return end
        local pos=camera.CFrame.Position
        sky:PivotTo(CFrame.new(pos))
        local t=os.clock()-start
        local distance,elevation,angle=Orbit.flight(t)
        earth.CFrame=CFrame.lookAt(pos+heading(angle,elevation)*distance,pos,up)
        moon.CFrame=CFrame.lookAt(pos+heading(angle-.62,elevation+.14)*(distance*.53+450),pos,up)
    end
    follow()
    sky.Parent=workspace
    run:BindToRenderStep("LastCoreOrbit",Enum.RenderPriority.Camera.Value+1,follow)
    task.spawn(deck)
    for _,job in ipairs(jobs) do
        local ok=pcall(paint,job.gui,art:FindFirstChild(job.name))
        if not ok then fallback(job.gui,job.name,job.color) end
        task.wait()
    end
end
return Orbit
