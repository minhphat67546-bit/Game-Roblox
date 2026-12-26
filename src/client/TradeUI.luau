-- One screen per physical counter. The server owns the price, inventory
-- revision, proximity checks and final balance. No local inventory mutations.
local TradeUI={}
local hex=Color3.fromHex
local ink,navy,slot,paper=hex("160F2B"),hex("2D2852"),hex("4A437A"),hex("FFFFFF")
local muted,amber,mint,red=hex("E0E9FF"),hex("FFCF63"),hex("59E6F6"),hex("FF889A")
local sources={{"bag","Ba lô"},{"vault","Kho"},{"safe","An toàn"}}
local thresholds={[2]="xanh lá",[3]="xanh dương",[4]="tím",[5]="vàng",[6]="đỏ"}
local function rounded(o,r)
    Instance.new("UICorner",o).CornerRadius=UDim.new(0,r)
    return o
end
local function edge(o,c,w)
    local rim=Instance.new("UIStroke",o)
    rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    rim.Color=c
    rim.Thickness=w
end
local function gradient(o,a,b,angle)
    local g=Instance.new("UIGradient",o)
    g.Color=ColorSequence.new(a,b)
    g.Rotation=angle or 0
end

function TradeUI.new(parent,ui)
    local cfg,money=ui.cfg,ui.money
    local style=ui.style
    local sprite=style.sprite
    local body=rounded(ui.el(parent,0,0,880,424,navy),20)
    body.Name="TradingDesk"
    style.shell(body,20)
    body.AnchorPoint=Vector2.new(.5,.5)
    body.Position=UDim2.fromScale(.5,.5)
    body.Visible=false
    body.Active=true
    local scale=Instance.new("UIScale",body)
    local canvas=ui.el(body,0,0,880,424,nil)
    local self={body=body}
    local state,mode,selection,source,page,confirm,confirmRepair,pending,notice
    local below,draw
    local generation=0
    local function box(p,x,y,w,h,c,r)
        return rounded(ui.el(p,x,y,w,h,c),r or 12)
    end
    local function label(p,s,x,y,w,h,n,c,center)
        local t=ui.text(p,s,x,y,w,h,n,c,center)
        t.Font=Enum.Font.BuilderSansBold
        return t
    end
    local tabColor={Source_bag="orchid",Source_vault="blue",Source_safe="teal",Storage="blue",Weapons="orange"}
    local function button(p,id,s,x,y,w,h,color,fg,fn)
        local built=generation
        local b=rounded(ui.btn(p,s,x,y,w,h,color,fg,function()
            if built==generation and body.Visible and not pending then fn() end
        end),11)
        b.Name=id
        b.TextSize=17
        if tabColor[id] then
            local selected=color==mint
            style.button(b,if selected then tabColor[id] else "card",11,19)
            if selected then style.check(b) end
        elseif id=="PrevPage" or id=="NextPage" or id=="ZoomIn" or id=="ZoomOut" then
            style.button(b,"blue",11,26)
        elseif id=="ResetSword" then
            style.button(b,"blue",11,17)
        elseif id=="BulkMode" or id=="SwordRack" then
            style.button(b,"purple",11,19)
        end
        return b
    end
    -- Draw at the final button size. Rounded strokes retain their silhouette
    -- on small screens without an atlas, remote texture or pixel fallback.
    local function weaponIcon(p,id,x,y,side)
        local tile=ui.el(p,x,y,side,side,nil)
        tile.Name="WeaponIcon"..id
        local row=cfg.weapons[id]
        if row and ui.drawItem(tile,row[3],row[1],side,side,false,false,true) then return end
        local function stroke(ax,ay,bx,by,width,color)
            local dx,dy=bx-ax,by-ay
            local length=math.sqrt(dx*dx+dy*dy)
            local f=rounded(ui.el(tile,(ax+bx-length)/2,(ay+by-width)/2,length,width,color),width/2)
            f.Rotation=math.deg(math.atan2(dy,dx))
        end
        local function gem(cx,cy,d,color)
            rounded(ui.el(tile,cx-d/2,cy-d/2,d,d,color),2).Rotation=45
        end
        local ice=hex("65E7FF")
        if id==3 then
            local violet=hex("DAB2FF")
            stroke(9,2,9,40,1.6,paper)
            for _,sign in {-1,1} do
                stroke(9,21+19*sign,23,21+14*sign,4,violet)
                stroke(22,21+14*sign,29,21+5*sign,4,amber)
            end
            stroke(29,14,29,28,4,violet)
            stroke(4,21,39,21,2,paper)
            stroke(32,15,40,22,3,amber)
            stroke(32,27,40,20,3,amber)
        elseif id==2 then
            stroke(6,38,27,15,5,amber)
            stroke(7,36,26,15,2,paper)
            stroke(19,8,22,20,4,ice)
            stroke(21,20,35,22,4,ice)
            gem(30,11,12,ice)
            gem(30,11,6,paper)
        else
            local short=id==4
            local cx=if short then 18 else 13
            local tip=if short then 32 else 36
            local shade=if short then mint else ice
            stroke(5,37,cx,42-cx,6,hex("B5795D"))
            stroke(cx,42-cx,tip,42-tip,if short then 11 else 7,shade)
            gem(tip,42-tip,if short then 9 else 6,paper)
            stroke(cx,40-cx,tip,40-tip,3,paper)
            stroke(cx-7,35-cx,cx+7,49-cx,4,amber)
            gem(cx,42-cx,6,shade)
            gem(5,37,6,amber)
        end
    end
    local function illuminate(view)
        view.Ambient=hex("B7CBE5")
        view.LightColor=hex("FFF2D6")
        view.LightDirection=Vector3.new(-.45,-.65,-1)
    end
    local function weaponPreview(hero,obj)
        local view=Instance.new("ViewportFrame")
        view.Name="WeaponPreview"
        view.Position=UDim2.fromOffset(4,3)
        view.Size=UDim2.fromOffset(318,105)
        view.BackgroundTransparency=1
        illuminate(view)
        view.Parent=hero
        local model=ui.art.model(obj.icon)
        local bounds,size=model:GetBoundingBox()
        -- The bow curves in YZ. Turn it broadside before leaning the grip.
        local yaw=if obj.weapon==3 then 78 else -18
        local tilt=if obj.weapon==3 then -28 else -54
        local pose=CFrame.Angles(0,0,math.rad(tilt))*CFrame.Angles(.1,math.rad(yaw),0)
        model:PivotTo(pose*bounds:ToObjectSpace(model:GetPivot()))
        model.Parent=view
        local camera=Instance.new("Camera",view)
        camera.FieldOfView=28
        local half=size/2
        local tan=math.tan(math.rad(camera.FieldOfView/2))
        local distance=0
        for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
            local point=pose*Vector3.new(x*half.X,y*half.Y,z*half.Z)
            distance=math.max(distance,point.Z+math.max(math.abs(point.Y),math.abs(point.X)*105/318)/tan)
        end end end
        camera.CFrame=CFrame.new(0,0,distance*1.1)
        view.CurrentCamera=camera
    end
    local function image(p,obj,x,y,side)
        -- Only the selected model needs a viewport. Keep list icons flat.
        if obj.training then
            style.letter(label(p,"XP",x,y,side,side,math.floor(side*.45),amber,true),2)
            return
        end
        if obj.weapon then weaponIcon(p,obj.weapon,x,y,side) return end
        if obj.sprite then
            local art=sprite(p,obj.sprite,x,y,side)
            if art.Visible then return end
        end
        local tile=ui.el(p,x,y,side,side,nil)
        tile.Name="TradeArt2D"
        ui.drawItem(tile,obj.icon,obj.name,side,side,false)
    end
    local function choose(id)
        selection=id
        confirm,confirmRepair,notice=false,false,nil
        draw()
    end
    local function filter(grade)
        below,page=grade,1
        choose(nil)
    end
    local function switch(id)
        source=id
        filter(below and 4)
    end
    local function sellList(p)
        local plan=below and cfg.salePlan(state[source],below)
        local items=plan and plan.sell or state[source]
        local compartment
        local pages=math.max(1,math.ceil(#items/8))
        page=math.min(page,pages)
        local first=(page-1)*8+1
        if not plan and (not selection or not items[selection]) then selection=first end
        for i,pair in ipairs(sources) do
            local id=pair[1]
            local selected=source==id
            if selected then compartment=pair[2] end
            button(p,"Source_"..id,pair[2].."  "..#state[id],16+(i-1)*166,86,158,47,
                selected and mint or slot,selected and ink or paper,function() switch(id) end)
        end
        local tray=box(p,10,138,500,217,ink,13)
        tray.Name="SaleTray"
        style.tray(tray,tabColor["Source_"..source])
        for j=0,7 do
            local i=first+j
            local it=items[i]
            local x,y=16+(j%4)*124,144+math.floor(j/4)*107
            if not it then
                box(p,x,y,116,98,ink)
            else
                local tone=hex(cfg.colors[it.grade])
                local b
                if plan then
                    b=box(p,x,y,116,98,slot)
                    b.Name="Preview"..i
                else
                    b=button(p,"Offer"..i,"",x,y,116,98,slot,paper,function() choose(i) end)
                end
                b.BackgroundColor3=Color3.new(1,1,1)
                gradient(b,navy:Lerp(tone,.47),ink:Lerp(tone,.12),70)
                edge(b,i==selection and amber or tone,i==selection and 2 or 1)
                if i==selection and not plan then style.check(b).Position=UDim2.fromOffset(4,32) end
                image(b,it,26,4,64)
                label(b,money(it.value),4,69,108,25,16,amber,true)
                if it.locked then
                    local badge=box(b,4,5,52,22,ink,7)
                    label(badge,"Khóa",0,0,52,22,13,amber,true)
                end
                if it.cond and it.cond<100 then
                    local condColor=hex(cfg.conditionInfo(it.cond).color)
                    local condBox=box(b,68,5,44,22,ink,7)
                    label(condBox,math.round(it.cond).."%",0,0,44,22,12,condColor,true)
                end
            end
        end
        if #items==0 then
            local empty=box(p,16,144,488,205,ink)
            sprite(empty,2,198,26,92)
            label(empty,plan and "Không có món phù hợp" or "Ngăn này đang trống",10,120,468,35,19,muted,true)
        end
        if pages>1 then
            local function jump(delta)
                page=math.clamp(page+delta,1,pages)
                choose(nil)
            end
            button(p,"PrevPage","‹",16,360,56,48,slot,paper,function() jump(-1) end).TextSize=28
            label(p,page.." / "..pages,78,360,64,48,16,paper,true)
            button(p,"NextPage","›",148,360,56,48,slot,paper,function() jump(1) end).TextSize=28
        end
        if plan then
            return {name=compartment.."   •   "..#items.." / "..#state[source].." món",count=#items,
                amount=plan.total,gold=plan.gold,disabled=#items==0 and "Không có món để bán" or nil,
                op="sellAll",cmd={src=source,below=below}},pages
        end
        local it=items[selection]
        if not it then return nil,pages end
        local cond=it.cond or 100
        local condText=if cond<100 then ("  •  "..cond.."% (gốc "..money(it.baseValue or it.value)..")") else "  •  100%"
        return {name=it.name,art=it,desc=cfg.grades[it.grade].."  •  "..it.w.."×"..it.h..condText,
            tone=hex(cfg.colors[it.grade]),amount=it.value,disabled=it.locked and "Đang khóa" or nil,
            op="sell",cmd={src=source,i=selection}},pages
    end

    local function saleFilters(pane,offer)
        label(pane,offer.name,6,5,332,33,20,paper,true).Name="SaleCount"
        for grade=2,6 do
            local firstRow=grade<=3
            local w=firstRow and 156 or 101
            local x=12+(grade-(firstRow and 2 or 4))*(w+8)
            local tone=hex(cfg.colors[grade])
            local active=below==grade
            local pick=button(pane,"Below"..grade,"Dưới "..thresholds[grade],x,firstRow and 40 or 98,w,52,
                active and tone or navy,active and ink or tone:Lerp(paper,.22),function() filter(grade) end)
            pick.TextSize=15
            if active then style.check(pick) end
        end
        local summary=if offer.gold>0 then "Sẽ bán cả "..offer.gold.." món vàng!" else "Giữ từ "..thresholds[below].." trở lên"
        label(pane,summary,4,154,336,26,16,offer.gold>0 and amber or mint,true)
    end

    local function upgradeList(p)
        local gear=source=="weapons"
        button(p,"Storage","Sức chứa",16,86,240,47,gear and slot or mint,gear and paper or ink,function() switch("storage") end)
        button(p,"Weapons","Vũ khí",264,86,240,47,gear and mint or slot,gear and ink or paper,function() switch("weapons") end)
        local offers={}
        local u=state.upgrades or {}
        local unknown="Chưa ghi nhận"
        local ready=state.stall=="upgrade" and type(state.cash)=="number" and type(state.seq)=="number"
        if gear then
            for i,row in ipairs(cfg.weapons) do
                local key=tostring(i)
                local quote=u.weapons and u.weapons[i]
                if not (ready and quote and quote.name and quote.maxDur and quote.keepCount
                    and type(quote.owned)=="boolean" and quote.cost and quote.missing) then
                    table.insert(offers,{name=row[1],art={icon=row[3],weapon=i},tone=muted,desc=unknown,
                        disabled=unknown,amount=0,unavailable=true})
                    continue
                end
                local owned=quote.owned
                local maxDur=quote.maxDur
                local curDur=if state.durability and type(state.durability[key])=="number"
                    then math.clamp(math.floor(state.durability[key]),0,maxDur) else maxDur
                local plan=owned and cfg.repairPlan(i,curDur,state.bag,state.vault) or nil
                local equipped=state.weapon==i
                local broken=curDur<=0
                local keep=quote.keepCount
                local damage=cfg.field.combat[i].damage
                local keepText=if keep>0 then ("  •  Giữ "..keep.." món") else ""
                local desc=damage.." ST"..keepText.."  •  Bền "..curDur.."/"..maxDur
                local badge=if equipped then (broken and "Hỏng!" or "Đang dùng")
                    elseif owned then (broken and "Hỏng!" or "Đã có")
                    else money(quote.cost).." xu"
                if equipped and plan and plan.needed then
                    table.insert(offers,{name=quote.name,art={icon=row[3],weapon=i},tone=broken and red or mint,desc=desc,
                        badge=badge,broken=broken,amount=plan.cash,repair=plan,op="repair",cmd=i})
                else
                    table.insert(offers,{name=quote.name,art={icon=row[3],weapon=i},tone=broken and owned and red or mint,desc=desc,
                        badge=badge,broken=broken,amount=quote.cost,missing=quote.missing,repair=plan,
                        disabled=equipped and "Đang dùng" or nil,op="weapon",cmd=i})
                end
            end
        else
            for i,k in ipairs({"pack","base"}) do
                local q=u[k]
                local valid=ready and q and q.level and q.slots and (q.maxed==true
                    or (q.maxed==false and q.cost and q.cost>0 and q.nextSlots and q.missing))
                local desc=unknown
                if valid then
                    local nextCap=q.maxed and "" or "  →  "..q.nextSlots
                    desc="Cấp "..q.level.."    •    "..q.slots..nextCap.." ô"
                end
                table.insert(offers,{name=i==1 and "Ba lô" or "Kho căn cứ",op=k,cmd=0,
                    art={sprite=i==1 and 0 or 6,icon=i==1 and 12 or 3},tone=i==1 and hex("BB96FF") or mint,
                    desc=desc,amount=valid and q.cost or 0,missing=valid and q.missing,
                    unavailable=not valid,maxed=valid and q.maxed,
                    disabled=not valid and unknown or valid and q.maxed and "Đã tối đa" or nil})
            end
            local t=u.training
            local xp=state.fitness and state.fitness.xp
            local valid=xp and t and t.level and t.speed and t.stamina and (t.maxed==true
                or (t.maxed==false and t.nextXP and t.missingXP and t.nextSpeed and t.nextStamina))
            local progress=valid and (xp..(t.maxed and "" or " / "..t.nextXP).." XP") or unknown
            table.insert(offers,{name="Tập luyện",art={training=true},tone=mint,amount=0,
                training=valid and t,unavailable=not valid,desc=progress,
                disabled=not valid and unknown or t.maxed and "Đã tối đa" or "Tập tại máy chạy",
                badge=valid and (t.maxed and "Đã tối đa" or "Còn "..t.missingXP.." XP")})
        end
        selection=selection or 1
        local compact=gear and #offers>3
        for i,o in ipairs(offers) do
            local height=if compact then 51 else 70
            local gap=compact and 4 or 3
            local selected=selection==i
            local b=button(p,"Upgrade"..i,"",16,142+(i-1)*(height+gap),488,height,selected and hex("15435B") or slot,
                paper,function() choose(i) end)
            style.surface(b,if selected then "mission" else "card",11,6)
            if selected then style.check(b).Position=UDim2.fromOffset(-3,0) end
            local priceWell=box(b,350,5,131,height-16,hex("181735"),9)
            priceWell.Name="PriceWell"
            local size=if compact then 42 else 52
            image(b,o.art,14,(height-size)/2,size)
            local left=size+28
            local room=338-left
            local title=label(b,o.name,left,compact and 2 or (height/2-30),room,compact and 22 or 32,compact and 18 or 21,paper)
            local desc=label(b,o.desc,left,compact and 23 or (height/2+1),room,compact and 22 or 28,17,o.broken and hex("FFBCA9") or paper)
            style.letter(title,1.8)
            title.Name="OfferTitle"
            desc.Name="OfferDetail"
            for _,field in {title,desc} do
                field.TextScaled=true
                Instance.new("UITextSizeConstraint",field).MaxTextSize=field.TextSize
            end
            local price=o.badge or o.disabled or (o.amount==0 and "Đã có" or money(o.amount).." xu")
            local amount=label(b,price,355,0,122,height-6,18,o.broken and red or ((o.disabled or o.badge=="Đang dùng" or o.badge=="Đã có") and muted or amber),true)
            amount.Name="OfferPrice"
            amount.TextXAlignment=Enum.TextXAlignment.Right
            amount.TextScaled=true
            Instance.new("UITextSizeConstraint",amount).MaxTextSize=18
        end
        return offers[selection]
    end

    -- Design preview only. Never send material or currency changes from this panel.
    local designs={
        {"Phế Liệu",0,"",0,"Mẫu khởi đầu"},
        {"Hợp Kim",5000,"Mạch nguồn",3,"Rương vòng ngoài"},
        {"Plasma",25000,"Pin plasma",2,"Rương vòng ngoài hoặc phòng máy"},
        {"Hư Không",100000,"Lăng kính hư không",1,"Rương lõi số 1"},
        {"Thái Dương",500000,"Trụ nhật hoa",1,"Rương lõi số 1"},
        {"Tận Thế",2000000,"Lõi Xích Nhật",1,"Đợt đồ đỏ mỗi 30 phút"},
    }
    local preview
    local function rack()
        local level=selection or 1
        local info=designs[level]
        local tone=hex(cfg.colors[level])
        local stage=box(canvas,16,86,408,322,Color3.new(1,1,1),16)
        gradient(stage,navy:Lerp(tone,.23),ink,75)
        sprite(stage,8,0,101,408,84)
        local view=Instance.new("ViewportFrame")
        view.Size=UDim2.fromScale(1,1)
        view.Position=UDim2.fromOffset(0,0)
        view.BackgroundTransparency=1
        view.Active=true
        view.Parent=stage
        local orbit=ui.orbit
        orbit:reset()
        orbit.auto=not ui.reduced()
        preview={view=view,step=ui.art.previewSword(view,level)}
        illuminate(view)
        view.InputBegan:Connect(function(ev)
            local mouse=ev.UserInputType==Enum.UserInputType.MouseButton1
            if mouse or ev.UserInputType==Enum.UserInputType.Touch then
                orbit:begin(mouse and "mouse" or ev,ev.Position.X,ev.Position.Y)
            end
        end)
        button(stage,"ZoomIn","+",340,131,53,51,slot,paper,function() orbit:magnify(1.25) end).TextSize=26
        button(stage,"ZoomOut","−",340,190,53,51,slot,paper,function() orbit:magnify(.8) end).TextSize=26
        button(stage,"ResetSword","Đặt lại",305,255,88,49,slot,paper,function()
            orbit:reset()
            orbit.auto=not ui.reduced()
        end)
        label(stage,"Kéo để xoay",12,269,130,30,15,muted,true)
        local card=box(canvas,436,86,428,322,ink,16)
        style.surface(card,"card",16,5)
        label(card,"BỘ KIẾM    /    CẤP "..level.." TRÊN 6",20,9,388,28,15,muted)
        label(card,info[1],20,37,388,42,30,tone).Name="SwordName"
        for i=1,6 do
            local color=hex(cfg.colors[i])
            local pick=button(card,"Tier"..i,tostring(i),20+(i-1)*66,88,56,54,i==level and color or navy,
                i==level and ink or color,function() choose(i) end)
            edge(pick,color,i==level and 2 or 1)
            if i==level then style.check(pick) end
            pick.TextSize=21
        end
        local count=0
        for _,list in {state.bag,state.vault} do
            for _,it in list do if not it.locked and it.name==info[3] then count+=1 end end
        end
        label(card,"Dự kiến   •   "..(level==1 and "Miễn phí" or money(info[2]).." xu"),20,156,389,30,18,amber)
        label(card,level==1 and "Không cần nguyên liệu" or info[3].."    "..count.." / "..info[4],
            20,191,389,28,17,count>=info[4] and mint or paper).Name="SwordRecipe"
        label(card,info[5],20,221,389,28,15,muted)
        label(card,"Xem thử  •  Không trừ xu hay vật liệu",14,260,400,46,16,paper,true)
    end
    function self:step(dt)
        if preview then preview.step(ui.orbit,dt) end
    end
    function self:move(ev,mouse)
        if not preview then return end
        if ev.UserInputType==Enum.UserInputType.MouseWheel then
            ui.orbit:magnify(1.16^ev.Position.Z)
        else ui.orbit:move(mouse and "mouse" or ev,ev.Position.X,ev.Position.Y,preview.view.AbsoluteSize.X) end
    end
    function self:finish(ev)
        if preview then ui.orbit:finish(ev.UserInputType==Enum.UserInputType.MouseButton1 and "mouse" or ev) end
    end

    draw=function()
        generation+=1
        preview=nil
        canvas:ClearAllChildren()
        local sell=mode=="sell"
        local accent=mint
        local bar=box(canvas,10,10,860,64,Color3.new(1,1,1),15)
        style.surface(bar,"orange",15,6,true)
        sprite(bar,sell and 1 or 7,10,0,60)
        style.letter(label(bar,sell and "BÁN ĐỒ" or "NÂNG CẤP",78,0,233,58,26,paper),2.6)
        if sell then
            button(bar,"BulkMode",below and "Bán từng món" or "Bán tất cả",322,7,210,50,
                below and navy or amber,below and paper or ink,function()
                    filter(if below then nil else 4)
                end).TextSize=19
        end
        if not sell then
            button(bar,"SwordRack",source=="swords" and "Về nâng cấp" or "Kiếm 3D",322,7,210,50,mint,ink,function()
                switch(source=="swords" and "storage" or "swords")
            end).TextSize=19
        end
        local purse=box(bar,547,10,236,44,ink,15)
        style.surface(purse,"yellow",15,4)
        sprite(purse,1,5,2,38)
        local cash=label(purse,state.cash and money(state.cash).." xu" or "Chưa ghi nhận",43,0,188,44,19,amber,true)
        cash.Name="MarketCash"
        style.letter(cash,2)
        cash.TextScaled=true
        Instance.new("UITextSizeConstraint",cash).MaxTextSize=19
        local close=rounded(ui.btn(bar,"×",794,5,56,54,hex("493052"),paper,ui.close),13)
        close.Modal=true
        close.Name="CloseMarket"
        style.button(close,"coral",13,36)
        close.TextSize=34
        if source=="swords" then rack() return end
        local offer,pages
        if sell then offer,pages=sellList(canvas) else offer=upgradeList(canvas) end
        local pane=box(canvas,520,86,344,321,ink,16)
        pane.Name="TradeDetails"
        style.surface(pane,"card",16,4)
        local hint=if sell then "Chọn món để xem giá bán." else "Chọn nâng cấp để xem chi phí."
        if offer then
            if below then
                saleFilters(pane,offer)
            else
                local hero=box(pane,9,9,326,111,Color3.new(1,1,1),13)
                style.surface(hero,if offer.art.weapon then "orange" else "purple",13,6,true)
                if offer.art.weapon then weaponPreview(hero,offer.art) else image(hero,offer.art,114,6,98) end
                label(pane,offer.name,6,123,332,33,21,paper,true).Name="TradeItem"
                local detail=label(pane,offer.desc,6,155,332,26,17,offer.tone,true)
                detail.TextScaled=true
                Instance.new("UITextSizeConstraint",detail).MaxTextSize=17
            end
            local amount=offer.amount
            local after=(state.cash or 0)+(sell and amount or -amount)
            local positive=after>=0
            local repairing=offer.op=="repair" and offer.repair
            local altRepair=offer.op=="weapon" and offer.repair and offer.repair.needed and offer.repair
            local revision=state.seq
            local function row(y,caption,s,color)
                label(pane,caption,18,y,143,29,15,muted)
                local amount=label(pane,s,160,y,166,29,16,color,true)
                amount.TextXAlignment=Enum.TextXAlignment.Right
                amount.TextScaled=true
                Instance.new("UITextSizeConstraint",amount).MaxTextSize=18
            end
            local disabled
            local verb
            if offer.unavailable then
                disabled=offer.disabled
                hint="Chưa ghi nhận dữ liệu từ máy chủ."
            elseif offer.training then
                local t=offer.training
                local function benefit(current,target)
                    return tostring(current)..(target and " → "..target or "")
                end
                row(187,"Tốc độ (stud/s)",benefit(t.speed,t.nextSpeed),mint)
                row(218,"Thể lực",benefit(t.stamina,t.nextStamina),mint)
                disabled=offer.disabled
                hint="Cấp "..t.level.."  •  Tập tại máy chạy ở nhà để tăng XP."
            elseif offer.maxed then
                disabled=offer.disabled
                hint="Đã đạt sức chứa tối đa."
            elseif repairing then
                local haveMats=repairing.have>=repairing.mats
                row(187,"Chi phí sửa",money(amount).." xu + "..repairing.mats.." VL",amber)
                row(218,"Vật liệu",repairing.have.." / "..repairing.mats.." có sẵn",haveMats and mint or red)
                disabled=offer.disabled or (not haveMats and "Thiếu vật liệu") or (not positive and "Chưa đủ xu")
                verb="Sửa vũ khí"
                hint="Dùng xu và vật liệu chưa khóa trong Ba lô hoặc Kho."
            elseif sell and offer.disabled and offer.op=="sell" then
                row(187,"Giá món",money(amount).." xu",amber)
                row(218,"Số dư hiện tại",money(state.cash).." xu",paper)
                disabled=offer.disabled
            else
                row(187,sell and "Nhận được" or "Chi phí",money(amount).." xu",amber)
                if altRepair then
                    local enoughCash=state.cash>=altRepair.cash
                    local enoughMats=altRepair.have>=altRepair.mats
                    local canFix=enoughCash and enoughMats
                    local fixText=if pending then "Đang xử lý…"
                        elseif confirmRepair then "Xác nhận sửa ("..money(altRepair.cash).." xu + "..altRepair.mats.." VL)"
                        elseif not enoughCash then "Sửa: thiếu "..money(altRepair.cash-state.cash).." xu"
                        elseif not enoughMats then "Sửa: cần "..altRepair.mats.." VL (có "..altRepair.have..")"
                        else "Sửa vũ khí ("..money(altRepair.cash).." xu + "..altRepair.mats.." VL)"
                    local rb=button(pane,"RepairWeapon",fixText,12,217,320,31,
                        canFix and (confirmRepair and hex("FF996E") or slot) or navy,canFix and paper or muted,function()
                            if not canFix or revision~=state.seq then return end
                            if not confirmRepair then
                                confirmRepair,confirm,notice=true,false,nil
                                draw()
                                return
                            end
                            pending=offer
                            confirmRepair=false
                            draw()
                            ui.send("repair",offer.cmd,revision)
                            task.delay(3,function()
                                if pending~=offer then return end
                                pending=nil
                                notice="Chưa có phản hồi. Hãy kiểm tra số dư."
                                draw()
                            end)
                        end)
                    style.button(rb,if canFix then "blue" else "card",11,14)
                    rb.TextSize=14
                    rb.AutoButtonColor=canFix and not pending
                else
                    row(218,positive and "Số dư mới" or "Còn thiếu",money(math.abs(after)).." xu",positive and mint or red)
                end
                disabled=offer.disabled or (not positive and "Chưa đủ xu")
                verb=if below then "Bán "..offer.count.." món" elseif sell then "Bán món này" elseif offer.op~="weapon" then "Nâng cấp"
                    elseif amount==0 then "Trang bị" else "Mua vũ khí"
                if source=="weapons" then
                    hint=if altRepair then "Có thể trang bị ngay hoặc sửa bằng xu và vật liệu." else "Khi bị hạ, bạn giữ các món đắt nhất."
                end
            end
            if not sell and offer.missing and offer.missing>0 then
                disabled="Chưa đủ xu"
                hint="Còn thiếu "..money(offer.missing).." xu."
            end
            if sell and offer.disabled then hint="Mở khóa trong ba lô trước khi bán." end
            if confirm then hint="Kiểm tra lại món và số xu trước khi xác nhận." end
            if confirmRepair then hint="Sẽ trừ xu và vật liệu chưa khóa trong Ba lô hoặc Kho." end
            if below then hint="Bán trên mọi trang của ngăn này. Giữ đồ khóa." end
            local action=if pending then "Đang xử lý…" elseif disabled then disabled elseif confirm then
                (if below then "Xác nhận bán "..offer.count.." món" elseif sell then "Xác nhận bán" elseif repairing then "Xác nhận sửa" else "Xác nhận mua") else verb
            local capacity=source=="storage"
            local b=button(pane,"TradeAction",action,12,capacity and 247 or 254,320,capacity and 70 or 56,disabled and slot or confirm and hex("FF996E") or accent,
                disabled and muted or ink,function()
                    if disabled or revision~=state.seq or state.stall~=mode then return end
                    if not confirm and (sell or amount>0) then
                        confirm=true
                        confirmRepair=false
                        notice=nil
                        draw()
                        return
                    end
                    pending=offer
                    confirm,confirmRepair=false,false
                    draw()
                    ui.send(offer.op,offer.cmd,revision)
                    task.delay(3,function()
                        if pending~=offer then return end
                        pending=nil
                        notice="Chưa có phản hồi. Hãy kiểm tra số dư."
                        draw()
                    end)
                end)
            style.button(b,if disabled or pending then "card" elseif confirm then "orange" else "green",11,21)
            b.TextSize=21
            b.AutoButtonColor=not disabled and not pending
        else
            sprite(pane,1,118,46,108)
            label(pane,"Chưa chọn món",8,165,328,42,20,paper,true)
            hint="Chọn ngăn khác để bán đồ."
        end
        local x=if sell and pages>1 then 215 else 18
        local guide=box(canvas,x,362,503-x,46,ink,10)
        style.surface(guide,"mission",10,3)
        local note=label(guide,notice or hint,8,0,487-x,43,17,notice and hex("99F9EB") or paper)
        note.TextWrapped=true
        note.TextScaled=true
        Instance.new("UITextSizeConstraint",note).MaxTextSize=17
        note.Name="TradeHint"
    end
    function self:resize(sz)
        scale.Scale=math.clamp(math.min((sz.X-14)/880,(sz.Y-14)/424),.1,1.32)
    end
    function self:hide()
        preview=nil
        canvas:ClearAllChildren()
        body.Visible=false
        pending,confirm,confirmRepair,state=nil,false,false,nil
    end
    function self:update(data,opening)
        if opening then
            below=nil
            mode=data.stall
            source=mode=="sell" and "bag" or "storage"
            selection,page,confirm,confirmRepair,pending,notice=nil,1,false,false,nil,nil
            body.Visible=true
        elseif not body.Visible then return
        elseif data.seq~=state.seq or data.event=="notice" or data.event=="moved" then
            if below and pending and data.event=="moved" then below,page=nil,1 end
            confirm,confirmRepair,pending=false,false,nil
            if mode=="sell" then selection=nil end
            notice=data.msg
        else return end
        state=data
        draw()
    end
    return self
end
return TradeUI
