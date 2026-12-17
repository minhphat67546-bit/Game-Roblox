-- The journal is a local view of the server's discovery set. Tracking a
-- specimen highlights its usual chest, never the contents of a live roll.
local Journal = {}

-- The shortcut and the journal share one drawn book, with no external image ID.
local function round(f,n)
    local corner=Instance.new("UICorner",f)
    corner.CornerRadius=UDim.new(0,n)
    return f
end

local function insignia(parent,el,text,x,y)
    local ink,paper=Color3.fromHex("102131"),Color3.fromHex("F6FCFF")
    local book=el(parent,x,y,39,37,nil)
    book.Rotation=-9
    round(el(book,1,6,34,30,ink),5)
    round(el(book,4,9,29,24,Color3.fromHex("99C7E5")),3)
    round(el(book,5,11,28,20,paper),2)
    round(el(book,5,1,34,28,ink),5)
    round(el(book,8,4,28,22,paper),3)
    el(book,12,9,19,3,ink)
    el(book,12,15,13,2,Color3.fromHex("4484A8"))
    el(book,26,22,6,11,ink)
    el(book,27,22,4,9,Color3.fromHex("FFD66D"))
    local word=text(parent,"Index",x+44,y-4,91,44,28,paper,true)
    word.Font=Enum.Font.GothamBlack
    local outline=Instance.new("UIStroke",word)
    outline.Color=ink
    outline.Thickness=2.5
end

function Journal.launcher(parent,el,text,btn,open)
    local hex=Color3.fromHex
    local button=round(btn(parent,"",16,0,160,58,hex("062336"),hex("FFFFFF"),open),10)
    button.Name="IndexButton"
    button.AnchorPoint=Vector2.new(0,.5)
    button.Visible=false
    local face=round(el(button,3,3,154,52,hex("0085B3")),7)
    round(el(face,0,0,154,48,hex("15CEF1")),7)
    round(el(face,4,2,146,4,hex("87F6FF")),2)
    for i=0,6 do
        local s=round(el(face,4+21*i,30,15,14,hex("069FC6")),3)
        s.BackgroundTransparency=.62
    end
    insignia(face,el,text,9,7)
    local scale=Instance.new("UIScale",button)
    local function resize(sz,inset,hs,testing,weather)
        local factor=math.clamp(math.min(sz.X/1180,sz.Y/740),.68,1.12)
        scale.Scale=factor
        local top=58+hs*(testing and (weather and 224 or 189) or weather and 156 or 120)
        local x=math.max(14,inset.X+6)
        local y=math.max(sz.Y*.48,top+10+29*factor)
        -- The last Studio simulation control only uses the left half.
        if testing and sz.Y<440 then
            x=14+184*hs
            y=58+(weather and 224 or 155)*hs+29*factor+5
        end
        button.Position=UDim2.fromOffset(x,math.min(y,sz.Y-36*factor))
    end
    return button,resize
end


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
    overlay.BackgroundTransparency=.2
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
        local bar=el(body,0,0,width,56,Color3.fromHex("0B394B"))
        insignia(bar,el,text,15,10)
        text(bar,total.." / "..#cfg.collection.." món",164,0,108,56,15,accent)
        local blue=Color3.fromHex("2CDAF6")
        local track=round(el(bar,narrow and 0 or 290,narrow and 56 or 23,narrow and width or 328,narrow and 5 or 10,deep),6)
        round(el(track,0,0,0,0,blue),6).Size=UDim2.fromScale(total/#cfg.collection,1)
        round(btn(bar,"Đóng  [J]",width-128,8,116,40,slot,white,ui.back),8)

        -- Six source areas with at most seven specimens each.
        for i,section in ipairs(cfg.chapters) do
            local current=i==self.page
            local finished=counts[i]==#section.items
            local columns=narrow and 3 or 6
            local x=16+((i-1)%columns)*125
            local button=btn(body,"",x,68+math.floor((i-1)/columns)*62,119,56,current and blue or card,white,function()
                self.page=i
                self:show(self.known)
            end)
            round(button,7)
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
            round(tile,8)
            round(el(tile,0,7,4,67,found and color or slot),2)
            local picture=el(tile,10,9,63,63,found and slot or deep)
            round(picture,6)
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
