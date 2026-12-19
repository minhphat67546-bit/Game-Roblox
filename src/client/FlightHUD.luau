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
    for _,v in ipairs(chests) do
        if v.kind==kind and v.lid.Parent and not s.claimed[v.key] and not visited[v.key] then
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

    local contractCard,contractScale=panel("ContractCard",310,44)
    contractCard.Visible=false
    box(contractCard,8,8,4,28,T.gold,2)
    local contractTitle=label(contractCard,"ContractTitle","Hợp đồng tuần tra",18,4,210,18,12,T.white)
    local contractReward=label(contractCard,"ContractReward","+700 xu",228,4,74,18,11,T.gold,true)
    local contractProg=label(contractCard,"ContractProgress","0/3",228,22,74,16,11,T.accent,true)
    local contractTrack=box(contractCard,18,26,204,7,ink,4)
    local contractFill=box(contractTrack,0,0,0,7,T.accent,4)

    local compassW=232
    local compassBar,compassScale=panel("CompassBar",compassW,22)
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
        drop=makeBlip("DropBlip","K",cyan),
        core=makeBlip("CoreBlip","L",T.red),
        ping=makeBlip("PingBlip","P",T.gold),
    }

    local smallScreen,touchScreen,compactHUD=false,false,false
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
        contractScale.Scale=g
        purseScale.Scale=f
        compassScale.Scale=f
        local function at(o,x,y) o.Position=UDim2.fromOffset(math.round(x),math.round(y)) end
        at(purse,pad,pad)
        if small then
            local remaining=math.max(1,hudWidth-3*pad-206*f)
            risk.Size=UDim2.fromOffset(remaining,36)
            risk.TextWrapped=true
            at(risk,pad*2+206*f,pad)
            at(streakBadge,pad,pad+42*f+4)
            at(goal,(hudWidth-310*g)/2,pad+42)
            at(contractCard,(hudWidth-310*g)/2,pad+42+124*g)
        else
            risk.Size=UDim2.fromOffset(206*f,25)
            risk.TextWrapped=false
            at(risk,pad,pad+42*f+4)
            streakBadge.Size=UDim2.fromOffset(206*f,20)
            at(streakBadge,pad,pad+42*f+33)
            at(goal,hudWidth-pad-310*g,pad)
            at(contractCard,hudWidth-pad-310*g,pad+124*g)
        end
        local compact=flat or small
        compactHUD=compact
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
        hotbarScale.Scale=f
        local stamW,stamH=236*f,24*f
        local stamY=h-stamH-(if compact then 6 else 12)
        at(staminaBar,(w-stamW)/2,stamY)
        at(hotbar,(w-208*f)/2,stamY-32*f-4)
        at(shieldBadge,(w-104)/2,stamY-26)
        local dbgY=stamY-32*f-42
        at(debugButton,(w-78)/2,dbgY)
        at(debugPanel,(w-284)/2,math.max(4,dbgY-178))
        for i=1,3 do hotSlots[i].key.Visible=not touch end
        local leftEdge=pad+206*f
        local rightEdge=hudWidth-pad-310*g
        local badgeW=146*f
        local showBadge=not small and (rightEdge-leftEdge)>=(badgeW+12)
        smallScreen=not showBadge
        bodycamBadge.Visible=showBadge and callbacks.movement.getState().bodycam
        local showCompass=not small and (rightEdge-leftEdge)>=(compassW*f+12)
        compassBar.Visible=showCompass
        if showBadge then
            at(bodycamBadge,leftEdge+(rightEdge-leftEdge-badgeW)/2,pad)
        end
        if showCompass then
            local cy=pad+30*f
            at(compassBar,leftEdge+(rightEdge-leftEdge-compassW*f)/2,cy)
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
        streakBadge.Visible=stk>0 and not compactHUD
        if stk>0 then streakBadge.Text="Chuỗi ×"..stk.."  •  +"..(stk*5).."% thưởng kho" end
        local con=s.contract
        contractCard.Visible=con~=nil and not compactHUD
        if con then
            local cur=math.min(con.goal or 1,con.progress or 0)
            local gl=math.max(1,con.goal or 1)
            contractTitle.Text=con.title or "Hợp đồng tuần tra"
            contractReward.Text="+"..callbacks.money(con.reward or 0).." xu"
            contractProg.Text=cur.."/"..gl
            contractFill.Size=UDim2.fromOffset(math.round(204*(cur/gl)),7)
        end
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
        if s.core then
            objective.Text="Giao pin về nhà "..s.unit
            hint.Text=if s.home then "Mở kho và gửi pin" else "Đến quầy kho"..dist
        elseif pin and pin.isle then
            objective.Text=pin.source
            hint.Text=if pin.route then pin.route..dist elseif pin.done then "Đã lấy đồ ở cả 2 rương"
                elseif near then open else "Đến rương trong phố"..dist
        elseif pin then
            objective.Text="Đang ghim"
            hint.Text=if pin.chest=="RedDrop" then (s.redArea or (s.active and "Đã có người nhặt" or "Chờ tín hiệu đỏ"))
                else pin.row[1]..dist
        elseif cells<2 then
            objective.Text=if cells==0 then "Tìm mảnh pin" else "Còn 1 mảnh pin"
            hint.Text=if near then open elseif d then (if cells==0 then "Đến rương đầu tiên" else "Đến rương có mảnh")..dist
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
        elseif pin and pin.isle then tip="Index → Khu phố để đổi hoặc bỏ ghim."
        elseif not pin and cells==0 then tip="Mỗi rương ngoài cho 1 mảnh mỗi đợt."
        elseif not pin and cells==1 then tip="Đổi rương hoặc chờ đợt mới."
        end
        -- On short screens share the existing strip with optional guidance.
        if compactHUD and con and not s.core and used<total and (not tip or now%8>=4) then
            tip=con.title.."  •  "..con.progress.."/"..con.goal
        end
        guide.Visible=lumi and not alert.Visible and tip~=nil
        if guide.Visible then advice.Text=tip end
    end
    function self:turn(camera)
        if not self.delta or not camera or not root.Visible then return end
        local look=camera.CFrame.LookVector
        local a=math.atan2(self.delta.X,-self.delta.Z)-math.atan2(look.X,-look.Z)
        pointer.Rotation=math.deg(a)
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
            local visible=math.abs(diff)<=76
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
                local diff=math.clamp(wrapDeg(targetDeg-yaw),-66,66)
                blip.Visible=true
                blip.Position=UDim2.fromOffset(math.round(half+diff*pxPerDeg-8),2)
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
        bodycamBadge.Visible=mov.bodycam and not smallScreen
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
