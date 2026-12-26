-- Local inventory artwork. All tabs keep real text and button hit regions even
-- when the device doesn't grant an editable image allocation.
local Style={}
local hex=Color3.fromHex
local ink,white,gold,mint=hex("160F2B"),hex("FFFFFF"),hex("FFBF55"),hex("59E6F6")
local loaded,atlas=false,nil
local function load()
    local codec=game:GetService("EncodingService")
    local data=game:GetService("ReplicatedStorage"):WaitForChild("PackArt",3)
    if not data then return nil end
    local encoded=data.Value:gsub("%s","")
    local raw=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(encoded)),Enum.CompressionAlgorithm.Zstd)
    assert(buffer.len(raw)==512*320*4,"Unexpected PackArt dimensions")
    local size=Vector2.new(512,320)
    local image=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
    image:WritePixelsBuffer(Vector2.zero,size,raw)
    return Content.fromObject(image)
end
local function place(obj,x,y,w,h)
    obj.Position=UDim2.fromOffset(x,y)
    obj.Size=UDim2.fromOffset(w,h)
end
local function round(obj,n)
    Instance.new("UICorner",obj).CornerRadius=UDim.new(0,n)
    return obj
end
local function line(obj,tone,w)
    local stroke=Instance.new("UIStroke",obj)
    stroke.Color=tone
    stroke.Thickness=w
    return stroke
end
local function gradient(obj,a,b,angle)
    local gradient=Instance.new("UIGradient",obj)
    gradient.Color=ColorSequence.new(a,b)
    gradient.Rotation=angle or 90
    return gradient
end
-- Original Ark surfaces. Keep depth, highlights and print off the hit plane.
local palettes={
    sky={"8BEAFF","52B3FC","3360CF","1E3577"},
    green={"ABFA82","4BCE63","1A9A50","0F613B"},
    red={"FF8E91","FF4261","CA2047","8B1032"},
    coral={"FFB99A","FF6764","DE3757","92243F"},
    indigo={"7664BE","504591","332D6B","211942"},
    orchid={"C38AFF","9550E9","6329AA","441D7C"},
    mission={"427E9D","305575","27385F","172944"},
    muted={"626489","46496D","353658","292645"},
    yellow={"FFEF96","FFCB42","F39323","A75111"},
    blue={"86AEFF","4F7BEA","2B4CA3","1A316C"},
    purple={"D5A0FF","A460F4","6933C2","48187E"},
    orange={"FFB54D","FF7B22","B9480A","863606"},
    teal={"79F5DF","24CDB8","098F93","095762"},
    card={"766BA9","504878","3B3566","28204F"},
}
local paints={}
for key,p in pairs(palettes) do
    paints[key]=ColorSequence.new({
        ColorSequenceKeypoint.new(0,hex(p[1])),
        ColorSequenceKeypoint.new(.48,hex(p[2])),
        ColorSequenceKeypoint.new(1,hex(p[3])),
    })
end
local function patch(parent,name,pos,size,color,alpha,r)
    local f=Instance.new("Frame")
    f.Name=name
    f.BorderSizePixel=0
    f.BackgroundColor3=color
    f.BackgroundTransparency=alpha
    f.Position=pos
    f.Size=size
    f.Active=false
    f.ZIndex=0
    round(f,r)
    f.Parent=parent
    return f
end
local paper=Color3.new(1,1,1)
Style.base=hex("2D2852")
Style.ink=ink
-- Put the shadow behind the entire face in a single passive sibling.
-- No offsets or clipping changes on the panel that owns drag coordinates.
function Style.shell(panel,r)
    panel.BackgroundTransparency=1
    local full=UDim2.fromScale(1,1)
    local base=patch(panel,"ShellDepth",UDim2.fromOffset(0,0),full,ink,1,r)
    patch(base,"DropShadow",UDim2.fromOffset(4,7),full,hex("0B0822"),.49,r)
    local edge=patch(base,"BottomEdge",UDim2.fromOffset(0,0),full,hex("261958"),0,r)
    line(edge,ink,2.5)
    local face=patch(base,"IndigoFace",UDim2.fromOffset(0,0),UDim2.new(1,0,1,-6),paper,0,r)
    local tint=Instance.new("UIGradient",face)
    tint.Rotation=76
    tint.Color=paints.indigo
    patch(face,"TopLight",UDim2.fromOffset(r,1),UDim2.new(1,-2*r,0,3),hex("E4DDFF"),.47,2)
end

-- One recessed surface per grid. The lip catches the light at the bottom,
-- opposite the raised cards. Empty cells need only their existing corner.
function Style.tray(obj,tone)
    obj.BackgroundTransparency=0
    obj.BackgroundColor3=paper
    local shade=Instance.new("UIGradient",obj)
    shade.Rotation=90
    local lip=patch(obj,"ReflectedLight",UDim2.new(0,11,1,-4),UDim2.new(1,-22,0,3),paper,.26,2)
    local function tint(key)
        local p=palettes[key]
        lip.BackgroundColor3=hex(p[1])
        shade.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,hex("151334")),
            ColorSequenceKeypoint.new(.04,hex("37315D")),
            ColorSequenceKeypoint.new(1,hex("494478"):Lerp(hex(p[2]),.22)),
        })
    end
    tint(tone)
    return tint
end

function Style.check(parent)
    local mark=patch(parent,"SelectedMark",UDim2.new(1,-16,0,-3),UDim2.fromOffset(19,19),hex("FFF6BE"),0,10)
    mark.ZIndex=4
    patch(mark,"Tick",UDim2.fromOffset(3,10),UDim2.fromOffset(7,3),ink,0,1).Rotation=44
    patch(mark,"Tick",UDim2.fromOffset(7,8),UDim2.fromOffset(10,3),ink,0,1).Rotation=-48
    return mark
end

local reduceMotion=false
function Style.reduceMotion(on)
    reduceMotion=on
end

local function displayFont(value)
    return if value and value:find("[\128-\255]") then Enum.Font.BuilderSansExtraBold else Enum.Font.FredokaOne
end
function Style.letter(label,width)
    label.Font=displayFont(label.Text)
    label.TextColor3=paper
    label.TextTruncate=Enum.TextTruncate.None
    local stroke=line(label,ink,math.max(1.6,width or 2))
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
    return label
end
function Style.surface(obj,tone,r,depth,printed)
    local interactive=obj.ClassName=="TextButton"
    local lift=if interactive then 6 else depth or 6
    obj.BackgroundTransparency=0
    local edge=line(obj,ink,if tone=="card" or not interactive then 1.5 else 2.5)
    edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local face=patch(obj,"Enamel",UDim2.fromOffset(0,0),UDim2.new(1,0,1,-lift),paper,0,r)
    local g=Instance.new("UIGradient",face)
    g.Rotation=90
    patch(face,"Gloss",UDim2.fromOffset(7,2),UDim2.new(1,-14,0,2),paper,.4,2)
    if printed then
        face.ClipsDescendants=true
        for i=1,6 do
            local stripe=patch(face,"CandyStripe",UDim2.fromScale((i-.5)/6,.5),UDim2.fromScale(.065,2),paper,.88,1)
            stripe.AnchorPoint=Vector2.new(.5,.5)
            stripe.Rotation=32
        end
    end
    -- Move only the face. The hitbox and the existing Activated/SFX owner stay fixed.
    if interactive and obj.InputEnded then
        local held
        local function release(ev)
            if held and (not ev or held==ev) then
                held=nil
                face.BackgroundColor3=paper
                face.Position=UDim2.fromOffset(0,0)
            end
        end
        obj.InputBegan:Connect(function(ev)
            local k=ev.UserInputType
            if k==Enum.UserInputType.Touch or k==Enum.UserInputType.MouseButton1 or ev.KeyCode==Enum.KeyCode.ButtonA then
                held=ev
                face.BackgroundColor3=hex("E1DAF7")
                if not reduceMotion then face.Position=UDim2.fromOffset(0,4) end
            end
        end)
        obj.InputEnded:Connect(release)
        if obj.MouseLeave then obj.MouseLeave:Connect(function() release() end) end
    end
    local function paint(key)
        obj.BackgroundColor3=hex(palettes[key][4])
        g.Color=paints[key]
    end
    paint(tone)
    return paint
end
function Style.write(b,value)
    b.Text=value
    local caption=b.FindFirstChild and b:FindFirstChild("ButtonCaption")
    if caption then caption.Text=value caption.Font=displayFont(value) end
end
-- Observe the rendered glyphs, including a late font change. TextBounds is
-- zero until first layout. Only grow a short line, never shrink it to fit.
local function fixedCaption(label)
    label.TextScaled=false
    label.TextWrapped=false
    label:GetPropertyChangedSignal("TextBounds"):Connect(function()
        local bounds=label.TextBounds
        if not bounds or bounds.Y<=0 or bounds.Y>=12 then return end
        local room=label.Parent and label.Parent.Size.Y.Offset-7 or 0
        local target=math.min(room,math.max(12,math.ceil(label.TextSize*12/bounds.Y)))
        if target>label.TextSize then label.TextSize=target end
    end)
end
function Style.button(b,tone,r,size,fixed)
    b.AutoButtonColor=false
    local paint=Style.surface(b,tone,r,4)
    b.TextTransparency=1
    local name=Style.letter(Instance.new("TextLabel"),1.6)
    name.Name="ButtonCaption"
    name.Size=UDim2.new(1,-8,1,-7)
    name.Position=UDim2.fromOffset(4,2)
    name.BackgroundTransparency=1
    name.Text=b.Text
    name.Font=displayFont(b.Text)
    name.TextSize=size or 18
    if fixed then
        fixedCaption(name)
    else
        name.TextScaled=true
        Instance.new("UITextSizeConstraint",name).MaxTextSize=name.TextSize
    end
    name.Active=false
    name.Parent=b
    return paint
end

-- Non-LC items share icon numbers. Resolve the replicated name and icon
-- through this version of Gear before looking up a verified #37 buffer.
local function extraRenderer(cfg,storage)
    local lookup,cache={},{}
    local function register(group,key,row,column)
        local name,id=row[1],row[column]
        local entries=lookup[id] or {}
        lookup[id]=entries
        -- Ambiguous packets must never select an arbitrary sprite.
        if entries[name]~=nil then entries[name]=false return end
        entries[name]={key=key,prefix=group.."|"..name.."|"..id.."|"}
    end
    for grade,rows in cfg.items or {} do
        for i,row in rows do register("items","Gear.items["..grade.."]["..i.."]",row,5) end
    end
    for i,row in cfg.spec or {} do register("spec","Gear.spec["..i.."]",row,5) end
    for i,row in cfg.weapons or {} do register("weapons","Gear.weapons["..i.."]",row,3) end
    local size=Vector2.new(80,80)
    local function allocate(encoded)
        local bytes=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(encoded))
        if buffer.len(bytes)~=80*80*4 then return nil end
        local image=game:GetService("AssetService"):CreateEditableImage({Size=size})
        if not image then return nil end
        image:WritePixelsBuffer(Vector2.zero,size,bytes)
        return Content.fromObject(image)
    end
    return function(host,id,name,w,h,rotated)
        local entry=lookup[id] and lookup[id][name]
        if not entry or not storage or not storage.FindFirstChild then return false end
        local key=entry.key
        if cache[key]==nil then
            -- Replication can finish after the first draw. Cache allocation
            -- failures, but retry a missing folder or child on the next draw.
            local folder=storage:FindFirstChild("ExtraItemArt")
            local packed=folder and folder:FindFirstChild(key)
            if not packed or not packed:IsA("StringValue") then return false end
            local value=packed.Value
            if value:sub(1,#entry.prefix)~=entry.prefix then return false end
            local ok,content=pcall(allocate,value:sub(#entry.prefix+1))
            cache[key]=ok and content or false
        end
        if not cache[key] then return false end
        local side=math.max(1,math.min(w,h))
        local label=Instance.new("ImageLabel")
        label.Name="Art_"..key
        label.BackgroundTransparency=1
        label.Active=false
        label.Size=UDim2.fromOffset(side,side)
        label.Position=UDim2.fromOffset((w-side)/2,(h-side)/2)
        label.Rotation=rotated and 90 or 0
        label.ImageContent=cache[key]
        label.Parent=host
        return true
    end
end

-- One drawing path for collection items in the bag, drag preview, Index
-- and shop. The catalog owns LC identity. ItemModels owns the packed PNG
-- cache, alpha bounds and the fallback for denied EditableImage allocations.
function Style.itemRenderer(cfg,art,drawPixels,storage)
    local extra=extraRenderer(cfg,storage)
    return function(host,id,name,w,h,rotated,hidden,extraOnly)
        local entry=cfg.byIcon[id]
        if not entry and not hidden and extra(host,id,name,w,h,rotated) then return true end
        if extraOnly then return false end
        local matches=entry and entry.code=="LC"..tostring(id) and entry.row[5]==id
            and (not name or entry.row[1]==name)
        -- ItemModels reserves 15 units for a price. Callers already pass the
        -- visible art area, so restore that allowance just at this boundary.
        if matches and art.thumbnail(host,id,w,h+15,rotated,hidden) then return end
        local pixels=if matches then entry.pix elseif not entry and cfg.pix then cfg.pix[id] else nil
        if not pixels then
            local missing=Instance.new("TextLabel")
            missing.Name="MissingItemArt"
            missing.BackgroundTransparency=1
            missing.Position=UDim2.fromOffset(0,0)
            missing.Size=UDim2.fromScale(1,1)
            missing.Text="?"
            missing.TextScaled=true
            missing.Active=false
            Style.letter(missing,2)
            missing.Parent=host
            return
        end
        local step=math.max(1,math.floor(math.min(w,h)/8))
        local source=if hidden then pixels:gsub("%a","#") else id
        drawPixels(host,source,(w-step*8)/2,(h-step*8)/2,step,rotated,name)
    end
end

-- Only author IDs listed for game use. Keep a local illustration or glyph
-- visible during moderation, a failed request, or a later texture eviction.
local images={
    bag="100502433134221",book="88251876852077",coins="78190095108772",
    gemchest="79466628555036",lock="81851082928770",gear="124331924736766",
    music="124496008605478",sfx="94659535052457",vfx="135141386631584",
    low="131389088670356",
}
function Style.picture(host,key,fallback)
    local image=Instance.new("ImageLabel")
    image.Name="ArkIcon_"..key
    image.BackgroundTransparency=1
    image.Size=UDim2.fromScale(1,1)
    image.Position=UDim2.fromOffset(0,0)
    image.ScaleType=Enum.ScaleType.Fit
    image.Active=false
    image.Selectable=false
    image.ImageTransparency=1
    image.ZIndex=2
    image.Parent=host
    local function sync()
        local ready=image.IsLoaded==true
        image.ImageTransparency=if ready then 0 else 1
        if fallback then
            fallback.Visible=not ready
        elseif host.ClassName=="ImageLabel" then
            host.ImageTransparency=if ready then 1 else 0
        elseif host.ClassName=="TextLabel" then
            host.TextTransparency=if ready then 1 else 0
        end
    end
    image:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
    image.Image="rbxassetid://"..images[key]
    sync()
    return image
end

-- Small stamp drawings are available before the network or editable atlas.
function Style.symbol(parent,key,x,y,size)
    local host=Instance.new("Frame")
    host.Name="Stamp_"..key
    host.BackgroundTransparency=1
    place(host,x,y,size,size)
    host.Parent=parent
    local localArt=Instance.new("Frame")
    localArt.Name="LocalArt"
    localArt.BackgroundTransparency=1
    place(localArt,0,0,32,32)
    Instance.new("UIScale",localArt).Scale=size/32
    localArt.Parent=host
    local function shape(a,b,w,h,tone,rad,tilt)
        local f=patch(localArt,"Paint",UDim2.fromOffset(a,b),UDim2.fromOffset(w,h),hex(tone),0,rad or 2)
        f.Rotation=tilt or 0
    end
    local night,ice,sun,light="101635","5BE0FF","FFCB32","FFFFFF"
    if key=="gear" then
        for i=0,3 do shape(12,0,8,32,night,2,45*i) end
        shape(3,3,26,26,night,13)
        shape(5,5,22,22,"BBCFF4",11)
        shape(10,10,12,12,night,6)
        shape(13,12,6,6,ice,3)
    elseif key=="music" then
        for i=0,1 do
            shape(1+i*15,20-i*4,13,11,night,6)
            shape(3+i*15,22-i*4,9,7,ice,4)
            shape(9+i*15,6-i*3,5,19,night)
        end
        shape(9,3,20,7,night,2,-11)
        shape(11,5,16,3,ice,1,-11)
    elseif key=="sfx" then
        shape(0,9,14,15,night)
        shape(7,5,12,22,night,4)
        shape(2,11,10,11,ice)
        shape(10,7,7,18,light)
        for i=-1,1 do shape(21,14+i*7,9,4,sun,2,i*28) end
    elseif key=="moon" then
        shape(1,2,27,27,night,14)
        shape(4,4,22,22,"D39DFF",12)
        shape(11,3,16,16,night,9)
        shape(17,6,7,7,sun,1,45)
    elseif key=="vfx" then
        shape(8,6,18,18,night,2,45)
        shape(10,8,14,14,"EB86FF",2,45)
        shape(13,9,6,6,light,1,45)
        shape(1,20,7,7,sun,1,45)
        shape(24,1,6,6,sun,1,45)
    elseif key=="camera" or key=="low" then
        shape(2,5,28,22,night,5)
        shape(4,7,24,17,ice,3)
        if key=="camera" then
            shape(10,9,13,13,night,7)
            shape(13,11,6,6,light,3)
            shape(5,3,9,4,night)
        else
            for i=1,3 do shape(1+i*6,21-i*4,4,i*4,night,1) end
        end
    elseif key=="coins" then
        shape(1,1,30,30,night,15)
        shape(3,3,26,26,sun,13)
        shape(6,6,20,20,"E58411",10)
        shape(10,9,12,12,light,2,45)
    elseif key=="book" then
        shape(2,2,28,28,night,5)
        shape(5,6,23,21,light,3)
        shape(5,4,23,19,"7E3ADA",3)
        shape(11,8,10,10,sun,2,45)
        shape(21,21,4,10,"F34D58")
    else
        shape(9,1,14,10,night,4)
        shape(12,3,8,6,ice)
        shape(1,7,30,24,night,6)
        shape(4,9,24,18,if key=="gemchest" then "E1594F" else "AD74FF",4)
        shape(4,16,24,4,night)
        shape(12,13,8,9,sun)
        shape(6,10,12,2,light)
    end
    if images[key] then Style.picture(host,key,localArt) end
    return host
end

local function sprite(parent,index,x,y,w,h)
    local key=({[0]="bag",[1]="coins",[4]="gemchest"})[index]
    if key and not atlas then
        return Style.symbol(parent,key,x,y,w)
    end
    local obj=Instance.new("ImageLabel")
    obj.Name="PackIcon"..index
    obj.BackgroundTransparency=1
    place(obj,x,y,w,h or w)
    if atlas then
        obj.ImageContent=atlas
        obj.ImageRectOffset=Vector2.new(index%4*128,math.floor(index/4)*128)
        obj.ImageRectSize=if index==8 then Vector2.new(512,64) else Vector2.new(128,128)
    else
        obj.Visible=false
    end
    obj.Parent=parent
    if key then Style.picture(obj,key) end
    return obj
end
Style.sprite=sprite
local function badge(text,p,name,s,x,y,w,h,sz,color,center)
    local f=text(p,s,x,y,w,h,sz,color,center)
    f.Name=name
    f.Font=Enum.Font.BuilderSansBold
    return f
end
local function backing(obj,tone,n)
    obj.BackgroundTransparency=0
    obj.BackgroundColor3=tone
    return round(obj,n)
end
-- RhosGFX CC0 keycaps. Keep the original text and hit target until the
-- configured image actually loads. This decoration never handles input.
function Style.keyHint(target,key,asset,padding)
    local id=if type(asset)=="string" then asset:match("^%s*([1-9]%d*)%s*$")
        or asset:match("^%s*rbxassetid://([1-9]%d*)%s*$") else nil
    local icon,originalRight
    local label,enabled="",false
    local suffix=if key=="MouseButton1" then "  [Chuột trái]" else " ["..key.."]"
    local function paint()
        local loaded=enabled and icon and icon.IsLoaded
        Style.write(target,if enabled and not loaded then label..suffix else label)
        if icon then
            icon.Visible=loaded==true
            padding.PaddingRight=if loaded then UDim.new(originalRight.Scale,originalRight.Offset+25) else originalRight
        end
    end
    if id then
        padding=padding or Instance.new("UIPadding",target)
        originalRight=padding.PaddingRight or UDim.new(0,0)
        icon=Instance.new("ImageLabel")
        icon.Name="KeyHint"..key
        icon.BackgroundTransparency=1
        icon.Active=false
        icon.Selectable=false
        icon.Visible=false
        -- The key fills the reserved space to the right of the padded text.
        icon.Position=UDim2.new(1,2,.5,-10)
        icon.Size=UDim2.fromOffset(20,20)
        icon.Parent=target
        icon:GetPropertyChangedSignal("IsLoaded"):Connect(paint)
        icon.Image="rbxassetid://"..id
        -- A hidden label may not be fetched until visible. Never wait for
        -- the download on the HUD thread or hide the fallback on failure.
        task.spawn(function()
            pcall(function() game:GetService("ContentProvider"):PreloadAsync({icon}) end)
        end)
    end
    return function(value,show)
        if value==label and enabled==show then return end
        label,enabled=value,show
        paint()
    end
end

function Style.new(main,bar,tabs,balance,close,el,text)
    if not loaded then
        loaded=true
        local ok,result=pcall(load)
        if ok then atlas=result end
    end
    local self={}
    main.Name="Backpack"
    Style.shell(main,16)
    local function box(p,x,y,w,h,tone,r)
        return round(el(p,x,y,w,h,tone),r or 10)
    end
    -- The wells sit behind the interactive planes and never affect grid pitch.
    local leftWell=box(main,0,0,374,300,hex("203758"),15)
    local rightWell=box(main,0,0,374,300,hex("203758"),15)
    local tip=box(main,0,0,374,56,hex("4A437A"),13)
    leftWell.Name="StorageTray"
    rightWell.Name="BagTray"
    tip.Name="HintCard"
    for _,o in {leftWell,rightWell,tip} do o.ZIndex=0 end
    local tintStorage=Style.tray(leftWell,"teal")
    Style.tray(rightWell,"orchid")
    Style.surface(tip,"card",13,4)
    local manifest=badge(text,bar,"Manifest","ARK CITY   /   HÀNG SƠ TÁN",0,0,250,30,14,hex("BBD9F6"),true)
    manifest.ZIndex=2
    Style.letter(manifest,1.4)
    local tipSymbol=badge(text,tip,"HintMark","i",10,14,25,25,17,ink,true)
    backing(tipSymbol,hex("59E6F6"),13)
    round(bar,12)
    Style.surface(bar,"orchid",12,6,true)
    local pack=sprite(bar,0,2,-5,74)
    local heading=badge(text,bar,"PackTitle","BA LÔ",83,0,122,62,34,white,true)
    heading.Font=Enum.Font.BuilderSansExtraBold
    Style.letter(heading,2.3)
    heading.TextScaled=false
    heading.TextWrapped=false
    local level=badge(text,bar,"PackLevel","",222,14,74,32,16,gold,true)
    backing(level,hex("4A287E"),10)
    Style.letter(level,1.3)
    local purse=box(bar,0,0,172,40,hex("0B1630"),15)
    Style.surface(purse,"yellow",12,3)
    local coin=sprite(purse,1,3,3,34)
    balance.Parent=purse
    balance.TextColor3=gold
    Style.letter(balance,1.8)
    local limit=Instance.new("UITextSizeConstraint",balance)
    limit.MaxTextSize=17
    close.Name="ClosePack"
    close.Text="×"
    close.Font=Enum.Font.BuilderSansExtraBold
    close.BackgroundColor3=hex("473044")
    close.TextColor3=white
    close.ZIndex=3
    Style.button(close,"coral",9,34,true)

    local labels={}
    local tabTones={"orange","teal","blue"}
    for i,b in ipairs(tabs) do
        -- Retain the full accessible name on the button itself.
        local caption=b.Text
        b.TextTransparency=1
        b.Name="Tab"..i
        local label=badge(text,b,"TabCaption",caption,0,0,84,22,14,white,true)
        local picture=sprite(b,3+i,0,0,34)
        Style.letter(label,1.4)
        fixedCaption(label)
        labels[i]={label=label,picture=picture,paint=Style.surface(b,tabTones[i],8,6),mark=Style.check(b)}
    end
    local head=box(main,0,0,354,60,hex("152A44"),12)
    head.Name="PackSummary"
    Style.surface(head,"orchid",12,5,true)
    local count=badge(text,head,"BagSpace","",12,3,149,26,16,white)
    Style.letter(count,1.5)
    local rail=box(head,12,34,132,11,ink,6)
    local fill=box(rail,0,0,0,11,mint,6)
    fill.Name="CapacityMeter"
    local divider=box(head,156,10,2,38,hex("6435A5"),1)
    local headingValue=badge(text,head,"ValueLabel","Giá trị đồ",165,3,181,21,13,hex("B6CCE5"),true)
    local value=badge(text,head,"BagValue","",165,22,181,29,18,gold,true)

    Style.letter(headingValue,1.3)
    Style.letter(value,1.7)
    value.TextColor3=hex("FFE384")
    value.TextScaled=true
    local maxValue=Instance.new("UITextSizeConstraint",value)
    local maxCount=Instance.new("UITextSizeConstraint",count)
    local maxHeading=Instance.new("UITextSizeConstraint",headingValue)
    -- Button text is transparent. Set the size on the visible layer in
    -- panel units, compensating for the UIScale on the whole backpack.
    function self:caption(button,size,wrap)
        button.TextSize=size
        local label=button.FindFirstChild and button:FindFirstChild("ButtonCaption")
        if label then
            label.TextWrapped=wrap==true
            label.TextSize=size
        end
    end
    function self:resize(v,mode,w,h,x,y,bx,by,bh)
        local portrait=mode=="portrait"
        local wide=mode=="wide"
        local compact=wide or portrait
        local width=if wide then w-794 else w-16
        local height=if portrait then math.max(52,math.ceil(44/v.scale.Scale)) elseif wide then 52 else 64
        -- A tall bag shrinks the whole landscape panel. Reserve a separate
        -- right column for the close target, clear of both title and wallet.
        local scale=v.scale.Scale
        self.scale=scale
        local side=math.max(if portrait then 44 else 46,math.ceil(44/scale))
        place(bar,if wide then 786 else 8,8,width,height)
        manifest.Visible=not compact
        place(manifest,286,0,244,height)
        place(pack,3,-4,height+8,height+8)
        pack.Visible=not wide
        local hx=if pack.Visible then height+9 else 8
        local hw=if wide then math.min(width-side-20,math.max(108,math.ceil(58/scale))) elseif portrait then 92 else 124
        place(heading,hx,0,hw,height)
        heading.TextSize=if wide then math.max(24,math.ceil(15/scale)) elseif portrait then 24 else 32
        local levelX=hx+hw+6
        local levelW=if wide then math.min(58,width-side-levelX-12) elseif portrait then 42 else 74
        level.Visible=levelW>=34
        place(level,levelX,math.floor((height-29)/2),math.max(0,levelW),29)
        level.TextSize=if compact then 13 else 16
        -- In landscape the third column holds the wallet, tips and actions.
        local pw=if wide then width-side-12 elseif portrait then math.min(120,width-side-171) else 184
        local ph=if portrait then 34 else 40
        place(purse,if wide then 0 else width-pw-(if portrait then side+11 else 77),
            if wide then 64 else (height-ph)/2,pw,ph)
        place(coin,3,3,ph-6,ph-6)
        local indent=ph
        place(balance,indent,0,pw-indent-2,ph)
        place(close,width-side-(if compact then 5 else 10),math.max(0,(height-side)/2),side,side)
        self:caption(close,math.floor(side*.68))
        place(leftWell,x-10,y-10,374,if portrait then by-y-58 else bh+20)
        place(rightWell,bx-10,by-10,374,bh+20)
        local tabH=math.max(side,if wide then 54 elseif portrait then 56 else 64)
        local top=if wide then math.clamp(y-tabH-14,0,10) elseif portrait then height+16 else 84
        local gap=math.ceil(8/v.scale.Scale)
        local span=if portrait then w-44 else 354
        local tabW=math.floor(if tabs[1].Visible==false then (span-gap)/2 else (span-2*gap)/3)
        local nextX=if portrait then 22 else x
        local endX=nextX+span
        for i,b in ipairs(tabs) do
            if b.Visible==false then continue end
            place(b,nextX,top,if i==3 then endX-nextX else tabW,tabH)
            nextX+=tabW+gap
            local t=labels[i]
            local size=if tabW>120 then 44 else 34
            local font=math.max(if tabW>120 then 17 else 14,math.ceil(12/scale))
            local stacked=tabW-size-12<font*4
            local art=atlas~=nil or i==1
            local draw=art and (not stacked or tabH>=font*1.4+size+6)
            t.picture.Visible=draw
            t.label.TextSize=font
            if stacked and draw then
                place(t.picture,(tabW-size)/2,2,size,size)
                place(t.label,1,size+2,tabW-2,tabH-size-6)
            else
                place(t.picture,8,(tabH-size)/2,size,size)
                local inset=if draw then size+9 else 0
                place(t.label,inset,0,tabW-inset-2,tabH-4)
            end
        end
        local hh=if portrait then 46 else tabH
        place(head,bx,if portrait then by-hh-12 else top,354,hh)
        local font=math.max(16,math.ceil(12/scale))
        maxCount.MaxTextSize=font
        maxHeading.MaxTextSize=math.max(14,math.ceil(12/scale))
        count.TextSize=font
        count.TextScaled=true
        headingValue.TextSize=math.min(21,font)
        headingValue.TextScaled=true
        place(count,12,1,145,hh-22)
        place(rail,12,hh-19,132,10)
        place(divider,156,8,2,hh-16)
        local split=math.floor((hh-5)*.46)
        place(headingValue,164,0,182,split)
        place(value,164,split,182,hh-5-split)
        local tx,ty,tw,th=v.info.Position.X.Offset,v.info.Position.Y.Offset,v.info.Size.X.Offset,v.info.Size.Y.Offset
        place(tip,tx,ty,tw,th)
        place(tipSymbol,9,(th-25)/2,25,25)
        place(v.info,tx+43,ty,tw-51,th)
        self.compact=compact
        self.portrait=portrait
        self.titleHeight=v.title.Size.Y.Offset
        self.height=bh
    end

    function self:update(v,tab,used,capacity,total,cash,lv,perCell)
        level.Text=(if self.compact then "C." else "Cấp ")..lv
        count.Text=if used>=capacity then "Đầy  "..used.."/"..capacity else used.." / "..capacity.." ô"
        count.TextColor3=if used>=capacity then hex("FFF08A") else white
        fill.Size=UDim2.fromScale(math.clamp(used/capacity,0,1),1)
        fill.BackgroundColor3=if used>=capacity then hex("FF4545") else hex("A2FF53")
        headingValue.Text=if perCell then "Tổng đồ • Thẻ xu/ô" else "Giá trị trong túi"
        value.Text=total.." xu"
        value.TextSize=math.max(if #total>10 then 15 else 19,math.ceil(13/self.scale))
        maxValue.MaxTextSize=value.TextSize
        balance.Text=cash..(if self.portrait and atlas then "" else " xu")
        balance.TextSize=if self.portrait then (if #cash>9 then 11 else 13) else math.max(17,math.ceil(13/self.scale))
        balance.TextScaled=true
        limit.MaxTextSize=balance.TextSize
        for i,b in ipairs(v.tabs) do
            local selected=b==tab
            labels[i].mark.Visible=selected
            labels[i].paint(if selected then tabTones[i] else "card")
            if selected then tintStorage(tabTones[i]) end
        end
    end

    function self:safe(left,contract,money)
        -- The safe title shares the left panel's origin. In portrait the
        -- save status starts at y=122, leaving room for one contract line.
        local descriptionY=self.titleHeight+2
        local descriptionH=if self.portrait then 38 else 80
        local msg=text(left,"4 ô được bảo vệ khi bị hạ. Không chứa pin lõi.",135,descriptionY,214,descriptionH,math.max(16,math.ceil(12/self.scale)),hex("F6FDFF"))
        msg.Name="SafeDescription"
        msg.Font=Enum.Font.BuilderSansMedium
        msg.TextWrapped=true
        msg.TextScaled=true
        Instance.new("UITextSizeConstraint",msg).MaxTextSize=msg.TextSize
        if not contract then return end
        local goal=math.max(1,contract.goal or 1)
        local progress=math.min(goal,contract.progress or 0)
        local compact=self.portrait
        local x,y=if compact then 128 else 4,if compact then 78 else 134
        local w,h=if compact then 225 else 346,if compact then 42 else 88
        local taskCard=box(left,x,y,w,h,ink,10)
        taskCard.Name="MissionCard"
        Style.surface(taskCard,"mission",10,4)
        local inset=if compact then 6 else 14
        local half=(h-4)/2
        local font=math.max(16,math.ceil(12/self.scale))
        local function field(name,s,dx,dy,width,tone)
            local f=badge(text,taskCard,name,s,dx,dy,width,half,font,tone,true)
            f.TextScaled=true
            Instance.new("UITextSizeConstraint",f).MaxTextSize=font
        end
        field("ContractTitle",contract.title or "Hợp đồng",inset,0,w-inset*2,white)
        local status=progress.."/"..goal
        if contract.risk then status=contract.risk.." • "..status end
        local split=if contract.risk then math.floor(w*.59) else w/2
        field("ContractProgress",status,inset,half,split-inset,hex("8FFFF0"))
        field("ContractReward","+"..money(contract.reward or 0).." xu",split,half,w-split-inset,hex("FFE482"))
    end
    return self
end

local hues={
    {"637FA1","294160"},{"32A58B","154558"},{"368CD4","133F78"},
    {"985DDE","412365"},{"D59335","703816"},{"DD4974","752449"},
}
function Style.slot(el,plane,x,y,step,safe)
    local f=round(el(plane,x+2,y+2,step-4,step-4,if safe then hex("103341") else hex("15142F")),9)
    f.Name="EmptyCell"
    if safe then
        local a=el(f,step/2-10,step/2-4,16,4,hex("5EC6BA"))
        round(a,2)
        round(el(f,step/2-4,step/2-10,4,16,hex("5EC6BA")),2)
    end
end

function Style.tile(el,tile,it,color,w,h)
    round(tile,7)
    tile.BackgroundTransparency=1
    local outline=round(el(tile,1,1,w-2,h-2,Color3.new(1,1,1)),7)
    local tones=hues[it.grade]
    gradient(outline,hex(tones[1]),hex(tones[2]),65)
    local border=line(outline,color,if it.grade>=5 then 1.5 else 1)
    border.Name="Rarity"
    if it.grade>=4 and w>65 and h>65 then sprite(outline,3,w-28,4,22) end
end

function Style.price(el,text,tile,it,amount,w,h)
    local size=if w<60 then (if #amount>=6 then 11 elseif #amount>=5 then 13 else 15) else 16
    local caption=badge(text,tile,"Price",amount,3,h-22,w-6,19,size,gold,true)
    caption.TextScaled=true
    Instance.new("UITextSizeConstraint",caption).MaxTextSize=size
    backing(caption,ink,6)
    caption.BackgroundTransparency=.18
    if it.cond and it.cond<100 then
        local condColor=if it.cond>=85 then hex("9EF3B8") elseif it.cond>=70 then gold else hex("FF889A")
        local x=if it.locked then 28 else 3
        local condTag=badge(text,tile,"Condition",math.round(it.cond).."%",x,3,math.min(27,w-x-1),15,10,condColor,true)
        backing(condTag,ink,5)
        condTag.BackgroundTransparency=.18
    end
    if it.locked then
        local lock=round(el(tile,4,4,23,23,ink),7)
        lock.Name="Locked"
        local drawing=el(lock,0,0,23,23,nil)
        round(el(drawing,4,10,15,10,gold),2)
        round(el(drawing,6,3,11,11,gold),5)
        el(drawing,9,6,5,4,ink)
        el(drawing,10,12,3,5,ink)
        Style.picture(lock,"lock",drawing)
    end
end

function Style.action(button,primary)
    return Style.button(button,if primary then "green" else "blue",12,18,true)
end
return Style
