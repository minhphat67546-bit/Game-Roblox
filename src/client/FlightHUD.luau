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
    local kind=if s.cells<2 then "Outer" elseif s.active and not s.core then "Core" else "Inner"
    for _,v in ipairs(chests) do
        if v.kind==kind and v.lid.Parent and not s.claimed[v.key] and not visited[v.key] then
            local d=(v.lid.Position-position).Magnitude
            if not dist or d<dist then best,dist=v,d end
        end
    end
    return best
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
        box(p,2,2,w-4,h-5,T.deep,13)
        return p,Instance.new("UIScale",p)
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

    local goal,goalScale=panel("Mission",310,89)
    local battery=el(goal,12,11,34,38,nil)
    battery.Rotation=12
    box(battery,11,0,12,5,cyan,2)
    box(battery,3,4,28,33,T.white,6)
    box(battery,6,7,22,27,ink,4)
    local charge={}
    for i=1,2 do
        charge[i]=box(battery,9,34-i*12,16,10,T.slot,2)
    end
    local objective=label(goal,"Objective","Đang kết nối…",52,6,191,27,17,T.white)
    local progress=label(goal,"Cells","",244,6,54,27,17,T.gold,true)
    local bars={}
    for i=1,2 do
        bars[i]=box(goal,52+(i-1)*125,36,120,10,T.slot,5)
    end
    local arrow=box(goal,12,54,32,26,hex("29446A"),8)
    arrow.Visible=false
    local pointer=el(arrow,6,3,20,20,nil)
    pointer.Name="Direction"
    box(pointer,8,3,4,16,T.gold,2)
    box(pointer,4,1,4,12,T.gold,2).Rotation=45
    box(pointer,12,1,4,12,T.gold,2).Rotation=-45
    local hint=label(goal,"NextStep","",52,51,245,31,14,T.gold)
    local alert=label(goal,"Event","",0,94,310,28,14,cyan,true)
    alert.BackgroundColor3=ink
    alert.BackgroundTransparency=.05
    round(alert,10)
    alert.Visible=false

    local guide=box(goal,0,94,310,30,hex("31295E"),10)
    guide.Name="Lumi"
    guide.Visible=false
    local advice=label(guide,"Advice","",38,0,269,30,13,T.white)
    function self:attachGuide(sprite)
        local avatar=sprite(guide,2,3,-2,33)
        if not avatar.Visible then advice.Position=UDim2.fromOffset(12,0) end
    end

    -- Keep a single, reversible choice beside Lumi. A manual Index pin
    -- survives a trip to the counter and takes priority over auto-guidance.
    local choice=round(btn(goal,"",202,94,108,44,T.accent,ink,function()
        if self.canEvac then self.toShip=not self.toShip
        elseif self.radar then self.radar=nil
        elseif self.offer then self.returning=not self.returning
        else self.skipped=not self.skipped end
    end),10)
    choice.Name="RouteChoice"
    choice.Visible=false
    function self:route(s,pin)
        local used=0
        for _,it in ipairs(s.bag) do used+=it.w*it.h end
        self.full=s.bagBlocked or used>=6*(s.packLv+4)
        local firstTrip=s.baseLit==false and s.cells>=2 and (#s.bag>0 or (s.safe and #s.safe>0))
        local cargo=s.jobs and (s.jobs.source~=nil or s.jobs.locked)
        self.canEvac=s.evac and s.evac.closes~=nil and s.evac.phase~="flight" and not s.evac.aboard
        if not self.canEvac then self.toShip=false end
        if cargo and not self.hadJob then self.returning=true end
        self.hadJob=cargo
        self.offer=s.core or self.full or firstTrip or cargo
        if firstTrip and not self.guidedHome and not self.skipped and not pin then
            self.guidedHome=true
            self.returning=true
        end
        if s.core and not self.hadCore then self.returning=true end
        if not self.offer or (self.hadCore and not s.core) then self.returning=false end
        self.hadCore=s.core
        return self.returning and not self.toShip
    end

    local debugPanel=box(root,0,0,284,143,ink,12)
    debugPanel.Visible=false
    debugPanel.ZIndex=5
    local debugButton=round(btn(root,"Studio",0,0,78,34,T.card,T.white,function()
        debugPanel.Visible=not debugPanel.Visible
    end),9)
    debugButton.Visible=false
    for i,entry in ipairs({{"Tua 1 đợt","skip"},{"Thử LC76–79","sample"},{"Thử sự kiện 1 giờ","hour"}}) do
        round(btn(debugPanel,entry[1],8,8+(i-1)*44,268,39,T.card,T.accent,function()
            debugPanel.Visible=false
            callbacks.test(entry[2])
        end),8)
    end

    function self:resize(sz,inset,touch)
        local w,h=sz.X,sz.Y
        root.Position=UDim2.fromOffset(inset.X,inset.Y)
        root.Size=UDim2.fromOffset(w,h)
        local flat=h<450
        local small=w<480 or (w<550 and not flat)
        local pad=if small or flat then 8 else 16
        local g=if small then math.min(1,(w-2*pad)/310)
            elseif flat then math.clamp((w-262)/310,.68,.85) else 1
        local f=if flat or small then .82 else 1
        goalScale.Scale=g
        -- Keep the shortcut tappable after the mission is scaled on landscape.
        choice.Size=UDim2.fromOffset(108,math.ceil(44/g))
        choice.TextSize=math.ceil(14/g)
        purseScale.Scale=f
        local function at(o,x,y) o.Position=UDim2.fromOffset(math.round(x),math.round(y)) end
        at(purse,pad,pad)
        if small then
            local remaining=math.max(1,w-3*pad-206*f)
            risk.Size=UDim2.fromOffset(remaining,36)
            risk.TextWrapped=true
            at(risk,pad*2+206*f,pad)
            at(goal,(w-310*g)/2,pad+42)
        else
            risk.Size=UDim2.fromOffset(206*f,25)
            risk.TextWrapped=false
            at(risk,pad,pad+42*f+4)
            -- CoreGui draws its player list above the mission and its children.
            -- Keep a 200 px lane when possible, leaving the wallet and the
            -- two landscape shortcuts clear even on a narrow screen.
            local left=if flat then 2*148*.78+6 else 206*f
            local gap=math.clamp(w-3*pad-left-310*g,0,200)
            at(goal,w-pad-gap-310*g,pad)
        end
        local compact=flat or small
        local scale=if compact then .78 else math.clamp(math.min(h/780,w/1320),.85,1.08)
        packScale.Scale=scale
        bookScale.Scale=scale
        local row=if small then pad+42+94*g+52 elseif flat then pad+70 else math.max(100,h*.37)
        at(pack,pad,row)
        local sideBySide=flat and not small
        at(book,if sideBySide then pad+148*scale+6 else pad,if sideBySide then row else row+60*scale+8)
        bagText.Text=if touch then "Ba lô" else "Ba lô [B]"
        bagText.TextSize=if touch then 20 else 17
        at(debugButton,(w-78)/2,h-42)
        at(debugPanel,(w-284)/2,h-193)
        self.minActionY=if small then row+35 else pad+94*g+78
    end

    function self:render(s,cfg,now,inside,target,rootPart,touch,pin,canOpen,lumi)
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
        local shield=(s.protectedUntil or 0)-now
        local pos=rootPart and rootPart.Position
        local margin=pos and cfg.field.safeMargin(pos)
        if margin and margin>=0 then
            risk.Text=if margin<=10 then "Qua vạch xanh hết bảo vệ" else "Căn cứ • An toàn"
            risk.TextColor3=T.accent
        elseif inside then
            risk.Text="PvP • Có thể mất máu"
            risk.TextColor3=T.red
        elseif pos and pos.X^2+pos.Z^2<=(cfg.field.radius+32)^2 then
            risk.Text="Qua vạch đỏ có PvP!"
            risk.TextColor3=T.red
        elseif shield>0 then
            risk.Text="Bảo vệ "..clock(shield)
            risk.TextColor3=T.accent
        else
            risk.Text="Ngoài • Có thể rơi đồ"
            risk.TextColor3=T.gold
        end
        local cells=math.min(2,s.cells)
        for i=1,2 do
            local color=if cells>=i or s.core then T.accent else T.slot
            bars[i].BackgroundColor3=color
            charge[i].BackgroundColor3=color
        end
        progress.Text=if s.core then "PIN" else cells.."/2"
        local d=target and rootPart and (target.Position-rootPart.Position).Magnitude
        local near=d and d<=9
        local dist=d and (" · "..math.ceil(d).." stud") or ""
        local open=if not canOpen then "Đi tới mặt trước rương" elseif touch then "Giữ nút Lục tìm" else "Giữ E để mở rương"
        local e=s.evac
        local riding=e and e.aboard
        pack.Visible=not riding
        if riding then
            objective.Text="Đã lên tàu"
            hint.Text=if e.phase=="flight" then "Đang về nhà "..s.unit else "Chờ cất cánh • Giữ nguyên đồ"
            risk.Text="Khoang an toàn"
            risk.TextColor3=T.accent
        elseif self.toShip then
            objective.Text="Bãi sơ tán"
            hint.Text=if near then (if e.phase=="board" then "Giữ nút Lên tàu" else "Đợi mở cửa") else "Đến cửa tàu"..dist
        elseif self.returning or (s.home and s.core) then
            objective.Text=if s.core then "Giao pin về nhà "..s.unit else "Về nhà "..s.unit
            hint.Text=if s.home and s.core then "Mở kho và chọn Gửi + pin"
                elseif s.home and self.hadJob then (if s.jobs.locked then "Mở khóa đồ nhiệm vụ" else "Mở kho → Nhiệm vụ → Nộp")
                elseif s.home and #s.bag==0 and #s.safe>0 then "An toàn → Lấy ra → Gửi"
                elseif s.home then "Mở kho và bấm Gửi" else "Đến quầy kho"..dist
        elseif pin and pin.radar then
            objective.Text="Radar • "..cfg.botNames[s.bot.name]
            hint.Text=if near then open else pin.source..dist
        elseif pin and pin.job then
            objective.Text=pin.job.area
            hint.Text=if s.claimed[pin.chest] or s.jobs.waiting then "Đổi việc hoặc chờ "..clock(s.reset-now)
                elseif near then open else pin.job.item..dist
        elseif pin then
            objective.Text="Đang ghim"
            hint.Text=if pin.chest=="RedDrop" then (s.redArea or (s.active and "Đã có người nhặt" or "Chờ tín hiệu đỏ"))
                else pin.row[1]..dist
        elseif self.skipped then
            objective.Text="Khám phá tự do"
            hint.Text=if s.core then "Đang giữ pin lõi" else "Mở Index để tự ghim"
        elseif cells<2 then
            objective.Text=if cells==0 then "Tìm mảnh pin" else "Còn 1 mảnh pin"
            hint.Text=if near then open elseif d then (if cells==0 then "Đến rương đầu tiên" else "Đến rương có mảnh")..dist
                else "Tìm rương ở vòng ngoài"
        else
            objective.Text=if s.core then "Đang giữ pin lõi" elseif s.active then "Tìm pin lõi" else "Đủ 2 mảnh pin"
            hint.Text=if near then open elseif d then (if s.active and not s.core then "Đến rương lõi" else "Đến phòng máy")..dist
                else "Khám phá phòng máy"
        end
        self.delta=if d and d>1 then target.Position-rootPart.Position else nil
        arrow.Visible=self.delta~=nil
        hint.TextSize=if #hint.Text>36 then 12 else 14
        local event=s.disaster and cfg.field.events[s.disaster]
        local untilReset=(s.reset or now)-now
        local untilCore=(s.coreNext or now+1800)-now
        alert.Visible=false
        alert.TextColor3=cyan
        if e and e.closes then
            local left=e.closes-now
            alert.Text=if e.phase=="flight" then "Đang bay  •  "..clock(left+6)
                elseif e.phase=="board" then "Tàu "..e.count.."/8  •  Đóng "..clock(left)
                else (if e.phase=="charge" then "Nạp pin" elseif e.phase=="gather" then "Tập kết" else "Sơ tán").." • Mở "..clock(left-30)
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
        choice.Visible=not riding and (self.canEvac or self.radar~=nil or self.offer or (not pin and (cells<2 or self.skipped==true)))
        choice.Text=if self.canEvac then (if self.toShip then "Bỏ ghim tàu" else "Đến tàu") elseif self.radar then "Tắt radar" elseif self.offer then (if self.returning then "Tìm tiếp" else "Về nhà "..s.unit)
            elseif self.skipped then "Chỉ đường" else "Bỏ qua"
        local width=if choice.Visible then 196 else 310
        guide.Size=UDim2.fromOffset(width,44)
        advice.Size=UDim2.fromOffset(width-42,44)
        advice.TextWrapped=true
        alert.Size=UDim2.fromOffset(width,44)
        alert.TextWrapped=true
        local tip
        if s.home and s.core then tip="Mở kho và chọn Gửi + pin."
        elseif s.home and self.hadJob then tip=if s.jobs.locked then "Mở khóa món cần nộp." else "Kho → Nhiệm vụ → Nộp."
        elseif s.home and not s.baseLit and #s.bag==0 and s.safe and #s.safe>0 then tip="Chọn đồ ở tab An toàn."
        elseif s.home and s.baseLit and s.jobs and not s.jobs.id and s.jobs.count<8 then tip="Chọn Nhiệm vụ ở quầy kho."
        elseif s.home and self.full then tip="Mở kho để gửi đồ."
        elseif used>=total then tip="Ba lô đầy. Về kho gửi đồ."
        elseif self.full then tip="Còn "..(total-used).." ô. Thử món nhỏ hơn."
        elseif s.core then tip="Gửi pin ở quầy nhà "..s.unit.."."
        elseif inside then tip="Trong lõi có thể bị tấn công."
        elseif not pin and s.bot and s.bot.level==0 and cells==1 then tip="Mở rương ngoài để cứu Lumi."
        elseif not pin and s.bot and s.bot.ready and s.bot.level>0 and s.baseLit then tip="Sửa trạm ở rương ngoài để mở màu."
        elseif not pin and cells==0 then tip="Mỗi rương cho 1 mảnh mỗi đợt."
        elseif not pin and cells==1 then tip="Đổi rương hoặc chờ đợt mới."
        elseif not s.baseLit and #s.bag>0 then tip="Gửi đồ để bật đèn căn cứ!"
        elseif not pin then tip="Đủ 2 mảnh để mở rương phòng máy"
        end
        guide.Visible=lumi and not self.skipped and not alert.Visible and tip~=nil
        if guide.Visible then advice.Text=tip end
    end
    function self:turn(camera)
        if not self.delta or not camera or not root.Visible then return end
        local look=camera.CFrame.LookVector
        local a=math.atan2(self.delta.X,-self.delta.Z)-math.atan2(look.X,-look.Z)
        pointer.Rotation=math.deg(a)
    end
    return self
end
return FlightHUD
