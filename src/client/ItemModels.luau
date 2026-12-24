-- Client-only visuals. The server replicates an owned display ID, never a tool or an asset URL.
local players = game:GetService("Players")
local assets = game:GetService("AssetService")
local data = game:GetService("ReplicatedStorage"):WaitForChild("ItemArt")
local models, images, meshes, weaponViews = {}, {}, {}, {}
local Art = {}
local Swords=require(script.Parent:WaitForChild("Swords"))
function Art.previewSword(view,level)
    local sword=Swords.build(level)
    sword.Parent=view
    local camera=Instance.new("Camera",view)
    camera.FieldOfView=34
    view.CurrentCamera=camera
    view.Ambient=Color3.fromRGB(165,179,212)
    view.LightColor=Color3.fromRGB(255,245,226)
    view.LightDirection=Vector3.new(-.45,-.6,-1)
    local center=CFrame.new(0,-(1.3+.066*level),0)
    return function(orbit,dt)
        camera.CFrame=CFrame.new(0,0,orbit:step(dt)*2.25)
        sword:PivotTo(CFrame.Angles(orbit.pitch,orbit.yaw,0)*center)
    end
end


local function decoded(entry)
    return game:GetService("EncodingService"):Base64Decode(buffer.fromstring(entry.Value))
end

-- The supplied PNGs have transparent margins, especially the tall LC48/77.
-- Fit their visible bounds, not the square packing canvas, into the slot.
local SIDE = 80
local function bounds(bytes)
    local l,t,r,b = SIDE,SIDE,-1,-1
    for y=0,SIDE-1 do
        for x=0,SIDE-1 do
            if buffer.readu8(bytes,(y*SIDE+x)*4+3)>16 then
                l,t,r,b = math.min(l,x),math.min(t,y),math.max(r,x),math.max(b,y)
            end
        end
    end
    assert(r>=l)
    l,t,r,b = math.max(0,l-1),math.max(0,t-1),math.min(SIDE-1,r+1),math.min(SIDE-1,b+1)
    return l,t,r-l+1,b-t+1
end

-- Fallback for clients without editable images. Average the same RGBA data
-- once per item, using at most 16 gradient strips instead of a frame per pixel.
local function strips(bytes,x,y,w,h)
    local root = Instance.new("Frame")
    local rows,cols = math.ceil(h/5),math.max(2,math.ceil(w/5))
    for row=0,rows-1 do
        local colors,alpha = {},{}
        for col=0,cols-1 do
            local red,green,blue,a,count = 0,0,0,0,0
            for py=y+math.floor(row*h/rows),y+math.floor((row+1)*h/rows)-1 do
                for px=x+math.floor(col*w/cols),x+math.floor((col+1)*w/cols)-1 do
                    local i=(py*SIDE+px)*4
                    local weight=buffer.readu8(bytes,i+3)
                    red+=weight*buffer.readu8(bytes,i)
                    green+=weight*buffer.readu8(bytes,i+1)
                    blue+=weight*buffer.readu8(bytes,i+2)
                    a+=weight
                    count+=1
                end
            end
            local u=col/(cols-1)
            local d=math.max(a,1)*255
            colors[col+1]=ColorSequenceKeypoint.new(u,Color3.new(red/d,green/d,blue/d))
            alpha[col+1]=NumberSequenceKeypoint.new(u,1-a/(255*count))
        end
        local band=Instance.new("Frame")
        band.BorderSizePixel=0
        band.BackgroundColor3=Color3.new(1,1,1)
        band.Position=UDim2.fromScale(0,row/rows)
        band.Size=UDim2.fromScale(1,1/rows)
        local gradient=Instance.new("UIGradient")
        gradient.Color=ColorSequence.new(colors)
        gradient.Transparency=NumberSequence.new(alpha)
        gradient.Parent=band
        band.Parent=root
    end
    return root
end

local function loadThumbnail(id)
    local bytes=decoded(data["LC"..id])
    local x,y,w,h=bounds(bytes)
    local image
    local ok,label=pcall(function()
        local size=Vector2.new(SIDE,SIDE)
        image=assert(assets:CreateEditableImage({Size=size}))
        image:WritePixelsBuffer(Vector2.zero,size,bytes)
        local sprite=Instance.new("ImageLabel")
        sprite.ImageContent=Content.fromObject(image)
        sprite.ImageRectOffset=Vector2.new(x,y)
        sprite.ImageRectSize=Vector2.new(w,h)
        return sprite
    end)
    if not ok then
        if image then image:Destroy() end
        label=strips(bytes,x,y,w,h)
    end
    label.Name="Art_LC"..id
    label.BackgroundTransparency=1
    label.AnchorPoint=Vector2.new(.5,.5)
    return {template=label,w=w,h=h}
end

local function weaponBounds(model)
    local ok, cf, size = pcall(function() return model:GetBoundingBox() end)
    if ok and cf and size and size.Magnitude > 0 then return cf, size end
    local minV, maxV
    for _, obj in model:GetDescendants() do
        if obj:IsA("BasePart") then
            local half = obj.Size / 2
            local c = obj.CFrame
            for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
                local pt = c * Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
                if not minV then
                    minV, maxV = pt, pt
                else
                    minV = Vector3.new(math.min(minV.X, pt.X), math.min(minV.Y, pt.Y), math.min(minV.Z, pt.Z))
                    maxV = Vector3.new(math.max(maxV.X, pt.X), math.max(maxV.Y, pt.Y), math.max(maxV.Z, pt.Z))
                end
            end end end
        end
    end
    if not minV then return nil, nil end
    return CFrame.new((minV + maxV) / 2), maxV - minV
end

local function loadWeaponThumbnail(id)
    local model = Art.model(id)
    if not model then return nil end
    local bounds, size = weaponBounds(model)
    if not bounds or not size or size.Magnitude <= 0 then
        model:Destroy()
        return nil
    end
    local view = Instance.new("ViewportFrame")
    view.Name = "Art_Weapon" .. id
    view.BackgroundTransparency = 1
    view.BorderSizePixel = 0
    view.AnchorPoint = Vector2.new(.5, .5)
    view.Active = false
    pcall(function() view.Interactable = false end)
    view.Ambient = Color3.fromHex("B7CBE5")
    view.LightColor = Color3.fromHex("FFF2D6")
    view.LightDirection = Vector3.new(-.45, -.65, -1)
    local yaw = if id == 16 then 78 else -18
    local tilt = if id == 16 then -18 else -38
    local pose = CFrame.Angles(0, 0, math.rad(tilt)) * CFrame.Angles(.1, math.rad(yaw), 0)
    local pivoted = pcall(function()
        model:PivotTo(pose * bounds:ToObjectSpace(model:GetPivot()))
    end)
    if not pivoted then
        local inv = bounds:Inverse()
        for _, obj in model:GetDescendants() do
            if obj:IsA("BasePart") then obj.CFrame = pose * (inv * obj.CFrame) end
        end
    end
    model.Parent = view
    local camera = Instance.new("Camera")
    camera.Parent = view
    camera.FieldOfView = 28
    local half = size / 2
    local tan = math.tan(math.rad(camera.FieldOfView / 2))
    local distance = 0
    for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
        local point = pose * Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
        distance = math.max(distance, point.Z + math.max(math.abs(point.Y), math.abs(point.X)) / tan)
    end end end
    camera.CFrame = CFrame.new(0, 0, math.max(distance, .5) * 1.12)
    view.CurrentCamera = camera
    return view
end

local function weaponThumbnail(parent, id, width, height, rotated)
    if weaponViews[id] == nil then
        local ok, tpl = pcall(loadWeaponThumbnail, id)
        weaponViews[id] = if ok and tpl then tpl else false
    end
    local tpl = weaponViews[id]
    if not tpl then return false end
    local ok, view = pcall(function()
        local clone = tpl:Clone()
        local cam = clone:FindFirstChildOfClass("Camera")
        if not cam then clone:Destroy(); return nil end
        clone.CurrentCamera = cam
        clone.Active = false
        pcall(function() clone.Interactable = false end)
        local areaHeight = math.max(1, height - 15)
        local side = math.max(1, math.min(width - 4, areaHeight - 4))
        clone.Size = UDim2.fromOffset(side, side)
        clone.Position = UDim2.fromOffset(width / 2, areaHeight / 2)
        clone.Rotation = rotated and 90 or 0
        clone.Parent = parent
        return clone
    end)
    return ok and view ~= nil
end

function Art.thumbnail(parent,id,width,height,rotated,silhouette)
    if id>=14 and id<=17 then
        if silhouette then return false end
        return weaponThumbnail(parent,id,width,height,rotated)
    end
    if id<48 or id>79 or images[id]==false then return false end
    if not images[id] then
        local ok,entry=pcall(loadThumbnail,id)
        images[id]=ok and entry or false
        if not ok then return false end
    end
    local entry=images[id]
    -- Keep the journal's undiscovered icons hidden even on the fallback path.
    if silhouette and not entry.template:IsA("ImageLabel") then return false end
    local label=entry.template:Clone()
    if silhouette then label.ImageColor3=Color3.fromHex("091128") end
    local areaHeight=height-15 -- caller reserves this much for the price
    local bw,bh=width-4,areaHeight-4
    if rotated then bw,bh=bh,bw end
    local scale=math.min(bw/entry.w,bh/entry.h)
    label.Size=UDim2.fromOffset(math.round(entry.w*scale),math.round(entry.h*scale))
    label.Position=UDim2.fromOffset(width/2,areaHeight/2)
    label.Rotation=rotated and 90 or 0
    label.Parent=parent
    return true
end

-- Coordinates, triangle indices and per-face sRGB from the supplied GLBs.
local function exactModel(id, entry)
    local bytes = decoded(entry)
    local mesh = assert(assets:CreateEditableMesh())
    local vertices, colors = {}, {}
    local count = buffer.readu16(bytes,0)
    local offset = 2
    for i=0,count-1 do
        local point = Vector3.new(buffer.readf32(bytes,offset),buffer.readf32(bytes,offset+4),buffer.readf32(bytes,offset+8))
        vertices[i] = mesh:AddVertex(point)
        offset += 12
    end
    while offset < buffer.len(bytes) do
        local face = mesh:AddTriangle(vertices[buffer.readu16(bytes,offset)],
            vertices[buffer.readu16(bytes,offset+2)],vertices[buffer.readu16(bytes,offset+4)])
        local rgb = buffer.readstring(bytes,offset+6,3)
        if not colors[rgb] then colors[rgb] = mesh:AddColor(Color3.fromRGB(string.byte(rgb,1,3)),1) end
        local c = colors[rgb]
        mesh:SetFaceColors(face,{c,c,c})
        offset += 9
    end
    local part = assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
    part.Color = Color3.new(1,1,1)
    part.Anchored = true
    local model = Instance.new("Model")
    part.CFrame = if id==76 then CFrame.Angles(math.rad(68),0,0) else CFrame.identity
    part.Parent = model
    meshes[id] = mesh
    return model
end

-- Native parts keep the display available when editable assets are disabled.
local function nativeModel(id)
    local model = Instance.new("Model")
    local v,cf,rot = Vector3.new,CFrame.new,CFrame.Angles
    local gold, dark, ivory = "F5B642","192C43","FFF0AD"
    local function shape(size,frame,color,kind,bright)
        local p = Instance.new("Part")
        p.Size,p.CFrame,p.Color = size,frame,Color3.fromHex(color)
        p.Shape = kind or Enum.PartType.Block
        p.Material = bright and Enum.Material.Neon or Enum.Material.Metal
        p.Anchored = true
        p.Parent = model
        return p
    end
    local function disk(d,depth,frame,color)
        shape(v(depth,d,d),frame*rot(0,math.pi/2,0),color,Enum.PartType.Cylinder)
    end
    local function ring(radius,frame,color,n)
        for i=1,n do
            local a = 2*math.pi*i/n
            shape(v(2*radius*math.tan(math.pi/n)+.01,.055,.07),frame*rot(0,0,a)*cf(0,radius,0),color)
        end
    end
    -- Shop icons 14..16 also identify the hand models. Their origin is the grip.
    -- Custom 3D WeaponModels override
    local rep = game:GetService("ReplicatedStorage")
    local customFolder = rep.FindFirstChild and rep:FindFirstChild("WeaponModels")
    local customWeapon = customFolder and customFolder:FindFirstChild("Weapon_"..id)
    if customWeapon then
        model:Destroy()
        return customWeapon:Clone()
    end
    if id==14 then
        model:Destroy()
        if not (Swords and Swords.build) then return nil end
        return Swords.build(1)
    elseif id==15 then
        shape(v(.13,3.62,.13),cf(0,.45,0),dark)
        for _,s in {-1,1} do
            shape(v(.04,3.36,.04),cf(0,.5,s*.07),"92EBFF",nil,true)
            shape(v(.23,.12,.23),cf(0,s*.44,0),gold)
            shape(v(.14,.92,.15),cf(s*.31,2.56,0)*rot(0,0,-s*.55),"70B5DB")
            shape(v(.16,.52,.17),cf(s*.45,3.09,0)*rot(0,0,s*.53),ivory)
        end
        for i=0,2 do shape(v(.3-i*.04,.09,.3-i*.04),cf(0,2.1-i*.14,0),gold) end
        shape(v(.51,.51,.51),cf(0,2.86,0)*rot(.58,.1,.785),"6EEBFF",nil,true)
        shape(v(.18,.18,.18),cf(0,-1.36,0),gold)
    elseif id==16 then
        shape(v(.17,.89,.18),cf(),dark)
        for _,s in {-1,1} do
            shape(v(.24,.22,.25),cf(0,s*.45,0),gold)
            shape(v(.17,.84,.18),cf(0,s*.86,-.10)*rot(-s*.29,0,0),dark)
            shape(v(.16,.82,.15),cf(0,s*1.54,.02)*rot(s*.68,0,0),gold)
            shape(v(.12,.54,.12),cf(0,s*1.98,.44)*rot(s*.9,0,0),"CB97FF",nil,true)
            shape(v(.035,2.15,.035),cf(0,s*1.07,.65),ivory,nil,true).Name="BowString"
        end
        shape(v(.27,.27,.27),cf(0,0,-.15)*rot(.7,0,0),"D99BFF",nil,true)
    elseif id==17 then
        shape(v(.16,.78,.16),cf(0,-.04,0),dark)
        shape(v(.24,.2,.24),cf(0,-.46,0),gold,Enum.PartType.Ball)
        shape(v(.68,.12,.22),cf(0,.36,0),gold)
        shape(v(.2,.1,.26),cf(0,.38,0)*rot(0,0,.785),"8CE8FF",nil,true)
        shape(v(.22,1.18,.08),cf(0,1.02,0),"C6DCE3")
        shape(v(.06,1.12,.11),cf(0,1.02,0),ivory,nil,true)
        shape(v(.18,.18,.08),cf(0,1.62,0)*rot(0,0,.785),ivory,nil,true)
    elseif id==76 then
        disk(1.44,.3,cf(),gold)
        disk(1.32,.32,cf(),dark)
        ring(.25,cf(0,.8,0),gold,14)
        for i=1,12 do
            shape(v(.035,.105,.04),rot(0,0,math.pi*i/6)*cf(0,.53,.17),ivory)
        end
        shape(v(.12,1.05,.08),cf(0,0,.22)*rot(0,0,-.36),gold)
        shape(v(.12,.46,.09),cf(.09,.24,.22)*rot(0,0,-.36),"9BE8FF",nil,true)
        disk(.21,.1,cf(0,0,.26),ivory)
    elseif id==77 then
        local up = rot(math.pi/2,0,0)
        disk(.5,1.45,up,gold)
        for s=-1,1,2 do
            disk(.78,.17,cf(0,s*.71,0)*up,dark)
            disk(.64,.1,cf(0,s*.83,0)*up,ivory)
        end
        for i=1,4 do
            shape(v(.07,1.32,.07),rot(0,math.pi*i/2,0)*cf(.24,0,.24),dark)
        end
        for i=-1,1 do disk(.56,.04,cf(0,i*.17,0)*up,ivory) end
    else
        local color = ({[1]="7EAAFF",[2]="F57935",[3]=gold,[4]="42F8CA",[78]=gold,[79]="FF384F"})[id]
        local base = id==78 and .13 or 0
        if id==78 then disk(1.24,.22,cf(0,-.68,0)*rot(math.pi/2,0,0),dark) end
        local center = cf(0,base,0)
        shape(v(.56,.56,.56),center*rot(.55,0,.785),color,nil,true)
        for i=1,3 do
            local orbit = center*rot(.55*i,.85*i,0)
            ring(.57+i*.062,orbit,i==2 and color or gold,18)
            shape(v(.19,.19,.19),orbit*cf(0,.57+i*.062,0),dark,Enum.PartType.Ball)
        end
    end
    return model
end

function Art.model(id)
    if not models[id] then
        local entry = data:FindFirstChild("LC"..id.."Mesh")
        local model
        if entry then
            local ok, result = pcall(exactModel,id,entry)
            if ok then model=result else warn("LastCore: dùng mô hình dự phòng LC"..id, result) end
        end
        model = model or nativeModel(id)
        if not model then return nil end
        model.Name = "Display"..id
        model.WorldPivot = CFrame.identity
        for _,p in model:GetDescendants() do
            if p:IsA("BasePart") then
                p.CanCollide,p.CanTouch,p.CanQuery,p.Massless = false,false,false,true
            end
        end
        models[id] = model
    end
    return models[id]:Clone()
end

local function equipWeapon(model,hand,weapon)
    local grip=Instance.new("Part")
    grip.Name="Grip"
    grip.Size=Vector3.new(.1,.1,.1)
    grip.Transparency=1
    grip.CanCollide,grip.CanQuery,grip.CanTouch,grip.Massless=false,false,false,true
    -- Models point along +Y. Aim the blade from its handle, not along the
    -- palm's local Y (which rotates down when the elbow or wrist flexes).
    if weapon==1 then model:ScaleTo(model:GetScale()*1.42) end
    local aim=({CFrame.Angles(-.66,0,.44), CFrame.Angles(-.19,0,-.20),
        CFrame.Angles(-.10,0,-.14), CFrame.Angles(-1.07,0,-.12)})[weapon]
    local socket=hand:FindFirstChild("RightGripAttachment")
    local point=if socket then socket.Position else Vector3.new(0,-hand.Size.Y*.40,-.06)
    local torso=hand.Parent:FindFirstChild("UpperTorso") or hand.Parent:FindFirstChild("Torso")
    local offset=CFrame.new(point)*(if torso then hand.CFrame.Rotation:Inverse()*torso.CFrame.Rotation*aim else aim)
    model:SetAttribute("ReadySocket",point)
    model:SetAttribute("ReadyAim",aim)
    model:SetAttribute("EquippedWeapon",weapon)
    grip.CFrame=hand.CFrame*offset
    model:PivotTo(grip.CFrame)
    for _,part in model:GetChildren() do
        part.Anchored=false
        local link=Instance.new("WeldConstraint")
        link.Part0,link.Part1,link.Parent=grip,part,grip
    end
    grip.Parent=model
    local joint=Instance.new("Weld")
    joint.Name="Swing"
    joint.C0=offset
    joint.Part0,joint.Part1,joint.Parent=hand,grip,model
end

local reduced=false
function Art.reduceMotion(on)
    reduced=on
end

-- Combat feedback animates the hand weld and never reparents it to the torso.
local function slashTrail(model,grip)
    if not reduced then
        local trail=grip:FindFirstChild("Slash")
        if not trail then
            local base,tip=Instance.new("Attachment",grip),Instance.new("Attachment",grip)
            base.Position=Vector3.new(0,.8,0)
            tip.Position=Vector3.new(0,grip.CFrame:PointToObjectSpace(model.Point.Position).Y,0)
            trail=Instance.new("Trail")
            trail.Name="Slash"
            trail.Attachment0,trail.Attachment1=base,tip
            trail.Lifetime=.14
            trail.Color=ColorSequence.new(model.Point.Color)
            trail.Transparency=NumberSequence.new(.37,1)
            trail.LightEmission=.8
            trail.Parent=grip
        end
        trail.Enabled=true
        task.delay(.24,function() if trail.Parent then trail.Enabled=false end end)
    end
end

function Art.swing(uid,weapon)
    if weapon<=0 then return end
    local owner=players:GetPlayerByUserId(uid)
    local char=owner and owner.Character
    local model=char and char:FindFirstChild("HeldRelic")
    local joint=model and model:FindFirstChild("Swing")
    if not joint or model:GetAttribute("EquippedWeapon")~=weapon then return end
    if weapon==1 and model:FindFirstChild("Point") then slashTrail(model,joint.Part1) end
    local turn=if weapon==4 then CFrame.Angles(-.5,.85,0) elseif weapon==1 then CFrame.Angles(-.65,.9,0) else CFrame.Angles(-.32,0,0)
    local info=TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,true)
    game:GetService("TweenService"):Create(joint,info,{C0=joint.C0*turn}):Play()
end

local function nock(model,grip,left)
    local objects,strings={},{}
    for _,part in model:GetChildren() do
        if part.Name=="BowString" then
            table.insert(strings,part)
            part.Transparency=1
        end
    end
    local function attach(part,y,z)
        local a=Instance.new("Attachment")
        a.Position=Vector3.new(0,y,z)
        a.Parent=part
        table.insert(objects,a)
        return a
    end
    local function beam(a,b,width,color)
        local ray=Instance.new("Beam")
        ray.Attachment0,ray.Attachment1=a,b
        ray.FaceCamera=true
        ray.Width0,ray.Width1=width,width
        ray.Color=ColorSequence.new(Color3.fromHex(color))
        ray.LightEmission=.8
        ray.Transparency=NumberSequence.new(.05)
        ray.Parent=grip
        table.insert(objects,ray)
    end
    local draw=attach(left,0,0)
    for _,s in {-1,1} do beam(attach(grip,s*2.14,.65),draw,.036,"FFEBA6") end
    local rest=attach(grip,.24,0)
    beam(draw,rest,.074,"D3F6FF")
    beam(rest,attach(grip,.24,-.63),.083,"BBF4FF")
    return function()
        for _,o in objects do o:Destroy() end
        for _,part in strings do if part.Parent then part.Transparency=0 end end
    end
end

-- One grip writer per attack, including R6. Restore the exact idle weld.
function Art.beginClip(char,weapon,offset)
    local model=char:FindFirstChild("HeldRelic")
    local joint=model and model:FindFirstChild("Swing")
    if not joint or model:GetAttribute("EquippedWeapon")~=weapon then return end
    local hand,grip,rest=joint.Part0,joint.Part1,joint.C0
    -- BW01 has no grip key. Align the model's vertical limb and +Z string
    -- with the reference right-hand bow mount during the draw.
    local target=CFrame.new(rest.Position)*(if offset then offset.Rotation else CFrame.Angles(-.28,0,0))
    local session={}
    model:SetAttribute("ClipActive",true)
    function session:valid()
        return model.Parent==char and joint.Parent==model and hand.Parent==char and joint.Part1==grip
    end
    function session:step(frame,w)
        joint.C0=rest:Lerp(target,w)
        if weapon==1 and frame>=9 and not self.trail then
            self.trail=true
            if model:FindFirstChild("Point") then slashTrail(model,grip) end
        elseif weapon==3 and not reduced then
            if frame>=24 and frame<42 and not self.release then
                local left=char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
                if left then self.release=nock(model,grip,left) end
            elseif frame>=42 and self.release then
                self.release()
                self.release=nil
            end
        end
    end
    function session:finish()
        if self.release then self.release(); self.release=nil end
        if self:valid() then joint.C0=rest; model:SetAttribute("ClipActive",nil) end
    end
    return session
end

local function watch(player)
    local revision = 0
    local function refresh()
        revision += 1
        local current = revision
        local char = player.Character
        if not char then return end
        local old = char:FindFirstChild("HeldRelic")
        if old then old:Destroy() end
        local id = player:GetAttribute("LastCoreHeld")
        local weapon=player:GetAttribute("LastCoreWeapon") or 0
        if not id and weapon==0 then return end
        local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
        if not hand then return end
        local tier=player:GetAttribute("LastCoreSwordLevel")
        local useTier=not id and weapon==1 and type(tier)=="number" and tier%1==0 and tier>=2 and tier<=6
        local model=if useTier then Swords.build(tier) else Art.model(id or 13+weapon)
        if current~=revision or char~=player.Character or not hand.Parent then model:Destroy() return end
        model.Name = "HeldRelic"
        if not id then
            equipWeapon(model,hand,weapon)
            model.Parent=char
            return
        end
        model:PivotTo(hand.CFrame*CFrame.new(0,-hand.Size.Y*.42,-.86)*CFrame.Angles(0,math.pi,0))
        for _,part in model:GetChildren() do
            part.Anchored = false
            local weld = Instance.new("WeldConstraint")
            weld.Part0,weld.Part1 = hand,part
            weld.Parent = part
        end
        model.Parent = char
    end
    local childListener
    local function attach(char)
        if childListener then childListener:Disconnect() end
        childListener=char.ChildAdded:Connect(function(c)
            if c.Name=="RightHand" or c.Name=="Right Arm" or c.Name=="UpperTorso" or c.Name=="Torso" then refresh() end
        end)
        refresh()
    end
    player:GetAttributeChangedSignal("LastCoreHeld"):Connect(refresh)
    player:GetAttributeChangedSignal("LastCoreWeapon"):Connect(refresh)
    player:GetAttributeChangedSignal("LastCoreSwordLevel"):Connect(refresh)
    player.CharacterRemoving:Connect(function()
        revision+=1
        if childListener then childListener:Disconnect(); childListener=nil end
    end)
    player.CharacterAdded:Connect(attach)
    if player.Character then attach(player.Character) end
end
players.PlayerAdded:Connect(watch)
for _,player in players:GetPlayers() do task.spawn(watch,player) end
return Art
