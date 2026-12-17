-- The journal is a local view of the server's discovery set. Tracking a
-- specimen highlights its usual chest, never the contents of a live roll.
local Journal = {}

function Journal.progress(cfg,known)
    local total,counts=0,{}
    for i,chapter in ipairs(cfg.chapters) do
        local n=0
        for _,entry in ipairs(chapter.items) do
            if known and known[entry.code] then n+=1 end
        end
        counts[i]=n
        total+=n
    end
    return total,counts
end

function Journal.new(parent,ui)
    local cfg,el,text,btn=ui.cfg,ui.el,ui.text,ui.btn
    local hex=Color3.fromHex
    local deep,card,slot,accent,white,dim=ui.deep,ui.card,ui.slot,ui.accent,ui.white,ui.dim
    local overlay=el(parent,0,0,0,0,deep,"TextButton")
    overlay.Name="CollectionJournal"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=48
    overlay.Text=""
    overlay.AutoButtonColor=false
    overlay.Visible=false
    local shell=el(overlay,0,0,776,544,deep)
    shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",shell)
    local body=el(shell,0,0,0,0,deep)
    body.Size=UDim2.fromScale(1,1)
    local state={page=1,overlay=overlay}
    function state:resize(sz,portrait)
        local w,h=if portrait then 400 else 776,if portrait then 882 else 544
        shell.Size=UDim2.fromOffset(w,h)
        scale.Scale=math.clamp(math.min((sz.X-14)/w,(sz.Y-18)/h),.1,1.25)
        if self.portrait~=portrait then
            self.portrait=portrait
            if overlay.Visible then self:show(self.known) end
        end
    end
    function state:hide()
        overlay.Visible=false
    end

    function state:show(known)
        self.known=known or {}
        local total,counts=Journal.progress(cfg,self.known)
        local chapter=cfg.chapters[self.page]
        if not chapter then return end
        overlay.Visible=true
        body:ClearAllChildren()
        local narrow=self.portrait
        local width=narrow and 400 or 776
        local bar=el(body,0,0,width,56,card)
        text(bar,"SỔ SƯU TẬP",16,0,150,56,18,white)
        text(bar,total.." / "..#cfg.collection.." món",164,0,108,56,15,accent)
        local track=el(bar,narrow and 0 or 308,narrow and 56 or 23,narrow and width or 321,narrow and 5 or 10,deep)
        el(track,0,0,0,0,accent).Size=UDim2.fromScale(total/#cfg.collection,1)
        btn(bar,"Trở lại  [J]",width-128,8,116,40,slot,white,function() self:hide() end)

        -- Six source areas with at most seven specimens each.
        for i,section in ipairs(cfg.chapters) do
            local current=i==self.page
            local finished=counts[i]==#section.items
            local columns=narrow and 3 or 6
            local x=16+((i-1)%columns)*125
            local button=btn(body,"",x,68+math.floor((i-1)/columns)*62,119,56,current and accent or card,white,function()
                self.page=i
                self:show(self.known)
            end)
            text(button,section.title,0,4,119,24,13,current and deep or white,true)
            text(button,finished and "Đã đủ" or counts[i].." / "..#section.items,0,27,119,24,13,
                current and deep or finished and accent or dim,true)
        end
        for i,entry in ipairs(chapter.items) do
            local row=entry.row
            local found=self.known[entry.code]
            local tracked=self.target==entry
            local color=hex(cfg.colors[entry.grade])
            local x,y=16+((i-1)%2)*376,136+math.floor((i-1)/2)*87
            if narrow then x,y=16,196+(i-1)*87 end
            local tile=btn(body,"",x,y,368,81,tracked and hex("255349") or card,white,function()
                self.target=if self.target==entry then nil else entry
                self:show(self.known)
            end)
            el(tile,0,0,4,81,found and color or slot)
            local picture=el(tile,10,9,63,63,found and slot or deep)
            if found then
                if not ui.art.thumbnail(picture,row[5],63,78,false) then ui.icon(picture,row[5],7,7,6,false) end
            else
                text(picture,"?",0,0,63,63,28,dim,true)
            end
            text(tile,row[1],84,5,209,25,15,found and color or white)
            text(tile,entry.code,293,5,68,25,13,dim,true)
            text(tile,entry.source.."  •  "..row[3].."×"..row[4],84,30,276,22,13,dim)
            text(tile,found and "Đã nhặt" or "Chưa có",84,52,95,23,13,found and accent or dim)
            text(tile,ui.money(row[2]).." xu",179,52,108,23,13,color)
            text(tile,tracked and "Bỏ ghim" or "Ghim",285,52,79,23,13,accent,true)
        end
        if #chapter.items==1 and chapter.items[1].chest=="RedDrop" then
            text(body,"LÕI XÍCH NHẬT",22,297,width-40,34,18,hex(cfg.colors[6]))
            text(body,"Mỗi 30 phút, một rương ngoài rìa được chọn ngẫu nhiên. Hãy theo dõi thông báo khu vực.",22,340,width-40,62,14,white).TextWrapped=true
            text(body,"Món này chiếm 3 × 2 ô. Hãy chừa chỗ trong balo trước khi đi săn.",22,405,width-40,54,14,dim).TextWrapped=true
        end
        local footer=el(body,16,narrow and 810 or 490,width-32,narrow and 58 or 40,slot)
        local target=self.target
        if target then
            local tip=target.chest=="RedDrop" and "Chờ thông báo khu vực" or "Đã đánh dấu rương trên đảo"
            text(footer,target.row[1].."    /    "..tip,12,0,width-181,narrow and 58 or 40,14,accent).TextWrapped=true
            btn(footer,"Bỏ ghim",width-156,narrow and 12 or 3,121,34,card,white,function()
                self.target=nil
                self:show(self.known)
            end)
        else
            text(footer,total==#cfg.collection and "Bộ sưu tập đã hoàn thành!" or
                "Chạm một món để ghim nơi tìm. Bán hoặc làm rơi đồ vẫn giữ dấu đã nhặt.",10,0,width-52,narrow and 58 or 40,14,accent,true).TextWrapped=true
        end
    end
    return state
end
return Journal
