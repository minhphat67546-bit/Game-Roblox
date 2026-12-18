-- One screen per physical counter. The server owns the price, inventory
-- revision, proximity checks and final balance. No local inventory mutations.
local TradeUI={}
local hex=Color3.fromHex
local ink,navy,slot,paper=hex("0C132C"),hex("151F40"),hex("27375F"),hex("F6FCFF")
local muted,amber,mint,red=hex("B6C9E9"),hex("FFDA66"),hex("68F6DF"),hex("FF889A")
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
    local cfg,money,icon=ui.cfg,ui.money,ui.icon
    local sprite=ui.style.sprite
    local body=rounded(ui.el(parent,0,0,880,424,navy),20)
    body.Name="TradingDesk"
    body.AnchorPoint=Vector2.new(.5,.5)
    body.Position=UDim2.fromScale(.5,.5)
    body.Visible=false
    body.Active=true
    local scale=Instance.new("UIScale",body)
    local canvas=ui.el(body,0,0,880,424,nil)
    local self={body=body}
    local state,mode,selection,source,page,confirm,pending,notice
    local below,draw
    local function box(p,x,y,w,h,c,r)
        return rounded(ui.el(p,x,y,w,h,c),r or 12)
    end
    local function label(p,s,x,y,w,h,n,c,center)
        local t=ui.text(p,s,x,y,w,h,n,c,center)
        t.Font=Enum.Font.GothamBold
        return t
    end
    local function button(p,id,s,x,y,w,h,color,fg,fn)
        local b=rounded(ui.btn(p,s,x,y,w,h,color,fg,function()
            if body.Visible and not pending then fn() end
        end),11)
        b.Name=id
        b.TextSize=17
        return b
    end
    local function image(p,obj,x,y,side)
        if obj.sprite then
            local art=sprite(p,obj.sprite,x,y,side)
            if art.Visible then return end
        end
        local tile=ui.el(p,x,y,side,side,nil)
        if not ui.art.thumbnail(tile,obj.icon,side,side+15,false) then
            local unit=math.floor(side/8)
            icon(tile,obj.icon,(side-unit*8)/2,(side-unit*8)/2,unit,false)
        end
    end
    local function choose(id)
        selection=id
        confirm,notice=false,nil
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
                selected and amber or slot,selected and ink or paper,function() switch(id) end)
        end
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
                edge(b,i==selection and amber or tone,i==selection and 3 or 1)
                image(b,it,26,4,64)
                label(b,money(it.value),4,69,108,25,16,paper,true)
                if it.locked then
                    local badge=box(b,4,5,52,22,ink,7)
                    label(badge,"Khóa",0,0,52,22,13,amber,true)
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
        return {name=it.name,art=it,desc=cfg.grades[it.grade].."   •   "..it.w.." × "..it.h.." ô",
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
            if active then edge(pick,paper,2) end
        end
        local summary=if offer.gold>0 then "Sẽ bán cả "..offer.gold.." món vàng!" else "Giữ từ "..thresholds[below].." trở lên"
        label(pane,summary,4,154,336,26,16,offer.gold>0 and amber or mint,true)
    end

    local function upgradeList(p)
        local gear=source=="weapons"
        button(p,"Storage","Sức chứa",16,86,240,47,gear and slot or mint,gear and paper or ink,function() switch("storage") end)
        button(p,"Weapons","Vũ khí",264,86,240,47,gear and mint or slot,gear and ink or paper,function() switch("weapons") end)
        local offers={}
        if gear then
            for i,row in ipairs(cfg.weapons) do
                local owned=state.owned[tostring(i)] or state.weapon==i
                local damage=cfg.field.combat[i].damage
                table.insert(offers,{name=row[1],art={icon=row[3]},tone=mint,
                    desc=damage.." sát thương   •   Giữ "..i.." món",
                    amount=owned and 0 or row[2],disabled=state.weapon==i and "Đang dùng" or nil,op="weapon",cmd=i})
            end
        else
            for i,k in ipairs({"pack","base"}) do
                local lv=state[k.."Lv"]
                local cost=cfg[k.."Fee"][lv]
                local capacity=if i==1 then (lv+4)*6 else (lv+1)*30
                local gain=if i==1 then 6 else 30
                local nextCap=cost and "  →  "..(capacity+gain) or ""
                table.insert(offers,{name=i==1 and "Ba lô" or "Kho căn cứ",op=k,cmd=0,
                    art={sprite=i==1 and 0 or 6,icon=i==1 and 12 or 3},tone=i==1 and hex("BB96FF") or mint,
                    desc="Cấp "..lv.."    •    "..capacity..nextCap.." ô",amount=cost or 0,
                    disabled=not cost and "Đã tối đa" or nil})
            end
        end
        selection=selection or 1
        for i,o in ipairs(offers) do
            local height=gear and 64 or 100
            local selected=selection==i
            local b=button(p,"Upgrade"..i,"",16,145+(i-1)*(height+8),488,height,selected and hex("22495B") or slot,
                paper,function() choose(i) end)
            if selected then edge(b,mint,2.5) end
            local size=gear and 52 or 82
            image(b,o.art,14,(height-size)/2,size)
            local left=size+28
            label(b,o.name,left,height/2-30,225,32,21,paper)
            label(b,o.desc,left,height/2+1,270,27,14,muted)
            local price=o.disabled or (o.amount==0 and "Đã có" or money(o.amount).." xu")
            label(b,price,356,0,122,height,16,o.disabled and muted or amber,true)
        end
        return offers[selection]
    end

    draw=function()
        canvas:ClearAllChildren()
        local sell=mode=="sell"
        local accent=sell and amber or mint
        local bar=box(canvas,10,10,860,64,Color3.new(1,1,1),15)
        gradient(bar,sell and hex("B54E26") or hex("167684"),sell and hex("67324A") or hex("314194"),12)
        sprite(bar,8,0,0,605,64)
        sprite(bar,sell and 1 or 7,12,3,58)
        label(bar,sell and "BÁN ĐỒ" or "NÂNG CẤP",82,0,286,64,30,paper).Font=Enum.Font.GothamBlack
        if sell then
            button(bar,"BulkMode",below and "Bán từng món" or "Bán tất cả",322,7,210,50,
                below and navy or amber,below and paper or ink,function()
                    filter(if below then nil else 4)
                end).TextSize=19
        end
        local purse=box(bar,547,10,236,44,ink,15)
        sprite(purse,1,5,4,36)
        local cash=label(purse,money(state.cash).." xu",43,0,188,44,19,amber,true)
        cash.Name="MarketCash"
        cash.TextScaled=true
        Instance.new("UITextSizeConstraint",cash).MaxTextSize=19
        local close=rounded(ui.btn(bar,"×",794,5,56,54,hex("ED5369"),paper,ui.close),13)
        close.Name="CloseMarket"
        close.TextSize=34
        local offer,pages
        if sell then offer,pages=sellList(canvas) else offer=upgradeList(canvas) end
        local pane=box(canvas,520,86,344,321,ink,16)
        local hint=if sell then "Chọn món để xem giá bán." else "Chọn nâng cấp để xem chi phí."
        if offer then
            if below then
                saleFilters(pane,offer)
            else
                local hero=box(pane,9,9,326,111,Color3.new(1,1,1),13)
                gradient(hero,navy:Lerp(offer.tone,.47),navy,25)
                sprite(hero,8,0,21,326,58)
                image(hero,offer.art,114,6,98)
                label(pane,offer.name,6,123,332,33,21,paper,true).Name="TradeItem"
                label(pane,offer.desc,4,155,336,25,15,offer.tone,true)
            end
            local amount=offer.amount
            local after=state.cash+(sell and amount or -amount)
            local positive=after>=0
            local function row(y,caption,s,color)
                label(pane,caption,18,y,143,29,15,muted)
                label(pane,s,160,y,166,29,16,color,true)
            end
            row(187,sell and "Nhận được" or "Chi phí",money(amount).." xu",amber)
            row(218,positive and "Số dư mới" or "Còn thiếu",money(math.abs(after)).." xu",positive and mint or red)
            local disabled=offer.disabled or (not positive and "Chưa đủ xu")
            local verb=if below then "Bán "..offer.count.." món" elseif sell then "Bán món này" elseif offer.op~="weapon" then "Nâng cấp"
                elseif amount==0 then "Trang bị" else "Mua vũ khí"
            if source=="weapons" then hint="Khi bị hạ, bạn giữ các món đắt nhất." end
            if sell and offer.disabled then hint="Mở khóa trong ba lô trước khi bán." end
            if confirm then hint="Kiểm tra lại món và số xu trước khi xác nhận." end
            if below then hint="Bán trên mọi trang của ngăn này. Giữ đồ khóa." end
            local action=if pending then "Đang xử lý…" elseif disabled then disabled elseif confirm then
                (if below then "Xác nhận bán "..offer.count.." món" elseif sell then "Xác nhận bán" else "Xác nhận mua") else verb
            local revision=state.seq
            local b=button(pane,"TradeAction",action,12,254,320,56,disabled and slot or confirm and hex("FF996E") or accent,
                disabled and muted or ink,function()
                    if disabled or revision~=state.seq then return end
                    if not confirm and (sell or amount>0) then
                        confirm=true
                        notice=nil
                        draw()
                        return
                    end
                    pending=offer
                    confirm=false
                    draw()
                    ui.send(offer.op,offer.cmd,revision)
                    task.delay(3,function()
                        if pending~=offer then return end
                        pending=nil
                        notice="Chưa có phản hồi. Hãy kiểm tra số dư."
                        draw()
                    end)
                end)
            b.TextSize=21
            b.AutoButtonColor=not disabled and not pending
        else
            sprite(pane,1,118,46,108)
            label(pane,"Chưa chọn món",8,165,328,42,20,paper,true)
            hint="Chọn ngăn khác để bán đồ."
        end
        local x=if sell and pages>1 then 215 else 18
        local note=label(canvas,notice or hint,x,362,503-x,46,15,notice and accent or muted)
        note.TextWrapped=true
        note.Name="TradeHint"
    end
    function self:resize(sz)
        scale.Scale=math.clamp(math.min((sz.X-14)/880,(sz.Y-14)/424),.1,1.32)
    end
    function self:hide()
        body.Visible=false
        pending,confirm,state=nil,false,nil
    end
    function self:update(data,opening)
        if opening then
            below=nil
            mode=data.stall
            source=mode=="sell" and "bag" or "storage"
            selection,page,confirm,pending,notice=nil,1,false,nil,nil
            body.Visible=true
        elseif not body.Visible then return
        elseif data.seq~=state.seq or data.event=="notice" or data.event=="moved" then
            if below and pending and data.event=="moved" then below,page=nil,1 end
            confirm,pending=false,nil
            if mode=="sell" then selection=nil end
            notice=data.msg
        else return end
        state=data
        draw()
    end
    return self
end
return TradeUI
