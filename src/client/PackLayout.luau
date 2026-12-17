-- Keep one continuous grid for every bag size. Item selection only changes
-- the contents of the footer, never the grid or the pointer coordinates.
local Layout={}
local function place(gui,x,y,w,h)
    gui.Position=UDim2.fromOffset(x,y)
    gui.Size=UDim2.fromOffset(w,h)
end
local function buttons(list,x,y,w,h,columns,gap)
    for i,b in ipairs(list) do
        place(b,x+(i-1)%columns*(w+gap),y+math.floor((i-1)/columns)*(h+gap),w,h)
    end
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
    local h=if wide then 56 elseif mode=="portrait" then 48 else 40
    for _,b in ipairs(v.controls) do b.Visible=false end
    for i,b in ipairs(list) do
        b.Visible=true
        local col,row=(i-1)%cols,math.floor((i-1)/cols)
        local full=wide and i==n and col==0
        place(b,col*(cell+gap),row*(h+gap),full and width or cell,h)
        b.TextSize=if cell<100 then 13 elseif v.scale.Scale<.8 then 16 else 14
    end
end

function Layout.apply(v,sz,level,tab)
    if sz.X<=0 or sz.Y<=0 then return end
    local mode=Layout.mode(sz)
    local bagH=(level+4)*59
    local w,h
    v.info.TextWrapped=true
    v.title.TextSize=if mode=="standard" then 16 else 14
    v.balance.TextSize=if mode=="standard" then 16 else 14
    if mode=="portrait" then
        w=418
        local bagY=if tab=="safe" then 268 elseif tab=="loot" then 378 else 419
        local y=bagY+bagH+60
        h=y+62
        place(v.title,12,0,300,42)
        place(v.balance,0,0,0,0)
        place(v.close,316,3,94,36)
        buttons(v.tabs,12,46,94,41,4,6)
        place(v.left,32,92,354,295)
        place(v.leftBottom,32,bagY-50,354,24)
        place(v.bagLabel,32,bagY-26,354,25)
        place(v.right,32,bagY,354,bagH)
        place(v.info,14,y-58,390,54)
        place(v.footer,12,y,394,48)
    elseif mode=="wide" then
        w,h=1000,math.max(404,bagH+52)
        place(v.title,12,0,354,42)
        place(v.balance,744,0,144,42)
        place(v.close,890,3,98,36)
        buttons(v.tabs,12,46,84,43,4,6)
        place(v.left,12,94,354,295)
        place(v.leftBottom,12,335,354,40)
        place(v.bagLabel,378,0,354,42)
        place(v.right,378,44,354,bagH)
        place(v.info,748,53,236,108)
        place(v.footer,744,174,244,98)
    else
        w,h=776,182+bagH
        place(v.title,16,0,486,48)
        place(v.balance,502,0,157,48)
        place(v.close,666,7,99,34)
        buttons(v.tabs,16,60,86,35,4,3)
        place(v.left,16,108,354,295)
        place(v.leftBottom,17,350,350,48)
        place(v.bagLabel,405,60,352,35)
        place(v.right,403,108,354,bagH)
        place(v.info,16,113+bagH,374,62)
        place(v.footer,403,125+bagH,354,40)
    end
    v.balance.Visible=mode~="portrait"
    v.glints.Position=v.left.Position
    v.bar.Size=UDim2.fromOffset(w,if mode=="standard" then 48 else 42)
    v.main.Size=UDim2.fromOffset(w,h)
    v.scale.Scale=math.clamp(math.min((sz.X-14)/w,(sz.Y-18)/h),.1,1.23)
    local compact=v.scale.Scale<.8
    v.bagLabel.TextSize=if mode=="standard" then 16 else 15
    v.info.TextSize=if compact then 16 elseif mode=="standard" then 13 else 14
    v.leftBottom.TextSize=if compact then 15 else 13
    v.close.TextSize=if compact then 16 else 14
    for _,tabButton in v.tabs do tabButton.TextSize=if compact then 16 else 14 end
    v.inspectScale.Scale=math.clamp(math.min((sz.X-14)/418,(sz.Y-18)/478),.1,1.42)
    v.journal:resize(sz,mode=="portrait")
    v.menu:resize(sz)
    return mode
end
return Layout
