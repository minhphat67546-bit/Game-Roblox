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
    book.Rotation=-5
    round(el(book,1,6,34,30,ink),5)
    round(el(book,4,9,29,24,Color3.fromHex("99C7E5")),3)
    round(el(book,5,11,28,20,paper),2)
    round(el(book,5,1,34,28,ink),5)
    round(el(book,8,4,28,22,paper),3)
    el(book,12,9,19,3,ink)
    el(book,12,15,13,2,Color3.fromHex("4484A8"))
    el(book,26,22,6,11,ink)
    el(book,27,22,4,9,Color3.fromHex("FFD66D"))
    local word=text(parent,"Index",x+44,y-4,91,44,24,paper,true)
    word.Font=Enum.Font.BuilderSansExtraBold
    local outline=Instance.new("UIStroke",word)
    outline.Color=ink
    outline.Thickness=1.8
    return book,word
end

Journal.insignia=insignia

function Journal.progress(cfg,known)
    local total,counts=0,{}
    for i,chapter in ipairs(cfg.chapters) do
        local n=0
        for _,entry in ipairs(chapter.items) do
            if known and known[entry.code]==true then n+=1 end
        end
        counts[i]=n
        total+=n
    end
    return total,counts
end

-- Cumulative collection only. Selling or dropping an item does not lower rank.
local milestones=require(game:GetService("ReplicatedStorage"):WaitForChild("Gear")).collectorMilestones
local titles={"Nhà thám hiểm","Nhà sưu tập","Thợ săn tinh tú","Bậc thầy quỹ đạo"}
Journal.titles=titles
function Journal.award(count)
    for i=#milestones,1,-1 do
        if count>=milestones[i] then return i,titles[i] end
    end
    return 0,"Tân binh"
end

function Journal.new(parent,ui)
    local cfg,el,text,btn=ui.cfg,ui.el,ui.text,ui.btn
    local style=ui.style
    local hex=Color3.fromHex
    local deep,card,slot,accent,white,dim=ui.deep,ui.card,ui.slot,ui.accent,ui.white,ui.dim
    local overlay=el(parent,0,0,0,0,deep,"TextButton")
    overlay.Modal=true
    overlay.Name="CollectionJournal"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=48
    overlay.Text=""
    overlay.AutoButtonColor=false
    overlay.Visible=false
    overlay.BackgroundTransparency=.36
    local shell=el(overlay,0,0,776,544,deep)
    shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",shell)
    local body=el(shell,0,0,0,0,deep)
    body.Size=UDim2.fromScale(1,1)
    local state={page=1,overlay=overlay,fresh={}}
    -- Only discoveries since the first full profile in this session get a badge.
    function state:record(previous,known)
        if not previous or not known then return end
        for code in pairs(known) do
            if not previous[code] then self.fresh[code]=true end
        end
    end
    local function seenPage()
        if state.showIsles or not overlay.Visible or not cfg.chapters[state.page] then return end
        for _,entry in ipairs(cfg.chapters[state.page].items) do state.fresh[entry.code]=nil end
    end
    function state:resize(sz,portrait)
        local w,h=if portrait then 408 else 806,if portrait then 838 else 560
        local ratio=math.min((sz.X-14)/w,(sz.Y-18)/h)
        -- Reserve 44 screen pixels for the touch target before scaling the
        -- remaining content. The header grows without covering the tabs.
        if ui.input.TouchEnabled then
            -- Reclaim only the outside margin for four rows of 108-unit tiles.
            local margin=if portrait then 18 else math.clamp(sz.Y-257,1,18)
            ratio=math.min(ratio,(sz.Y-margin-45)/(h-42))
        end
        scale.Scale=math.clamp(ratio,.1,1.25)
        local extra=if ui.input.TouchEnabled then math.max(0,math.ceil(44/scale.Scale)-42) else 0
        self.w,self.h=w,h+extra
        shell.Size=UDim2.fromOffset(self.w,self.h)
        if self.portrait~=portrait or self.extra~=extra then
            self.extra=extra
            self.portrait=portrait
            if overlay.Visible then self:show(self.known) end
        end
    end
    function state:hide()
        seenPage()
        overlay.Visible=false
        self.showIsles=false
    end
    style.shell(shell,16)
    -- Only body is cleared when the player changes district or pins an item.
    body.BackgroundTransparency=1
    local function readable(label,base)
        label.TextScaled=true
        label.TextSize=math.clamp(math.ceil(12/scale.Scale),base,24)
        Instance.new("UITextSizeConstraint",label).MaxTextSize=label.TextSize
        return label
    end
    local function bold(parent,s,x,y,w,h,size,color)
        local label=text(parent,s,x,y,w,h,size,color,true)
        label.Font=Enum.Font.BuilderSansBold
        return label
    end
    -- Use the remaining space below each district for a non-interactive
    -- preview of the crystals on the home counter. No separate reward claim.
    local function crystals(x,y,w,h,total,rank)
        local panel=round(el(body,x,y,w,h,hex("272348")),13)
        panel.Name="CrystalGoals"
        style.surface(panel,"mission",13,5)
        local gold=hex("FFE28C")
        bold(panel,"Pha lê căn cứ",0,9,w,26,16,gold)
        local yMid=math.floor(h/2)-8
        for i,goal in ipairs(milestones) do
            local earned=total>=goal
            local tone=hex(({"73E5FC","AF87FF","FFCD55","FF536A"})[i])
            local center=w/2+(i-2.5)*40
            local gem=round(el(panel,center-11,yMid-11,22,22,earned and tone or hex("675D91")),4)
            gem.Rotation=45
            round(el(gem,3,3,16,16,earned and white or hex("272348")),3)
            if earned then round(el(gem,6,6,13,13,tone),2) end
            bold(panel,tostring(goal),center-19,yMid+16,38,21,13,earned and tone or dim)
        end
        local nextGoal=milestones[rank+1]
        local hint=if nextGoal then "Thêm "..(nextGoal-total).." món mới" else "Đủ 4 pha lê!"
        readable(bold(panel,hint,3,h-33,w-6,24,14,white),16).Name="CrystalHint"
    end
    function state:show(known)
        self.known=known or {}
        local total,counts=Journal.progress(cfg,self.known)
        local chapter=cfg.chapters[self.page]
        if not chapter then return end
        overlay.Visible=true
        body:ClearAllChildren()
        local narrow,width=self.portrait,self.w
        local blue=accent
        local extra=self.extra
        local bar=round(el(body,8,8,width-16,54+extra,hex("172F4F")),12)
        style.surface(bar,"teal",12,6,true)
        style.symbol(bar,"book",4,2+extra/2,44)
        local name=style.letter(bold(bar,"Index",49,0,87,48+extra,24,white),2.4)
        name.Name="IndexTitle"
        if not narrow then
            style.letter(bold(bar,"ĐÃ KHÁM PHÁ",160,2+extra/2,139,31,14,white))
            style.letter(bold(bar,total.." / "..#cfg.collection,324,2+extra/2,110,31,18,white))
            local track=round(el(bar,162,36+extra/2,272,9,deep),5)
            round(el(track,0,0,0,0,blue),5).Size=UDim2.fromScale(total/#cfg.collection,1)
        end
        local islands=round(btn(bar,self.showIsles and "Bộ sưu tập" or "Khu phố",
            narrow and 141 or 456,6,narrow and 117 or 167,42+extra,blue,deep,function()
                seenPage()
                self.showIsles=not self.showIsles
                self:show(self.known)
            end),10)
        islands.Name="IslandGuide"
        style.button(islands,"blue",10,math.max(20,math.ceil(12/scale.Scale)))
        if self.showIsles then style.check(islands) end
        islands.TextSize=if narrow then 15 else math.clamp(math.ceil(13/scale.Scale),17,28)
        islands.TextScaled=true
        Instance.new("UITextSizeConstraint",islands).MaxTextSize=islands.TextSize
        local closeWidth=if extra>0 and not narrow then 140 else 112
        local close=round(btn(bar,ui.shortcut("Đóng  [J]"),width-28-closeWidth,6,closeWidth,42+extra,card,white,ui.back),10)
        close.Name="CloseIndex"
        style.button(close,"coral",10,math.max(20,math.ceil(12/scale.Scale)))
        if ui.input.TouchEnabled then close.TextSize=math.clamp(math.ceil(13/scale.Scale),14,29) end
        if self.showIsles then
            local w=math.floor((width-38)/2)
            local dy=if narrow then 163 else 114
            for i,isle in ipairs(cfg.isles) do
                local x=14+((i-1)%2)*(w+10)
                local y=70+extra+math.floor((i-1)/2)*dy
                local title=cfg.areas[isle.area]
                local tone=hex(isle.accent)
                local selected=self.target and self.target.isle==isle
                local tile=round(btn(body,"",x,y,w,dy-6,selected and tone or card,white,function()
                    self.target=if selected then nil else {
                        isle=isle,source=title,row=cfg.spec[isle.area],chest=isle.first,
                    }
                    self:show(self.known)
                end),12)
                tile.Name="Isle"..i
                style.surface(tile,if selected then "mission" else "card",12,6)
                if selected then style.check(tile) end
                local px=narrow and math.floor(w/2)-24 or 17
                local row=cfg.spec[isle.area]
                local image=el(tile,px,narrow and 32 or 25,48,48,nil)
                ui.drawItem(image,row[5],row[1],48,48,false)
                local offset=narrow and 0 or 78
                local room=w-offset
                bold(tile,string.format("%02d  %s",i,title),offset,narrow and 0 or 6,room,30,
                    narrow and 15 or 24,tone:Lerp(white,.34))
                bold(tile,cfg.spec[isle.area][1],offset,narrow and 82 or 36,room,26,
                    narrow and 14 or 21,white)
                bold(tile,selected and "Bỏ ghim" or "Ghim đường đi",offset,narrow and 114 or 63,room,27,
                    narrow and 14 or 20,selected and hex("8FFFF0") or hex("E5EEFF"))
            end
            local footer=bold(body,"Mỗi phố có 2 rương. Theo biển số trên đại lộ.",14,self.h-(narrow and 68 or 39),width-28,narrow and 60 or 34,
                narrow and 14 or 18,accent)
            footer.TextWrapped=true
            return
        end
        for i,section in ipairs(cfg.chapters) do
            local current=i==self.page
            local columns=narrow and 3 or 6
            local pitch=narrow and 130 or 131
            local x=14+((i-1)%columns)*pitch
            local button=round(btn(body,"",x,72+extra+math.floor((i-1)/columns)*58,pitch-7,52,
                current and blue or card,white,function()
                    seenPage()
                    self.page=i
                    self:show(self.known)
                end),10)
            style.surface(button,if current then "teal" else "card",10,6)
            if current then style.check(button) end
            readable(style.letter(bold(button,section.title,2,1,pitch-11,24,14,white),1.6),16)
            local fresh=false
            for _,entry in ipairs(section.items) do
                if self.fresh[entry.code] then fresh=true break end
            end
            local amount=counts[i].." / "..#section.items..(if fresh then " • Mới" else "")
            readable(bold(button,amount,0,24,pitch-7,20,13,current and style.ink or fresh and hex("FFE897") or hex("C4F6FF")),14)
        end
        local top=(narrow and 193 or 136)+extra
        local columns=narrow and 2 or 4
        local dx,dy=if narrow then 193 else 196,if narrow then 141 else 171
        local w,h=dx-10,dy-10
        for i,entry in ipairs(chapter.items) do
            local row=entry.row
            local found=self.known[entry.code]
            local tracked=self.target==entry
            local tone=hex(cfg.colors[entry.grade])
            local x,y=16+((i-1)%columns)*dx,top+math.floor((i-1)/columns)*dy
            local tile=round(btn(body,"",x,y,w,h,found and card:Lerp(tone,.21) or hex("1F1B3D"),white,function()
                self.target=if self.target==entry then nil else entry
                self:show(self.known)
            end),13)
            tile.Name="Card_"..entry.code
            -- Use the status badge for rarity. No second frame around
            -- discovered cards, and no highlights on unknown silhouettes.
            if found then
                style.surface(tile,if tracked then "mission" else "card",13,6)
            else
                style.tray(tile,"muted")
            end
            if tracked then style.check(tile) end
            local band=round(el(tile,3,h-59,w-6,52,hex("191936")),8)
            band.Name="IndexCaptionPlate"
            -- Use the width for landscape art. The price and name plate
            -- starts at h-59, never underneath the bottom of the picture.
            local picture=el(tile,8,5,w-16,h-66,nil)
            picture.Name="IndexArt2D"
            ui.drawItem(picture,row[5],row[1],w-16,h-66,false,not found)
            bold(tile,entry.code,5,5,51,19,12,dim)
            local status=if tracked then "Ghim" elseif self.fresh[entry.code] then "MỚI" elseif found then "Đã có" else "?"
            local tag=readable(bold(tile,status,w-(if tracked then 69 else 55),6,48,21,12,white),14)
            tag.TextColor3=if tracked or found then deep else white
            tag.BackgroundTransparency=0
            tag.BackgroundColor3=tracked and blue or self.fresh[entry.code] and hex("FFDE77") or found and tone or slot
            round(tag,8)
            local title=readable(bold(tile,row[1],5,h-59,w-10,28,16,white),16)
            title.TextWrapped=true
            readable(bold(tile,ui.money(row[2]).." xu",6,h-32,w-60,24,14,hex("FFDA78")),15).Name="IndexPrice"
            readable(bold(tile,row[3].."×"..row[4],w-53,h-32,47,24,14,hex("D9E6FF")),15)
        end
        local rank,title=Journal.award(total)
        local remaining=8-#chapter.items
        if chapter.items[1].chest=="RedDrop" then
            local x,y=if narrow then 16 else 224,if narrow then top+dy+12 else top
            local story=round(el(body,x,y,width-x-20,159,hex("422344")),14)
            style.surface(story,"mission",14,5)
            bold(story,"LÕI XÍCH NHẬT",12,10,width-x-44,33,21,hex("FF98A4"))
            readable(text(story,"Cứ 30 phút, một rương ngoài có thể phát tín hiệu đỏ. Ghim thẻ để biết khu vực khi tín hiệu xuất hiện. Dành sẵn 3 × 2 ô trống nhé!",20,44,width-x-60,105,16,white),17).TextWrapped=true
        elseif remaining>0 then
            local span=math.min(remaining,columns)
            crystals(16+(columns-span)*dx,top+(8/columns-1)*dy,span*dx-10,h,total,rank)
        end
        local footer=round(el(body,14,self.h-72,width-28,58,slot),12)
        local target=self.target
        style.surface(footer,"mission",12,4)
        if target then
            local left=12
            if target.code and self.known[target.code] then
                local image=el(footer,6,3,48,48,nil)
                image.Name="PinnedArt2D"
                ui.drawItem(image,target.row[5],target.row[1],48,48,false)
                left=60
            end
            readable(text(footer,target.row[1].."  •  "..target.source,left,0,width-left-162,54,16,white),16).TextWrapped=true
            local unpin=round(btn(footer,"Bỏ ghim",width-150,5,110,46,card,white,function()
                self.target=nil
                self:show(self.known)
            end),10)
            style.button(unpin,"blue",10,19)
        else
            local nextGoal=milestones[rank+1]
            local detail=if nextGoal then "  •  Mốc tiếp theo "..nextGoal.." món" else "  •  Đủ bộ!"
            readable(bold(footer,title..detail,7,2,width-42,26,15,hex("FFE28C")),17).Name="CollectorTitle"
            readable(bold(footer,"Chạm thẻ để ghim nơi tìm món đồ.",7,28,width-42,25,14,white),16)
        end
    end
    return state
end
return Journal
