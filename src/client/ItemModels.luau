-- Client-only visuals. The server replicates an owned display ID, never a tool or an asset URL.
local players = game:GetService("Players")
local assets = game:GetService("AssetService")
local data = game:GetService("ReplicatedStorage"):WaitForChild("ItemArt")
local models, images, meshes = {}, {}, {}
local Art = {}
local function decoded(entry)
    return game:GetService("EncodingService"):Base64Decode(buffer.fromstring(entry.Value))
end

function Art.thumbnail(parent, id, width, height, rotated)
    if id < 48 or id > 79 or images[id] == false then return false end
    local ok = pcall(function()
        if not images[id] then
            local size = Vector2.new(80,80)
            local image = assert(assets:CreateEditableImage({Size=size}))
            image:WritePixelsBuffer(Vector2.zero,size,decoded(data["LC"..id]))
            images[id] = image
        end
        local label = Instance.new("ImageLabel")
        label.ImageContent = Content.fromObject(images[id])
        label.BackgroundTransparency = 1
        label.AnchorPoint = Vector2.new(.5,.5)
        label.Position = UDim2.fromOffset(width/2,(height-15)/2)
        local side = math.min(width-4,height-14)
        label.Size = UDim2.fromOffset(side,side)
        label.Rotation = rotated and 90 or 0
        label.Parent = parent
    end)
    if not ok then images[id] = false end
    return ok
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
    if id==76 then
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
        model.Name = "Display"..id
        model.WorldPivot = CFrame.identity
        for _,p in model:GetChildren() do
            p.CanCollide,p.CanTouch,p.CanQuery,p.Massless = false,false,false,true
        end
        models[id] = model
    end
    return models[id]:Clone()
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
        if not id then return end
        local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
        if not hand then return end
        local model = Art.model(id)
        if current~=revision or char~=player.Character or not hand.Parent then model:Destroy() return end
        model.Name = "HeldRelic"
        model:PivotTo(hand.CFrame*CFrame.new(0,-hand.Size.Y*.42,-.86)*CFrame.Angles(0,math.pi,0))
        for _,part in model:GetChildren() do
            part.Anchored = false
            local weld = Instance.new("WeldConstraint")
            weld.Part0,weld.Part1 = hand,part
            weld.Parent = part
        end
        model.Parent = char
    end
    local function attach(char)
        char.ChildAdded:Connect(function(c)
            if c.Name=="RightHand" or c.Name=="Right Arm" then refresh() end
        end)
        refresh()
    end
    player:GetAttributeChangedSignal("LastCoreHeld"):Connect(refresh)
    player.CharacterAdded:Connect(attach)
    if player.Character then attach(player.Character) end
end
players.PlayerAdded:Connect(watch)
for _,player in players:GetPlayers() do task.spawn(watch,player) end
return Art
