-- Local inventory artwork. All tabs keep real text and button hit regions even
-- when the device doesn't grant an editable image allocation.
local Style={}
local hex=Color3.fromHex
local ink,navy,white,gold,mint=hex("070F20"),hex("0C192F"),hex("F7FBFF"),hex("FFBF55"),hex("59E6F6")
local loaded,atlas=false,nil
local function load()
    local codec=game:GetService("EncodingService")
    local data=game:GetService("ReplicatedStorage"):WaitForChild("PackArt")
    local raw=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(data.Value)),Enum.CompressionAlgorithm.Zstd)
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
    sky={"A6F2FF","38BBF8","1670D8","104399"},
    green={"C9FF92","66E63C","2FB21F","197224"},
    red={"FF4545","FF1F1F","E00000","980D24"},
    yellow={"FFF08A","FFC93A","F59A12","B5530D"},
    blue={"86DCFF","3FA8F2","2276D4","143F9C"},
    purple={"D7A6FF","9C55F0","6A28C8","42118B"},
    orange={"FFC46A","FF9A30","F0661A","AC350C"},
    well={"2A3F62","1F3050","16233D","121C37"},
    pearl={"FFFFFF","C8E7FF","8BAAF0","5361AC"},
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
function Style.letter(label,width)
    label.Font=Enum.Font.GothamBlack
    label.TextColor3=paper
    label.TextTruncate=Enum.TextTruncate.None
    local stroke=line(label,ink,width or 1.6)
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
    return label
end
function Style.surface(obj,tone,r,depth,printed)
    local lift=depth or 4
    obj.BackgroundTransparency=0
    local edge=line(obj,ink,2)
    edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local face=patch(obj,"Enamel",UDim2.fromOffset(0,0),UDim2.new(1,0,1,-lift),paper,0,r)
    local g=Instance.new("UIGradient",face)
    g.Rotation=90
    patch(face,"Gloss",UDim2.fromOffset(5,2),UDim2.new(1,-10,0,3),paper,.48,3)
    if printed then
        for i=1,12 do
            local u=((i-1)%6+.32+(if i<=6 then 0 else .36))/6
            local v=if i<=6 then .30 else .72
            patch(face,"Stud",UDim2.new(u,-3, v,-2),UDim2.fromOffset(7,7),ink,.92,4)
            patch(face,"StudLight",UDim2.new(u,-3,v,-3),UDim2.fromOffset(7,7),paper,.85,4)
        end
    end
    local function paint(key)
        obj.BackgroundColor3=hex(palettes[key][4])
        g.Color=paints[key]
    end
    paint(tone)
    return paint
end
local captions=setmetatable({},{__mode="k"})
function Style.write(b,value)
    b.Text=value
    if captions[b] then captions[b].Text=value end
end
function Style.button(b,tone,r,size)
    b.AutoButtonColor=false
    local paint=Style.surface(b,tone,r,4)
    b.TextTransparency=1
    local name=Style.letter(Instance.new("TextLabel"),1.6)
    name.Name="ButtonCaption"
    name.Size=UDim2.new(1,-8,1,-7)
    name.Position=UDim2.fromOffset(4,2)
    name.BackgroundTransparency=1
    name.Text=b.Text
    name.TextScaled=true
    name.TextWrapped=false
    name.Active=false
    Instance.new("UITextSizeConstraint",name).MaxTextSize=size or 18
    name.Parent=b
    captions[b]=name
    return paint
end

-- Only author IDs listed for game use. Keep a local illustration or glyph
-- visible during moderation, a failed request, or a later texture eviction.
local images={
    bag="100502433134221",book="88251876852077",coins="78190095108772",
    gemchest="79466628555036",lock="81851082928770",gear="124331924736766",
    music="124496008605478",sfx="94659535052457",vfx="135141386631584",
    low="131389088670356",moneybag="135411772831771",trophy="94922324878489",
}
function Style.picture(host,key)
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
        if host.ClassName=="ImageLabel" then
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

local function sprite(parent,index,x,y,w,h)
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
    local key=({[0]="bag",[1]="coins",[4]="gemchest"})[index]
    if key then Style.picture(obj,key) end
    return obj
end
Style.sprite=sprite
local function badge(text,p,name,s,x,y,w,h,sz,color,center)
    local f=text(p,s,x,y,w,h,sz,color,center)
    f.Name=name
    f.Font=Enum.Font.GothamBold
    return f
end
local function backing(obj,tone,n)
    obj.BackgroundTransparency=0
    obj.BackgroundColor3=tone
    return round(obj,n)
end
local function valueColor(full)
    return if full then hex("FF9581") else mint
end

-- RhosGFX CC0 keycaps. Keep the original text and hit target until the
-- configured image actually loads. This decoration never handles input.
function Style.keyHint(target,key,asset,padding)
    local id=if type(asset)=="string" then asset:match("^%s*([1-9]%d*)%s*$")
        or asset:match("^%s*rbxassetid://([1-9]%d*)%s*$") else nil
    local icon,originalRight
    local label,enabled="",false
    local suffix=(if key=="F" then "   [" else " [")..key.."]"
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
    main.BackgroundColor3=paper
    gradient(main,hex("72D9FF"),hex("3267CF"))
    line(main,ink,3)
    local function box(p,x,y,w,h,tone,r)
        return round(el(p,x,y,w,h,tone),r or 10)
    end
    -- The wells sit behind the interactive planes and never affect grid pitch.
    local leftWell=box(main,0,0,374,300,hex("203758"),15)
    local rightWell=box(main,0,0,374,300,hex("203758"),15)
    local tip=box(main,0,0,374,56,hex("152942"),13)
    for _,o in {leftWell,rightWell,tip} do
        o.ZIndex=0
        line(o,ink,2)
    end
    local manifest=badge(text,bar,"Manifest","ARK CITY   /   HÀNG SƠ TÁN",0,0,250,30,14,hex("BBD9F6"),true)
    manifest.ZIndex=2
    Style.letter(manifest,1.4)
    local tipSymbol=badge(text,tip,"HintMark","i",10,14,25,25,17,ink,true)
    backing(tipSymbol,hex("59E6F6"),13)
    round(bar,12)
    Style.surface(bar,"sky",12,5,true)
    local pack=sprite(bar,0,2,-5,74)
    local heading=badge(text,bar,"PackTitle","BA LÔ",83,0,122,62,34,white,true)
    heading.Font=Enum.Font.GothamBlack
    Style.letter(heading,2.3)
    heading.TextWrapped=false
    heading.TextScaled=true
    local headingLimit=Instance.new("UITextSizeConstraint",heading)
    local level=badge(text,bar,"PackLevel","",222,14,74,32,16,gold,true)
    backing(level,hex("552597"),10)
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
    close.Font=Enum.Font.GothamBlack
    close.BackgroundColor3=hex("473044")
    close.TextColor3=white
    close.ZIndex=3
    Style.button(close,"red",9,34)

    local labels={}
    for i,b in ipairs(tabs) do
        -- Retain the full accessible name on the button itself.
        local caption=b.Text
        b.TextTransparency=1
        b.Name="Tab"..i
        local label=badge(text,b,"TabCaption",caption,0,0,84,22,14,white,true)
        local picture=sprite(b,3+i,0,0,34)
        Style.letter(label,1.4)
        label.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint",label)
        limit.MaxTextSize=17
        labels[i]={label=label,picture=picture,paint=Style.surface(b,"blue",8,5)}
    end
    local head=box(main,0,0,354,60,hex("152A44"),12)
    local count=badge(text,head,"BagSpace","",12,3,149,26,16,white)
    local rail=box(head,12,34,132,11,ink,6)
    local fill=box(rail,0,0,0,11,mint,6)
    fill.Name="CapacityMeter"
    local divider=box(head,156,10,2,38,hex("34526E"),1)
    local headingValue=badge(text,head,"ValueLabel","Giá trị đồ",165,3,181,21,13,hex("B6CCE5"),true)
    local value=badge(text,head,"BagValue","",165,22,181,29,18,gold,true)

    function self:resize(v,mode,w,h,x,y,bx,by,bh)
        local portrait=mode=="portrait"
        local wide=mode=="wide"
        local compact=wide or portrait
        local width=if wide then 238 else w-16
        local height=if compact then 52 else 64
        -- A tall bag shrinks the whole landscape panel. Reserve a separate
        -- right column for the close target, clear of both title and wallet.
        local side=if wide then math.clamp(math.ceil(44/v.scale.Scale),44,104)
            elseif portrait then 44 else 46
        place(bar,if wide then 786 else 8,8,width,height)
        manifest.Visible=not compact
        place(manifest,286,0,244,height)
        place(pack,3,-4,height+8,height+8)
        pack.Visible=atlas~=nil and not wide
        local hx=if pack.Visible then height+9 else 8
        local hw=if wide then 73 elseif portrait then 88 else 124
        place(heading,hx,0,hw,height)
        headingLimit.MaxTextSize=if wide then 20 elseif portrait then 24 else 34
        place(level,hx+hw+6,math.floor((height-29)/2),if wide then math.min(48,width-side-98) elseif portrait then 48 else 74,29)
        level.TextSize=if compact then 13 else 16
        -- In landscape the third column holds the wallet, tips and actions.
        local pw=if wide then width-side-12 elseif portrait then 120 else 184
        local ph=if portrait then 34 else 40
        place(purse,if wide then 0 else width-pw-(if portrait then 55 else 77),
            if wide then 64 else (height-ph)/2,pw,ph)
        place(coin,3,3,ph-6,ph-6)
        local indent=if atlas then ph else 0
        place(balance,indent,0,pw-indent-2,ph)
        place(close,width-side-(if compact then 5 else 10),math.max(0,(height-side)/2),side,side)
        close.TextSize=if wide then math.floor(side*.7) elseif portrait then 30 else 34
        place(leftWell,x-10,y-10,374,if portrait then by-y-58 else bh+20)
        place(rightWell,bx-10,by-10,374,bh+20)
        local tabH=if compact then 54 else 60
        local top=if wide then 10 elseif portrait then 68 else 84
        local tabW=if tabs[1].Visible==false then 174 else 114
        local nextX=x
        for i,b in ipairs(tabs) do
            if b.Visible==false then continue end
            place(b,nextX,top,tabW,tabH)
            nextX+=tabW+6
            local t=labels[i]
            local size=if tabW>120 then 44 else 34
            place(t.picture,8,(tabH-size)/2,size,size)
            local inset=if atlas then size+9 else 0
            place(t.label,inset,0,tabW-inset-3,tabH)
            t.label.TextSize=if tabW>120 then 17 else 14
        end
        local hh=if portrait then 46 else tabH
        place(head,bx,if portrait then by-hh-12 else top,354,hh)
        place(count,12,if portrait then 1 else 4,145,25)
        place(rail,12,hh-19,132,10)
        place(divider,156,8,2,hh-16)
        place(headingValue,164,if portrait then 0 else 4,182,20)
        place(value,164,hh-29,182,27)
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
        count.TextColor3=valueColor(used>=capacity)
        fill.Size=UDim2.fromScale(math.clamp(used/capacity,0,1),1)
        fill.BackgroundColor3=count.TextColor3
        headingValue.Text=if perCell then "Tổng đồ • Thẻ xu/ô" else "Giá trị trong túi"
        value.Text=total.." xu"
        value.TextSize=if #total>10 then 15 else 18
        balance.Text=cash..(if self.portrait and atlas then "" else " xu")
        balance.TextSize=if self.portrait then (if #cash>9 then 11 else 13) else 17
        balance.TextScaled=true
        limit.MaxTextSize=balance.TextSize
        for i,b in ipairs(v.tabs) do
            local selected=b==tab
            labels[i].paint(if selected then "yellow" else "blue")
        end
    end

    function self:safe(left,contract,money)
        -- The safe title shares the left panel's origin. In portrait the
        -- save status starts at y=122, leaving room for one contract line.
        local descriptionY=self.titleHeight+2
        local descriptionH=if self.portrait then 38 else 48
        local msg=text(left,"4 ô được bảo vệ khi bị hạ. Không chứa pin lõi.",135,descriptionY,214,descriptionH,14,hex("D3E2FF"))
        msg.TextWrapped=true
        if not contract then return end
        local goal=math.max(1,contract.goal or 1)
        local progress=math.min(goal,contract.progress or 0)
        local titleY=descriptionY+descriptionH+2
        local titleH=if self.portrait then 20 else 32
        local rowY=titleY+titleH+2
        local rowH=if self.portrait then 20 else 24
        local title=badge(text,left,"ContractTitle",contract.title or "Hợp đồng",135,titleY,214,titleH,13,white)
        title.TextWrapped=true
        badge(text,left,"ContractProgress",progress.."/"..goal,135,rowY,101,rowH,13,mint)
        badge(text,left,"ContractReward","+"..money(contract.reward or 0).." xu",236,rowY,113,rowH,13,gold,true)
    end
    return self
end

local hues={
    {"637FA1","294160"},{"32A58B","154558"},{"368CD4","133F78"},
    {"985DDE","412365"},{"D59335","703816"},{"DD4974","752449"},
}
function Style.slot(el,plane,x,y,step,safe)
    local f=round(el(plane,x+2,y+2,step-4,step-4,if safe then hex("185060") else hex("304969")),9)
    if safe then
        line(f,hex("36919F"),1)
        local a=el(f,step/2-10,step/2-4,16,4,hex("459090"))
        round(a,2)
        round(el(f,step/2-4,step/2-10,4,16,hex("459090")),2)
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
        round(el(lock,4,10,15,10,gold),2)
        round(el(lock,6,3,11,11,gold),5)
        el(lock,9,6,5,4,ink)
        el(lock,10,12,3,5,ink)
    end
end

function Style.action(button,primary)
    return Style.button(button,if primary then "green" else "blue",12,18)
end
return Style
