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
function FlightHUD.route(s,visited,chests,position,target,nearest,supplyActive)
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
    if kind=="supply" and s.supplyAvailable and supplyActive~=false then return nil,nil,"Tìm kiện tiếp tế" end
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
    local walletSlot
    local function layout()
        fieldVisible=self.root.Visible
        local replace=current~=nil and (compact or walletSlot~=nil) and fieldVisible
        purse.Visible=not replace
        risk.Visible=walletSlot~=nil or not replace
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
        elseif walletSlot then
            x,y,width=walletSlot.x,walletSlot.y,walletSlot.width
        elseif compact then
            x,y,width=pad,27,math.min(385,available-2*pad)
        else
            x,y,width=296,76,math.min(304,available-312)
        end
        width=math.max(1,math.floor(width))
        card.Position=UDim2.fromOffset(offset.X+math.floor(x),offset.Y+y)
        local height=if not fieldVisible then 14 elseif walletSlot then walletSlot.height else 38
        card.Size=UDim2.fromOffset(width,height)
        brief.Size=UDim2.fromOffset(math.max(1,width-10),14)
        local row=math.floor((height-2)/2)
        header.Position=UDim2.fromOffset(12,1)
        item.Position=UDim2.fromOffset(12,1+row)
        header.Size=UDim2.fromOffset(math.max(1,width-20),row)
        item.Size=header.Size
        stripe.Size=UDim2.fromOffset(3,height-10)
    end
    local function resize(sz,inset,hudWidth,margin,tight,slot)
        walletSlot=slot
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
    local trackedArea,hasJournalTarget,returning
    local function updateFocus()
        local manual=not priority and ping
        if trackedArea and not manual and not hasJournalTarget and not returning then
            -- The server publishes a district, never an exact coordinate.
            focus.Visible=false
            readout.Text="Tiếp tế · "..trackedArea
            return
        end
        local dest=manual or goal
        place(focus,dest,true)
        local name=if manual then "Ghim" else title
        readout.Text=if dest and origin then name.." · "..FlightHUD.distance((dest-origin).Magnitude)
            else name or "Toàn đảo"
    end
    function self:setSupplyArea(area)
        if area==trackedArea then return end
        trackedArea=area
        updateFocus()
    end
    function self:clearSupplyHint()
        self:setSupplyArea(nil)
        if title=="Tìm kiện tiếp tế" or (self.supplyIgnored and title=="Chờ kiện") then
            title=if self.supplyIgnored then "Khám phá" else "Chờ kiện"
            updateFocus()
        end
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
        target,nearest,hint=FlightHUD.route(s,self.visited,chests,origin,target,nearest,self.supplyActive)
        hasJournalTarget,returning=target~=nil,s.core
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
        if hint then title=if self.supplyIgnored and hint=="Chờ kiện" then "Khám phá" else hint end
        if target and target.done then title="Đã lấy đủ" end
        for id,entry in pairs(markers) do
            if not seen[id] then entry.dot:Destroy() markers[id]=nil end
        end
        redraw()
    end
    return map,scale,showPing,refreshTimer
end

-- Ptpt's horizontal V4 rule (119 x 44, plus the 2px shadow). Rebuild from
-- the exact SVG + CSS in a9dd03b with scripts/ptpt-toolbar.cjs. No web requests.
local ptptAtlas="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"
local function buttonArt()
    local codec=game:GetService("EncodingService")
    local bytes=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(ptptAtlas)),Enum.CompressionAlgorithm.Zstd)
    local size=Vector2.new(357,414)
    assert(buffer.len(bytes)==size.X*size.Y*4)
    local image=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
    image:WritePixelsBuffer(Vector2.zero,size,bytes)
    return Content.fromObject(image)
end

local function plate(p)
    rim(p,hex("150E2A"))
    p.BackgroundColor3=T.white
    local gradient=Instance.new("UIGradient",p)
    gradient.Rotation=90
    gradient.Color=ColorSequence.new(hex("393663"),hex("211E3F"))
    return p
end

-- Same SVGs as the main sheet, quantized only for allocation failure.
local ptptIcons={
    {{"1c1234","8044c8","b069ff","dbadff","8954d7","ffe997","ffcb4e"},"......................1111...........121121........1111222111.....115444444411....114445544421....122427724211....132117711231....132211112231....151222222151....122466664221....122555555221....151222222151....112222222211.....1111111111..................."},
    {{"1c1234","31c3b7","fff1bb","fc7e56"},"...................111....111.....133411111141...11333344141311..11333344141311..11311344141311..11333344111311..11314344131311..11333344333311..11333344333311..11333344333311..12111444411121..12222211222221..11111122111111........11......................."},
    {{"1c1234","a8d8ff","446eb4","edeaff"},"......................1331.........11122231.......1233222211.1...12222233223331..12223133132221...12213113122231..1233144133231..1223314413321..13222131131221...32223133132221..12322233222221..1111222223221.......12221111........1333.............111......."},
}
local function ptptFallback(parent,slot,el)
    local colors,pixels=table.unpack(ptptIcons[slot])
    local art=el(parent,7,5,32,32,nil)
    art.Name="PtptIcon"
    art.Rotation=-8
    for y=0,15 do
        local x=0
        while x<16 do
            local from=x
            local i=16*y+1
            local id=pixels:sub(i+x,i+x)
            repeat x+=1 until x==16 or pixels:sub(i+x,i+x)~=id
            if id~="." then el(art,2*from,2*y,2*(x-from),2,hex(colors[tonumber(id)])) end
        end
    end
end

local function toolbar(parent,btn,label,el,style,callbacks)
    local ok,atlas=pcall(buttonArt)
    local function launch(name,caption,title,slot,light,dark,activate)
        local b=round(btn(parent,"",0,0,119,44,T.white,T.white,activate),12)
        b.Name=name
        local sc=Instance.new("UIScale",b)
        local text=label(b,caption,title,43,0,73,41,15,T.white)
        text.TextScaled=true
        Instance.new("UITextSizeConstraint",text).MaxTextSize=15
        if ok and atlas then
            -- Only the paint layer is baked. Activated, focus and hit bounds
            -- stay on the real TextButton, including after touch/keyboard swaps.
            b.BackgroundTransparency=1
            b.AutoButtonColor=false
            local face=el(b,0,0,119,46,nil,"ImageLabel")
            face.Name="PtptSkin"
            face.Active=false
            face.Selectable=false
            face.ImageContent=atlas
            face.ImageRectOffset=Vector2.new(0,(slot-1)*138)
            face.ImageRectSize=Vector2.new(357,138)
            -- Preserve the caption text for UI inspection.
            text.TextTransparency=1
            if b.MouseButton1Down then
                b.MouseButton1Down:Connect(function() face.ImageColor3=hex("E1DFF0") end)
                local function up() face.ImageColor3=T.white end
                b.MouseButton1Up:Connect(up)
                b.MouseLeave:Connect(up)
            end
        else
            -- No editable image budget: leave all actions readable and usable.
            rim(b,ink)
            local g=Instance.new("UIGradient",b)
            g.Color=ColorSequence.new(hex(light),hex(dark))
            g.Rotation=90
            ptptFallback(b,slot,el)
            style.letter(text,1.7)
        end
        return b,sc
    end
    local pack,ps=launch("PackButton","PackLabel","Ba lô",1,"DCACFF","8140D1",callbacks.bag)
    local book,bs=launch("IndexButton","IndexLabel","Index",2,"8AFFEA","0582A0",callbacks.index)
    local prefs,os=launch("HudOptions","OptionsLabel","Tùy chọn",3,"99CAFF","3856AF",callbacks.settings)
    return pack,ps,book,bs,prefs,os
end

-- A read-only view of the latest server receipt. Keep it outside the inventory
-- redraw path and share the existing modal/cursor and click owners.
local function tripReceipt(ui,goal,el,label,btn,callbacks)
    local style=callbacks.style
    local layer=el(ui,0,0,0,0,nil)
    layer.Name="TripSummary"
    layer.Size=UDim2.fromScale(1,1)
    layer.Visible=false
    layer.Active=true
    layer.ZIndex=52
    local card=el(layer,0,0,0,0,T.deep)
    card.Name="TripCard"
    card.AnchorPoint=Vector2.new(.5,.5)
    card.Position=UDim2.fromScale(.5,.5)
    style.shell(card,15)
    local title=label(card,"TripStatus","",14,4,0,24,18,cyan)
    label(card,"TripTotalLabel","Thu nhập",14,27,78,23,14,T.dim)
    local total=label(card,"TripEarned","",94,27,0,23,17,T.gold)
    local advice=label(card,"TripAdvice","",12,0,0,23,14,cyan,true)
    advice.TextScaled=true
    Instance.new("UITextSizeConstraint",advice).MaxTextSize=15
    local grid=el(card,10,54,0,0,T.slot)
    round(grid,9)
    style.tray(grid,"indigo")
    local fields={}
    for i,row in ipairs({
        {"Stored","Đã cất"}, {"Sales","Tiền bán"}, {"Remaining","Còn trong ba lô"}, {"Bonus","Thưởng giao"},
        {"Pins","Pin đã giao"}, {"Contracts","Hợp đồng"}, {"Lost","Đã rơi"}, {"Streak","Chuỗi"},
        {"Value","Giá trị đồ cất"}, {"Balance","Số dư"},
    }) do
        local caption=label(grid,"TripLabel"..i,row[2],0,0,0,15,12,T.dim)
        local value=label(grid,"Trip"..row[1],"",0,0,0,18,15,if i==7 then T.red else T.white)
        value.TextScaled=true
        Instance.new("UITextSizeConstraint",value).MaxTextSize=15
        fields[i]={caption,value}
    end
    local receipt={open=false}
    function receipt:close()
        if not self.open then return end
        self.open=false
        layer.Visible=false
        self.modal(false)
    end
    local function finish() receipt:close() end
    local close=round(btn(card,"×",0,5,44,44,T.red,T.white,finish),10)
    close.Name="TripClose"
    style.button(close,"coral",10,25)
    local nextTrip=round(btn(card,"Chuyến tiếp theo",12,0,0,46,T.accent,T.white,finish),11)
    nextTrip.Name="TripNext"
    style.button(nextTrip,"teal",11,18)
    function receipt:resize(size)
        local w=math.min(492,size.X-16)
        local h=math.min(336,size.Y-14)
        card.Size=UDim2.fromOffset(w,h)
        title.Size=UDim2.fromOffset(w-76,24)
        total.Size=UDim2.fromOffset(w-151,23)
        close.Position=UDim2.fromOffset(w-54,5)
        nextTrip.Position=UDim2.fromOffset(12,h-58)
        nextTrip.Size=UDim2.fromOffset(w-24,46)
        advice.Position=UDim2.fromOffset(12,h-83)
        advice.Size=UDim2.fromOffset(w-24,23)
        grid.Size=UDim2.fromOffset(w-20,h-139)
        local column=(w-20)/2
        local step=(h-144)/5
        for i,pair in ipairs(fields) do
            local x,y=8+((i-1)%2)*column,2+math.floor((i-1)/2)*step
            local caption,value=pair[1],pair[2]
            if step>=32 then
                caption.Position=UDim2.fromOffset(x,y+(step-32)/2)
                value.Position=UDim2.fromOffset(x,y+(step-32)/2+14)
                caption.Size=UDim2.fromOffset(column-16,15)
                value.Size=UDim2.fromOffset(column-16,18)
                value.TextXAlignment=Enum.TextXAlignment.Left
            else
                local split=math.floor(column*.49)
                caption.Position=UDim2.fromOffset(x,y)
                value.Position=UDim2.fromOffset(x+split,y)
                caption.Size=UDim2.fromOffset(split-2,step)
                value.Size=UDim2.fromOffset(column-split-16,step)
                value.TextXAlignment=Enum.TextXAlignment.Right
            end
        end
    end
    function receipt:present(manual)
        if self.open or not self.current or (not manual and not self.pending) then return end
        self.pending=false
        self.open=true
        layer.Visible=true
        self.modal(true)
    end
    local review=btn(goal,"",0,0,314,82,nil,T.white,function()
        if goal.Visible and goal.Parent.Visible then receipt:present(true) end
    end)
    review.Name="TripReview"
    review.AutoButtonColor=false
    review.Visible=false
    local unknown="Chưa ghi nhận"
    local function number(n,suffix)
        if type(n)~="number" then return unknown end
        return callbacks.money(n)..(suffix or "")
    end
    local function count(list)
        return if type(list)=="table" then tostring(#list) else unknown
    end
    local titles={success="Chuyến đi thành công",partial="Cất được một phần",full="Kho đã đầy",
        empty="Chưa giao đồ",loss="Đã rơi đồ"}
    -- Historical value at deposit. Never count this towards earned or cash.
    local function storedValue(items)
        if type(items)~="table" then return unknown end
        local sum=0
        for _,item in ipairs(items) do
            if type(item)~="table" or type(item.value)~="number" then return unknown end
            sum+=item.value
        end
        return number(sum," xu")
    end
    function receipt:sync(state)
        local r=state.tripSummary
        if not r then
            self.current=false
            self.pending=false
            review.Visible=false
            self:close()
            return
        end
        if type(r.id)~="number" or type(r.revision)~="number" or r.revision<1 then return end
        if self.id and (r.id<self.id or (r.id==self.id and (not self.current or r.revision<self.revision))) then return end
        -- The wallet and next objective can change without amending a receipt.
        fields[10][2].Text=number(state.cash," xu")
        advice.Text=if state.core then "Mang pin lõi về quầy nhà "..state.unit
            elseif state.cells==1 then "1/2 mảnh pin • Tìm rương ngoài chưa lấy đồ"
            elseif state.cells>=2 then (if state.active and not state.claimed.Core_01
                then "Lõi đang mở • Đến rương lõi" else "Đến phòng máy")
            else "Mở rương ngoài theo bản đồ"
        if r.id==self.id and r.revision==self.revision then return end
        if r.id~=self.id then self.pending=not self.open end
        self.id,self.revision,self.current=r.id,r.revision,true
        review.Visible=true
        title.Text=titles[r.status] or unknown
        title.TextColor3=if r.status=="success" then cyan elseif r.status=="partial" then T.gold else T.red
        total.Text=number(r.earned," xu")
        fields[2][1].Text=if type(r.sold)=="table" then "Tiền bán ("..#r.sold..")" else "Tiền bán"
        fields[6][1].Text=if type(r.contracts)=="number" then "Hợp đồng ("..number(r.contracts)..")" else "Hợp đồng"
        local values={count(r.stored),number(r.sales," xu"),number(r.remaining),number(r.bonus," xu"),
            number(r.pins),number(r.contractCoins," xu"),count(r.lost)..(if r.lostPin then " + pin" else ""),number(r.streak),storedValue(r.stored)}
        for i,value in ipairs(values) do fields[i][2].Text=value end
    end
    return receipt
end

-- Reuse the event slot for the two choices. No automatic pin, sound, or
-- remote call. A preference lasts for one wave, including phase changes.
local function supplyCue(self,alert,btn,style)
    local ranks={upcoming=1,active=2,expired=3}
    local id,phase,deadline,areas,highlightUntil
    local shown,seconds,bright,choice,menuUntil
    local function live()
        return deadline and workspace:GetServerTimeNow()<deadline
    end
    local options,follow,ignore
    local function menu(open)
        options.Visible=shown==true and not open
        follow.Visible=open
        ignore.Visible=open
        alert.TextTransparency=if open then 1 else 0
        if not open then menuUntil=nil end
    end
    options=btn(alert,"",0,0,0,44,nil,T.white,function()
        if not live() or self.root.Visible==false then return end
        menuUntil=workspace:GetServerTimeNow()+5
        menu(true)
    end)
    options.Name="SupplyOptions"
    options.AutoButtonColor=false
    options.Size=UDim2.fromScale(1,1)
    options.Visible=false
    local function clear()
        if shown then
            shown=false
            alert.Visible=false
            alert.Text=""
            alert.BackgroundColor3=ink
        end
        if menuUntil or options.Visible then menu(false) end
        deadline=nil
        highlightUntil=0
        self.supplyActive=false
        self:clearSupplyHint()
    end
    follow=round(btn(alert,"Theo dõi",0,0,0,44,T.card,T.white,function()
        if not live() or not menuUntil or self.root.Visible==false then return end
        choice="follow"
        self:setSupplyArea(areas and areas[1])
        menu(false)
        seconds=nil
    end),9)
    follow.Name="SupplyFollow"
    follow.Size=UDim2.new(.5,-2,0,44)
    style.button(follow,"teal",9,14)
    ignore=round(btn(alert,"Bỏ qua",0,0,0,44,T.card,T.white,function()
        if not live() or not menuUntil or self.root.Visible==false then return end
        choice="ignore"
        self.supplyIgnored=true
        clear()
    end),9)
    ignore.Name="SupplyIgnore"
    ignore.Position=UDim2.new(.5,2,0,0)
    ignore.Size=follow.Size
    style.button(ignore,"blue",9,14)
    menu(false)
    function self:supplySnapshot(e)
        if not e or type(e.id)~="number" or not ranks[e.phase] then
            clear()
            return
        end
        if id and (e.id<id or (e.id==id and ranks[e.phase]<ranks[phase])) then return end
        local now=workspace:GetServerTimeNow()
        if id~=e.id or phase~=e.phase then
            if id~=e.id then
                choice=nil
                self.supplyIgnored=false
                self:clearSupplyHint()
            end
            menu(false)
            id,phase=e.id,e.phase
            highlightUntil=if e.notify==true then now+3 else now
            areas=nil
        end
        if phase=="expired" or choice=="ignore" then clear() return end
        local due=if phase=="upcoming" then e.startsAt else e.endsAt
        if type(due)~="number" or due<=now then clear() return end
        if phase=="active" then
            if type(e.areas)~="table" then clear() return end
            -- Sites only disappear during a wave, even on a same-tick sync.
            local remaining={}
            for _,name in ipairs(e.areas) do
                if type(name)=="string" and name~="" and (not areas or table.find(areas,name)) then
                    table.insert(remaining,name)
                end
            end
            areas=remaining
            if #areas==0 then clear() return end
        end
        self:setSupplyArea(choice=="follow" and areas and areas[1] or nil)
        self.supplyActive=phase=="active"
        deadline=due
        seconds=nil
    end
    return function(now)
        if not deadline then return false end
        now=now or workspace:GetServerTimeNow()
        if now>=deadline then clear() return false end
        if menuUntil and now>=menuUntil then menu(false) end
        local left=math.ceil(deadline-now)
        local flash=now<highlightUntil
        if seconds~=left or bright~=flash or not shown then
            seconds,bright,shown=left,flash,true
            local prefix=if choice=="follow" then "Đang theo dõi" elseif phase=="upcoming" then "Sắp có tiếp tế" else "Tiếp tế"
            alert.Text=prefix..(if phase=="upcoming" then "\n" else "  ")..clock(left).."  ▾"
                ..(if areas then "\n"..table.concat(areas," · ") else "")
            options.Visible=not menuUntil
            alert.TextColor3=if flash then T.gold else cyan
            alert.BackgroundColor3=if flash then T.card else ink
            alert.Visible=true
        end
        return true
    end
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

    local purse=plate(box(root,0,0,180,30,ink,11))
    purse.Name="Wallet"
    local purseScale=Instance.new("UIScale",purse)
    local gold=hex("FFDA73")
    local coin=label(purse,"CoinGlyph","◉",4,0,15,30,13,gold,true)
    local cash=label(purse,"Coins","0 xu",19,0,40,30,13,gold,true)
    local walletSpace=label(purse,"Capacity","0/30 ô",67,0,53,30,13,gold,true)
    local home=label(purse,"Home","",130,0,46,30,13,gold,true)
    for _,entry in {cash,walletSpace,home} do
        entry.TextScaled=true
        Instance.new("UITextSizeConstraint",entry).MaxTextSize=13
    end
    local walletDetails={coin,cash,walletSpace}
    for _,x in {59,121} do table.insert(walletDetails,label(purse,"Separator","·",x,0,8,30,14,gold,true)) end
    local baseLabel=label(purse,"FirstBase","",0,0,180,30,15,cyan,true)
    baseLabel.Visible=false
    local risk=label(root,"Risk","",0,0,206,24,12,T.white,true)
    risk.BackgroundColor3=ink
    risk.BackgroundTransparency=.09
    round(risk,8)
    local pack,packScale,book,bookScale,prefs,prefsScale=toolbar(root,btn,label,el,style,callbacks)
    self.index=book
    local map,mapScale,showPing,refreshTimer=minimap(self,root,box,label,btn)
    local sizeFeed,tickFeed=robberyFeed(self,ui,box,label,showPing,purse,risk)
    local progress=label(purse,"Cells","",130,14,46,15,12,T.gold,true)
    style.letter(progress,1.3)
    local alert=label(root,"Event","",0,0,264,44,13,cyan,true)
    alert.BackgroundColor3=ink
    alert.BackgroundTransparency=.05
    alert.TextWrapped=true
    alert.TextScaled=true
    Instance.new("UITextSizeConstraint",alert).MaxTextSize=14
    local tickSupply=supplyCue(self,alert,btn,style)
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
    local lunaIcon=el(guide,0,0,42,44,nil)
    function self:attachGuide()
        -- Luna is a tutorial radio call sign, not a character or companion.
        local moon=box(lunaIcon,11,4,19,19,violet,10)
        box(moon,6,-2,15,15,T.deep,8)
        box(lunaIcon,28,6,4,4,cyan,2)
        style.letter(label(lunaIcon,"LunaCallsign","LUNA",1,22,40,16,10,violet,true),1)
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

    local staminaBar=el(root,0,0,236,24,nil)
    staminaBar.Name="StaminaBar"
    staminaBar.ZIndex=2 -- above the shared plate parented to Vitals
    local staminaScale=Instance.new("UIScale",staminaBar)
    local meterBack=plate(box(staminaBar,0,0,236,24,ink,9))
    label(meterBack,"Bolt","ϟ",4,0,18,24,15,T.gold,true)
    local staminaTitle=label(staminaBar,"StaminaTitle","Thể lực",16,11,92,30,22,T.white)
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
    self.receipt=tripReceipt(ui,goal,el,label,btn,callbacks)
    local vitals=el(root,0,0,196,54,nil)
    vitals.Name="Vitals"
    -- One plate behind both live meters. The lower half retains the legacy
    -- StaminaBar signal and its right-to-left drain animation.
    plate(box(vitals,0,0,196,106,ink,16))
    local hpScale=Instance.new("UIScale",vitals)
    local hpText=label(vitals,"HealthLabel","♥ Sức khỏe",16,6,164,28,22,T.white)
    local hpFill=box(box(vitals,16,39,164,8,ink,4),0,0,164,8,hex("4CF4D2"),4)
    function self:health(hum)
        if not hum or not hum.MaxHealth or hum.MaxHealth<=0 then return end
        local ratio=math.clamp(hum.Health/hum.MaxHealth,0,1)
        if self.healthRatio==ratio then return end
        self.healthRatio=ratio
        hpFill.Size=UDim2.fromScale(ratio,1)
        hpText.Text=if ratio==1 then "♥ Sức khỏe" else "♥ Sức khỏe "..math.round(ratio*100).."%"
    end
    local function tiles(v4,small,scale)
        local k=if v4 then (if small then 1 else 1.25) else math.max(1,scale*1.23)
        packScale.Scale=k
        bookScale.Scale=k
        prefsScale.Scale=k
        goal.Visible=v4
        prefs.Visible=v4
        vitals.Visible=v4
        progress.Visible=not v4
        progress.Name=if v4 then "WalletCells" else "Cells"
        goalCount.Name=if v4 then "Cells" else "GoalCount"
        meterBack.Visible=not v4
        staminaBar.Size=if v4 then UDim2.fromOffset(196,52) else UDim2.fromOffset(236,24)
        staminaTrack.Position=if v4 then UDim2.fromOffset(16,0) else UDim2.fromOffset(25,7)
        staminaTitle.Visible=v4
        staminaText.Position=if v4 then UDim2.fromOffset(108,11) else UDim2.fromOffset(192,0)
        staminaText.Size=if v4 then UDim2.fromOffset(75,30) else UDim2.fromOffset(40,23)
        staminaText.TextSize=if v4 then 22 else 11
        home.Position=UDim2.fromOffset(130,0)
        home.Size=UDim2.fromOffset(46,if v4 then 30 else 15)
    end
    function self:resize(sz,inset,touch,topInset,bottomInset,topbar)
        self.receipt:resize(sz)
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
        local walletSlot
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
        local shortRail=w>=600 and h>=250 and h<282
        if shortRail and not high then compassW=math.min(compassW,hudWidth-174) end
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
            local x=if small then 5 else 10
            local top=if small then (if tl.Y==0 and h>=318 then 46 else 30) else math.max(30,54-tl.Y)
            local short=shortRail
            local side=if small then 119 else 149
            local step=if short then 48 elseif small then 53 else 66
            local walletY=if short then 1 elseif high then 5 else 28
            local first=walletY+(if short then 28 elseif small then 40 else 50)
            purseScale.Scale=if short then .84 elseif small then 1 else 1.25
            at(purse,x,walletY)
            walletSlot={x=x,y=walletY,width=180*purseScale.Scale,height=first-walletY-2}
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
            goalTitle.TextSize=if small then 21 else 18
            goalHint.TextSize=if small then 20 else 15
            goalCount.TextSize=goalTitle.TextSize
            local goalX=(w-314*g)/2
            at(goal,goalX,if high then 4 else top)
            local infoX=x+side+10
            guideWidth=math.min(264,math.floor(w/2)-infoX-14)
            local infoY=if small then (if high then 61 else top+54) else top+104
            at(guide,infoX,infoY)
            at(alert,infoX,infoY)
            local vx=if small then 110 else x
            local vy=if small then h-70 else h-116
            hpScale.Scale=if small then .55 else .95
            staminaScale.Scale=hpScale.Scale
            at(vitals,vx,vy)
            at(staminaBar,vx,vy+math.ceil(54*hpScale.Scale))
            at(streakBadge,infoX,if small then infoY+106 else 78)
            at(hotbar,w/2-104*f,h-36)
            at(shieldBadge,w/2-52,h-34)
            local nw=if small then math.min(162,w-450) else 386
            self.noticeSize=UDim2.fromOffset(nw,48)
            self.noticePosition=if small then UDim2.fromOffset(127+nw/2,math.min(infoY+75,vy-25))
                else UDim2.fromOffset(w/2,h-66)
            if small then
                self.actionY=math.max(actionY,top+d+60)
                if touch and h<400 then
                    -- Leave the bottom-right corner to the Roblox jump control.
                    self.actionRight=104
                    self.actionY=h-32
                    local limit=w-self.actionRight-actionWidth-8
                    local k=math.min(f,(limit-226)/208)
                    hotbarScale.Scale=k
                    at(hotbar,math.min(w/2-104*k,limit-208*k),h-36)
                end
                at(debugButton,8,h-40)
                debugButton.Size=UDim2.fromOffset(54,30)
            else
                at(debugButton,w-96,h-50)
            end
        end
        sizeFeed(sz,inset,hudWidth,pad,compact,walletSlot)
        guide.Size=UDim2.fromOffset(guideWidth,44)
        -- A one-sided cutout moves the reticle away from the safe midpoint.
        local clearWidth=centerDot.Position.X.Offset-alert.Position.X.Offset-14
        alert.Size=if v4 then UDim2.fromOffset(math.min(guideWidth,math.max(1,clearWidth)),44) else guide.Size
        local narrow=guideWidth<204
        lunaIcon.Visible=not narrow
        local indent=if narrow then 6 else 43
        local buttonW=if narrow then 56 else 66
        at(advice,indent,0)
        advice.Size=UDim2.fromOffset(guideWidth-indent-buttonW-5,44)
        skip.Size=UDim2.fromOffset(buttonW,44)
        at(skip,guideWidth-buttonW,0)
    end

    function self:render(s,cfg,now,inside,pin,luna)
        local used=0
        for _,it in ipairs(s.bag) do used+=it.w*it.h end
        local total=6*(s.packLv+4)
        walletSpace.Text=used.."/"..total..(used>=total and " !" or " ô")
        walletSpace.TextColor3=if used>=total then T.red else gold
        local cells=math.clamp(s.cells or 0,0,2)
        goalTitle.Text=if s.core then "Giao pin lõi" elseif cells==2 then "Đến vùng lõi" else "Tìm mảnh pin"
        goalHint.Text=if s.core then "↑ Về căn cứ của bạn" elseif cells==2 then "↑ Xem lõi trên bản đồ" else "↑ Tìm rương trên bản đồ"
        for i,seg in ipairs(segments) do seg.BackgroundColor3=if cells>=i then cyan else ink end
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
        -- The first minute belongs to a single chest objective. Skip, a
        -- pickup or an existing profile restores the regular V4 immediately.
        self.joinedAt=self.joinedAt or now
        local intro=self.tutorial and s.tripComplete==false and not self.receipt.current
            and now-self.joinedAt<60
        local simpleWallet=intro and goal.Visible and s.cash==0 and used==0
        baseLabel.Visible=simpleWallet
        baseLabel.Text="Căn cứ "..s.unit
        home.Visible=not simpleWallet
        for _,detail in ipairs(walletDetails) do detail.Visible=not simpleWallet end
        compassBar.Visible=not intro
        streakBadge.Visible=hasStreak and not compactHUD and not intro
        if intro then
            goalTitle.Text="Mở rương ngoài"
            goalHint.Text="↑ Theo dấu trên bản đồ"
            advice.Text="Nhặt đồ lấy mảnh pin."
        elseif self.receipt.current then
            goalHint.Text="Xem lại tổng kết"
        else
            advice.Text="Mở rương và nhặt đồ để lấy mảnh pin."
        end
        local event=s.disaster and cfg.field.events[s.disaster]
        local untilReset=(s.reset or now)-now
        local untilCore=(s.coreNext or now+1800)-now
        if tickSupply(now) then
            guide.Visible=false
            return
        end
        alert.Visible=false
        alert.Text=""
        alert.TextColor3=cyan
        if event then
            alert.Text=event.name.."  •  "..clock(untilReset)
            alert.TextColor3=hex(event.color)
            alert.Visible=true
        elseif not intro and (s.active or untilCore<=60 or (pin and pin.chest=="RedDrop")) then
            alert.Text=if s.active then "Lõi đang mở  •  "..clock(untilReset) else "Lõi mở sau  "..clock(untilCore)
            alert.Visible=true
        elseif not intro and untilReset>0 and untilReset<=30 then
            alert.Text=(if s.chests then "Đổi đợt sau  " else "Rương có đồ mới sau  ")..clock(untilReset)
            alert.Visible=true
        end
        guide.Visible=self.tutorial and luna and not self.receipt.current and not alert.Visible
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
        tickSupply()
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
            else hex("8EC6FF")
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
