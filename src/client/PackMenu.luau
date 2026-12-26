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
    local style=ui.style
    local self={preferences=false}
    local overlay=el(panel,0,0,0,0,Color3.fromHex("02090E"),"TextButton")
    overlay.Name="PackOptions"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=44
    overlay.Text=""
    overlay.AutoButtonColor=false
    overlay.BackgroundTransparency=.32
    overlay.Visible=false
    self.overlay=overlay
    local body=radius(el(overlay,0,0,364,342,deep),14)
    body.Position=UDim2.fromScale(.5,.5)
    body.AnchorPoint=Vector2.new(.5,.5)
    body.Active=true
    style.shell(body,14)
    local scale=Instance.new("UIScale",body)
    local header=radius(el(body,5,4,354,49,white),10)
    header.Size=UDim2.new(1,-10,0,49)
    style.surface(header,"blue",10,6,true)
    local gear=style.symbol(header,"gear",4,2,42)
    local preview=el(header,4,2,42,42,nil)
    preview.Name="SelectionArt2D"
    local shown
    local heading=style.letter(text(header,"Tùy chọn",51,0,201,46,21,white),2)
    heading.TextScaled=true
    Instance.new("UITextSizeConstraint",heading).MaxTextSize=22
    function self:hide()
        self.preferences=false
        overlay.Visible=false
    end
    overlay.Activated:Connect(function() self:hide() end)
    local done=radius(btn(body,"Xong",266,7,82,46,accent,deep,function() self:hide() end),8)
    style.button(done,"coral",8,18)
    local item=el(body,16,62,332,156,nil)
    self.lock=radius(btn(item,"Khóa [L]",0,0,149,46,slot,white,ui.lock),8)
    self.trash=radius(btn(item,"Bỏ",158,0,174,46,card,ui.red,ui.discard),8)
    self.sort=radius(btn(item,"Xếp gọn",0,55,160,46,card,accent,function()
        self:hide()
        ui.sort()
    end),8)
    self.clear=radius(btn(item,"Bỏ chọn",169,55,163,46,card,white,function()
        self:hide()
        ui.clear()
    end),8)
    local more=radius(btn(item,"Tùy chọn",0,110,332,46,card,dim,function()
        self.preferences=true
        self:arrange()
    end),8)
    style.button(self.lock,"purple",8)
    style.button(self.trash,"red",8)
    style.button(self.sort,"green",8)
    style.button(self.clear,"blue",8)
    style.button(more,"blue",8)
    local settings=el(body,16,62,332,488,nil)
    local switches,rows={},{}
    local icons={AutoPack="bag",ShowPrices="coins",DiscoverySound="sfx",DiscoveryGlow="vfx",
        ReduceMotion="low",LunaHints="moon",Bodycam="camera",Music="music"}
    local function toggle(id,label,callback)
        local row=radius(btn(settings,"",0,0,332,46,card,white,callback),8)
        row.Name=id
        table.insert(rows,row)
        local paintRow=style.surface(row,"card",8,3)
        style.symbol(row,icons[id],7,4,36)
        local caption=text(row,label,50,0,195,43,15,white)
        caption.Name="OptionDescription"
        caption.Font=Enum.Font.BuilderSansBold
        caption.TextScaled=true
        Instance.new("UITextSizeConstraint",caption).MaxTextSize=17
        local chip=radius(el(row,251,5,74,34,white),8)
        chip.Name="SwitchFace"
        local paint=style.surface(chip,"teal",8,4)
        local mark=style.check(chip)
        local status=style.letter(text(chip,"",0,0,74,30,16,white,true),1.5)
        switches[id]=function(on)
            caption.Text=ui.shortcut(label)
            status.Text=if on then "Bật" else "Tắt"
            mark.Visible=on
            paintRow(if on then "mission" else "card")
            paint(if on then "teal" else "muted")
        end
    end
    toggle("AutoPack","Tự xếp khi nhặt nhanh",ui.auto)
    toggle("ShowPrices","Giá mỗi ô",ui.price)
    toggle("DiscoverySound","Hiệu ứng âm thanh",ui.sound)
    toggle("DiscoveryGlow","Ánh sáng đồ vàng, đỏ",ui.light)
    toggle("ReduceMotion","Giảm chuyển động",ui.motion)
    toggle("LunaHints","Lời nhắc của Luna",ui.luna)
    toggle("Bodycam","Bodycam  [V]",ui.camera)
    toggle("Music","Nhạc nền",ui.music)
    local book=radius(btn(settings,"",0,440,332,48,Color3.fromHex("133C4B"),white,function()
        self:hide()
        ui.journal()
    end),8)
    book.Name="OpenIndex"
    style.surface(book,"teal",8,6,true)
    style.symbol(book,"book",10,3,40)
    local indexLabel=style.letter(text(book,"Index   [J]",58,0,130,44,18,white))
    local progress=text(book,"",188,0,136,48,14,white,true)
    style.letter(progress,1.4)
    function self:resize(sz)
        self.size=sz
        -- Keep all settings above the fold in landscape without shrinking
        -- eight rows of Vietnamese text to half size. Reuse every button.
        local wide=settings.Visible and sz.X>sz.Y*1.35 and sz.Y<560
        local w=if wide then 708 else 364
        -- On short phones put the existing Index action in the title row.
        -- Five rows of 53 + four gaps of 10 still fit the A06 safe area.
        local short=wide and sz.X>=600 and sz.Y<336
        local pitch=if short then 63 else 55
        local bookY=(if wide then 4 else 8)*pitch
        local h=if short then 306 elseif settings.Visible then 62+bookY+48+8 else self.itemHeight or 226
        body.Size=UDim2.fromOffset(w,h)
        done.Position=UDim2.fromOffset(w-98,if short then 0 else 7)
        done.Size=UDim2.fromOffset(82,if short then 53 else 46)
        settings.Position=UDim2.fromOffset(16,if short then pitch else 62)
        settings.Size=UDim2.fromOffset(w-32,h-70)
        for i,row in ipairs(rows) do
            local column=if wide and i>4 then 1 else 0
            row.Position=UDim2.fromOffset(column*344,((i-1)-column*4)*pitch)
            row.Size=UDim2.fromOffset(332,if short then 53 else 46)
        end
        book.Position=if short then UDim2.fromOffset(256,-pitch) else UDim2.fromOffset(0,bookY)
        book.Size=if short then UDim2.fromOffset(320,53) else UDim2.fromOffset(w-32,48)
        progress.Position=UDim2.fromOffset(if short then 176 else w-176,0)
        scale.Scale=math.clamp(math.min((sz.X-(if short then 12 else 18))/w,(sz.Y-(if short then 2 else 12))/h),.1,1.25)
    end
    function self:show()
        overlay.Visible=true
        self:arrange()
    end
    function self:arrange()
        local selected=self.itemName~=nil and not self.preferences
        local current=if selected and overlay.Visible then self.item else nil
        gear.Visible=current==nil
        preview.Visible=current~=nil
        if current~=shown then
            preview:ClearAllChildren()
            shown=current
            if current then ui.drawItem(preview,current.icon,current.name,42,42,false) end
        end
        settings.Visible=not selected
        item.Visible=selected
        heading.Text=if selected then self.itemName else "Tùy chọn ba lô"
        heading.Font=Enum.Font.BuilderSansExtraBold
        local y=if self.lock.Visible then 55 else 0
        self.sort.Position=UDim2.fromOffset(0,y)
        self.clear.Position=UDim2.fromOffset(169,y)
        more.Position=UDim2.fromOffset(0,y+55)
        self.itemHeight=y+171
        if self.size then self:resize(self.size) end
    end
    function self:update(st,selection,canLock,canRemove,perCell,sound,light,count,total,reduced,luna,bodycam,music)
        switches.AutoPack(st.autoPack)
        switches.ShowPrices(perCell)
        switches.DiscoverySound(sound)
        switches.DiscoveryGlow(light)
        switches.ReduceMotion(reduced)
        switches.LunaHints(luna)
        switches.Bodycam(bodycam)
        switches.Music(music)
        progress.Text=count.." / "..total.." món   ›"
        self.item=selection and selection.it
        self.itemName=self.item and self.item.name
        indexLabel.Text=ui.shortcut("Index   [J]")
        -- The options overlay consumes keyboard input. G is only active on the grid.
        style.write(self.sort,if st.canUndo then "Hoàn tác" else "Xếp gọn")
        self.lock.Visible=canLock==true
        self.trash.Visible=canRemove==true
        self.lock.Size=UDim2.fromOffset(if canRemove then 149 else 332,46)
        self:arrange()
    end
    return self
end
return Menu
