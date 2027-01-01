-- Opt-in screen for #75. Host adapts full snapshots, owns input capture and networking.
local UI={}
local stations={{"shop","Chợ"},{"upgrade","Xưởng"},{"trade","Giao dịch"},{"persistentStorage","Kho"}}
local grades={"Trắng","Xanh lá","Xanh dương","Tím","Vàng","Đỏ"}
local messages={loading="Đang tải dữ liệu…",empty="Rương trống",insufficient="Ba lô không đủ chỗ",
    blocked="Chưa có quyền thao tác",error="Mất kết nối · chờ đồng bộ"}
local alerts={supply="Tiếp tế đã đến",radiation="Phóng xạ bắt đầu",red="Cảnh báo vật phẩm Đỏ",vault="Hầm báo động"}
local function revealed(item)
    return item.revealed==true and grades[item.grade]~=nil and item.name~=nil
end
-- Validate a disclosed point only. Never select an exit for the server.
local opposite={A="C",B="D",C="A",D="B"}
local function destination(s,now)
    if s.extraction and opposite[s.spawn]==s.extraction and s.startsAt
        and now>=s.startsAt+180 and now<s.endsAt then
        return "Tới điểm tàu "..s.extraction
    end
end

-- #74 v2 is read-only. No inventory/permissions are implied by a raid snapshot.
-- live=true only on an actual transition, never on initial sync or reconnect.
function UI.fromV2(raw,live)
    if not raw or raw.schemaVersion~=2 or raw.markerManifestVersion~=2
        or type(raw.serverNow)~="number" or not raw.raidId or type(raw.revision)~="number" then return nil end
    local squad=raw.squad
    local team={}
    for i in (squad and squad.members or {}) do team[i]="Thành viên "..i end
    local s={version="ptpt-preview/2",revision=raw.revision,raidId=raw.raidId,
        phase=raw.phase=="results" and "result" or raw.phase,
        status=if raw.phase=="raid" and not squad then "blocked" else "ready",
        eventId=raw.eventId,serverNow=raw.serverNow,
        startsAt=raw.startedAt,endsAt=raw.startedAt and raw.startedAt+360,
        spawn=squad and squad.id,squad=team,hp="—",stamina="—",capacity="—",
        events={},allowed={},markers={},objective="Thu hồi vật phẩm"}
    if s.phase=="raid" and s.startsAt and squad then
        local function event(kind,offset)
            table.insert(s.events,{id=offset,kind=kind,notify=live==true})
        end
        if raw.supply and raw.supply.status=="triggered" then event("supply",90) end
        if raw.radiation and raw.radiation.status=="started" then event("radiation",150) end
        local e=raw.extraction
        if e and e.announced and type(e.activeMarkerId)=="string"
            and e.activeMarkerId==e.assignedMarkerId and raw.serverNow
            and raw.serverNow>=raw.startedAt+180 and raw.serverNow<s.endsAt then
            local id=e.activeMarkerId:match("^Extraction_([ABCD])$")
            if id and opposite[s.spawn]==id then
                s.extraction=id
                event("extraction",180)
            end
        end
        for key,kind in {redItem="red",vault="vault"} do
            local alert=raw.alerts and raw.alerts[key]
            if alert and alert.status=="active" and alert.eventId then
                table.insert(s.events,{id=alert.eventId,kind=kind,area=alert.areaId,notify=live==true})
            end
        end
    end
    return s
end

function UI.controller(host)
    local c={opened=false}
    local seen,retired={},{}
    local function once(key)
        if seen[key] then return false end
        seen[key]=true
        return true
    end
    function c:remaining()
        local s=self.state
        if not s or s.phase~="raid" then return 0 end
        return math.max(0,math.ceil(s.endsAt-host.clock()))
    end
    function c:clock()
        local t=self:remaining()
        return string.format("%02d:%02d",math.floor(t/60),t%60)
    end
    function c:goal()
        if self:remaining()==0 then return "Chờ kết quả" end
        return destination(self.state,host.clock()) or self.state.objective or "Chờ mục tiêu"
    end
    function c:close()
        self.opened=false
        self.selected=nil
    end
    function c:update(s)
        if not s or s.version~="ptpt-preview/2" or type(s.revision)~="number"
            or (s.phase=="raid" and type(s.endsAt)~="number") then return false end
        local prev=self.state
        if not s.raidId or retired[s.raidId] then return false end
        if prev and prev.raidId==s.raidId then
            if s.revision<=self.revision or (s.serverNow and self.lastTime and s.serverNow<self.lastTime) then return false end
            if s.eventId and seen["event/"..s.eventId] then return false end
        end
        if prev and prev.raidId~=s.raidId then
            retired[prev.raidId]=true
            table.clear(seen)
        end
        if s.phase~="raid" or not s.chest or not prev or prev.raidId~=s.raidId
            or not prev.chest or prev.chest.id~=s.chest.id or self:remaining()==0 then self:close() end
        if s.eventId then seen["event/"..s.eventId]=true end
        self.lastTime=s.serverNow
        self.revision=s.revision
        self.state=s
        self.pending=nil
        self.selected=nil
        local prefix=tostring(s.raidId).."/"
        if s.phase=="raid" and self:remaining()>0 then
            for _,e in s.events or {} do
                local msg=if e.kind=="extraction" then destination(s,host.clock()) else alerts[e.kind]
                if msg and e.id and once(prefix..e.kind.."/"..e.id) and e.notify~=false then
                    host.notice(msg..(e.area and " · "..e.area or ""))
                end
            end
        elseif s.phase=="result" then
            local r=s.receipt
            if r and r.id and r.revision and once(prefix.."receipt/"..r.id.."/"..r.revision) then
                host.receipt(r)
            end
        end
        return true
    end
    function c:open()
        local s=self.state
        if host.blocked() or self:remaining()==0 or not s.chest or not s.bag or not s.spawn
            or not s.allowed or not s.allowed.inspect then return false end
        self.opened=true
        return true
    end
    function c:detail()
        if not self.opened or not self.selected then return nil end
        for _,item in self.state.chest.items do
            if item.id==self.selected and revealed(item) then return item end
        end
    end
    function c:select(id)
        self.selected=nil
        if not self.opened or self:remaining()==0 or host.blocked() then return false end
        self.selected=id
        if self:detail() then return true end
        self.selected=nil
        return false
    end
    function c:can(op)
        local s=self.state
        if not s or self.pending or host.blocked() or s.status~="ready" or not s.allowed or not s.allowed[op] then return false end
        if s.phase=="lobby" then
            for _,station in stations do if station[1]==op then return true end end
            return op=="deploy" or op=="loadout"
        end
        if not self.opened or self:remaining()==0 then return false end
        if op=="sort" then return true end
        if op=="takeAll" then
            for _,item in s.chest.items do if revealed(item) then return true end end
        end
        return (op=="take" or op=="move") and self:detail()~=nil
    end
    function c:act(op,x,y)
        if not self:can(op) then return false end
        local s=self.state
        local item=self:detail()
        if op=="move" and (not x or not y or x<1 or y<1 or x+item.w-1>s.bag.cols or y+item.h-1>s.bag.rows) then return false end
        self.pending=true
        host.intent({op=op,raidId=s.raidId,revision=s.revision,chestId=s.chest and s.chest.id,
            itemId=(op=="take" or op=="move") and item.id or nil,x=x,y=y})
        return true
    end
    return c
end

-- Mount on a dedicated, core-safe Frame. The V4 host supplies existing factories,
-- style, input dispatcher and clock. No services or remotes start on require.
function UI.mount(ui)
    local root,T,style,grid=ui.root,ui.theme,ui.style,ui.grid
    local c=UI.controller(ui)
    local links={}
    local draw,drag,bagPlane,timer,captured,borrowed
    -- Borrow only the current V4 grid, never the persistent vault or its commands.
    local function releaseBag()
        if borrowed then
            borrowed.view.Parent=borrowed.parent
            borrowed=nil
        end
    end
    local function attachBag(view,s)
        local existing=ui.bagGrid(s.revision)
        if not existing or existing.Name~="Grid_bag" then return false end
        borrowed={view=existing,parent=existing.Parent}
        existing.Parent=view
        return true
    end
    -- V4 owns layout, HP, stamina, compass, input and the pack/Index buttons.
    -- Override data slots only during raid. Restore them before returning control.
    local original={}
    local function write(obj,key,value)
        if not original[obj] then original[obj]={} end
        if original[obj][key]==nil then original[obj][key]=obj[key] end
        obj[key]=value
    end
    local function restore()
        for obj,properties in original do
            for key,value in properties do obj[key]=value end
        end
        table.clear(original)
    end
    local function raidContext(s)
        local hud=ui.flight.root
        local goal=hud:FindFirstChild("CellGoal")
        local wallet=hud:FindFirstChild("Wallet")
        timer=goal:FindFirstChild("GoalTitle")
        write(timer,"Text",c:clock())
        write(goal:FindFirstChild("GoalHint"),"Text",c:goal())
        local count=goal:FindFirstChild("Cells") or goal:FindFirstChild("GoalCount")
        write(count,"Text",#s.squad.."/3")
        write(wallet:FindFirstChild("Capacity"),"Text",s.capacity.." ô")
        write(wallet:FindFirstChild("Home"),"Text","Đội "..s.spawn)
        write(wallet:FindFirstChild("Coins"),"Text",s.balance or "—")
        write(hud:FindFirstChild("HomeBlip",true),"Visible",false)
        local point=destination(s,ui.clock()) and s.extraction or nil
        -- Never pass the old map's geometry or a list of candidate exits.
        local ready=ui.raidMap and ui.raidMap(s.markers,point,s)
        write(hud:FindFirstChild("Minimap"),"Visible",ready==true)
        local risk=hud:FindFirstChild("Risk")
        local message=ready and (s.risk or "") or (ui.mapWaiting or "Chờ bản đồ")
        write(risk,"Text",message)
        write(risk,"Visible",message~="")
    end
    local epoch=0
    local function capture(on)
        if captured~=on then
            captured=on
            ui.capture(on)
        end
    end
    local function box(p,x,y,w,h)
        local f=ui.el(p,x,y,w,h,T.deep)
        style.surface(f,"card",12,4)
        return f
    end
    local function label(p,id,s,x,y,w,h,color,size)
        local f=ui.text(p,s,x,y,w,h,size or 15,color or T.white,true)
        f.Name=id
        f.TextWrapped=true
        return f
    end
    local function button(p,id,s,x,y,w,fn,tone)
        local built=epoch
        local b=ui.btn(p,s,x,y,w,46,T.card,T.white,function()
            if built==epoch and fn and not ui.blocked() then fn() end
        end)
        b.Name=id
        b.Active=fn~=nil
        b.Interactable=b.Active
        b.Selectable=b.Active
        style.button(b,fn and (tone or "teal") or "card",10,15,true)
        return b
    end
    local function action(p,op,s,x,y,w)
        button(p,op,s,x,y,w,c:can(op) and function()
            if c:act(op) then draw() end
        end or nil)
    end
    local function plane(p,key,x,y,w,h)
        local data=c.state[key]
        local step=grid.step
        local sc=Instance.new("ScrollingFrame")
        sc.Name=key
        sc.Position=UDim2.fromOffset(x,y)
        sc.Size=UDim2.fromOffset(w,h)
        sc.CanvasSize=UDim2.fromOffset(step*data.cols,step*data.rows)
        sc.BackgroundTransparency=1
        sc.BorderSizePixel=0
        sc.ScrollBarThickness=3
        sc.Parent=p
        if key=="bag" then
            if attachBag(sc,c.state) then
                bagPlane={view=sc,step=step}
            else
                label(sc,"BagPending","Chờ đồng bộ",0,0,w,h)
            end
            return
        end
        for row=1,data.rows do
            for col=1,data.cols do style.slot(ui.el,sc,(col-1)*step,(row-1)*step,step,false) end
        end
        for _,it in data.items do
            local iw,ih=step*it.w-4,step*it.h-4
            local visible=revealed(it)
            local tile=Instance.new("TextButton")
            tile.Name="RaidTile"
            tile.Position=UDim2.fromOffset((it.x-1)*step+2,(it.y-1)*step+2)
            tile.Size=UDim2.fromOffset(iw,ih)
            tile.Text=""
            tile.BorderSizePixel=0
            tile.AutoButtonColor=false
            tile.BackgroundColor3=Color3.fromHex("57586A")
            tile.Parent=sc
            if visible then
                style.tile(ui.el,tile,it,Color3.fromHex(ui.colors[it.grade]),iw,ih)
                if ui.drawItem and it.icon and (iw>=60 or ih>=52) then
                    ui.drawItem(tile,it.icon,it.name,iw,ih-(iw<60 and 30 or 18),it.rotated==true,false)
                end
                local caption=if iw<60 and ih<52 then ih elseif iw<60 then 30 else 18
                label(tile,"Grade",grades[it.grade],0,ih-caption,iw,caption,T.white,12)
                if c.selected==it.id then
                    style.check(tile)
                    local rim=Instance.new("UIStroke",tile)
                    rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                    rim.Color=T.gold
                    rim.Thickness=2
                end
            else
                local scan=it.progress and math.floor(100*math.clamp(it.progress,0,1)).."%"
                label(tile,"Covered",scan or "?",0,0,iw,ih,T.white,14)
            end
            tile.InputBegan:Connect(function(input)
                local kind=input.UserInputType
                if drag or ui.blocked() or (kind~=Enum.UserInputType.Touch and kind~=Enum.UserInputType.MouseButton1) then return end
                if not c:select(it.id) then draw() return end
                if not bagPlane then draw() return end
                drag={input=input,origin=input.Position}
                sc.ScrollingEnabled=false
            end)
            tile.Activated:Connect(function(input)
                if input and input.UserInputType==Enum.UserInputType.Gamepad1 and not ui.blocked() then
                    c:select(it.id)
                    draw()
                end
            end)
        end
    end
    local function chest(s,w,h)
        local width,height=math.min(w-8,810),math.min(h-8,344)
        local panel=box(root,(w-width)/2,(h-height)/2,width,height)
        panel.Active=true
        panel.Name="RaidChest"
        local col=math.floor((width-36)/3)
        local actionY=height-54
        local status=messages[s.status] or (#s.chest.items==0 and "Rương trống") or "Rương"
        label(panel,"ChestTitle",status,8,4,col,46,T.accent)
        label(panel,"BagTitle","Ba lô · "..s.capacity,col+16,4,col,46,T.gold)
        local close=button(panel,"Close","×",width-54,4,46,function() c:close() draw() end,"coral")
        close.Modal=true
        if s.status~="loading" and s.status~="error" and s.status~="blocked" then
            plane(panel,"chest",8,54,col,actionY-60)
            plane(panel,"bag",col+16,54,col,actionY-60)
            local item=c:detail()
            local detail="Chọn món đã soi"
            if item then
                detail=string.format("%s\n%s · %d × %d\n%s\n%s",item.name,grades[item.grade],item.w,item.h,
                    item.value and ("Giá trị · "..item.value) or "Chưa định giá",item.use or "Chưa rõ công dụng")
            end
            label(panel,"ItemDetail",detail,col*2+24,54,col,actionY-60,T.white,15)
        end
        if not bagPlane then return end
        action(panel,"sort","Xếp gọn",8,actionY,col)
        action(panel,"takeAll","Nhặt tất cả",col+16,actionY,col)
        action(panel,"take",c.pending and "Đang chờ…" or "Nhặt",col*2+24,actionY,col)
    end
    draw=function()
        epoch+=1
        drag,bagPlane,timer=nil,nil,nil
        releaseBag()
        restore()
        root:ClearAllChildren()
        local s=c.state
        local sz=root.AbsoluteSize
        local w,h=sz.X,sz.Y
        root.Visible=not ui.blocked()
        if not root.Visible or w<600 or h<250 then
            c:close()
            capture(false)
            return
        end
        if c.opened and (c:remaining()==0 or not s.allowed or not s.allowed.inspect or not s.bag) then c:close() end
        capture(c.opened)
        if ui.stationMode and (ui.lobby or (s and (s.phase=="lobby" or s.phase=="result"))) then return end
        if not s or ((s.status=="loading" or s.status=="error") and not s.chest) then
            c:close()
            capture(false)
            label(root,"Status",s and messages[s.status] or messages.loading,0,10,w,46)
        elseif s.phase=="preparing" or s.phase=="result" or (s.phase=="raid" and not s.spawn) then
            local message=if s.phase=="result" then "Chờ kết quả" elseif s.phase=="preparing" then "Đang chuẩn bị…" else messages.blocked
            label(root,"Status",message,0,10,w,46)
        elseif c.opened then
            chest(s,w,h)
        elseif s.phase=="lobby" then
            local p=box(root,w-388,(h-210)/2,380,210)
            for i,station in stations do
                if s.allowed and s.allowed[station[1]] then
                    action(root,station[1],station[2],8,(h-208)/2+(i-1)*52,132)
                end
            end
            label(p,"Title","Chuẩn bị xuống Trái Đất",8,6,364,40,T.accent,21)
            label(p,"Team",table.concat(s.squad,"  ·  "),8,48,364,28)
            label(p,"Loadout","Ba lô "..s.capacity.." ô   ·   "..(s.insurance or "Chờ bảo hiểm"),8,78,364,30)
            label(p,"Status",messages[s.status] or "4 đội × 3   ·   6 phút",8,108,364,34,T.gold)
            action(p,"loadout","Trang bị",10,150,176)
            action(p,"deploy","Vào trận",194,150,176)
        elseif s.phase=="raid" then
            raidContext(s)
            if s.chest and s.allowed and s.allowed.inspect and c:remaining()>0 then
                button(root,"Inspect","Mở rương",w/2-66,h-62,132,function() if c:open() then draw() end end)
            end
        end
    end
    local function bind(signal,fn)
        table.insert(links,signal:Connect(fn))
    end
    bind(ui.input.InputChanged,function(input)
        if not drag or (input~=drag.input and not (drag.input.UserInputType==Enum.UserInputType.MouseButton1
            and input.UserInputType==Enum.UserInputType.MouseMovement)) then return end
        local pos=input.Position
        if (pos-drag.origin).Magnitude<8 then return end
        if not drag.ghost then
            drag.ghost=label(root,"DragPreview",c:detail().name,0,0,134,44,T.gold)
            drag.ghost.BackgroundTransparency=.1
            drag.ghost.BackgroundColor3=T.deep
            drag.ghost.ZIndex=20
        end
        drag.ghost.Position=UDim2.fromOffset(pos.X-root.AbsolutePosition.X-67,pos.Y-root.AbsolutePosition.Y-50)
    end)
    bind(ui.input.InputEnded,function(input)
        if not drag or input~=drag.input then return end
        local v,step=bagPlane.view,bagPlane.step
        local pos=input.Position
        local dx,dy=pos.X-v.AbsolutePosition.X,pos.Y-v.AbsolutePosition.Y
        if input.UserInputState~=Enum.UserInputState.Cancel and (pos-drag.origin).Magnitude>=8
            and dx>=0 and dy>=0 and dx<v.AbsoluteSize.X and dy<v.AbsoluteSize.Y then
            local b=c.state.bag
            local x,y=grid.cell(dx+v.CanvasPosition.X,dy+v.CanvasPosition.Y,0,0,step*b.cols,step*b.rows,b.cols,b.rows,0)
            if x then c:act("move",x,y) end
        end
        draw()
    end)
    if ui.input.WindowFocusReleased then bind(ui.input.WindowFocusReleased,function() if drag then draw() end end) end
    bind(root:GetPropertyChangedSignal("AbsoluteSize"),draw)
    bind(ui.step,function()
        if root.Visible==ui.blocked() then draw() return end
        if c.opened and c:remaining()==0 then draw() return end
        if timer then
            local value=c:clock()
            if value~=timer.Text then
                if value=="00:00" then draw() else timer.Text=value end
            end
        end
    end)
    draw()
    local handle={}
    function handle:update(s)
        if not c:update(s) then return false end
        releaseBag()
        restore() -- Release last raid HUD fields before the new snapshot takes ownership.
        if ui.accepted then ui.accepted(s) end
        draw()
        return true
    end
    function handle:destroy()
        for _,link in links do link:Disconnect() end
        epoch+=1
        releaseBag()
        restore()
        capture(false)
        root:ClearAllChildren()
    end
    return handle
end
return UI
