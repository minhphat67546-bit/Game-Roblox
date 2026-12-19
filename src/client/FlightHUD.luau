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

function FlightHUD.nearest(s,visited,chests,position,field)
    local best,dist
    local kind=if s.cells<2 then "Outer" elseif s.active then "Core" else "Inner"
    for _,v in ipairs(chests) do
        if v.kind==kind and v.lid.Parent and not s.claimed[v.key] and not visited[v.key] then
            local d=(v.lid.Position-position).Magnitude
            -- The server retains the first area across chest renewals.
            if s.cells==1 and s.firstZone and field.zone(v.key)==s.firstZone then continue end
            if not dist or d<dist then best,dist=v,d end
        end
    end
    return best
end

-- Keep guidance available even when a distant station has streamed out.
local function point(angle,radius,x)
    return Vector3.new(radius*math.sin(angle)+x*math.cos(angle),3,
        -radius*math.cos(angle)+x*math.sin(angle))
end
local arc,offset=math.pi/4,math.rad(9.65)
function FlightHUD.route(s,pos,mode)
    local route=s.circuit.route
    local radius=math.sqrt(pos.X^2+pos.Z^2)
    local bearing=math.atan2(pos.X,-pos.Z)
    local dock=math.round(bearing/arc)
    local home=string.byte(s.unit)-65
    local bridge=math.round((bearing-offset)/arc)
    local angle=bridge*arc+offset
    local onDock=radius>251 and radius<355 and math.abs(bearing-dock*arc)<math.rad(8)
    local inbound=mode=="gym" or mode=="home" or #route==2
    local function guide(name,position)
        return {Position=position,title=name}
    end
    if mode=="relay" and s.circuit.installed then
        local console=point((route[2]-1)*arc+offset,516,0)
        if (pos-console).Magnitude<=14 then return guide("Bật nguồn tại đây",console) end
    end
    if inbound then
        if radius>255 and not onDock then
            local homeAngle=home*arc+offset
            local gap=math.abs(math.atan2(math.sin(bearing-homeAngle),math.cos(bearing-homeAngle)))
            if radius>458 and gap>.011 and gap<arc+.05 then
                return guide("Cầu nhà "..s.unit,point(homeAngle,504,0))
            end
            if radius>445 and math.abs(bearing-angle)>.011 then
                return guide("Rẽ vào cầu",point(angle,510,0))
            end
            return guide("Qua cầu về đảo",point(angle,248,0))
        end
        if onDock and dock%8~=home then return guide("Ra đảo",point(dock*arc,223,0)) end
        if not onDock and (pos-point(home*arc,248,0)).Magnitude>7 then
            return guide("Lối về nhà "..s.unit,point(home*arc,248,0))
        end
        if mode=="gym" and radius<290 then
            return guide("Vào căn cứ",point(home*arc,298,0))
        end
        if mode=="gym" then return guide("Máy chạy "..s.unit,point(home*arc,302,-16)) end
        return guide("Mở kho "..s.unit,point(home*arc,327,0))
    end
    if onDock then return guide("Ra đảo",point(dock*arc,242,0)) end
    if radius<=255 and (pos-point(angle,248,0)).Magnitude>6 then
        return guide("Đầu cầu "..(bridge%8+1),point(angle,248,0))
    end
    local id=bridge%8+1
    if route[1]==id and radius>448 then
        -- Prefer an unstamped neighbour, with a stable direction at the midpoint.
        local nextId=id%8+1
        local prevId=(id-2)%8+1
        if bit32.btest(s.circuit.stamps,bit32.lshift(1,nextId-1))
            and not bit32.btest(s.circuit.stamps,bit32.lshift(1,prevId-1)) then
            id=prevId
        else
            id=nextId
        end
        angle=(id-1)*arc+offset
    end
    return guide("Quét trạm "..id,point(angle,516,0))
end

local function available(s,mode)
    if mode=="job" then return s.jobs and s.jobs.id end
    if mode=="launch" then return s.expedition and s.expedition.unlocked end
    if mode=="ship" then return s.evac and s.evac.phase~="idle" end
    return true
end
function FlightHUD:mission(s,pinned,now)
    if s.expedition and s.expedition.id then return "planet" end
    if s.evac and s.evac.aboard then return "ship" end
    local c=s.circuit
    if not c then return "loot" end
    if c.started then return "gym" end
    if s.core or pinned then return "loot" end
    if self.choice and available(s,self.choice) then return self.choice end
    self.choice=nil
    if available(s,"job") then return "job" end
    if #s.bag>0 and (s.bagBlocked or (s.baseLit==false and s.cells>=2 and #c.route==0)) then return "home" end
    if available(s,"ship") and s.evac.phase~="flight" then return "ship" end
    if available(s,"launch") and s.home and not s.expedition.awards["1"] then return "launch" end
    if #c.route==2 then return "relay" end
    if #c.route>0 then return "relay" end
    if s.cells>=2 and not s.active then
        if c.ready<=now then return "relay" end
        if c.xp<c.limit then return "gym" end
    end
    return "loot"
end

function FlightHUD.new(ui,el,text,btn,callbacks)
    local self=setmetatable({visited={}},{__index=FlightHUD})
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
    local modes={"loot","relay","gym","home","job","ship","launch"}
    local labels={loot="Pin",relay="Trạm",gym="Tập",home="Nhà",job="Việc",ship="Tàu",launch="Cổng"}
    local choose=round(btn(goal,"",222,2,82,32,T.slot,cyan,function()
        self.choice=self.nextMode
    end),9)
    choose.Name="ChangeMission"
    choose.TextSize=14
    choose.Visible=false
    local track=box(goal,52,36,245,10,T.slot,5)
    local fill=box(track,0,0,0,10,T.accent,5)
    track.Visible=false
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
    local smallScreen,touchScreen=false,false
    local function moveButton(name,title,callback)
        local b=round(btn(root,title,0,0,54,44,T.card,T.white,callback),12)
        b.Name=name
        b.TextSize=13
        return b
    end
    local sprint=moveButton("SprintButton","Chạy",callbacks.movement.toggleSprint)
    local burst=moveButton("BurstButton","Lướt",callbacks.movement.burst)
    local zoomButton=moveButton("ZoomButton","Zoom",callbacks.movement.toggleZoom)

    function self:resize(sz,inset,touch)
        local w,h=sz.X,sz.Y
        root.Position=UDim2.fromOffset(inset.X,inset.Y)
        root.Size=UDim2.fromOffset(w,h)
        -- Keep the mission and its hint strip clear of Roblox's player list.
        -- Tab can collapse it without changing the safe insets. Keep the HUD stable.
        local listWidth=if w>=760 or (not touch and w>=480) then 200 else 0
        local hudWidth=w-listWidth
        local flat=h<450 or (listWidth>0 and w<760)
        local small=w<480 or (w<550 and not flat) or (listWidth>0 and w<640)
        local pad=if small or flat then 8 else 16
        local g=if small then math.min(1,(hudWidth-2*pad)/310)
            elseif flat then math.clamp((w-262)/310,.68,.85) else 1
        local f=if flat or small then .82 else 1
        if not small then
            g=math.min(g,(hudWidth-3*pad-206*f)/310)
        end
        goalScale.Scale=g
        purseScale.Scale=f
        local function at(o,x,y) o.Position=UDim2.fromOffset(math.round(x),math.round(y)) end
        at(purse,pad,pad)
        if small then
            local remaining=math.max(1,hudWidth-3*pad-206*f)
            risk.Size=UDim2.fromOffset(remaining,36)
            risk.TextWrapped=true
            at(risk,pad*2+206*f,pad)
            at(goal,(hudWidth-310*g)/2,pad+42)
        else
            risk.Size=UDim2.fromOffset(206*f,25)
            risk.TextWrapped=false
            at(risk,pad,pad+42*f+4)
            at(goal,hudWidth-pad-310*g,pad)
        end
        local compact=flat or small
        local scale=if compact then .78 else math.clamp(math.min(h/780,w/1320),.85,1.08)
        packScale.Scale=scale
        bookScale.Scale=scale
        local row=if small then pad+42+126*g
            elseif flat and listWidth>0 then pad+126*g
            elseif flat then pad+70 else math.max(100,h*.37)
        at(pack,pad,row)
        local sideBySide=flat and not small
        at(book,if sideBySide then pad+148*scale+6 else pad,if sideBySide then row else row+60*scale+8)
        bagText.Text=if touch then "Ba lô" else "Ba lô [B]"
        bagText.TextSize=if touch then 20 else 17
        smallScreen=small
        staminaScale.Scale=f
        bodycamScale.Scale=f
        local stamW,stamH=236*f,24*f
        local stamY=h-stamH-(if compact then 6 else 12)
        at(staminaBar,(w-stamW)/2,stamY)
        at(debugButton,(w-78)/2,stamY-38)
        at(debugPanel,(w-284)/2,stamY-189)
        local leftEdge=pad+206*f
        local rightEdge=hudWidth-pad-310*g
        local badgeW=146*f
        local showBadge=not small and (rightEdge-leftEdge)>=(badgeW+12)
        smallScreen=not showBadge
        bodycamBadge.Visible=showBadge and callbacks.movement.getState().bodycam
        if showBadge then
            at(bodycamBadge,leftEdge+(rightEdge-leftEdge-badgeW)/2,pad)
        end
        local m=if compact then 4 else 7
        at(corners[1][1],m,m) at(corners[1][2],m,m)
        at(corners[2][1],w-m-18,m) at(corners[2][2],w-m-2,m)
        at(corners[3][1],m,h-m-2) at(corners[3][2],m,h-m-18)
        at(corners[4][1],w-m-18,h-m-2) at(corners[4][2],w-m-2,h-m-18)
        self.minActionY=if small then row+35 elseif touch then 152 else 142
        touchScreen=touch
        sprint.Visible=touch
        burst.Visible=touch
        zoomButton.Visible=touch and callbacks.movement.getState().bodycam
        local actionWidth=145*math.clamp(w/800,.87,1)
        local actionY=math.max(self.minActionY,h*.53)
        local right=if small then w-pad else w-16-actionWidth
        local y=if small then math.max(row+110,actionY+33) else actionY-22
        at(burst,right-54,y)
        at(sprint,right-113,y)
        at(zoomButton,right-172,y)
    end

    -- Keep the time-to-impact and danger readout in sync with the player's
    -- current position, including overlapping marks in a multiplayer wave.
    local phaseBar=box(goal,52,47,245,3,T.slot,2)
    phaseBar.Name="GuardianTimer"
    local phaseFill=box(phaseBar,0,0,245,3,T.gold,2)
    phaseBar.Visible=false
    function self:guardian(x,pos,t,field)
        if x.phase~="warn" and x.phase~="open" then return end
        local warning=x.phase=="warn"
        local danger=warning and field.inImpact(pos,x.marks)
        local left=math.max(0,x.untilTime-t)
        local fraction=math.clamp(left/(if warning then field.windup else field.exposure),0,1)
        phaseFill.Size=UDim2.fromOffset(math.round(245*fraction),3)
        phaseFill.BackgroundColor3=if danger then T.red elseif warning then T.gold else T.accent
        local ticks=string.format("%.1fs",left)
        if warning then
            objective.Text=(if danger then "Né ngay!  " else "Đã ra ngoài  ")..ticks
            risk.Text=if danger then "Vùng đỏ • "..(if x.shield then "Có khiên" elseif x.cooled then "10 HP" else "30 HP") else "Ngoài vùng đỏ"
            risk.TextColor3=if danger then T.red else T.accent
        else
            objective.Text=if x.spent then "Đã đánh • "..ticks else "Lõi xanh • "..ticks
            risk.Text="Mặt Trăng • PvE"
            risk.TextColor3=cyan
        end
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
        if inside then
            risk.Text="PvP • Có thể mất máu"
            risk.TextColor3=T.red
        elseif rootPart and cfg.field.safeMargin(rootPart.Position)>=0 then
            risk.Text="Căn cứ • An toàn"
            risk.TextColor3=T.accent
        elseif shield>0 then
            risk.Text="Bảo vệ "..clock(shield)
            risk.TextColor3=T.accent
        else
            risk.Text="Ngoài • Có thể rơi đồ"
            risk.TextColor3=T.gold
        end
        local c=s.circuit
        local mode=self:mission(s,pin,now)
        self.mode=mode
        choose.Visible=mode~="planet" and not (s.evac and s.evac.aboard) and c~=nil and not s.core and not pin and not c.started
        progress.Visible=not choose.Visible
        objective.Size=UDim2.fromOffset(choose.Visible and 167 or 191,27)
        objective.TextSize=choose.Visible and 15 or 17
        local current=table.find(modes,mode) or 0
        for step=1,#modes do
            local nextMode=modes[(current+step-1)%#modes+1]
            if available(s,nextMode) then
                self.nextMode=nextMode
                choose.Text=labels[nextMode].." ›"
                break
            end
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
        track.Visible=mode=="gym"
        fill.BackgroundColor3=T.accent
        phaseBar.Visible=false
        for _,bar in ipairs(bars) do bar.Visible=not track.Visible and mode~="planet" and mode~="ship" end
        local detail
        if mode=="planet" then
            local x=s.expedition
            local left=clock((x.untilTime or now)-now)
            risk.Text=x.name.." • PvE"
            risk.TextColor3=cyan
            objective.Text=x.verb or "Về căn cứ"
            hint.Text=x.name..dist
            progress.Text=x.count.."/3"
            detail="Cổng về căn cứ luôn mở."
            if x.id==1 then
                if x.phase=="warn" or x.phase=="open" then
                    progress.Text=x.hp.."/"..x.total
                    track.Visible=true
                    phaseBar.Visible=true
                    fill.Size=UDim2.fromOffset(math.round(245*x.hp/x.total),10)
                    fill.BackgroundColor3=if x.phase=="warn" then T.red else cyan
                    hint.Text=if x.spent and x.phase=="open" then "Chuẩn bị né đợt tiếp theo" else x.verb..dist
                    if x.phase=="warn" then
                        detail=if x.cooled then "Đã làm mát • Giảm 30 → 10 HP" else "Tránh mọi vòng đỏ • Trụ giảm sát thương"
                    else
                        detail=if x.spent then "Mỗi người một đòn mỗi đợt" else "Hướng về lõi rồi đánh hoặc giữ E gần lõi"
                    end
                    if rootPart then self:guardian(x,rootPart.Position,now,cfg.field) end
                elseif x.phase=="rest" and not x.awards["1"] then
                    objective.Text="Vệ binh • "..left
                    hint.Text="Chờ khởi động lại"
                elseif not x.awards["1"] then detail="Bật cả ba trụ để gọi Vệ binh." end
            elseif x.id==2 and x.untilTime then
                detail="Bão sau "..left.." • Nấp cách trụ ≤12 stud"
            elseif x.id==3 and not x.awards["3"] then
                detail="Trụ 2 → 1 → 3  •  "..(x.untilTime and left or "45 giây")
            end
        elseif mode=="launch" then
            objective.Text="Lên Mặt Trăng"
            hint.Text="Cổng "..s.unit..dist
            detail="Qua cổng cạnh máy chạy để lên đường."
        elseif mode=="ship" then
            local e=s.evac
            local left=(e.closes or now)-now
            objective.Text=if e.aboard then "Đã lên tàu" elseif e.phase=="flight" then "Tàu đã bay" else "Tàu sơ tán"
            progress.Text=e.count.."/8"
            hint.Text=if e.phase=="flight" then "Đang về căn cứ" elseif e.aboard then "Cất cánh sau "..clock(left)
                elseif e.phase=="board" then "Lên tàu • "..clock(left)..dist else "Mở cửa sau "..clock(left-30)..dist
            detail=e.energy.." pin chung • "..e.count.."/8 người"
        elseif mode=="job" then
            local j=s.jobs
            local def=cfg.jobs[j.id]
            objective.Text="Việc • "..def.area
            if j.source or j.locked then
                hint.Text=if s.home then "Kho → Nhiệm vụ" else "Về kho "..s.unit..dist
                detail=(j.locked and "Mở khóa " or "Nộp ")..def.item.." • +"..def.reward.." xu"
            elseif j.waiting or s.claimed[def.chest] then
                hint.Text="Rương mới sau "..clock((s.reset or now)-now)
                detail="Về kho đổi việc hoặc tập máy chạy."
            else
                hint.Text=def.source..dist
                detail="Tìm "..def.item.." • +"..def.reward.." xu"
            end
        elseif mode=="gym" then
            local f=cfg.field
            local elapsed=if c.started then math.clamp(math.floor(now-c.started),0,f.session) else 0
            local xp=if c.started then math.min(f.maxFitness,c.initial+elapsed) else c.xp
            local lv,speed,cap,goalXP=f.fitness(xp)
            local need=goalXP and goalXP-xp
            objective.Text="Thể lực "..lv.."/10"
            progress.Text=(f.session-elapsed).."s"
            hint.Text=if c.started then (need and ("Còn "..need.." XP • Dùng máy để dừng") or "Đã đạt tối đa")
                else (target and target.title or "Máy chạy")..dist
            detail=string.format("%.1f stud/s • %d thể lực",speed,cap)
            if need and not c.started then detail="Còn "..need.." XP • "..cap.." thể lực" end
            local mark=f.thresholds[lv+1]
            local fraction=if need then (xp-mark)/(goalXP-mark) else 1
            fill.Size=UDim2.fromOffset(math.round(245*fraction),10)
        elseif mode=="home" then
            objective.Text=if s.baseLit then "Về kho "..s.unit else "Bật đèn nhà "..s.unit
            hint.Text=if s.home then "Mở kho và gửi đồ" else (target and target.title or "Về kho")..dist
            detail=if s.bagBlocked then "Có món chưa vừa • Gửi đồ để lấy chỗ" elseif s.baseLit then "Cất đồ ở kho hoặc bán tại quầy." else "Gửi lần đầu để bật đèn căn cứ."
        elseif mode=="relay" then
            local count=#c.route
            local remaining=c.ready-now
            objective.Text=if remaining>0 then "Trạm • "..clock(remaining) else "Tín hiệu "..count.."/2"
            hint.Text=if remaining>0 then "Chọn Tập để về máy chạy" else (target and target.title or "Tìm trạm")..dist
            local earned=cfg.field.relayXP
            for _,id in ipairs(c.route) do
                if not bit32.btest(c.stamps,bit32.lshift(1,id-1)) then earned+=cfg.field.stampXP end
            end
            detail=string.format("%d/8 dấu • Về kho +%d xu +%d XP",cfg.field.stampCount(c.stamps),cfg.field.relayPay,
                math.min(earned,c.limit-c.xp))
            if c.installed then
                detail="Sửa nguồn • Tối đa +10 XP mỗi người"
            elseif count==1 and now>=(c.repairReady or 0) then
                detail="Mang cầu chì tới trạm khác"
            elseif count==1 then detail="Trạm mới thưởng thêm "..cfg.field.stampXP.." XP"
            elseif remaining>0 then detail="Đã sửa nguồn "..(c.repairs or 0).." lần" end
            for i=1,2 do bars[i].BackgroundColor3=if i<=count then cyan else T.slot end
        elseif s.core then
            objective.Text="Giao pin về nhà "..s.unit
            hint.Text=if s.home then "Mở kho và gửi pin" else "Đến quầy kho"..dist
        elseif pin then
            objective.Text="Đang ghim"
            hint.Text=if pin.chest=="RedDrop" then (s.redArea or (s.active and "Đã có người nhặt" or "Chờ tín hiệu đỏ"))
                else (pin.radar and pin.source or pin.row[1])..dist
        elseif cells<2 then
            objective.Text=if cells==0 then "Tìm mảnh pin" else "Còn 1 mảnh pin"
            hint.Text=if near then open elseif d then (if cells==0 then "Đến rương đầu tiên" else "Qua khu khác")..dist
                else "Tìm rương ở vòng ngoài"
        else
            objective.Text=if s.active then "Tìm pin lõi" else "Đã đủ mảnh pin"
            hint.Text=if near then open elseif d then (if s.active then "Đến rương lõi" else "Đến phòng máy")..dist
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
        if event then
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
        -- The strip is reserved for a single message. Events take priority.
        local weaponSpec=s.weapon and s.weapon>0 and cfg.weapons[s.weapon]
        local weaponDur=if weaponSpec and s.durability and type(s.durability[tostring(s.weapon)])=="number"
            then math.clamp(math.floor(s.durability[tostring(s.weapon)]),0,weaponSpec[4])
            elseif weaponSpec then weaponSpec[4] else nil
        local tip
        if used>=total then tip="Túi đầy! Về kho hoặc cất đồ."
        elseif s.core then tip="Về quầy kho để giao pin nhé!"
        elseif weaponDur==0 then tip="Vũ khí đã hỏng! Sửa tại quầy Nâng cấp."
        elseif weaponDur and weaponDur<=4 then tip="Vũ khí sắp hỏng ("..weaponDur.."/"..weaponSpec[4].."). Nhớ sửa ở căn cứ."
        elseif inside then tip="Trong lõi có thể bị tấn công."
        elseif not pin and cells==0 then tip="Lấy đồ ở 2 khu khác nhau."
        elseif not pin and cells==1 then tip="Tìm một khu khác để lấy mảnh thứ hai."
        end
        if c and mode=="loot" and cells==1 and not pin and not inside then
            tip="Qua khu khác, hoặc chọn Trạm để đi xa."
        end
        if mode=="loot" and not pin and s.home and s.baseLit and s.jobs and not s.jobs.id
            and s.expedition and not s.expedition.unlocked and not s.core then
            tip="Kho → Nhiệm vụ • Nhận việc để mở cổng"
        end
        if detail then tip=detail end
        if s.evac and s.evac.phase=="board" and mode~="ship" and mode~="planet" then
            alert.Visible=true
            alert.Text="Tàu đang mở cửa • "..clock(s.evac.closes-now)
        end
        if mode=="planet" or mode=="ship" or mode=="job" or (c and c.started) then alert.Visible=false end
        guide.Visible=(lumi or detail~=nil) and not alert.Visible and tip~=nil
        if guide.Visible then advice.Text=tip end
    end
    function self:turn(camera)
        if not self.delta or not camera or not root.Visible then return end
        local look=camera.CFrame.LookVector
        local a=math.atan2(self.delta.X,-self.delta.Z)-math.atan2(look.X,-look.Z)
        pointer.Rotation=math.deg(a)
    end
    function self:updateMovement(mov,dt)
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
        bodycamBadge.Visible=mov.bodycam and not smallScreen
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
