-- Space Adventure. Local presentation only. The server owns inventory and progress.
local FlightHUD={}
local hex=Color3.fromHex
FlightHUD.theme={
    deep=hex("2D2852"),card=hex("4A437A"),slot=hex("3B3566"),
    accent=hex("59E6F6"),white=hex("F6FCFF"),dim=hex("B6CCE5"),
    red=hex("FF967D"),gold=hex("FFBF55"),
}
local T=FlightHUD.theme
local ink=hex("160F2B")
local cyan=T.accent
local violet=hex("B198FF")
local function rim(f,color)
    local stroke=Instance.new("UIStroke",f)
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    stroke.Color=color or hex("34506D")
    stroke.Thickness=1
    return f
end
local function round(o,n)
    Instance.new("UICorner",o).CornerRadius=UDim.new(0,n)
    return o
end
local function clock(t)
    t=math.max(0,math.ceil(t))
    return string.format("%02d:%02d",math.floor(t/60),t%60)
end

local function empty(s,key)
    local state=key and key:match("^Outer_") and s.chests and s.chests[key]
    if state then return state.depleted==true end
    return s.claimed and s.claimed[key]
end

-- A partly looted chest stays open for more items, but only the first pickup
-- earns a cell. Forget visited chests when the server renews the loot.
function FlightHUD.record(visited,old,s)
    if not old or old.reset~=s.reset then table.clear(visited) end
    if old and old.chests and s.chests then
        for key,state in pairs(s.chests) do
            if key:match("^Outer_") and state.depleted==false and empty(old,key) then visited[key]=nil end
        end
    end
    if old and s.cells>old.cells and s.event=="moved" then
        local key=s.key or old.key
        if key and key:match("^Outer_") then visited[key]=true end
    end
end

function FlightHUD.nearest(s,visited,chests,position)
    local best,dist
    -- The Core window stays open for everyone even after another player
    -- claims the only Core chest. Keep pointing to an accessible room.
    local kind=if s.cells<2 then "Outer" elseif s.active and not s.claimed.Core_01 then "Core" else "Inner"
    for _,v in ipairs(chests) do
        if v.kind==kind and v.lid.Parent and not s.claimed[v.key] and not empty(s,v.key) and not visited[v.key] then
            local d=(v.baseCF.Position-position).Magnitude
            if not dist or d<dist then best,dist=v,d end
        end
    end
    return best
end

-- Keep one minimap destination. A suggestion never changes a Journal pin,
-- chooses a contract, or infers what an unopened chest contains.
function FlightHUD.route(s,visited,chests,position,target,nearest)
    if s.core then return nil,nil end
    if s.tripComplete==nil then return target,nearest end -- older snapshots
    if not s.tripComplete then
        if not nearest and position then nearest=FlightHUD.nearest(s,visited,chests,position) end
        return nil,nearest
    end
    if target and not target.done then
        if target.chest=="RedDrop" and s.redArea then return target,nil end
        for _,v in ipairs(chests) do
            if v.key==target.chest and v.lid.Parent and not empty(s,v.key) and not s.claimed[v.key]
                and (v.kind=="Outer" or (s.cells>=2 and (v.kind~="Core" or s.active))) then
                return target,nil
            end
        end
    end
    local c=s.contract
    local kind=type(c)=="table" and c.selected==true and type(c.progress)=="number"
        and type(c.goal)=="number" and c.progress>=0 and c.progress<c.goal and c.kind
    if kind=="supply" and s.supplyAvailable then return nil,nil,"Tìm kiện tiếp tế" end
    local best,dist
    for _,v in ipairs(chests) do
        local state=s.chests and s.chests[v.key]
        if v.kind~="Outer" or not v.lid.Parent or empty(s,v.key) or s.claimed[v.key] then continue end
        if kind=="open" and state and state.opened then continue end
        local d=if position then (v.baseCF.Position-position).Magnitude else 0
        if not dist or d<dist then best,dist=v,d end
    end
    local label=if not best then "Khám phá" elseif kind=="open" then "Mở rương"
        elseif kind=="grade2" then "Tìm hạng 2+" elseif kind=="supply" then "Chờ kiện" else "Khám phá"
    return nil,best,label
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

-- A separate, non-interactive layer survives inventory redraws. Keep only
-- public event fields. The server assigns increasing ids for this session.
local headlines={jostle="Va chạm",rare="Nhặt đồ hiếm",stolen="Cướp đồ",loss="Rơi đồ"}
local function robberyFeed(self,ui,box,label,showPing,purse,risk)
    local card=rim(box(ui,0,0,264,38,ink,9))
    card.Name="RobberyBanner"
    card.Visible=false
    card.Active=false
    card.ZIndex=49
    local stripe=box(card,4,5,3,28,T.red,2)
    local function line(name,y,color)
        local t=label(card,name,"",12,y,244,17,14,color,true)
        t.TextScaled=true
        t.TextWrapped=false
        Instance.new("UITextSizeConstraint",t).MaxTextSize=14
        return t
    end
    local header=line("RobberyArea",2,T.red)
    local item=line("RobberyItem",19,T.white)
    local brief=line("RobberySummary",0,T.gold)
    brief.Position=UDim2.fromOffset(5,0)
    local queue,lastId={},-1
    local current,shownAt,fieldVisible
    local w,available,pad,compact=320,320,8,true
    local offset=Vector2.zero
    local function layout()
        fieldVisible=self.root.Visible
        local replace=current~=nil and compact and fieldVisible
        purse.Visible=not replace
        risk.Visible=not replace
        header.Visible=fieldVisible
        item.Visible=fieldVisible
        stripe.Visible=fieldVisible
        brief.Visible=not fieldVisible
        local x,y,width
        if not fieldVisible then
            -- The inventory, Index and trade headers have different controls.
            -- Share only the thin top margin, including after rotation.
            width=math.min(376,w-12)
            x,y=(w-width)/2,0
        elseif compact then
            x,y,width=pad,27,math.min(385,available-2*pad)
        else
            x,y,width=296,76,math.min(304,available-312)
        end
        width=math.max(1,math.floor(width))
        card.Position=UDim2.fromOffset(offset.X+math.floor(x),offset.Y+y)
        card.Size=UDim2.fromOffset(width,if fieldVisible then 38 else 14)
        brief.Size=UDim2.fromOffset(math.max(1,width-10),14)
        header.Size=UDim2.fromOffset(math.max(1,width-20),17)
        item.Size=header.Size
    end
    local function resize(sz,inset,hudWidth,margin,tight)
        w,available,pad,compact,offset=sz.X,hudWidth,margin,tight,inset
        layout()
    end
    local function step(now,changed)
        -- Share a burst's remaining lifetime. Never reset a packet's TTL.
        local nextUp
        for i=#queue,1,-1 do
            local event=queue[i]
            if event.expires<=now then
                table.remove(queue,i)
                changed=true
            elseif not event.shown then
                nextUp=event
            end
        end
        if current and current.expires<=now then current=nil end
        local dwell=if #queue>=3 then 1.6 else 2.5
        if nextUp and (not current or now-shownAt>=dwell) then
            current=nextUp
            current.shown=true
            shownAt=now
            changed=true
        end
        if changed then
            if current then
                header.Text=current.heading
                item.Text=current.item
                brief.Text=current.heading.."  •  "..current.item
                header.TextColor3=current.color
                stripe.BackgroundColor3=current.color
            end
            card.Visible=current~=nil
            showPing(current,queue)
            layout()
        elseif fieldVisible~=self.root.Visible then layout() end
    end
    function self:robbery(data)
        if type(data)~="table" then return end
        local title=headlines[data.kind]
        if data.effect~="robbery" or not title or type(data.id)~="number" or data.id<=lastId then return end
        if type(data.at)~="number" or type(data.duration)~="number" then return end
        lastId=data.id
        local now=workspace:GetServerTimeNow()
        local expires=data.at+data.duration
        step(now)
        if not (expires>now) then return end
        if #queue==3 then table.remove(queue,if queue[1]==current then 2 else 1) end
        table.insert(queue,{
            heading=title.."  •  "..(data.area or "Ark City"),
            item=data.item or "", color=if data.kind=="rare" then T.gold else T.red,
            position=if typeof(data.position)=="Vector3" then data.position else nil,
            expires=expires,
        })
        step(now,true)
    end
    return resize,function()
        if #queue>0 then step(workspace:GetServerTimeNow()) end
    end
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
    scale.Scale=1
    rim(map,hex("39718A"))
    local field=box(map,4,4,152,132,hex("10263B"),9)
    -- The rings and ticks are range references, never guessed streets.
    for i=-3,3 do
        box(field,75+i*19,123,2,if i==0 then 6 else 3,hex("427388"))
    end
    for _,size in {62,110} do
        local ring=box(field,76-size/2,66-size/2,size,size,nil,size)
        local edge=Instance.new("UIStroke",ring)
        edge.Color=hex("22506A")
        edge.Thickness=1
    end
    box(field,8,66,136,1,T.slot)
    box(field,76,4,1,124,T.slot)
    label(field,"North","B",3,2,16,18,12,cyan,true)
    local readout=label(map,"MapDistance","",4,136,152,23,16,T.gold,true)
    readout.TextScaled=true
    Instance.new("UITextSizeConstraint",readout).MaxTextSize=16
    -- Reserve a second line inside the same map footprint only while needed.
    local fieldScale=Instance.new("UIScale",field)
    fieldScale.Scale=1
    local timer=label(map,"ChestReset","",1,136,158,23,15,T.accent,true)
    timer.Visible=false
    timer.TextScaled=true
    timer.TextWrapped=false
    Instance.new("UITextSizeConstraint",timer).MaxTextSize=19
    local function point(name,size,color)
        local f=box(field,0,0,size,size,color,2)
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Name=name
        return f
    end
    local signal=point("RobberyPing",16,nil)
    signal.Visible=false
    local pingEdge=Instance.new("UIStroke",signal)
    pingEdge.Thickness=2
    local otherPings={}
    for i=1,2 do
        local dot=point("RobberyEcho"..i,9,T.red)
        dot.Visible=false
        dot.ZIndex=2
        otherPings[i]={dot=dot}
    end
    signal.ZIndex=3
    local marker=label(signal,"AlertMark","!",0,0,16,16,15,T.red,true)
    local cooldown=point("ResetMarker",10,nil)
    cooldown.Visible=false
    cooldown.ZIndex=2
    local outline=Instance.new("UIStroke",cooldown)
    outline.Color=T.accent
    outline.Thickness=1
    local eventPosition,selected,pinned
    local markers,deadlines={},{}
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
    local origin,ping,goal,title,priority
    local function place(f,pos,clamp)
        if not pos or not origin then f.Visible=false return end
        local delta=if zoom then pos-origin else pos
        local factor=if zoom then .64 else .119
        local x,z=delta.X*factor,delta.Z*factor
        local div=math.max(1,math.abs(x)/68,math.abs(z)/58)
        f.Visible=clamp or div==1
        if f.Visible then f.Position=UDim2.fromOffset(76+x/div,66+z/div) end
    end
    local function positionPings()
        place(signal,eventPosition,true)
        for _,entry in ipairs(otherPings) do place(entry.dot,entry.pos,true) end
    end
    local function showPing(event,queue)
        eventPosition=event and event.position
        if event then
            pingEdge.Color=event.color
            marker.TextColor3=event.color
        end
        local i=0
        for _,entry in ipairs(otherPings) do entry.pos=nil end
        for _,other in ipairs(queue) do
            if other~=event then
                i+=1
                otherPings[i].pos=other.position
                otherPings[i].dot.BackgroundColor3=other.color
            end
        end
        positionPings()
    end
    local function refreshTimer(force)
        if not selected then return end
        local seconds=math.max(0,math.ceil(selected.deadline-workspace:GetServerTimeNow()))
        if not force and seconds==selected.seconds then return end
        selected.seconds=seconds
        if scale.Scale<.85 then
            timer.Text=if seconds>0 then "Trống • "..clock(seconds) else "Trống • Chờ"
        else
            timer.Text=if seconds>0 then "Trống • Hồi sau "..clock(seconds) else "Trống • Chờ cập nhật"
        end
    end
    local function selectTimer()
        local best,distance
        for _,entry in pairs(markers) do
            if origin and entry.deadline and (entry.dot.Visible or entry==pinned) then
                local d=(entry.pos-origin).Magnitude
                if entry==pinned then best=entry break end
                if not distance or d<distance then best,distance=entry,d end
            end
        end
        if selected~=best then
            selected=best
            if best then best.seconds=nil end
            timer.Visible=best~=nil
            fieldScale.Scale=if best then .84 else 1
            field.Position=if best then UDim2.fromOffset(16,4) else UDim2.fromOffset(4,4)
            readout.Position=UDim2.fromOffset(4,if best then 113 else 136)
        end
        place(cooldown,best and best.pos,true)
        refreshTimer()
    end
    local function updateFocus()
        local manual=not priority and ping
        local dest=manual or goal
        place(focus,dest,true)
        local name=if manual then "Ghim" else title
        readout.Text=if dest and origin then name.." · "..FlightHUD.distance((dest-origin).Magnitude)
            else name or "Toàn đảo"
    end
    redraw=function()
        for _,entry in pairs(markers) do place(entry.dot,entry.pos,false) end
        place(player,origin,true)
        positionPings()
        selectTimer()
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
    function self:mapState(s,cfg,chests,lockers,target,nearest)
        -- Anchor fallback seconds independently of streamed models. Repeated
        -- map updates and wave resets must not extend a depleted chest's wait.
        if s.chests then
            for id in pairs(deadlines) do
                if not s.chests[id] then deadlines[id]=nil end
            end
            for id,state in pairs(s.chests) do
                if not id:match("^Outer_") or not state.depleted then deadlines[id]=nil
                elseif type(state.resetAt)=="number" then deadlines[id]=state.resetAt
                elseif not deadlines[id] and type(state.remainingSeconds)=="number" then
                    deadlines[id]=workspace:GetServerTimeNow()+state.remainingSeconds
                end
            end
        else table.clear(deadlines) end
        pinned=nil
        local seen={}
        local redDistance=math.huge
        priority=s.core or s.tripComplete==false
        local hint
        target,nearest,hint=FlightHUD.route(s,self.visited,chests,origin,target,nearest)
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
            if empty(s,id) then status,color="empty",T.slot
            elseif v.kind~="Outer" and (s.cells<2 or (v.kind=="Core" and not s.active)) then status,color="locked",hex("8B809F")
            elseif self.visited[id] then status,color="visited",hex("E99550") end
            local dot=mark("Map_"..id,pos,color,if status=="ready" then 6 else 4,0,status)
            dot:SetAttribute("Tier",tier)
            local entry=markers["Map_"..id]
            if target and target.chest==id then pinned=entry end
            local state=v.kind=="Outer" and s.chests and s.chests[id]
            entry.deadline=if state and state.depleted then deadlines[id] else nil
            if key==id and not (target and target.done) then
                goal=pos
                title=if target then "Ghim" elseif v.kind=="Core" then "Lõi" elseif v.kind=="Inner" then "Máy" else "Rương"
            elseif key=="RedDrop" and s.redArea and v.kind=="Outer" and cfg.areas[math.ceil(tonumber(id:sub(-2))/2)]==s.redArea then
                -- The signal identifies a district, not the winning chest.
                -- Only anchor to a real lid, never the midpoint of buildings.
                local distance=if origin then (pos-origin).Magnitude else 0
                if distance<redDistance then
                    redDistance=distance
                    goal,title=pos,"Khu đỏ"
                end
            end
        end
        if hint then title=hint end
        if target and target.done then title="Đã lấy đủ" end
        for id,entry in pairs(markers) do
            if not seen[id] then entry.dot:Destroy() markers[id]=nil end
        end
        redraw()
    end
    return map,scale,showPing,refreshTimer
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
        f.Font=Enum.Font.BuilderSansBold
        return f
    end
    local style=callbacks.style
    local function panel(name,w,h)
        local p=rim(box(root,0,0,w,h,ink,9))
        p.Name=name
        local face=box(p,2,2,w-4,h-5,T.deep,8)
        if name~="CompassBar" then style.tray(face,"blue") end
        return p,Instance.new("UIScale",p),face
    end

    local purse=box(root,0,0,206,42,ink,9)
    purse.Name="Wallet"
    local purseScale=Instance.new("UIScale",purse)
    style.surface(purse,"mission",9,3)
    -- Evacuation ship crest, built locally so it survives missing textures.
    local ship=el(purse,5,5,34,32,nil)
    ship.Name="ArkCrest"
    box(ship,9,4,16,16,violet,8)
    box(ship,12,6,9,4,T.white,2)
    box(ship,4,12,26,12,hex("6360BE"),6)
    box(ship,1,13,32,6,cyan,3)
    box(ship,5,14,24,2,T.white,1)
    for i=0,2 do box(ship,9+7*i,21,3,3,T.gold,2) end
    local purseInset=box(purse,40,14,108,24,hex("482E46"),9)
    purseInset.Name="CoinInset"
    local brand=label(purse,"ArkName","ARK CITY",44,1,100,15,11,cyan)
    style.letter(brand,1.2)
    local coinIcon=style.symbol(purse,"coins",42,15,22)
    local cash=label(purse,"Coins","0 xu",66,14,80,24,16,T.gold)
    style.letter(cash,1.8)
    cash.TextColor3=hex("FFE294")
    cash.TextScaled=true
    Instance.new("UITextSizeConstraint",cash).MaxTextSize=16
    local home=label(purse,"Home","",150,6,50,28,14,cyan,true)
    home.BackgroundColor3=hex("293459")
    home.BackgroundTransparency=0
    round(home,9)
    local risk=label(root,"Risk","",0,0,206,24,12,T.white,true)
    risk.BackgroundColor3=ink
    risk.BackgroundTransparency=.09
    round(risk,8)

    local sockets={}
    local function launch(name,tone,fn)
        local b=round(btn(root,"",0,0,148,60,ink,T.white,fn),10)
        b.Name=name
        style.surface(b,tone,10,5,true)
        local face=el(b,3,1,142,54,nil)
        local socket=box(face,1,1,50,50,ink,18)
        sockets[face]=socket
        socket.Name="IconSocket"
        style.tray(socket,tone)
        return b,face,Instance.new("UIScale",b)
    end
    local pack,bagFace,packScale=launch("PackButton","orchid",callbacks.bag)
    local bagArt=el(bagFace,0,1,52,52,nil)
    local localBag=el(bagArt,1,0,50,50,nil)
    -- Backpack with lift loop, front pocket, straps and clasp.
    box(localBag,16,6,18,10,ink,5)
    box(localBag,20,9,10,7,hex("B7A4FF"),3)
    box(localBag,4,23,42,20,ink,6)
    box(localBag,8,11,34,34,ink,9)
    box(localBag,11,14,28,28,hex("F5F2FF"),7)
    box(localBag,13,25,24,15,hex("60559A"),4)
    box(localBag,14,28,22,11,hex("BCADFF"),3)
    box(localBag,21,21,8,9,ink,2)
    box(localBag,23,23,4,5,T.gold,1)
    style.picture(bagArt,"bag",localBag)
    local bagText=label(bagFace,"PackLabel","Ba lô",48,4,91,25,18,T.white,true)
    bagText.TextScaled=true
    local bagFont=Instance.new("UITextSizeConstraint",bagText)
    self.packLabel=bagText
    local space=label(bagFace,"Capacity","0/30",52,28,83,18,14,T.white,true)
    space.BackgroundColor3=hex("241941")
    space.BackgroundTransparency=.12
    round(space,8)
    local capacityTrack=box(bagFace,55,47,77,4,hex("301546"),2)
    local capacityFill=box(capacityTrack,0,0,0,4,cyan,2)
    capacityFill.Name="HudBagFill"
    local book,bookFace,bookScale=launch("IndexButton","teal",callbacks.index)
    local localBook,word=callbacks.insignia(bookFace,el,text,6,6)
    local bookArt=el(bookFace,0,1,52,52,nil)
    style.picture(bookArt,"book",localBook)
    self.index=book
    style.letter(bagText,1.8)
    word.TextSize=23
    word.Font=Enum.Font.FredokaOne

    local map,mapScale,showPing,refreshTimer=minimap(self,root,box,label,btn)
    local sizeFeed,tickFeed=robberyFeed(self,ui,box,label,showPing,purse,risk)
    local progress=label(purse,"Cells","",150,23,50,17,12,T.gold,true)
    style.letter(progress,1.3)
    home.Size=UDim2.fromOffset(50,19)
    home.Position=UDim2.fromOffset(150,3)
    local alert=label(root,"Event","",0,0,264,44,13,cyan,true)
    alert.BackgroundColor3=ink
    alert.BackgroundTransparency=.05
    alert.TextWrapped=true
    round(alert,10)
    alert.Visible=false
    local guide=box(root,0,0,264,44,T.deep,9)
    style.surface(guide,"mission",9,3)
    guide.Name="Luna"
    guide.Visible=false
    local advice=label(guide,"Advice","Mở rương và nhặt đồ để lấy mảnh pin.",43,0,150,44,13,T.white)
    style.letter(advice,1.2)
    advice.TextWrapped=true
    advice.TextScaled=true
    Instance.new("UITextSizeConstraint",advice).MaxTextSize=15
    local skip=round(btn(guide,"Bỏ qua",198,0,66,44,T.card,cyan,function()
        self.tutorial=false
        guide.Visible=false
    end),10)
    skip.Name="SkipTutorial"
    style.button(skip,"blue",9,14)
    function self:attachGuide()
        -- Luna is a tutorial radio call sign, not a character or companion.
        local moon=box(guide,11,4,19,19,violet,10)
        box(moon,6,-2,15,15,T.deep,8)
        box(guide,28,6,4,4,cyan,2)
        style.letter(label(guide,"LunaCallsign","LUNA",1,22,40,16,10,violet,true),1)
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

    local compassW=280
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
    for i=1,19 do
        local tall=i%5==0
        local mark=box(compassClip,0,0,1,if tall then 4 else 2,hex("5684A0"))
        mark.Position=UDim2.new(i/20,0,0,0)
    end
    local compassMarks={}
    for _,c in ipairs(cardinals) do
        local lbl=label(compassClip,"Dir_"..c[2],c[2],0,1,26,14,11,if c[1]==0 then T.gold else T.dim,true)
        table.insert(compassMarks,{deg=c[1],lbl=lbl})
    end
    -- Keep the home bearing below the letters even when it is due north.
    local homeBlip=box(compassClip,0,15,10,3,T.accent,1)
    homeBlip.Name="HomeBlip"
    homeBlip.Visible=false
    local badgeFits,touchScreen,compactHUD=false,false,false
    local hasStreak=false
    local function moveButton(name,title,callback)
        local b=round(btn(root,title,0,0,54,44,T.card,T.white,callback),8)
        style.button(b,"blue",8,14)
        b.Name=name
        b.TextSize=13
        return b
    end
    local sprint=moveButton("SprintButton","Chạy",callbacks.movement.toggleSprint)
    local burst=moveButton("BurstButton","Lướt",callbacks.movement.burst)
    local zoomButton=moveButton("ZoomButton","Zoom",callbacks.movement.toggleZoom)

    -- V4 uses the ScreenGui safe rectangle. Keep the narrow portrait layout.
    local prefs,prefsFace,prefsScale=launch("HudOptions","blue",callbacks.settings)
    local cog=style.symbol(prefsFace,"gear",16,1,52)
    local prefText=label(prefsFace,"OptionsLabel","Tùy chọn",0,54,86,22,16,T.white,true)
    local goal=box(root,0,0,314,82,ink,12)
    goal.Name="CellGoal"
    style.surface(goal,"mission",12,3)
    local goalCount=label(goal,"GoalCount","",248,6,50,24,18,T.gold,true)
    local goalScale=Instance.new("UIScale",goal)
    box(goal,8,0,298,3,hex("70F4E1"),2)
    local goalTitle=label(goal,"GoalTitle","",14,6,224,24,18,T.white)
    local goalHint=label(goal,"GoalHint","",14,49,286,23,15,cyan)
    local segments={}
    for i=1,2 do
        segments[i]=box(goal,14+(i-1)*145,35,140,8,ink,4)
    end
    local vitals=box(root,0,0,236,44,ink,10)
    vitals.Name="Vitals"
    style.surface(vitals,"mission",10,3)
    local hpScale=Instance.new("UIScale",vitals)
    local hpText=label(vitals,"HealthLabel","♥  Sức khỏe",10,1,216,22,15,T.white)
    local hpFill=box(box(vitals,10,25,216,9,ink,5),0,0,0,9,hex("FA719A"),5)
    function self:health(hum)
        if not hum or not hum.MaxHealth or hum.MaxHealth<=0 then return end
        local ratio=math.clamp(hum.Health/hum.MaxHealth,0,1)
        if self.healthRatio==ratio then return end
        self.healthRatio=ratio
        hpFill.Size=UDim2.fromScale(ratio,1)
        hpText.Text="♥  Sức khỏe   "..math.round(ratio*100).."%"
    end
    local walletSpace=label(purse,"WalletCapacity","",40,1,108,14,12,T.white,true)
    local function tiles(v4,small,scale)
        local k=if small then .5 else 1
        for _,row in {{pack,bagFace,packScale,bagText},{book,bookFace,bookScale,word},{prefs,prefsFace,prefsScale,prefText}} do
            local b,face,sc,caption=table.unpack(row)
            sc.Scale=if v4 then k else scale
            b.Size=if v4 then UDim2.fromOffset(if small then 88 else 92,88) else UDim2.fromOffset(148,60)
            face.Size=if v4 then UDim2.fromOffset(86,80) else UDim2.fromOffset(142,54)
            sockets[face].Position=UDim2.fromOffset(if v4 then 17 else 1,1)
            caption.Visible=not (v4 and small)
            if v4 then
                caption.Position=UDim2.fromOffset(0,54)
                caption.Size=UDim2.fromOffset(86,23)
            elseif b==pack then
                caption.Position=UDim2.fromOffset(48,4)
                caption.Size=UDim2.fromOffset(91,25)
            else
                caption.Position=UDim2.fromOffset(50,2)
                caption.Size=UDim2.fromOffset(91,44)
            end
        end
        bagArt.Position=UDim2.fromOffset(if v4 then 16 else 0,1)
        bookArt.Position=bagArt.Position
        localBook.Position=UDim2.fromOffset(if v4 then 22 else 6,6)
        cog.Position=UDim2.fromOffset(16,1)
        capacityTrack.Position=UDim2.fromOffset(if v4 then 4 else 55,if v4 then 78 else 47)
        space.Name=if v4 then "BagCapacity" else "Capacity"
        space.Visible=not v4
        walletSpace.Name=if v4 then "Capacity" else "WalletCapacity"
        walletSpace.Visible=v4
        brand.Visible=not v4
        if v4 then
            ship.Position=UDim2.fromOffset(5,5)
            purseInset.Position=UDim2.fromOffset(41,7)
            purseInset.Size=UDim2.fromOffset(74,26)
            coinIcon.Position=UDim2.fromOffset(42,9)
            cash.Position=UDim2.fromOffset(64,8)
            cash.Size=UDim2.fromOffset(50,24)
            walletSpace.Position=UDim2.fromOffset(115,6)
            walletSpace.Size=UDim2.fromOffset(49,28)
            walletSpace.TextScaled=true
            home.Position=UDim2.fromOffset(165,6)
            home.Size=UDim2.fromOffset(39,28)
            home.TextScaled=true
        else
            purseInset.Position=UDim2.fromOffset(40,14)
            purseInset.Size=UDim2.fromOffset(108,24)
            coinIcon.Position=UDim2.fromOffset(42,15)
            cash.Position=UDim2.fromOffset(66,14)
            cash.Size=UDim2.fromOffset(80,24)
            home.Position=UDim2.fromOffset(150,3)
            home.Size=UDim2.fromOffset(50,19)
            home.TextScaled=false
        end
        goal.Visible=v4
        prefs.Visible=v4
        vitals.Visible=v4
        progress.Visible=not v4
        progress.Name=if v4 then "WalletCells" else "Cells"
        goalCount.Name=if v4 then "Cells" else "GoalCount"
    end
    function self:resize(sz,inset,touch,topInset,bottomInset,topbar)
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
        sizeFeed(sz,inset,hudWidth,pad,compact)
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
        refreshTimer(true)
        local row=if flat then 68 elseif compact then 118 else math.clamp(h*.32,150,260)
        local mapY=if flat then (if touch then math.max(68,h-size-150) else h-size-60) elseif touch then math.max(row+60*scale+6,h-size-174) elseif w<750 then h-size-140 else h-size-12
        if flat then
            -- Keep the lower left clear for the thumbstick, also after rotation.
            at(map,pad,mapY)
            local buttonY=if touch then row else 114
            at(pack,pad+size+8,buttonY)
            at(book,pad+size+8,buttonY+53)
        else
            at(map,pad,mapY)
            at(pack,pad,row)
            local horizontal=compact or mapY<row+130*scale
            at(book,if horizontal then pad+148*scale+8 else pad,if horizontal then row else row+60*scale+8)
        end
        local stripY=if flat then (if touch then math.max(174,math.min(mapY+8+size,h-98)) else 68) elseif compact then 68 else 98
        at(guide,pad,stripY)
        at(alert,pad,stripY)
        bagFont.MaxTextSize=if touch then 20 else 17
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
        -- GetInsetArea returns coordinates relative to CoreUISafeInsets.
        -- Keep the rim inside the free strip, even after Roblox adds a top button.
        local left=if topbar then math.max(0,math.ceil(topbar.Min.X))+2 else 0
        local rightEdge=if topbar then math.min(w,math.floor(topbar.Max.X))-2 else 0
        local high=topbar and topbar.Height>=26 and rightEdge-left>=160 and topbar.Max.Y<=0
        compassW=if high then math.min(280,rightEdge-left) else math.min(280,hudWidth-2*pad)
        compassBar.Size=UDim2.fromOffset(compassW,22)
        compassFace.Size=UDim2.fromOffset(compassW-4,17)
        compassClip.Size=UDim2.fromOffset(compassW-12,18)
        at(compassCenter,compassW/2-1,1)
        if high then
            at(compassBar,math.clamp((w-compassW)/2,left,rightEdge-compassW),math.ceil(topbar.Min.Y)+2)
        else
            at(compassBar,math.min((w-compassW)/2,hudWidth-pad-compassW),2)
        end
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
        self.actionRight=10
        local right=if split or tight then w-pad else w-16-actionWidth
        local y=if split then actionY+30 elseif tight then actionY+25 else actionY-22
        at(burst,right-54,y)
        at(sprint,right-116,y)
        if tight and w<480 then at(zoomButton,w-pad-54,68)
        elseif tight then at(zoomButton,w-16-actionWidth-54,actionY-22)
        else at(zoomButton,right-178,y) end

        -- 705 x 338 can leave only 609 x 258 after device and core insets.
        local v4=w>=600 and h>=250
        local small=h<500 or w<980
        tiles(v4,small,scale)
        local guideWidth=264
        if v4 then
            local x=if small then 12 else 24
            local top=if small then (if tl.Y==0 and h>=318 then 46 else 30) else math.max(30,54-tl.Y)
            local side=if small then 44 else 92
            local step=if small then 52 else 100
            local first=if small then (if high then 6 else top) else top+50
            local wx=if small then x+side+8 else x
            local k=if small then .68 else 1
            purseScale.Scale=k
            at(purse,wx,if small then first else top)
            at(pack,x,first)
            at(book,x,first+step)
            at(prefs,x,first+step*2)
            local d=if small then (if h>=318 then 100 else 96) else 158
            mapScale.Scale=d/160
            at(map,w-x-d,top)
            local rw=if small then 130 else 168
            risk.Size=UDim2.fromOffset(rw,if small then 28 else 37)
            at(risk,w-x-rw,top+d+5)
            badgeFits=true
            bodycamScale.Scale=.71
            at(bodycamBadge,w-x-104,if small then 3 else top-27)
            local g=if small then .62 else 1
            goalScale.Scale=g
            local goalX=(w-314*g)/2
            if small then goalX=math.max(goalX,wx+146) end
            at(goal,goalX,if high then 4 else top)
            -- Keep the tutorial and event banner out of the aiming lane.
            local infoX=x+side+10
            guideWidth=math.min(264,math.floor(w/2)-infoX-24)
            local infoY=if small then first+80 else top+104
            at(guide,infoX,infoY)
            at(alert,infoX,infoY)
            local vx=if small then wx else x
            local vy=if small then first+32 else h-100
            hpScale.Scale=if small then .60 else .92
            staminaScale.Scale=hpScale.Scale
            at(vitals,vx,vy)
            at(staminaBar,vx,vy+math.ceil(44*hpScale.Scale)+2)
            at(streakBadge,if small then wx else x+104,if small then 114 else 105)
            at(hotbar,w/2-104*f,h-36)
            at(shieldBadge,w/2-52,h-34)
            local nw=if small then 162 else 386
            self.noticeSize=UDim2.fromOffset(nw,48)
            self.noticePosition=UDim2.fromOffset(if small then 92+nw/2 else w/2,h-66)
            if small then
                self.actionY=math.max(actionY,top+d+60)
                if touch and h<400 then
                    -- Leave the bottom-right corner to the Roblox jump control.
                    self.actionRight=104
                    self.actionY=h-32
                    local limit=w-self.actionRight-actionWidth-8
                    at(hotbar,math.min(w/2-104*f,limit-208*f),h-36)
                end
                at(debugButton,8,h-40)
                debugButton.Size=UDim2.fromOffset(54,30)
            else
                at(debugButton,w-96,h-50)
            end
        end
        guide.Size=UDim2.fromOffset(guideWidth,44)
        alert.Size=guide.Size
        advice.Size=UDim2.fromOffset(guideWidth-114,44)
        at(skip,guideWidth-66,0)
    end

    function self:render(s,cfg,now,inside,pin,luna)
        local used=0
        for _,it in ipairs(s.bag) do used+=it.w*it.h end
        local total=6*(s.packLv+4)
        space.Text=used.."/"..total..(used>=total and " !" or " ô")
        walletSpace.Text=space.Text
        local cells=math.clamp(s.cells or 0,0,2)
        goalTitle.Text=if s.core then "Giao pin lõi" elseif cells==2 then "Đến vùng lõi" else "Tìm mảnh pin"
        goalHint.Text=if s.core then "↑ Về căn cứ của bạn" elseif cells==2 then "↑ Theo dõi vùng lõi trên bản đồ" else "↑ Tìm rương trên bản đồ"
        for i,seg in ipairs(segments) do seg.BackgroundColor3=if cells>=i then cyan else ink end
        space.TextColor3=used>=total and T.gold or T.white
        capacityFill.Size=UDim2.fromScale(math.clamp(used/total,0,1),1)
        capacityFill.BackgroundColor3=if used>=total then T.gold else hex("87FFDF")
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
            hotSlots[i].btn.Interactable=counts[i]>0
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
        goalCount.Text=progress.Text
        self.tutorial=FlightHUD.tutorialActive(self.tutorial,s)
        local event=s.disaster and cfg.field.events[s.disaster]
        local untilReset=(s.reset or now)-now
        local untilCore=(s.coreNext or now+1800)-now
        alert.Visible=false
        alert.TextColor3=cyan
        if event then
            alert.Text=event.name.."  •  Tiếp tế "..clock(untilReset)
            alert.TextColor3=hex(event.color)
            alert.Visible=true
        elseif s.active or untilCore<=60 or (pin and pin.chest=="RedDrop") then
            alert.Text=if s.active then "Lõi đang mở  •  "..clock(untilReset) else "Lõi mở sau  "..clock(untilCore)
            alert.Visible=true
        elseif untilReset>0 and untilReset<=30 then
            alert.Text=(if s.chests then "Đổi đợt sau  " else "Rương có đồ mới sau  ")..clock(untilReset)
            alert.Visible=true
        end
        guide.Visible=self.tutorial and luna and not alert.Visible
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
        local home=markers and markers.home
        homeBlip.Visible=home~=nil and rootPart~=nil
        if homeBlip.Visible then
            local delta=home-rootPart.Position
            local bearing=math.deg(math.atan2(delta.X,-delta.Z))
            local offset=math.clamp(wrapDeg(bearing-yaw)*pxPerDeg,5-half,half-5)
            homeBlip.Position=UDim2.fromOffset(math.round(half+offset-5),15)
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
        tickFeed()
        refreshTimer()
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
        bodycamBadge.Visible=badgeFits and (mov.bodycam or goal.Visible)
        if goal.Visible and not mov.bodycam then
            camLabel.Text="BODYCAM OFF"
            camLabel.TextColor3=T.dim
        end
        recDot.BackgroundColor3=if mov.bodycam then T.red else T.dim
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
