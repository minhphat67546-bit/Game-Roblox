-- Keep a continuous grid for every bag size. Only frames move when the
-- display changes orientation. All hit tests use their final screen bounds.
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

function Layout.apply(v,sz,level,tab)
    if sz.X<=0 or sz.Y<=0 then return end
    local mode=Layout.mode(sz)
    local bagH=(level+4)*59
    local w,h
    v.info.TextWrapped=mode~="standard"
    v.title.TextSize=if mode=="standard" then 16 else 14
    v.balance.TextSize=if mode=="standard" then 16 else 14
    v.trash.TextSize=if mode=="standard" then 14 else 13
    v.hint.TextSize=if mode=="portrait" then 13 else 14
    if mode=="portrait" then
        w=418
        local bagY=if tab=="safe" then 268 elseif tab=="loot" then 378 else 419
        local y=bagY+bagH+50
        h=y+195
        place(v.title,12,0,300,42)
        place(v.balance,0,0,0,0)
        place(v.close,316,3,94,36)
        buttons(v.tabs,12,48,94,37,4,6)
        place(v.left,32,92,354,295)
        place(v.leftBottom,32,bagY-50,354,24)
        place(v.bagLabel,32,bagY-26,354,25)
        place(v.right,32,bagY,354,bagH)
        place(v.info,12,y-48,394,46)
        buttons({v.sort,v.auto,v.lock,v.price,v.sound,v.light,v.hint,v.rot,v.flip},12,y,127,40,3,6)
        place(v.trash,12,y+138,194,42)
        place(v.store,212,y+138,194,42)
    elseif mode=="wide" then
        w,h=1068,math.max(404,bagH+52)
        place(v.title,12,0,354,42)
        place(v.balance,744,0,185,42)
        place(v.close,937,3,119,36)
        buttons(v.tabs,12,49,84,37,4,6)
        place(v.left,12,94,354,295)
        place(v.leftBottom,12,335,354,40)
        place(v.bagLabel,378,0,354,42)
        place(v.right,378,44,354,bagH)
        buttons({v.sort,v.auto,v.lock,v.price,v.rot,v.hint,v.sound,v.light,v.trash,v.store,v.flip},744,49,153,42,2,6)
        place(v.info,744,335,312,h-340)
    else
        w,h=776,249+bagH
        place(v.title,16,0,486,48)
        place(v.balance,502,0,157,48)
        place(v.close,666,7,99,34)
        buttons(v.tabs,16,60,86,35,4,3)
        place(v.left,16,108,354,295)
        place(v.leftBottom,17,350,350,48)
        place(v.bagLabel,405,60,352,35)
        place(v.right,403,108,354,bagH)
        place(v.info,16,111+bagH,742,30)
        local y=147+bagH
        place(v.sort,16,y,121,34)
        place(v.auto,143,y,132,34)
        place(v.lock,281,y,124,34)
        place(v.price,411,y,127,34)
        place(v.sound,544,y,103,34)
        place(v.light,653,y,107,34)
        place(v.hint,16,y+45,168,39)
        place(v.rot,190,y+45,92,39)
        place(v.trash,288,y+45,210,39)
        place(v.store,505,y+45,154,39)
        place(v.flip,666,y+45,94,39)
    end
    v.balance.Visible=mode~="portrait"
    v.glints.Position=v.left.Position
    v.inspect.Position,v.inspect.Size=v.store.Position,v.store.Size
    v.bar.Size=UDim2.fromOffset(w,if mode=="standard" then 48 else 42)
    v.main.Size=UDim2.fromOffset(w,h)
    v.scale.Scale=math.clamp(math.min((sz.X-14)/w,(sz.Y-18)/h),.1,1.23)
    v.inspectScale.Scale=math.clamp(math.min((sz.X-14)/418,(sz.Y-18)/478),.1,1.42)
    v.journal:resize(sz,mode=="portrait")
    return mode
end
return Layout
