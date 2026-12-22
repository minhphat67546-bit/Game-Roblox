-- Secondary controls live on a separate layer. No item can be dragged through it.
local Menu={}

local function radius(gui,px)
    local round=Instance.new("UICorner",gui)
    round.CornerRadius=UDim.new(0,px)
    return gui
end

function Menu.new(panel,ui)
    local el,text,btn=ui.el,ui.text,ui.btn
    local deep,card,slot,white,accent,dim=ui.deep,ui.card,ui.slot,ui.white,ui.accent,ui.dim
    local self={preferences=false}
    local overlay=el(panel,0,0,0,0,Color3.fromHex("02090E"),"TextButton")
    overlay.Name="PackOptions"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=44
    overlay.Text=""
    overlay.AutoButtonColor=false
    overlay.BackgroundTransparency=.22
    overlay.Visible=false
    self.overlay=overlay
    local body=radius(el(overlay,0,0,364,342,deep),14)
    body.Position=UDim2.fromScale(.5,.5)
    body.AnchorPoint=Vector2.new(.5,.5)
    body.Active=true
    local edge=Instance.new("UIStroke",body)
    edge.Color=slot
    edge.Thickness=1.5
    local scale=Instance.new("UIScale",body)
    local heading=text(body,"Tùy chọn",18,6,245,46,19,white)
    heading.Font=Enum.Font.GothamBold
    function self:hide()
        self.preferences=false
        overlay.Visible=false
    end
    overlay.Activated:Connect(function() self:hide() end)
    radius(btn(body,"Xong",266,11,82,36,slot,accent,function() self:hide() end),8)
    local item=el(body,16,58,332,96,nil)
    self.lock=radius(btn(item,"Khóa [L]",0,0,149,42,slot,white,ui.lock),8)
    self.trash=radius(btn(item,"Bỏ",157,0,175,42,card,ui.red,ui.discard),8)
    self.sort=radius(btn(item,"Xếp gọn",0,50,161,38,card,accent,function()
        self:hide()
        ui.sort()
    end),8)
    self.clear=radius(btn(item,"Bỏ chọn",169,50,163,38,card,white,function()
        self:hide()
        ui.clear()
    end),8)
    local more=radius(btn(item,"Tùy chọn",0,96,332,38,card,dim,function()
        self.preferences=true
        self:arrange()
    end),8)
    local settings=el(body,16,58,332,468,nil)
    local switches={}
    local function toggle(id,label,y,callback)
        local row=radius(btn(settings,"",0,y,332,45,card,white,callback),8)
        row.Name=id
        local caption=text(row,label,13,0,210,45,14,white)
        local status=text(row,"",213,0,50,45,13,dim,true)
        local rail=radius(el(row,271,10,48,25,slot),13)
        local knob=radius(el(rail,3,3,19,19,white),10)
        switches[id]=function(on)
            caption.Text=ui.shortcut(label)
            status.Text=if on then "Bật" else "Tắt"
            status.TextColor3=if on then accent else dim
            rail.BackgroundColor3=if on then accent else Color3.fromHex("405760")
            knob.BackgroundColor3=if on then deep else white
            knob.Position=UDim2.fromOffset(if on then 26 else 3,3)
        end
    end
    toggle("AutoPack","Tự xếp khi nhặt nhanh",0,ui.auto)
    toggle("ShowPrices","Giá mỗi ô",51,ui.price)
    toggle("DiscoverySound","Hiệu ứng âm thanh",102,ui.sound)
    toggle("DiscoveryGlow","Ánh sáng đồ vàng, đỏ",153,ui.light)
    toggle("ReduceMotion","Giảm chuyển động",204,ui.motion)
    toggle("LumiHints","Lời nhắc của Lumi",255,ui.lumi)
    toggle("Bodycam","Bodycam  [V]",306,ui.camera)
    toggle("Music","Nhạc nền",357,ui.music)
    local book=radius(btn(settings,"",0,418,332,48,Color3.fromHex("133C4B"),white,function()
        self:hide()
        ui.journal()
    end),8)
    book.Name="OpenIndex"
    local indexLabel=text(book,"Index   [J]",14,0,145,48,16,Color3.fromHex("57DFFF"))
    indexLabel.Font=Enum.Font.GothamBold
    local progress=text(book,"",188,0,136,48,14,white,true)
    function self:resize(sz)
        self.size=sz
        scale.Scale=math.clamp(math.min((sz.X-18)/364,(sz.Y-20)/body.Size.Y.Offset),.1,1.25)
    end
    function self:arrange()
        local selected=self.itemName~=nil and not self.preferences
        settings.Visible=not selected
        item.Visible=selected
        heading.Text=if selected then self.itemName else "Tùy chọn ba lô"
        local y=if self.lock.Visible then 50 else 0
        self.sort.Position=UDim2.fromOffset(0,y)
        self.clear.Position=UDim2.fromOffset(169,y)
        more.Position=UDim2.fromOffset(0,y+46)
        body.Size=UDim2.fromOffset(364,if selected then y+158 else 540)
        if self.size then self:resize(self.size) end
    end
    function self:update(st,selection,canLock,canRemove,perCell,sound,light,count,total,reduced,lumi,bodycam,music)
        switches.AutoPack(st.autoPack)
        switches.ShowPrices(perCell)
        switches.DiscoverySound(sound)
        switches.DiscoveryGlow(light)
        switches.ReduceMotion(reduced)
        switches.LumiHints(lumi)
        switches.Bodycam(bodycam)
        switches.Music(music)
        progress.Text=count.." / "..total.." món   ›"
        self.itemName=selection and selection.it.name
        indexLabel.Text=ui.shortcut("Index   [J]")
        -- The options overlay consumes keyboard input. G is only active on the grid.
        self.sort.Text=if st.canUndo then "Hoàn tác" else "Xếp gọn"
        self.lock.Visible=canLock==true
        self.trash.Visible=canRemove==true
        self.lock.Size=UDim2.fromOffset(if canRemove then 149 else 332,42)
        self:arrange()
    end
    return self
end
return Menu
