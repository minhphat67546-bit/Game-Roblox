-- The menu is usable before rescuing Lumi, including the bandage action.
return function(parent,el,text,btn,T,cfg,send,close,radar)
    local function round(o)
        Instance.new("UICorner",o).CornerRadius=UDim.new(0,11)
        return o
    end
    local panel=round(el(parent,0,0,516,292,T.deep))
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    panel.Visible=false
    panel.Active=true
    panel.Name="RobotPanel"
    local self={panel=panel}
    local scale=Instance.new("UIScale",panel)
    local header=text(panel,"",14,5,350,28,17,T.white)
    header.Font=Enum.Font.GothamBold
    local progress=text(panel,"",14,33,450,22,13,T.accent)
    local hint=text(panel,"",14,171,450,51,14,T.gold)
    hint.Name="RobotHint"
    hint.TextWrapped=true
    local state,pending,message
    local buttons={}
    local function button(name,row,col,label,cb)
        local b=round(btn(panel,label,0,0,1,1,T.card,T.white,cb))
        b.Name=name
        b.TextWrapped=true
        buttons[name]={obj=b,row=row,col=col}
        return b
    end
    local function preference(action,value)
        if state.bot.level==0 then return end
        message,pending=nil,nil
        send({action=action,value=value},state.seq)
    end
    local name=button("BotName",1,1,"",function()
        preference("name",state.bot.name%#cfg.botNames+1)
    end)
    local color=button("BotColor",1,2,"",function()
        for step=1,#cfg.paint do
            local id=(state.bot.paint-1+step)%#cfg.paint+1
            if cfg.canPaint(state.bot,id) then return preference("paint",id) end
        end
    end)
    local dock=button("BotDock",1,3,"",function()
        preference("mode",if state.bot.mode=="follow" then "home" else "follow")
    end)
    local function preview(recipe)
        local s=state
        local bot=s.bot
        local def=cfg.recipes[recipe]
        pending,message=nil,nil
        local src,i=cfg.ingredient(s,recipe)
        if recipe~="bandage" and not s.home then message="Về quầy của bạn để lắp "..def.item.."."
        elseif recipe=="power" and bot.power then message="Trạm robot đã có điện."
        elseif recipe=="radar" and bot.level==0 then message="Cứu Lumi trước khi nâng cấp."
        elseif recipe=="arm" and bot.level==3 then message="Đã có tay gắp. Bấm Nhặt giúp tại rương ngoài riêng."
        elseif recipe=="arm" and not bot.power then message="Lắp Cầu dao để cấp điện cho trạm trước."
        elseif not src then message="Cần 1 "..def.item.." chưa khóa. Kiểm tra túi hoặc kho của bạn."
        else
            pending={cmd={action="use",recipe=recipe,src=src,i=i},seq=s.seq}
            local origin=if src=="vault" then "kho" elseif src=="safe" then "túi an toàn" else "ba lô"
            local warning=s[src][i].jobId and " • Đồ nhiệm vụ" or ""
            message="Dùng 1 "..def.item.." từ "..origin..warning.."\n"..def.effect.."?"
        end
        self:draw(s)
    end
    button("BotHeal",2,1,"Băng cuộn\nHồi máu",function() preview("bandage") end)
    local power=button("BotPower",2,2,"",function() preview("power") end)
    local upgrade=button("BotUpgrade",2,3,"",function()
        preview(if state.bot.level<2 then "radar" else "arm")
    end)
    local hide=button("BotHide",3,1,"",function()
        preference("mode",if state.bot.mode=="hide" then "follow" else "hide")
    end)
    local scan=button("BotRadar",3,2,"Dò rương",function()
        if pending then
            local request=pending
            pending=nil
            message="Đang kiểm tra…"
            self:draw(state)
            send(request.cmd,request.seq)
        elseif state.bot.level<2 or state.bot.mode~="follow" then
            message="Dò rương cần robot cấp 2 đang đi theo."
            self:draw(state)
        else radar() end
    end)
    local back=button("BotBack",3,3,"Đóng",function()
        if pending then
            pending,message=nil,nil
            self:draw(state)
        else close() end
    end)
    function self:hide()
        panel.Visible=false
        state,pending,message=nil,nil,nil
    end
    function self:tick()
        if not panel.Visible then return end
        local bot=state.bot
        local left=math.max(0,math.ceil(bot.nextAt-workspace:GetServerTimeNow()))
        local goal=if bot.rescues<3 then " / 3 • Tím" elseif bot.rescues<8 then " / 8 • Mặt trời" else " • Mặt trời"
        progress.Text="Cứu hộ "..bot.rescues..goal.."   •   "..(if left>0 then string.format("Lượt tới %d:%02d",math.floor(left/60),left%60) else "Sẵn sàng")
    end
    function self:draw(s,available,notice)
        if not panel.Visible then return end
        if not state or state.seq~=s.seq or state.home~=s.home or notice then pending,message=nil,notice end
        state=s
        local bot=s.bot
        if available then
            local w=math.clamp(available.X-12,350,516)
            panel.Size=UDim2.fromOffset(w,292)
            scale.Scale=math.clamp(math.min((available.X-12)/w,(available.Y-12)/292),.1,1)
            for _,o in {header,progress,hint} do o.Size=UDim2.fromOffset(w-28,o.Size.Y.Offset) end
            local cell=math.floor((w-40)/3)
            for _,b in buttons do
                b.obj.Size=UDim2.fromOffset(cell,51)
                b.obj.Position=UDim2.fromOffset(12+(b.col-1)*(cell+8),({60,116,230})[b.row])
                b.obj.TextSize=if w<420 then 12 else 14
            end
        end
        self:tick()
        header.Text=if bot.level==0 then "TRẠM ROBOT  •  Chưa cứu Lumi"
            else cfg.botNames[bot.name].."  •  Cấp "..bot.level.." / 3  •  "..(if bot.mode=="hide" then "Đang ẩn" elseif bot.mode=="home" then "Ở nhà" else "Đi theo")
        name.Text="Tên  ›  "..cfg.botNames[bot.name]
        color.Text="Màu  ›  "..cfg.paint[bot.paint][1]
        color.TextColor3=Color3.fromHex(cfg.paint[bot.paint][2])
        dock.Text=if bot.mode=="follow" then "Về trạm" else "Gọi về"
        hide.Text=if bot.mode=="hide" then "Hiện robot" else "Ẩn robot"
        power.Text=if bot.power then "Đã có điện" else "Cầu dao\nCấp điện"
        upgrade.Text=if bot.level<2 then "Pin plasma\nMở radar" elseif bot.level==2 then "Cảm biến\nMở tay gắp" else "Đã đủ cấp"
        for _,b in {name,dock,hide} do b.TextColor3=if bot.level==0 then T.dim else T.white end
        hint.Text=message or (if bot.level==0 then "Mở rương vòng ngoài, chờ soi một món rồi bấm Cứu Lumi."
            elseif bot.level==1 then "Lắp Pin plasma tại quầy để dò rương. Sưu tập 8 món Index mở màu Cực quang."
            elseif bot.level==2 then "Cấp điện và lắp Cảm biến tại quầy để mở Nhặt giúp."
            else "Nhặt giúp chọn một món đã soi vừa ba lô, ưu tiên giá cao mỗi ô.")
        scan.Text=if pending then "Xác nhận" else "Dò rương"
        scan.BackgroundColor3=if pending then T.gold else T.accent
        scan.TextColor3=T.deep
        back.Text=if pending then "Hủy" else "Đóng"
    end
    function self:show(s,available)
        self:hide()
        panel.Visible=true
        self:draw(s,available)
    end
    return self
end
