-- Four districts per page. Inputs only identify a job and a displayed revision.
return function(parent,el,text,btn,T,cfg,money,request,back,track)
    local self={page=1,perPage=4}
    local function round(o)
        Instance.new("UICorner",o).CornerRadius=UDim.new(0,10)
        return o
    end
    local panel=round(el(parent,0,0,548,418,T.deep))
    panel.Name="JobBoard"
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    panel.Visible=false
    panel.Active=true
    self.panel=panel
    local scale=Instance.new("UIScale",panel)
    local title=text(panel,"",16,4,300,30,18,T.white)
    local rank=text(panel,"",16,34,300,22,13,T.accent)
    local help=text(panel,"",16,57,300,32,13,T.gold)
    help.TextWrapped=true
    local rows={}
    local state,confirm
    local function click(i)
        local s=state
        if not panel.Visible or not s or not s.home then return end
        local id=(self.page-1)*self.perPage+i
        if s.jobs.done[tostring(id)] then return end
        local current=s.jobs.id==id
        if current and s.jobs.locked then back() return end
        if current and not s.jobs.source then track() return end
        if (current or s.jobs.id) and confirm~=id then
            confirm=id
            self:draw(s)
            return
        end
        confirm=nil
        request(if current then "finishJob" else "acceptJob",{id=id,day=s.jobs.day},s.seq)
    end
    for i=1,4 do
        local row=round(el(panel,10,94+(i-1)*64,528,60,T.card))
        local name=text(row,"",10,1,300,21,14,T.white)
        local item=text(row,"",10,21,300,19,13,T.dim)
        local pay=text(row,"",10,39,300,19,13,T.gold)
        local action=round(btn(row,"",0,5,104,50,T.accent,T.deep,function() click(i) end))
        action.Name="District"..i
        rows[i]={row=row,name=name,item=item,pay=pay,action=action}
    end
    local quit=round(btn(panel,"Về kho",10,355,96,51,T.card,T.white,back))
    local recall=round(btn(panel,"",0,355,130,51,T.slot,T.white,function()
        if state and state.home and state.evac.phase=="idle" and state.evac.energy>0
            and workspace:GetServerTimeNow()>=state.evac.retry then
            request("recall",0,state.seq)
        end
    end))
    recall.Name="Recall"
    local flip=round(btn(panel,"",0,355,100,51,T.card,T.white,function()
        self.page=self.page%(8/self.perPage)+1
        confirm=nil
        self:draw(state)
    end))
    function self:hide()
        panel.Visible=false
        confirm=nil
    end
    function self:show(s,available)
        self.perPage=if available.Y<375 then 2 else 4
        self.page=math.ceil((s.jobs.id or 1)/self.perPage)
        panel.Visible=true
        self:draw(s,available)
    end
    function self:tick()
        if not panel.Visible then return end
        local e=state.evac
        local waitFor=math.ceil(e.retry-workspace:GetServerTimeNow())
        local canCall=e.phase=="idle" and e.energy>0 and waitFor<=0
        recall.Text=if canCall then "Gọi lại tàu" elseif e.phase~="idle" then "Tàu • "..e.energy.." pin"
            elseif e.energy==0 then "1 pin gọi tàu" else "Gọi sau "..waitFor.."s"
        recall.BackgroundColor3=if canCall then T.gold else T.slot
        recall.TextColor3=if canCall then T.deep else T.white
    end
    function self:draw(s,available)
        if not panel.Visible then return end
        if not state or state.seq~=s.seq or state.jobs.day~=s.jobs.day then confirm=nil end
        state=s
        local jobs=s.jobs
        if available then
            local w=math.clamp(available.X-12,364,548)
            local first=(self.page-1)*self.perPage+1
            self.perPage=if available.Y<375 then 2 else 4
            self.page=math.ceil((confirm or first)/self.perPage)
            local height=162+64*self.perPage
            scale.Scale=math.clamp(math.min((available.X-12)/w,(available.Y-12)/height),.1,1)
            panel.Size=UDim2.fromOffset(w,height)
            for _,label in {title,rank,help} do label.Size=UDim2.fromOffset(w-32,label.Size.Y.Offset) end
            for _,r in rows do
                r.row.Size=UDim2.fromOffset(w-20,60)
                for _,label in {r.name,r.item,r.pay} do label.Size=UDim2.fromOffset(w-150,label.Size.Y.Offset) end
                r.name.TextSize=if w<424 then 12 else 14
                r.item.TextSize=if w<424 then 11 else 13
                r.action.Position=UDim2.fromOffset(w-132,5)
            end
            quit.Position=UDim2.fromOffset(10,height-63)
            flip.Position=UDim2.fromOffset(w-110,height-63)
            recall.Position=UDim2.fromOffset(114,height-63)
            recall.Size=UDim2.fromOffset(w-232,51)
        end
        local pilot,nextGoal=cfg.pilot(s.delivered)
        title.Text="NHIỆM VỤ  •  "..jobs.count.."/8 khu hôm nay"
        rank.Text=pilot.."  •  "..s.delivered..(nextGoal and "/"..nextGoal or "").." pin  •  "..s.flights.." chuyến bay"
        help.Text=if confirm==jobs.id and confirm then "Nộp 1 "..cfg.jobs[confirm].item.." lấy "..money(cfg.jobs[confirm].reward).." xu?"
            elseif confirm then "Đổi nhiệm vụ đang theo dõi? Đồ trong túi vẫn giữ nguyên."
            elseif jobs.locked then "Mở khóa món cần nộp trong kho hoặc túi trước."
            elseif jobs.source then "Đủ đồ • Chọn Nộp rồi xác nhận để đổi lấy xu."
            elseif jobs.id then "Tìm đúng món ở rương đã ghim. Nếu thiếu, chờ đợt mới hoặc đổi việc."
            elseif s.expedition and s.expedition.unlocked then "Đã mở cổng Mặt Trăng cạnh máy chạy • Mỗi khu 1 lần/ngày."
            else "Nhận trước khi nhặt. Mỗi khu 1 lần/ngày • Làm mới lúc 7 giờ VN."
        local last=self.page*self.perPage%8
        flip.Text="Khu "..(last+1).."–"..(last+self.perPage).."  ›"
        for i,r in ipairs(rows) do
            r.row.Visible=i<=self.perPage
            if not r.row.Visible then continue end
            local id=(self.page-1)*self.perPage+i
            local d=cfg.jobs[id]
            local done=jobs.done[tostring(id)]
            local current=jobs.id==id
            r.row.BackgroundColor3=if current then T.slot else T.card
            r.name.Text=d.area.."  •  "..d.name
            r.item.Text=d.source.."  ›  "..d.item
            local waitForLoot=jobs.unavailable[tostring(id)] or s.claimed[d.chest]
            r.pay.Text=money(d.reward).." xu  •  "..(if waitForLoot and not (current and (jobs.source or jobs.locked))
                then "Chờ đợt rương mới" else "gồm "..money(d.bonus).." xu thưởng")
            r.action.BackgroundColor3=if done then T.deep elseif current or confirm==id then T.gold else T.accent
            r.action.TextColor3=if done then T.dim else T.deep
            r.action.Text=if done then "Đã xong" elseif confirm==id then "Xác nhận"
                elseif current then (if jobs.locked then "Về kho" elseif jobs.source then "Nộp" else "Dẫn đường")
                elseif jobs.id then "Đổi việc" else "Nhận"
        end
        self:tick()
    end
    return self
end
