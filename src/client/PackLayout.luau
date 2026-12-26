-- Keep one continuous grid for every bag size. Item selection only changes
-- the contents of the footer, never the grid or the pointer coordinates.
local Layout={}
local function place(gui,x,y,w,h)
    gui.Position=UDim2.fromOffset(x,y)
    gui.Size=UDim2.fromOffset(w,h)
end
function Layout.mode(sz)
    if sz.X<sz.Y*.9 then return "portrait" end
    if sz.Y<610 and sz.X>sz.Y*1.47 then return "wide" end
    return "standard"
end

function Layout.commands(v,mode,list)
    local wide=mode=="wide"
    local width=v.footer.Size.X.Offset
    local n=#list
    local cols=if wide then math.min(n,2) else n
    local scale=v.scale.Scale
    local gap=math.ceil(8/scale)
    local cell=math.floor((width-(cols-1)*gap)/cols)
    local h=math.max(if wide then 57 else 48,math.ceil(44/scale))
    for _,b in ipairs(v.controls) do b.Visible=false end
    for i,b in ipairs(list) do
        b.Visible=true
        local col,row=(i-1)%cols,math.floor((i-1)/cols)
        local full=wide and i==n and col==0
        place(b,col*(cell+gap),row*(h+gap),full and width or cell,h)
        local size=if cell<100 then 13 elseif cell<150 then 15 else 17
        local font=math.max(size,math.ceil(14/scale))
        v.skin:caption(b,font,b.Size.X.Offset<font*utf8.len(b.Text)*.55+8)
    end
end

function Layout.apply(v,sz,level,tab)
    if sz.X<=0 or sz.Y<=0 then return end
    local mode=Layout.mode(sz)
    local bagH=(level+4)*59
    local wide,portrait=mode=="wide",mode=="portrait"
    local x,y,bx,by,w,h
    local short=wide and sz.X>=600 and sz.Y<300
    local usableH=sz.Y-(if short then 2 else 18)
    local leftH=if tab=="safe" then 151 elseif tab=="loot" then 296 else 333
    local bh=math.max(bagH,if portrait then 0 else leftH)
    if portrait then
        -- Reserve three touch rows (header, tabs, actions). Give the
        -- action strip the spare width when height limits the grid scale.
        local fixed=leftH+bh+199
        local ratio=math.max(.1,math.min((sz.X-14)/398,(sz.Y-18-135)/fixed))
        local side=math.ceil(44/ratio)
        local row=math.max(48,side)
        y=33+math.max(52,side)+math.max(56,side)
        by=y+leftH+80
        h=by+bh+86+row
        w=math.max(398,math.floor((sz.X-14)*h/math.max(1,sz.Y-18)))
        x=math.floor((w-354)/2)
        bx=x
        place(v.info,12,h-row-70,w-24,54)
        place(v.footer,12,h-row-10,w-24,row)
    elseif wide then
        -- Reserve real screen pixels for the tabs and two action rows.
        -- The two grids keep their original pitch and local X coordinates.
        -- Reclaim padding on very short landscape screens. Keep the cells
        -- and column origins fixed, widening only the right command strip.
        w=if short then 1150 else 1094
        local ratio=math.max(.1,math.min((sz.X-14)/w,(usableH-45)/(bh+(if short then 29 else 43))))
        local gridTop=(if short then 19 else 24)+math.max(54,math.ceil(44/ratio))
        x,y,bx,by=20,gridTop,405,gridTop
        h=by+bh+(if short then 10 else 19)
        local scale=math.max(.1,math.min((sz.X-14)/w,usableH/h,1.23))
        local actions=2*math.max(57,math.ceil(44/scale))+math.ceil(8/scale)
        local footerTop=math.min(257,h-12-actions)
        place(v.info,786,128,w-794,math.min(116,footerTop-140))
        place(v.footer,786,footerTop,w-794,actions)
    else
        x,y,bx,by=30,165,428,165
        w,h=812,by+bh+93
        place(v.info,20,h-66,374,54)
        place(v.footer,418,h-63,374,48)
    end
    local offset=if tab=="vault" then 37 else 0
    place(v.left,x,y+offset,354,295)
    place(v.right,bx,by,354,bagH)
    if tab=="safe" then
        place(v.title,x+135,y,215,36)
        place(v.leftBottom,x,y+(if portrait then 122 else bh-35),354,32)
    elseif tab=="loot" then
        place(v.title,x+4,y+240,346,28)
        -- Tall bags leave room for a second line under the four chest rows.
        local statusH=if portrait then 28 else math.clamp(bh-269,28,62)
        place(v.leftBottom,x+4,y+268,346,statusH)
    else
        place(v.title,x,y,354,34)
    end
    v.glints.Position=v.left.Position
    v.main.Size=UDim2.fromOffset(w,h)
    v.scale.Scale=math.clamp(math.min((sz.X-14)/w,usableH/h),.1,1.23)
    local compact=v.scale.Scale<.8
    v.title.TextSize=math.max(if tab=="safe" then 21 elseif tab=="loot" then 16 else 15,math.ceil(12/v.scale.Scale))
    v.info.TextWrapped=true
    v.info.TextSize=if compact then 15 else 14
    v.leftBottom.TextSize=14
    v.skin:resize(v,mode,w,h,x,y,bx,by,bh)
    v.inspectScale.Scale=math.clamp(math.min((sz.X-14)/418,(sz.Y-18)/478),.1,1.42)
    v.journal:resize(sz,mode=="portrait")
    v.menu:resize(sz)
    return mode
end
return Layout
