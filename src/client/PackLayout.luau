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
    local gap=6
    local cell=math.floor((width-(cols-1)*gap)/cols)
    local h=if wide then 57 else 48
    for _,b in ipairs(v.controls) do b.Visible=false end
    for i,b in ipairs(list) do
        b.Visible=true
        local col,row=(i-1)%cols,math.floor((i-1)/cols)
        local full=wide and i==n and col==0
        place(b,col*(cell+gap),row*(h+gap),full and width or cell,h)
        b.TextSize=if cell<100 then 13 elseif cell<150 then 15 else 17
        if list[1].Name=="TakeAll" and wide and n==3 then
            -- Put the common touch action in one tall cell, utilities beside it.
            place(b,if i==1 then 0 else cell+gap,if i==3 then h+gap else 0,cell,if i==1 then 2*h+gap else h)
            if i==1 then b.TextWrapped=true b.TextSize=21 end
        elseif b.Name=="TakeAll" then
            b.TextSize=16
        end
    end
end

function Layout.apply(v,sz,level,tab)
    if sz.X<=0 or sz.Y<=0 then return end
    local mode=Layout.mode(sz)
    local bagH=(level+4)*59
    local wide,portrait=mode=="wide",mode=="portrait"
    local x,y,bx,by,w,h
    local leftH=if tab=="safe" then 151 elseif tab=="loot" then 296 else 333
    local bh=math.max(bagH,if portrait then 0 else leftH)
    if portrait then
        w=398
        x,y,bx=22,141,22
        by=y+leftH+80
        h=by+bh+134
        place(v.info,12,h-118,374,54)
        place(v.footer,12,h-58,374,48)
    elseif wide then
        x,y,bx,by=20,84,405,84
        w,h=1032,by+bh+19
        place(v.info,786,128,238,116)
        place(v.footer,786,257,238,120)
    else
        x,y,bx,by=30,165,428,165
        w,h=812,by+bh+93
        place(v.info,20,h-66,374,54)
        place(v.footer,418,h-63,374,48)
    end
    local offset=if tab=="vault" or tab=="shop" then 37 else 0
    place(v.left,x,y+offset,354,295)
    place(v.right,bx,by,354,bagH)
    if tab=="safe" then
        place(v.title,x+135,y,215,36)
        place(v.leftBottom,x,y+(if portrait then 122 else bh-35),354,32)
    elseif tab=="loot" then
        place(v.title,x+4,y+240,346,28)
        place(v.leftBottom,x+4,y+267,346,28)
    else
        place(v.title,x,y,354,34)
    end
    v.glints.Position=v.left.Position
    v.main.Size=UDim2.fromOffset(w,h)
    v.scale.Scale=math.clamp(math.min((sz.X-14)/w,(sz.Y-18)/h),.1,1.23)
    local compact=v.scale.Scale<.8
    v.title.TextSize=if tab=="safe" then 21 elseif tab=="loot" then 16 else 15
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
