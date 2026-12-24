-- Space Adventure. Local presentation only. The server owns inventory and progress.
local FlightHUD={}
local hex=Color3.fromHex
FlightHUD.theme={
    deep=hex("101D36"),card=hex("203756"),slot=hex("304B70"),
    accent=hex("72F5D0"),white=hex("F6FCFF"),dim=hex("BBD0E7"),
    red=hex("FF967D"),gold=hex("FFDB63"),
}
local T=FlightHUD.theme
local ink=hex("081328")
local cyan=hex("57E8FF")
local function round(o,n)
    Instance.new("UICorner",o).CornerRadius=UDim.new(0,n)
    return o
end
local function clock(t)
    t=math.max(0,math.ceil(t))
    return string.format("%02d:%02d",math.floor(t/60),t%60)
end

-- A partly looted chest stays open for more items, but only the first pickup
-- earns a cell. Forget visited chests when the server renews the loot.
function FlightHUD.record(visited,old,s)
    if not old or old.reset~=s.reset then table.clear(visited) end
    if old and s.cells>old.cells and s.event=="moved" then
        local key=s.key or old.key
        if key and key:match("^Outer_") then visited[key]=true end
    end
end

function FlightHUD.nearest(s,visited,chests,position)
    local best,dist
    local kind=if s.cells<2 then "Outer" elseif s.active then "Core" else "Inner"
    local closed=s.closedWorkshops
    for _,v in ipairs(chests) do
        if v.kind==kind and v.lid.Parent and not s.claimed[v.key] and not (closed and closed[v.key]) and not visited[v.key] then
            local d=(v.lid.Position-position).Magnitude
            if not dist or d<dist then best,dist=v,d end
        end
    end
    return best
end

-- Guide to the doorway. Each workshop has its own aisle layout beyond it.
function FlightHUD.entrance(shop,position)
    local across=position.Z*shop.x-position.X*shop.z
    local along=position.X*shop.x+position.Z*shop.z
    local function aim(r,x)
        return Vector3.new(r*shop.x-x*shop.z,position.Y,r*shop.z+x*shop.x)
    end
    if along>=487 or (along>448 and math.abs(across)>=32) then
        local side=if across>=0 then 37 else -37
        return aim(if along>=487 and math.abs(across)<34 then 490 else 441,side),"Vòng ra mặt tiền"
    end
    if along<448 and math.abs(across)>7 then return aim(441,0),"Tới cửa chính" end
    if along<453 then return aim(457,0),"Vào cửa chính" end
    return nil
end

-- Lead the player to the correct avenue before entering a workshop.
-- A player on the ring follows its corners, never a straight line through buildings.
function FlightHUD.waypoint(isle,position)
    local x,z=position.X,position.Z
    local radius=math.sqrt(x*x+z*z)
    local along=x*isle.x+z*isle.z
    local sideways=math.abs(x*isle.z-z*isle.x)
    local function point(r)
        return Vector3.new(r*isle.x,position.Y,r*isle.z)
    end
    if along>387 and sideways<52 then return FlightHUD.entrance(isle,position) end
    if radius>395 then
        local step=math.pi/8
        local a=math.atan2(x,-z)
        local diff=math.atan2(isle.x,-isle.z)-a
        diff=math.atan2(math.sin(diff),math.cos(diff))
        local direction=if diff>0 then 1 else -1
        local index=(a/step-.5)
        local nextNode=if direction>0 then math.floor(index+.14)+1 else math.ceil(index-.14)-1
        local angle=(nextNode+.5)*step
        return Vector3.new(440*math.sin(angle),position.Y,-440*math.cos(angle)),"Theo đường vành đai"
    end
    if along>=241 and sideways<=12 then return point(401),"Theo đại lộ ra phố" end
    local theta=math.atan2(x,-z)
    if radius>266 then
        -- Reach the main street from housing, or follow the next avenue outward.
        local quarter=math.pi/2
        local offset=theta%quarter
        for _,gate in {math.pi/16,3*math.pi/16} do
            if math.abs(offset-gate)<.06 then
                local a=theta-offset+gate
                return Vector3.new(431*math.sin(a),position.Y,-431*math.cos(a)),"Ra đường vành đai"
            end
        end
        if radius<340 then
            local step=math.pi/8
            local a=math.round(theta/step)*step
            return Vector3.new(246*math.sin(a),position.Y,-246*math.cos(a)),"Ra cổng khu ở"
        end
    end
    -- Use short chords to follow the inner boulevard past shop fronts.
    local delta=math.atan2(isle.x,-isle.z)-theta
    delta=math.atan2(math.sin(delta),math.cos(delta))
    if radius>=235 and math.abs(delta)>.27 then
        local a=theta+math.sign(delta)*.2
        return Vector3.new(246*math.sin(a),position.Y,-246*math.cos(a)),"Đi dọc phố chính"
    end
    return point(246),"Tới đại lộ "..string.format("%02d",isle.area-8)
end

function FlightHUD.distance(studs)
    return string.format("%.1f m",studs*.28)
end

function FlightHUD.metric(message)
    return (message:gsub("(%d+%.?%d*) stud%f[%A]",function(n)
        return FlightHUD.distance(tonumber(n))
    end))
end

function FlightHUD.tutorialActive(current,s)
    if current==false or s.cells>0 or s.core or (s.event=="moved" and #s.bag>0) then return false end
    if current then return true end
    return (s.delivered or 0)==0 and not next(s.discovered or {}) and #s.bag==0
        and #(s.safe or {})==0 and #(s.vault or {})==0 and (s.packLv or 1)==1
        and (s.baseLv or 1)==1 and (s.cash or 0)==0
end

-- North is -Z. Tap to switch between the whole island and a local view.
-- Markers use world geometry and public state only, never the scan contents.
local function minimap(self,root,box,label,btn)
    local zoom=false
    local redraw
    local map=round(btn(root,"",0,0,160,160,ink,T.white,function()
        zoom=not zoom
        if redraw then redraw() end
    end),14)
    map.Name="Minimap"
    local scale=Instance.new("UIScale",map)
    local field=box(map,4,4,152,132,T.deep,11)
    for _,size in {62,110} do
        local ring=box(field,76-size/2,66-size/2,size,size,nil,size)
        local edge=Instance.new("UIStroke",ring)
        edge.Color=T.slot
        edge.Thickness=1
    end
    box(field,8,66,136,1,T.slot)
    box(field,76,4,1,124,T.slot)
    label(field,"North","B",2,0,16,18,14,T.dim,true)
    local readout=label(map,"MapDistance","",1,136,158,23,17,T.gold,true)
    local function point(name,size,color)
        local f=box(field,0,0,size,size,color,2)
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Name=name
        return f
    end
    local markers={}
    local focus=point("MapPin",13,nil)
    local edge=Instance.new("UIStroke",focus)
    edge.Color=T.gold
    edge.Thickness=2
    focus.Rotation=45
    focus.ZIndex=3
    local player=point("MapPlayer",16,nil)
    player.ZIndex=4
    box(player,1,3,5,13,T.white,3).Rotation=35
    box(player,10,3,5,13,T.white,3).Rotation=-35
    box(player,5,7,6,6,cyan,3)
    focus.Visible=false
    player.Visible=false
    local origin,ping,goal,title
    local function place(f,pos,clamp)
        if not pos or not origin then f.Visible=false return end
        local delta=if zoom then pos-origin else pos
        local factor=if zoom then .64 else .119
        local x,z=delta.X*factor,delta.Z*factor
        local div=math.max(1,math.abs(x)/68,math.abs(z)/58)
        f.Visible=clamp or div==1
        if f.Visible then f.Position=UDim2.fromOffset(76+x/div,66+z/div) end
    end
    local function updateFocus()
        local dest=ping or goal
        place(focus,dest,true)
        local name=if ping then "Ghim" else title
        readout.Text=if dest and origin then name.." · "..FlightHUD.distance((dest-origin).Magnitude)
            else name or "Toàn đảo"
    end
    redraw=function()
        for _,entry in pairs(markers) do place(entry.dot,entry.pos,false) end
        place(player,origin,true)
        updateFocus()
    end
    function self:mapPlayer(rp,camera,manual)
        if not root.Visible then return end
        local look=rp.CFrame or (camera and camera.CFrame)
        if look then player.Rotation=math.deg(math.atan2(look.LookVector.X,-look.LookVector.Z)) end
        if origin==rp.Position and ping==manual then return end
        local first=not origin
        origin,ping=rp.Position,manual
        if zoom or first then redraw() else
            place(player,origin,true)
            updateFocus()
        end
    end
    function self:mapState(s,cfg,chests,lockers,target,nearest,waypoint)
        local seen={}
        local key=target and target.chest or nearest and nearest.key
        goal,title=nil,if target then "Đã ghim" else "Toàn đảo"
        local function mark(id,pos,color,size,rotation,status)
            local entry=markers[id]
            if not entry then
                entry={dot=point(id,size,color)}
                markers[id]=entry
            end
            seen[id]=true
            entry.pos=pos
            local dot=entry.dot
            dot.BackgroundColor3=color
            dot.Size=UDim2.fromOffset(size,size)
            dot.Rotation=rotation
            dot:SetAttribute("Status",status)
            return dot
        end
        for k,locker in pairs(lockers) do
            local part=locker.prompt.Parent
            if not part then continue end
            local own=k==s.unit
            mark("Base_"..k,part.Position,if own then T.accent else T.dim,if own then 10 else 5,45,"base")
            if own and s.core then goal=part.Position end
        end
        if s.core then title="Nhà "..s.unit end
        for _,v in ipairs(chests) do
            if not v.lid.Parent or not v.prompt.Parent then continue end
            local id=v.key
            local pos=v.baseCF.Position
            local tier=v.kind
            if type(cfg.chestTier)=="function" then
                local ok,value=pcall(cfg.chestTier,id)
                if ok and (type(value)=="number" or type(value)=="string") then tier=value end
            end
            local color=if v.kind=="Core" then T.red elseif v.kind=="Inner" then hex("CB9BFF") else cyan
            if type(tier)=="number" and cfg.colors[tier] then color=hex(cfg.colors[tier]) end
            local status="ready"
            if s.closedWorkshops and s.closedWorkshops[id] then status,color="closed",hex("45536B")
            elseif s.claimed[id] then status,color="empty",T.slot
            elseif v.kind~="Outer" and (s.cells<2 or (v.kind=="Core" and not s.active)) then status,color="locked",hex("8B809F")
            elseif self.visited[id] then status,color="visited",hex("E99550") end
            local dotSize=if status=="closed" then 3 elseif status=="ready" then 6 else 4
            local dot=mark("Map_"..id,pos,color,dotSize,0,status)
            dot:SetAttribute("Tier",tier)
            if key==id and not (target and target.done) then
                goal=pos
                title=if target then "Ghim" elseif v.kind=="Core" then "Lõi" elseif v.kind=="Inner" then "Máy" else "Rương"
            elseif key=="RedDrop" and s.redArea and v.kind=="Outer" and cfg.areas[math.ceil(tonumber(id:sub(-2))/2)]==s.redArea then
                goal=if goal then (goal+pos)/2 else pos
                title="Khu đỏ"
            end
        end
        if s.incomingDrops and #s.incomingDrops>0 then
            local nearestDrop,nearestDist
            for _,d in ipairs(s.incomingDrops) do
                local pos=Vector3.new(d.x,3,d.z)
                local ev=d.kind and cfg.field and cfg.field.events and cfg.field.events[d.kind]
                local tone=if ev then hex(ev.color) else cyan
                mark("Map_Incoming_"..tostring(d.id),pos,tone,9,45,"incoming")
                local dist=if origin then (pos-origin).Magnitude else 0
                if not nearestDist or dist<nearestDist then nearestDrop,nearestDist=d,dist end
            end
            if nearestDrop and not target and not s.core then
                goal=Vector3.new(nearestDrop.x,3,nearestDrop.z)
                title="Drop "..(nearestDrop.siteId or "Lõi")
            end
        end
        if waypoint and target and not target.done then goal,title=waypoint,"Ghim" end
        if target and target.done then title="Đã lấy đủ" end
        for id,entry in pairs(markers) do
            if not seen[id] then entry.dot:Destroy() markers[id]=nil end
        end
        redraw()
    end
    return map,scale
end

function FlightHUD.new(ui,el,text,btn,callbacks)
    local self={visited={}}
    local root=el(ui,0,0,0,0,nil)
    root.Name="FlightHUD"
    self.root=root
    local function box(p,x,y,w,h,color,n)
        return round(el(p,x,y,w,h,color),n or 6)
    end
    local function label(p,name,value,x,y,w,h,size,color,center)
        local f=text(p,value,x,y,w,h,size,color,center)
        f.Name=name
        f.Font=Enum.Font.GothamBold
        return f
    end
    local function panel(name,w,h)
        local p=box(root,0,0,w,h,ink,15)
        p.Name=name
        local face=box(p,2,2,w-4,h-5,T.deep,13)
        return p,Instance.new("UIScale",p),face
    end

    local purse,purseScale=panel("Wallet",206,42)
    box(purse,6,5,31,31,hex("B36A14"),16)
    box(purse,6,4,31,29,T.gold,16)
    box(purse,10,8,23,21,hex("F89B1B"),13)
    box(purse,16,13,11,11,hex("FFF5AF"),2).Rotation=45
    local cash=label(purse,"Coins","0 xu",43,0,106,40,16,T.gold)
    local home=label(purse,"Home","",150,6,50,28,14,cyan,true)
    home.BackgroundColor3=T.card
    home.BackgroundTransparency=0
    round(home,9)
    local risk=label(root,"Risk","",0,0,206,24,12,T.white,true)
    risk.BackgroundColor3=ink
    risk.BackgroundTransparency=.09
    round(risk,8)

    local function launch(name,base,shade,rim,fn)
        local b=round(btn(root,"",0,0,148,60,ink,T.white,fn),15)
        b.Name=name
        local face=box(b,3,3,142,54,shade,12)
        box(face,0,0,142,48,base,11)
        box(face,7,2,128,3,rim,2)
        for i=0,5 do
            box(face,5+22*i,30,18,15,shade,4).BackgroundTransparency=.65
        end
        return b,face,Instance.new("UIScale",b)
    end
    local pack,bagFace,packScale=launch("PackButton",hex("985BFF"),hex("6236BB"),hex("DBBFFF"),callbacks.bag)
    -- Backpack with lift loop, front pocket, straps and clasp.
    box(bagFace,16,6,18,10,ink,5)
    box(bagFace,20,9,10,7,hex("B7A4FF"),3)
    box(bagFace,4,23,42,20,ink,6)
    box(bagFace,8,11,34,34,ink,9)
    box(bagFace,11,14,28,28,hex("F5F2FF"),7)
    box(bagFace,13,25,24,15,hex("60559A"),4)
    box(bagFace,14,28,22,11,hex("BCADFF"),3)
    box(bagFace,21,21,8,9,ink,2)
    box(bagFace,23,23,4,5,T.gold,1)
    local bagText=label(bagFace,"PackLabel","Ba lô",48,4,91,25,18,T.white,true)
    local space=label(bagFace,"Capacity","0/30",52,28,83,18,14,T.white,true)
    space.BackgroundColor3=hex("392271")
    space.BackgroundTransparency=.12
    round(space,8)
    local book,bookFace,bookScale=launch("IndexButton",hex("15CEF1"),hex("0581B5"),hex("A4FCFF"),callbacks.index)
    callbacks.insignia(bookFace,el,text,6,6)
    self.index=book
    local function edge(f)
        local stroke=Instance.new("UIStroke",f)
        stroke.Color=ink
        stroke.Thickness=1.5
    end
    edge(bagText)

    local map,mapScale=minimap(self,root,box,label,btn)
    local progress=label(purse,"Cells","",150,23,50,17,12,T.gold,true)
    home.Size=UDim2.fromOffset(50,19)
    home.Position=UDim2.fromOffset(150,3)
    local alert=label(root,"Event","",0,0,264,44,13,cyan,true)
    alert.BackgroundColor3=ink
    alert.BackgroundTransparency=.05
    alert.TextWrapped=true
    round(alert,10)
    alert.Visible=false
    local guide=box(root,0,0,264,44,hex("31295E"),10)
    guide.Name="Lumi"
    guide.Visible=false
    local advice=label(guide,"Advice","Mở rương, lấy món đầu tiên để nhận mảnh pin.",36,0,158,44,12,T.white)
    advice.TextWrapped=true
    local skip=round(btn(guide,"Bỏ qua",198,0,66,44,T.card,cyan,function()
        self.tutorial=false
        guide.Visible=false
    end),10)
    skip.Name="SkipTutorial"
    function self:attachGuide(sprite)
        local avatar=sprite(guide,2,2,6,32)
        if not avatar.Visible then advice.Position=UDim2.fromOffset(8,0) end
    end

    local debugPanel=box(root,0,0,284,174,ink,12)
    debugPanel.Visible=false
    debugPanel.ZIndex=5
    local debugButton=round(btn(root,"Studio",0,0,78,34,T.card,T.white,function()
        debugPanel.Visible=not debugPanel.Visible
    end),9)
    debugButton.Visible=false
    for i,entry in ipairs({{"Tua 1 đợt","skip"},{"Thử LC76–79","sample"},{"Thử sự kiện 1 giờ","hour"},{"Thử kiện hàng rơi","drop"}}) do
        round(btn(debugPanel,entry[1],8,8+(i-1)*40,268,35,T.card,T.accent,function()
            debugPanel.Visible=false
            callbacks.test(entry[2])
        end),8)
    end

    local staminaBar,staminaScale=panel("StaminaBar",236,24)
    local bolt=box(staminaBar,6,4,15,15,hex("1B314E"),5)
    box(bolt,6,2,4,6,T.gold,1).Rotation=18
    box(bolt,5,7,5,6,T.gold,1).Rotation=18
    local trackWidth=164
    local staminaTrack=box(staminaBar,25,7,trackWidth,10,ink,5)
    staminaTrack.Name="StaminaTrack"
    local staminaTrail=box(staminaTrack,0,0,trackWidth,10,hex("FFE699"),5)
    staminaTrail.Name="StaminaTrail"
    staminaTrail.BackgroundTransparency=.45
    local staminaFill=box(staminaTrack,0,0,trackWidth,10,T.accent,5)
    staminaFill.Name="StaminaFill"
    local staminaText=label(staminaBar,"StaminaText","100%",192,0,40,23,11,T.white,true)
    local trailRatio=1

    local bodycamBadge,bodycamScale=panel("BodycamBadge",146,22)
    local recDot=box(bodycamBadge,8,7,8,8,hex("FF4A5A"),4)
    recDot.Name="RecDot"
    local camLabel=label(bodycamBadge,"BodycamText","REC • 1.0×",21,0,120,21,11,T.dim)
    local corners={}
    for i=1,4 do
        local cH=el(root,0,0,18,2,T.dim)
        local cV=el(root,0,0,2,18,T.dim)
        cH.BackgroundTransparency=.62
        cV.BackgroundTransparency=.62
        corners[i]={cH,cV}
    end
    local centerDot=round(el(root,0,0,6,6,Color3.new(1,1,1)),6)
    centerDot.Name="CenterDot"
    centerDot.AnchorPoint=Vector2.new(.5,.5)
    centerDot.ZIndex=4
    centerDot.Visible=false
    local dotRim=Instance.new("UIStroke",centerDot)
    dotRim.Color=ink
    dotRim.Thickness=1.4
    dotRim.Transparency=.25

    local hitFrame=el(root,0,0,30,30,nil)
    hitFrame.Name="Hitmarker"
    hitFrame.AnchorPoint=Vector2.new(.5,.5)
    hitFrame.ZIndex=5
    hitFrame.Visible=false
    local hitTicks={}
    for _,cfgTick in ipairs({{6,6,45},{24,6,-45},{6,24,-45},{24,24,45}}) do
        local tk=round(el(hitFrame,cfgTick[1],cfgTick[2],10,2.5,T.gold),2)
        tk.AnchorPoint=Vector2.new(.5,.5)
        tk.Rotation=cfgTick[3]
        table.insert(hitTicks,tk)
    end
    local hitTimer=0

    local hotbar,hotbarScale=panel("Hotbar",208,32)
    hotbar.Visible=false
    local hotSlots={}
    local hotLabels={"HP","ST","GP"}
    local hotColors={hex("FF889A"),T.accent,cyan}
    for i=1,3 do
        local idx=i
        local b=round(btn(hotbar,"",4+(i-1)*68,4,64,24,T.card,T.white,function()
            if callbacks.use then callbacks.use(idx) end
        end),7)
        b.Name="Hotbar"..i
        local keyTag=label(b,"Key",tostring(i),4,0,14,24,11,T.dim)
        local nameTag=label(b,"Tag",hotLabels[i],18,0,22,24,11,hotColors[i],true)
        local cntTag=label(b,"Count","0",40,0,22,24,12,T.white,true)
        hotSlots[i]={btn=b,key=keyTag,tag=nameTag,count=cntTag}
    end
    local shieldBadge=label(root,"ShieldTag","",0,0,104,22,12,cyan,true)
    shieldBadge.BackgroundColor3=ink
    shieldBadge.BackgroundTransparency=.08
    round(shieldBadge,8)
    shieldBadge.Visible=false

    local streakBadge=label(root,"StreakBadge","",0,0,206,20,11,T.gold,true)
    streakBadge.BackgroundColor3=ink
    streakBadge.BackgroundTransparency=.12
    round(streakBadge,7)
    streakBadge.Visible=false

    local compassW=232
    local compassBar,compassScale,compassFace=panel("CompassBar",compassW,22)
    compassScale.Scale=1
    local compassClip=el(compassBar,6,2,compassW-12,18,nil)
    compassClip.Name="CompassClip"
    compassClip.ClipsDescendants=true
    local compassCenter=box(compassBar,math.floor(compassW/2)-1,1,2,5,T.gold,1)
    compassCenter.ZIndex=3
    local cardinals={
        {0,"B"},{45,"ĐB"},{90,"Đ"},{135,"ĐN"},
        {180,"N"},{-135,"TN"},{-90,"T"},{-45,"TB"},
    }
    local compassMarks={}
    for _,c in ipairs(cardinals) do
        local lbl=label(compassClip,"Dir_"..c[2],c[2],0,1,26,16,10,if c[1]==0 then T.gold else T.dim,true)
        table.insert(compassMarks,{deg=c[1],lbl=lbl})
    end
    local function makeBlip(name,tag,color)
        local f=label(compassClip,name,tag,0,2,16,14,10,ink,true)
        f.BackgroundColor3=color
        f.BackgroundTransparency=0
        f.ZIndex=2
        f.Visible=false
        round(f,4)
        return f
    end
    local blips={
        home=makeBlip("HomeBlip","H",T.accent),
    }
    local badgeFits,touchScreen,compactHUD=false,false,false
    local hasStreak=false
    local function moveButton(name,title,callback)
        local b=round(btn(root,title,0,0,54,44,T.card,T.white,callback),12)
        b.Name=name
        b.TextSize=13
        return b
    end
    local sprint=moveButton("SprintButton","Chạy",callbacks.movement.toggleSprint)
    local burst=moveButton("BurstButton","Lướt",callbacks.movement.burst)
    local zoomButton=moveButton("ZoomButton","Zoom",callbacks.movement.toggleZoom)

    function self:resize(sz,inset,touch,topInset,bottomInset)
        local w,h=sz.X,sz.Y
        local tl=topInset or Vector2.zero
        local br=bottomInset or Vector2.zero
        centerDot.Position=UDim2.fromOffset(math.round((w-tl.X+br.X)/2),math.round((h-tl.Y+br.Y)/2))
        hitFrame.Position=centerDot.Position
        centerDot.Visible=callbacks.movement.getState().reticle==true
        root.Position=UDim2.fromOffset(inset.X,inset.Y)
        root.Size=UDim2.fromOffset(w,h)
        -- Reserve a stable right column even when the CoreGui list collapses.
        local flat=h<450 and w>=416
        local hudWidth=if w>=480 then w-200 elseif flat then 280 else w
        local compact=flat or hudWidth<564
        local pad=if compact then 8 else 16
        local f=if compact then .82 else 1
        local walletW=206*f
        local stacked=compact
        local sideBySide=flat
        local function at(o,x,y) o.Position=UDim2.fromOffset(math.round(x),math.round(y)) end
        purseScale.Scale=f
        compactHUD=compact
        streakBadge.Visible=hasStreak and not compact
        at(purse,pad,28)
        risk.TextWrapped=true
        risk.Size=UDim2.fromOffset(math.min(206,hudWidth-3*pad-walletW),36)
        at(risk,2*pad+walletW,28)
        at(streakBadge,pad,74)
        local scale=if flat then .75 elseif compact then .78 else math.clamp(math.min(h/780,w/1320),.85,1.08)
        packScale.Scale=scale
        bookScale.Scale=scale
        local size=if flat then math.clamp(h-174,86,120) elseif touch then math.clamp(h*.23,96,152) else math.clamp(h*.23,108,174)
        mapScale.Scale=size/160
        local row=if flat then 68 elseif compact then 118 else math.clamp(h*.32,150,260)
        local mapY=if flat then (if touch then 68 else h-size-60) elseif touch then math.max(row+60*scale+6,h-size-174) elseif w<750 then h-size-140 else h-size-12
        if flat then
            -- Keep the lower left clear for the thumbstick, also after rotation.
            at(map,pad,mapY)
            local buttonY=if touch then row else 114
            at(pack,pad+size+6,buttonY)
            at(book,pad+size+6,buttonY+47)
        else
            at(map,pad,mapY)
            at(pack,pad,row)
            local horizontal=compact or mapY<row+130*scale
            at(book,if horizontal then pad+148*scale+6 else pad,if horizontal then row else row+60*scale+8)
        end
        local stripY=if flat then (if touch then math.max(162,math.min(70+size,h-98)) else 68) elseif compact then 68 else 98
        at(guide,pad,stripY)
        at(alert,pad,stripY)
        bagText.Text=if touch then "Ba lô" else "Ba lô [B]"
        bagText.TextSize=if touch then 20 else 17
        staminaScale.Scale=f
        bodycamScale.Scale=f
        hotbarScale.Scale=f
        local stamW,stamH=236*f,24*f
        local stamY=h-stamH-(if compact then 6 else 12)
        -- A short viewport has no free row between the action buttons
        -- and the hotbar. Leave space beside the meters for field notices.
        local besideMeters=sideBySide or h<380
        local metersX=w/2
        if besideMeters then
            local rightMargin=if sideBySide then 118 else pad
            metersX=math.min(w-rightMargin-stamW/2,math.max(w/2,270))
        end
        local hotbarY=stamY-32*f-4
        at(staminaBar,metersX-stamW/2,stamY)
        at(hotbar,metersX-104*f,hotbarY)
        at(shieldBadge,metersX-52,stamY-26)
        local noticeWidth=math.clamp(if besideMeters then metersX-stamW/2-2*pad else w-16,1,386)
        local noticeY=if besideMeters then h-30 else math.min(math.max(h*.81,if touch then mapY+size+25 else 0),hotbarY-30)
        self.noticeSize=UDim2.fromOffset(noticeWidth,48)
        self.noticePosition=UDim2.fromOffset(if besideMeters then pad+noticeWidth/2 else w/2,noticeY)

        local dbgY=hotbarY-38
        if noticeY+24<=dbgY-4 then
            debugButton.Size=UDim2.fromOffset(78,34)
            at(debugButton,(w-78)/2,dbgY)
        else
            debugButton.Size=UDim2.fromOffset(54,30)
            if besideMeters and not sideBySide then at(debugButton,pad+148*scale+6,row)
            else at(debugButton,if besideMeters or not touch then w-62 else pad,h-36) end
        end
        at(debugPanel,(w-284)/2,math.max(4,dbgY-178))
        for i=1,3 do hotSlots[i].key.Visible=not touch end
        badgeFits=hudWidth>=620
        bodycamBadge.Visible=badgeFits and callbacks.movement.getState().bodycam
        if badgeFits then at(bodycamBadge,468,28) end
        compassW=math.min(232,hudWidth-2*pad)
        compassBar.Size=UDim2.fromOffset(compassW,22)
        compassFace.Size=UDim2.fromOffset(compassW-4,17)
        compassClip.Size=UDim2.fromOffset(compassW-12,18)
        at(compassCenter,compassW/2-1,1)
        at(compassBar,math.min((w-compassW)/2,hudWidth-pad-compassW),2)
        local m=if compact then 4 else 7
        at(corners[1][1],m,m) at(corners[1][2],m,m)
        at(corners[2][1],w-m-18,m) at(corners[2][2],w-m-2,m)
        at(corners[3][1],m,h-m-2) at(corners[3][2],m,h-m-18)
        at(corners[4][1],w-m-18,h-m-2) at(corners[4][2],w-m-2,h-m-18)
        touchScreen=touch
        sprint.Visible=touch
        burst.Visible=touch
        zoomButton.Visible=touch and callbacks.movement.getState().bodycam
        -- Budget 12 rows plus a header, up to half the safe height.
        -- This is a layout allowance, not a measurement of CoreGui.
        local listBottom=math.min(h*.5,36+12*32)
        local actionWidth=145*math.clamp(w/800,.87,1)
        local split=stacked and not sideBySide
        local tight=sideBySide and w<594
        local actionY=math.max(h*.53,listBottom+(if tight then 24 else 30))
        if stacked and not tight then actionY=math.max(actionY,row+24) end
        if split then
            local limit=if besideMeters then hotbarY else noticeY-24
            actionY=math.min(actionY,limit-78)
        end
        self.actionY=actionY
        local right=if split or tight then w-pad else w-16-actionWidth
        local y=if split then actionY+30 elseif tight then actionY+25 else actionY-22
        at(burst,right-54,y)
        at(sprint,right-113,y)
        if tight and w<480 then at(zoomButton,w-pad-54,68)
        elseif tight then at(zoomButton,w-16-actionWidth-54,actionY-22)
        else at(zoomButton,right-172,y) end
    end

    function self:render(s,cfg,now,inside,pin,lumi)
        local used=0
        for _,it in ipairs(s.bag) do used+=it.w*it.h end
        local total=6*(s.packLv+4)
        space.Text=used.."/"..total..(used>=total and " !" or " ô")
        space.TextColor3=used>=total and T.gold or T.white
        cash.Text=callbacks.money(s.cash).." xu"
        cash.TextSize=if #cash.Text>13 then 11 elseif #cash.Text>10 then 13 else 16
        home.Text="Nhà "..s.unit
        debugButton.Visible=s.test==true
        if not s.test then debugPanel.Visible=false end
        local counts={0,0,0}
        local hasAny=false
        if cfg.consumables then
            for _,arr in ipairs({s.bag,s.safe}) do
                for _,it in ipairs(arr or {}) do
                    local info=not it.locked and cfg.consumables[it.name]
                    if info then counts[info.slot]+=1 hasAny=true end
                end
            end
        end
        hotbar.Visible=hasAny
        for i=1,3 do
            hotSlots[i].count.Text=tostring(counts[i])
            hotSlots[i].btn.BackgroundColor3=if counts[i]>0 then T.card else ink
            hotSlots[i].count.TextColor3=if counts[i]>0 then T.white else T.dim
        end
        local sh=s.shield or 0
        shieldBadge.Visible=sh>0 and not hasAny
        if sh>0 then shieldBadge.Text="Giáp +"..math.round(sh) end
        local stk=s.streak or 0
        hasStreak=stk>0
        if stk>0 then streakBadge.Text="Chuỗi ×"..stk.."  •  +"..(stk*5).."% thưởng kho" end
        streakBadge.Visible=hasStreak and not compactHUD
        local shield=(s.protectedUntil or 0)-now
        if sh>0 and hasAny then
            risk.Text=(inside and "PvP  •  " or "").."Giáp +"..math.round(sh)
            risk.TextColor3=cyan
        elseif inside then
            risk.Text="PvP • Có thể mất máu"
            risk.TextColor3=T.red
        elseif shield>0 then
            risk.Text="Bảo vệ "..clock(shield)
            risk.TextColor3=T.accent
        else
            risk.Text="Ngoài • Có thể rơi đồ"
            risk.TextColor3=T.gold
        end
        progress.Text=if s.core then "PIN" else math.min(2,s.cells).."/2"
        self.tutorial=FlightHUD.tutorialActive(self.tutorial,s)
        if s.activeWorkshopNames and #s.activeWorkshopNames>=2 then
            advice.Text="4 cụm Bắc/Đông/Nam/Tây • Xưởng mở: "..s.activeWorkshopNames[1]..", "..s.activeWorkshopNames[2]
        end
        local event=s.disaster and cfg.field.events[s.disaster]
        local untilReset=(s.reset or now)-now
        local untilCore=(s.coreNext or now+1800)-now
        local incoming
        for _,d in ipairs(s.incomingDrops or {}) do
            if d.landAt and d.landAt>now and (not incoming or d.landAt<incoming.landAt) then
                incoming=d
            end
        end
        alert.Visible=false
        alert.TextColor3=cyan
        if incoming then
            local ev=incoming.kind and cfg.field.events[incoming.kind]
            local count=#(s.incomingDrops or {})
            if ev and count>1 then
                alert.Text=ev.name.." • "..count.." kiện Lõi rơi sau "..clock(incoming.landAt-now)
                alert.TextColor3=hex(ev.color)
            else
                alert.Text="Kiện rơi • "..(incoming.area or "Vành đai Lõi").." • "..clock(incoming.landAt-now)
                alert.TextColor3=if ev then hex(ev.color) else cyan
            end
            alert.Visible=true
        elseif event then
            alert.Text=event.name.."  •  Tiếp tế "..clock(untilReset)
            alert.TextColor3=hex(event.color)
            alert.Visible=true
        elseif s.active or untilCore<=60 or (pin and pin.chest=="RedDrop") then
            alert.Text=if s.active then "Lõi đang mở  •  "..clock(untilReset) else "Lõi mở sau  "..clock(untilCore)
            alert.Visible=true
        elseif untilReset>0 and untilReset<=30 then
            alert.Text="Rương có đồ mới sau  "..clock(untilReset)
            alert.Visible=true
        end
        guide.Visible=self.tutorial and lumi and not alert.Visible
    end
    function self:updateCompass(camera,rootPart,markers)
        if not compassBar.Visible or not camera or not root.Visible then return end
        local look=camera.CFrame.LookVector
        local yaw=math.deg(math.atan2(look.X,-look.Z))
        local clipW=compassW-12
        local half=clipW/2
        local pxPerDeg=clipW/140
        local function wrapDeg(d)
            d=(d+180)%360-180
            return d
        end
        for _,m in ipairs(compassMarks) do
            local diff=wrapDeg(m.deg-yaw)
            local visible=math.abs(diff)*pxPerDeg<=half-13
            m.lbl.Visible=visible
            if visible then
                m.lbl.Position=UDim2.fromOffset(math.round(half+diff*pxPerDeg-13),1)
            end
        end
        for key,blip in pairs(blips) do
            local targetPos=markers and markers[key]
            if targetPos and rootPart then
                local delta=targetPos-rootPart.Position
                local targetDeg=math.deg(math.atan2(delta.X,-delta.Z))
                local offset=math.clamp(wrapDeg(targetDeg-yaw)*pxPerDeg,8-half,half-8)
                blip.Visible=true
                blip.Position=UDim2.fromOffset(math.round(half+offset-8),2)
            else
                blip.Visible=false
            end
        end
    end
    function self:hitmarker(coreHit)
        hitTimer=0.19
        hitFrame.Visible=true
        local color=if coreHit then T.gold else cyan
        for _,tk in ipairs(hitTicks) do
            tk.BackgroundColor3=color
            tk.BackgroundTransparency=0
        end
    end
    function self:updateMovement(mov,dt)
        if hitTimer>0 then
            hitTimer=math.max(0,hitTimer-(dt or 0.016))
            local fade=1-(hitTimer/0.19)
            for _,tk in ipairs(hitTicks) do tk.BackgroundTransparency=fade end
            if hitTimer<=0 then hitFrame.Visible=false end
        end
        if not mov then return end
        local maxStam=math.max(1,mov.maxStamina or 100)
        local ratio=math.clamp((mov.stamina or maxStam)/maxStam,0,1)
        if ratio<trailRatio then
            trailRatio=math.max(ratio,trailRatio-(dt or 0.016)*0.55)
        else
            trailRatio=ratio
        end
        -- Anchored at X = 0 on the left so reducing width shrinks from right to left.
        staminaFill.Size=UDim2.fromOffset(math.round(trackWidth*ratio),10)
        staminaTrail.Size=UDim2.fromOffset(math.round(trackWidth*trailRatio),10)
        local tone=if mov.exhausted or ratio<0.22 then T.red
            elseif mov.mode=="slide" or mov.mode=="dash" or ratio<0.55 then T.gold
            else T.accent
        staminaFill.BackgroundColor3=tone
        staminaText.TextColor3=if mov.exhausted then T.red else T.white
        staminaText.Text=math.round(ratio*100).."%"

        local zoom=mov.zoomRatio or 1
        local zoomed=zoom>1.12
        recDot.BackgroundTransparency=if math.floor((os.clock()*2)%2)==0 then 0 else .55
        if zoomed then
            local targets=mov.spotted or 0
            camLabel.Text=if targets>0 then string.format("ZOOM %.1f× • %d",zoom,targets)
                else string.format("ZOOM %.1f×",zoom)
            camLabel.TextColor3=cyan
        elseif mov.mode=="slide" then
            camLabel.Text="REC • TRƯỢT"
            camLabel.TextColor3=T.gold
        elseif mov.mode=="sprint" then
            camLabel.Text="REC • CHẠY"
            camLabel.TextColor3=T.accent
        else
            camLabel.Text="REC • 1.0×"
            camLabel.TextColor3=T.dim
        end
        bodycamBadge.Visible=mov.bodycam and badgeFits
        centerDot.Visible=mov.reticle==true
        for _,corner in ipairs(corners) do
            corner[1].Visible=mov.bodycam
            corner[2].Visible=mov.bodycam
        end
        if touchScreen then
            sprint.TextColor3=if mov.sprintHeld then T.accent else T.white
            burst.Text=if mov.sprintHeld then "Trượt" else "Lướt"
            zoomButton.Visible=mov.bodycam
            zoomButton.TextColor3=if zoomed then T.accent else T.white
        end
    end
    return self
end
return FlightHUD
