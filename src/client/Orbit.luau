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

-- The bow faces +Z. Each drive sits outside the station walkways. A moving
-- stream of sparks gives the exhaust a direction even when viewed end-on.
local function drives(hull)
    local neon=Enum.Material.Neon
    for _,x in {-112,-61,61,112} do
        -- The new archipelago extends to radius 491. Run a spar below the
        -- deck and start the plume beyond the observatory, clear of both bays.
        local z=-510
        local mount=CFrame.new(x,-5,z)
        part(hull,"Spar",CFrame.new(x,-17,-412),V(10,9,196),"293D5B")
        part(hull,"Brace",CFrame.new(x,-11,-502),V(15,13,20),"4B5F79")
        local function ring(offset,length,width,color,material)
            local p=part(hull,"Drive",mount*CFrame.new(0,0,offset)*CFrame.Angles(0,pi/2,0),
                V(length,width,width),color,material)
            p.Shape=Enum.PartType.Cylinder
        end
        ring(6,31,18,"202B42")
        ring(10,5,19,"657998")
        ring(4,1,18.6,"52CBFF",neon)
        ring(-6,6,20,"536987")
        ring(-10,2,17,"192439")
        ring(-11,1,14,"5CDFFF",neon)
        ring(-11.6,.5,10,"DBFFFF",neon)
        local origin=part(hull,"Exhaust",mount*CFrame.new(0,0,-12),V(1,1,1),"FFFFFF")
        origin.Transparency=1
        local nozzle=Instance.new("Attachment",origin)
        local length=if math.abs(x)>100 then 175 else 265
        local function trail(scale,width,a,b,alpha)
            local tip=Instance.new("Attachment",origin)
            tip.Position=V(0,length*.09,-length)*scale
            local beam=Instance.new("Beam")
            beam.Name="IonTrail"
            beam.Attachment0=nozzle
            beam.Attachment1=tip
            beam.Width0=width
            beam.Width1=.3
            beam.FaceCamera=true
            beam.LightEmission=1
            beam.LightInfluence=0
            beam.Color=ColorSequence.new(hex(a),hex(b))
            local key=NumberSequenceKeypoint.new
            beam.Transparency=NumberSequence.new({key(0,alpha),key(.28,alpha+.12),key(1,1)})
            beam.Parent=origin
        end
        trail(1,21,"19A9FF","7040FF",.55)
        trail(.83,13,"50FFFF","3180FF",.21)
        trail(.39,7,"FFFFFF","54F5FF",.02)
        local sparks=Instance.new("ParticleEmitter")
        sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
        sparks.EmissionDirection=Enum.NormalId.Front
        sparks.SpreadAngle=Vector2.new(6,6)
        sparks.Acceleration=V(0,18,0)
        sparks.Speed=NumberRange.new(102,135)
        sparks.Lifetime=NumberRange.new(.55,length/135)
        sparks.Rate=15
        sparks.Size=NumberSequence.new(1.8,.12)
        sparks.Transparency=NumberSequence.new(.05,1)
        sparks.LightEmission=1
        sparks.Color=ColorSequence.new(hex("CDFFFF"),hex("539DFF"))
        sparks.Parent=origin
    end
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
    drives(hull)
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
        if name=="East" then
            local tile=rect(gui,.548,.055,.35,.35,"FFFFFF")
            tile.Name="Saturn"
            tile.BackgroundTransparency=1
            tile.Rotation=-19
            tile.ZIndex=2
            fallback(tile,"Saturn","EDC890")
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

local function decode(source)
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
    return image
end

local function paint(gui,source)
    local image=decode(source)
    local label=Instance.new("ImageLabel")
    label.BackgroundTransparency=1
    label.Size=UDim2.fromScale(1,1)
    label.ImageContent=Content.fromObject(image)
    label.Parent=gui
end

-- One shared fire texture, four staggered impacts at existing hot spots.
-- coreNext is the server's next 30-minute boundary, including Studio time skips.
local function eruptions(gui,art)
    local ok,texture=pcall(function()
        return Content.fromObject(decode(art:FindFirstChild("Blast")))
    end)
    local bursts={}
    for i,site in {{.524,.313,.255},{.711,.585,.18},{.427,.406,.19},{.707,.378,.27}} do
        local group=rect(gui,site[1],site[2],1,1,"FFFFFF")
        group.Name="Impact"
        group.AnchorPoint=Vector2.new(.5,.5)
        group.BackgroundTransparency=1
        group.ZIndex=3
        group.Visible=false
        local wave=circle(group,.5,.5,1,"FFFFFF")
        wave.AnchorPoint=Vector2.new(.5,.5)
        wave.Position=UDim2.fromScale(.5,.5)
        wave.BackgroundTransparency=1
        local edge=Instance.new("UIStroke",wave)
        edge.Color=hex("FFBF64")
        local fire
        if ok then
            fire=Instance.new("ImageLabel")
            fire.ImageContent=texture
            fire.BackgroundTransparency=1
            fire.Parent=group
        else
            fire=circle(group,.5,.5,1,"FF671F")
        end
        fire.AnchorPoint=Vector2.new(.5,.5)
        fire.Position=wave.Position
        local flash=circle(group,.5,.5,.29,"FFF9BF")
        bursts[i]={group=group,wave=wave,edge=edge,fire=fire,flash=flash,size=site[3]}
    end
    local last=-1
    return function(now,nextCore)
        if not nextCore or now-last<1/25 then return end
        last=now
        local phase=(now-nextCore)%900
        for i,b in bursts do
            local age=phase-(i-1)*3
            if age<0 or age>=12 then
                if b.group.Visible then b.group.Visible=false end
                continue
            end
            b.group.Visible=true
            local shock=math.min(1,age/4)^.58
            local radius=b.size*(.16+shock)
            b.wave.Size=UDim2.fromScale(radius,radius)
            b.edge.Thickness=1+4*(1-shock)
            b.edge.Transparency=.12+.88*shock
            local burn=math.min(1,age/.65)^.6*(1-age/18)
            local scale=b.size*(.15+burn*(.95+.06*math.sin(age*10)))
            b.fire.Size=UDim2.fromScale(scale,scale)
            b.fire.Rotation=63*i+age*3
            local fade=(age/12)^1.4
            if ok then
                b.fire.ImageTransparency=fade
                b.fire.ImageColor3=Color3.new(1,1-age/15,1-age/13)
            else
                b.fire.BackgroundTransparency=.25+.75*fade
            end
            b.flash.Size=UDim2.fromScale(scale*.29,scale*.29)
            b.flash.BackgroundTransparency=math.min(1,age/1.6)
        end
    end
end

function Orbit.start()
    local lighting=game:GetService("Lighting")
    local art=game:GetService("ReplicatedStorage"):WaitForChild("OrbitArt")
    local run=game:GetService("RunService")
    local sky=Instance.new("Model")
    sky.Name="LastCoreOrbit"
    sky.WorldPivot=CFrame.identity
    local jobs={}
    local function plane(name,dir,vertical,distance,size,color)
        local cf=CFrame.lookAt(dir*distance,V(0,0,0),vertical)
        local p=part(sky,name,cf,V(size,size,.1),"030612",Enum.Material.SmoothPlastic)
        if color then p.Transparency=1 end
        local gui=Instance.new("SurfaceGui")
        gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
        gui.Face=Enum.NormalId.Front
        gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
        gui.CanvasSize=Vector2.new(1024,1024)
        gui.LightInfluence=0
        gui.MaxDistance=4000
        gui.Parent=p
        table.insert(jobs,{gui=gui,name=name,color=color})
        return p
    end
    local function body(name,az,el,distance,size,color)
        return plane(name,heading(az,el),up,distance,size,color)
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
    body("Uranus",2.84,.20,850,86,"72E5ED")
    body("Neptune",-2.95,.48,850,69,"6387FC")
    for _,face in faces do plane(face[1],face[2],face[3],1010,2021) end
    local updateBlasts
    local start=os.clock()
    local function follow()
        local camera=workspace.CurrentCamera
        if not camera then return end
        if updateBlasts then updateBlasts(workspace:GetServerTimeNow(),Orbit.nextCore) end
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
        if job.name=="Earth" then updateBlasts=eruptions(job.gui,art) end
        task.wait()
    end
end
return Orbit
