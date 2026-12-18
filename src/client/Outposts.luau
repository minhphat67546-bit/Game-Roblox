-- Station interiors and dock lighting are local scenery. Nothing here participates
-- in raycasts, prompts, player movement or the server's ownership of the lockers.
local Outposts={}
local docks={}
local unit,rank,title,lit
-- Only the local profile supplies these values. Never infer another player's
-- collection from the world or write a cosmetic grant back to the server.
function Outposts.award(letter,level,name,powered)
    if unit==letter and rank==level and title==name and lit==powered then return end
    if unit~=letter and docks[unit] then docks[unit].display(0,"") end
    unit,rank,title,lit=letter,level,name,powered
    if docks[unit] then docks[unit].display(rank,title,lit) end
end
local V,CF,rot=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local metal,light=Enum.Material.Metal,Enum.Material.Neon
local dark,steel,white,ice="101C30","344A64","D4E1EB","73E5FC"
local finish={
    Deck="485970",Path="22324B",Bridge=dark,Floor="4C637C",Window="0C2739",
    BackWall=steel,Canopy=dark,Outer=steel,Inset=steel,Support=dark,Store=dark,
    Seawall=steel,Handrail=dark,Band="8195AA",Pylon=dark,Sign=dark,
    Fan=steel,Slats=white,Strap=dark,Footing=steel,
}

local stencil={
    A={"01110","10001","10001","11111","10001","10001","10001"},
    B={"11110","10001","10001","11110","10001","10001","11110"},
    C={"01111","10000","10000","10000","10000","10000","01111"},
    D={"11110","10001","10001","10001","10001","10001","11110"},
    E={"11111","10000","10000","11110","10000","10000","11111"},
    F={"11111","10000","10000","11110","10000","10000","10000"},
    G={"01111","10000","10000","10111","10001","10001","01110"},
    H={"10001","10001","10001","11111","10001","10001","10001"},
}

local function recolor(p)
    if not p:IsA("BasePart") then return end
    if finish[p.Name] then
        p.Color=hex(finish[p.Name])
        p.Material=metal
    elseif p.Name=="Flag" or p.Name=="Rod" then
        p.LocalTransparencyModifier=1
    elseif p.Name=="Stripe" and p.Size.X>20 then
        p.Color=hex("425570")
    elseif p.Name=="Line" then
        p.Color=hex("687F96")
    end
end

local function station(letter,accent)
    -- Local origin is the deck center. +Z points along the bridge to the city.
    local root=rot(0,-(string.byte(letter)-65)*math.pi/4,0)*CF(0,0,-308)
    local model=Instance.new("Model")
    model.Name="Dock_"..letter
    local function block(name,x,y,z,w,h,d,tone,angle,material)
        local p=Instance.new("Part")
        p.Name=name
        p.Anchored=true
        p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
        p.Material=material or metal
        p.Color=hex(tone)
        p.Size=V(w,h,d)
        p.CFrame=root*CF(x,y,z)*(angle or CFrame.identity)
        p.Parent=model
        return p
    end
    local function disc(x,y,z,diameter,depth,tone,material)
        local p=block("Rotor",x,y,z,depth,diameter,diameter,tone,rot(0,math.pi/2,0),material)
        p.Shape=Enum.PartType.Cylinder
        return p
    end
    local function lamp(p,color,range,brightness)
        local l=Instance.new("PointLight")
        l.Color=hex(color)
        l.Range=range
        l.Brightness=brightness
        l.Shadows=false
        l.Parent=p
        return l
    end
    local runway,rotors={},{}
    -- Raise the forward ID above the roof lip. Leave the original rear ID intact.
    disc(0,22.4,-8,16.5,4.5,dark)
    disc(0,22.4,-5.59,15.5,.4,accent,light)
    disc(0,22.4,-5.3,14.65,.3,steel)
    disc(0,22.4,-5,13.75,.42,dark)
    for row,bits in stencil[letter] do
        for first,last in bits:gmatch("()1+()") do
            block("DockID",(first+last-7)*.665,22.4+(4-row)*1.33,-4.62,(last-first)*1.33,1.33,.4,accent,nil,light)
        end
    end
    block("Lintel",0,13.6,-6.75,33,1.1,1.6,dark)
    local work=block("BayLight",0,12.97,-6.6,21,.22,.9,"FFEAC2",nil,light)
    lamp(work,"FFE2BE",24,1.7)
    block("Console",0,4.17,-19,13.7,.28,5.1,steel)
    block("Scanner",0,4.34,-18,8,.09,1.6,ice,nil,light)
    block("Sill",0,1,-21.9,39,.3,.8,ice,nil,light)
    block("MapScreen",0,8.7,-22.1,19,7.65,.52,dark)
    -- A miniature orbital chart behind the locker. Curves and a moving blip
    -- stay inside the frame so that the floor remains clear of interaction UI.
    local chart=block("Navigation",0,8.7,-21.75,18,6.8,.18,"0B283D")
    local panel=Instance.new("SurfaceGui")
    panel.Face=Enum.NormalId.Back
    panel.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    panel.CanvasSize=Vector2.new(720,272)
    panel.LightInfluence=0
    panel.MaxDistance=150
    panel.Parent=chart
    local function mark(x,y,w,h,color,oval)
        local f=Instance.new("Frame")
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromOffset(x,y)
        f.Size=UDim2.fromOffset(w,h)
        f.BorderSizePixel=0
        f.BackgroundColor3=hex(color)
        if oval then Instance.new("UICorner",f).CornerRadius=UDim.new(1,0) end
        f.Parent=panel
        return f
    end
    for i=1,6 do
        local orbit=mark(340,136,40*i,40*i,ice,true)
        orbit.BackgroundTransparency=1
        local edge=Instance.new("UIStroke",orbit)
        edge.Color=hex("3F859B")
        edge.Thickness=2
        mark(340+20*i*math.cos(i*2),136+20*i*math.sin(i*2),10,10,i==3 and accent or ice,true)
    end
    mark(340,136,26,26,"FFBF55",true)
    local blip=mark(340,136,13,13,"FFFFFF",true)
    for _,s in {-1,1} do
        for j=0,6 do
            mark(360+s*244,58+j*24,60+(j*41)%80,7,j==0 and accent or "5098B2")
        end
        local x=30*s
        -- Split armor and inset power lines leave a wide opening into the bay.
        block("Shoulder",16*s,18.45,-11,19,2,7,white,rot(0,0,.14*s))
        block("Fin",22*s,20.2,-13,5,4,9,steel,rot(0,0,-.29*s))
        block("FinEdge",22.8*s,22.16,-13,4.9,.36,9,accent,rot(0,0,-.29*s),light)
        block("RoofLip",14.9*s,16.9,-5.72,16.2,1.1,1.1,steel)
        for j=-1,1 do
            block("Gills",(13+j*1.6)*s,17.05,-5.12,.74,1.24,.16,accent,rot(0,0,-.45*s),light)
        end
        block("Bulkhead",21.9*s,7.8,-7.5,4.2,16.6,6,white,rot(0,0,.31*s))
        block("Seal",21.9*s,7.8,-4.39,2.1,16.6,.33,dark,rot(0,0,.31*s))
        block("Guide",21.9*s,7.8,-4.17,.41,12,.18,accent,rot(0,0,.31*s),light)
        block("Boot",23.5*s,2,-7,6,4,7,steel)
        block("LockerRail",10.5*s,7.5,-22,1.5,13.5,1.7,white)
        block("LockerLight",10.5*s,8,-21,.37,9,.4,ice,nil,light)
        block("Shelf",15.8*s,7,-19,9,1,6,steel)
        block("Cabinet",15.8*s,10,-19,8.8,5,5.4,"748DA3")
        for j=-1,1 do
            block("Cell",(15.8+2.5*j)*s,10,-16.2,1.8,3.9,.4,dark)
            block("Charge",(15.8+2.5*j)*s,11,-15.94,1.25,.37,.18,ice,nil,light)
        end
        block("CounterEnd",s*6.25,2.45,-16.55,1.35,3.2,.42,white)
        -- Cooling towers with a luminous rotor and swept dorsal fins.
        block("TowerBase",x,2.5,2,8,5,9,steel)
        block("TowerShell",x,10.6,2,6.5,12.5,7.7,white)
        block("TowerInset",x,10.4,5.94,4.6,11,.36,dark)
        for j=-1,1 do
            block("Grille",x+j*1.1,9.2,6.21,.39,7,.24,j==0 and accent or ice,nil,light)
        end
        block("Spine",x,22,1,4.8,16,5,steel)
        block("Crown",x,28,1,5.3,4.1,5.4,dark)
        block("Beacon",x,29.1,1,5.55,.7,5.6,accent,nil,light)
        block("Vane",32.4*s,24,1,2.4,16,3,white,rot(0,0,-s*.31))
        block("Vane",34*s,23,.9,1,11,2,accent,rot(0,0,-s*.31),light)
        disc(x,19,3,12.5,5.3,dark)
        disc(x,19,5.7,11.35,.6,white)
        disc(x,19,6.1,10,.45,steel)
        disc(x,19,6.4,8.9,.32,accent,light)
        disc(x,19,6.69,7.7,.44,dark)
        disc(x,19,7,4.8,.43,steel)
        disc(x,19,7.28,3.36,.28,ice,light)
        for j=1,3 do
            local a=j*math.pi*2/3
            local p=block("RotorBlade",x,19,7.53,.83,2.16,.27,white)
            table.insert(rotors,{part=p,axis=p.CFrame,angle=a,side=s})
        end
        -- Directional landing lights. All floor trim stays below ankle height.
        for j=1,6 do
            local p=block("Runway",s*9.1,.48,40-j*4.68,.68,.09,2.8,accent,nil,light)
            runway[j]=runway[j] or {}
            table.insert(runway[j],p)
        end
        for j=1,3 do
            block("Step",s*9.45,.23,11-j*4,.65,.17,3.1,ice,nil,light)
        end
        block("Apron",s*15,.18,2,8,.09,15,steel)
        for j=-2,2 do
            block("Tread",s*15,.26,2+j*2.6,6,.08,.46,"8193A2",rot(0,-.22*s,0))
        end
    end
    for j=0,15 do
        local a=j*math.pi/8
        block("LandingRing",9.16*math.sin(a),.45,3+9.16*math.cos(a),3.14,.13,.51,
            j%4==0 and ice or accent,rot(0,a,0),light)
    end
    model.Parent=workspace
    local state={center=root.Position,model=model}
    local plaque,caption,gems
    local beacon=block("FirstCargo",0,14.4,-5.46,16,.74,.7,dark)
    local glow=lamp(beacon,"FFD269",14,1.8)
    glow.Enabled=false
    function state.display(level,name,powered)
        glow.Enabled=powered==true
        beacon.Material=if powered then light else metal
        beacon.Color=hex(if powered then "FFD269" else dark)
        if not plaque and level<1 then return end
        if not plaque then
            plaque=block("CollectorPlaque",0,2.33,-16.46,10.5,1.35,.12,dark)
            local gui=Instance.new("SurfaceGui",plaque)
            gui.Face=Enum.NormalId.Back
            gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
            gui.CanvasSize=Vector2.new(630,81)
            gui.LightInfluence=0
            gui.MaxDistance=95
            caption=Instance.new("TextLabel",gui)
            caption.Name="CollectorTitle"
            caption.Size=UDim2.fromScale(1,1)
            caption.BackgroundTransparency=1
            caption.Font=Enum.Font.GothamBlack
            caption.TextColor3=hex("FFE28C")
            caption.TextSize=53
            gems={}
            for i,color in ipairs({ice,"AF87FF","FFCD55","FF536A"}) do
                local x=({-5.25,5.25,-3.75,3.75})[i]
                local stand=block("GemStand",x,4.47,-17.45,1.13,.24,1.13,dark)
                local gem=block("CollectionGem",x,5.44,-17.45,.94,.94,.94,color,rot(.58,0,.78),light)
                gems[i]={stand,gem}
            end
        end
        plaque.Transparency=if level>0 then 0 else 1
        caption.Text=if level>0 then name else ""
        for i,pair in ipairs(gems) do
            for _,obj in ipairs(pair) do obj.Transparency=if i<=level then 0 else 1 end
        end
    end
    local step
    function state.update(t)
        for _,r in rotors do
            r.part.CFrame=r.axis*rot(0,0,r.angle+t*r.side*.8)*CF(0,2.99,0)
        end
        blip.Position=UDim2.fromOffset(340+100*math.cos(t*.45),136+100*math.sin(t*.45))
        local index=math.floor(t*5)%8
        if index~=step then
            step=index
            for j,row in runway do
                for _,p in row do
                    p.Color=hex(if j==step then "F0FFFF" elseif j==step-1 then accent else "405975")
                end
            end
        end
    end
    state.update(0)
    return state
end

function Outposts.start()
    local bases=workspace:WaitForChild("LastCore"):WaitForChild("02_Outposts")
    bases.DescendantAdded:Connect(recolor)
    for _,p in bases:GetDescendants() do recolor(p) end
    local function attach(p)
        -- Trim is an existing colored roof part. Its lifetime also handles
        -- a streamed station leaving the client and coming back.
        if p.Name~="Trim" or not p:IsA("BasePart") then return end
        local base=p.Parent.Parent
        local letter=base.Name:match("^Base_([A-H])$")
        if not letter or docks[letter] then return end
        local dock=station(letter,p.Color:ToHex())
        docks[letter]=dock
        if letter==unit then dock.display(rank,title,lit) end
        p.AncestryChanged:Connect(function()
            if not p:IsDescendantOf(bases) and docks[letter]==dock then
                dock.model:Destroy()
                docks[letter]=nil
            end
        end)
    end
    bases.DescendantAdded:Connect(attach)
    for _,p in bases:GetDescendants() do
        attach(p)
        if p.Name=="Trim" then task.wait() end
    end
    local elapsed=0
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<1/24 then return end
        elapsed=0
        local camera=workspace.CurrentCamera
        if not camera then return end
        local now=os.clock()
        for _,dock in docks do
            if (camera.CFrame.Position-dock.center).Magnitude<195 then dock.update(now) end
        end
    end)
end
return Outposts
