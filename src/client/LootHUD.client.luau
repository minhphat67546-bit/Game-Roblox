-- Last Core • giao diện kiểm kê, cảm ứng hoặc chuột. Tất cả giao dịch do máy chủ quyết định.
local plr=game:GetService("Players").LocalPlayer
local RS=game:GetService("ReplicatedStorage")
local input=game:GetService("UserInputService")
local guiService=game:GetService("GuiService")
local prompts=game:GetService("ProximityPromptService")
local net=RS:WaitForChild("LastCoreEvents")
local cfg=require(RS:WaitForChild("Gear"))
local Grid=require(RS:WaitForChild("SlotGrid"))
local Art=require(script.Parent:WaitForChild("ItemModels"))
local FieldView=require(script.Parent:WaitForChild("FieldView"))
local Feedback=require(script.Parent:WaitForChild("LootFeedback"))
local Menu=require(script.Parent:WaitForChild("PackMenu"))
local PackStyle=require(script.Parent:WaitForChild("PackStyle"))
local Layout=require(script.Parent:WaitForChild("PackLayout"))
local Journal=require(script.Parent:WaitForChild("Journal"))
local orbit=require(script.Parent:WaitForChild("Inspection")).new()
local ui=Instance.new("ScreenGui")
ui.Name="PackHUD"
ui.ResetOnSpawn=false
-- Let Roblox reserve the top bar and physical cutouts together. GetGuiInset
-- alone can report zero side margins even on a notched landscape display.
ui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
ui.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
ui.ClipToDeviceSafeArea=true
ui.DisplayOrder=20
ui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local playerGui=plr:WaitForChild("PlayerGui")
ui.Parent=playerGui
local hex=Color3.fromHex
local FlightHUD=require(script.Parent:WaitForChild("FlightHUD"))
local theme=FlightHUD.theme
local deep,card,slot,accent,white,dim,red,gold=theme.deep,theme.card,theme.slot,theme.accent,theme.white,theme.dim,theme.red,theme.gold
local function shortcut(s)
    if input.TouchEnabled then return (s:gsub("%s*%[%u%]$","")) end
    return s
end
local function el(parent,x,y,w,h,bg,cls)
    local f=Instance.new(cls or "Frame")
    f.BorderSizePixel=0
    f.Size=UDim2.fromOffset(w,h)
    f.Position=UDim2.fromOffset(x,y)
    f.BackgroundTransparency=bg and 0 or 1
    if bg then f.BackgroundColor3=bg end
    f.Parent=parent
    return f
end
local function text(p,s,x,y,w,h,sz,c,center)
    local o=el(p,x,y,w,h,nil,"TextLabel")
    o.Text=s
    o.Font=Enum.Font.GothamMedium
    o.TextSize=sz
    o.TextColor3=c
    o.TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    o.TextTruncate=Enum.TextTruncate.AtEnd
    return o
end
local function btn(p,t,x,y,w,h,bg,c,cb)
    local b=el(p,x,y,w,h,bg,"TextButton")
    b.Text=t b.Font=Enum.Font.GothamBold b.TextSize=14 b.TextColor3=c
    b.Activated:Connect(cb)
    return b
end
local function icon(p,id,x,y,S,turn)
    local r=0
    local masked=type(id)=="string"
    local image=masked and id or cfg.pix[id]
    for row in image:gmatch("[^/]+") do
        local j=1
        while j<=#row do
            local k=j
            local ch=row:sub(j,j)
            repeat j=j+1 until j>#row or row:sub(j,j)~=ch
            if ch~="." then
                local a,b,w,h=k-1,r,j-k,1
                if turn then a,b,w,h=7-b,a,1,w end
                el(p,x+a*S,y+b*S,w*S+.25,h*S+.25,masked and hex("0B1319") or hex(cfg.palette[ch]))
            end
        end
        r=r+1
    end
end
local function money(n)
    local s=tostring(n):reverse():gsub("(%d%d%d)","%1.")
    return (s:reverse():gsub("^%.",""))
end
local st,sel,press,scanner
local active=false
local tab="safe"
local page=1
local grids={}
local bagPlane,bagRevision,bagPrices
local render,close,show,selectTab,rotate,displaySelection,stopSweep,toggleJournal,backJournal,cancelDrag,drain
local flight=FlightHUD.new(ui,el,text,btn,{
    bag=function() show("safe") end,
    index=function() toggleJournal() end,
    test=function(op) net:FireServer(op) end,
    insignia=Journal.insignia,money=money,
})
local hud,index=flight.root,flight.index
index.Visible=false
local ready,actionDelay=0,1
local function act()
    if not st or active or (st.evac and st.evac.aboard) or input:GetFocusedTextBox() or workspace:GetServerTimeNow()<ready then return end
    local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if root and cfg.field.safeMargin(root.Position)<0 then net:FireServer("act") end
end
local action=btn(hud,shortcut("Va chạm  [F]"),0,0,145,51,card,accent,act)
action.Name="FieldAction"
action.Visible=false
action.AnchorPoint=Vector2.new(1,.5)
action.Position=UDim2.new(1,-22,.53,0)
local actionScale=Instance.new("UIScale",action)
Instance.new("UICorner",action).CornerRadius=UDim.new(0,14)
local refill=el(action,10,43,125,4,accent)
Instance.new("UICorner",refill).CornerRadius=UDim.new(0,2)
local function updateAction()
    local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    action.Visible=st~=nil and not active and root~=nil and not (st.evac and st.evac.aboard)
    if not action.Visible then return end
    local style=cfg.field.action(root.Position,st.weapon)
    local remaining=math.max(0,ready-workspace:GetServerTimeNow())
    local color=hex(style.color)
    local suffix=input.TouchEnabled and "" or "   [F]"
    action.Text=if cfg.field.safeMargin(root.Position)>=0 then "An toàn"
        elseif remaining>0 then string.format("%.1f s",remaining) else style.label..suffix
    action.TextColor3=remaining>0 and dim or color
    action.BackgroundColor3=style.damage>0 and hex("542431") or card
    refill.BackgroundColor3=color
    refill.Size=UDim2.fromOffset(125*math.clamp(1-remaining/actionDelay,0,1),4)
end
local curtain=el(ui,0,0,0,0,hex("030C12"))
curtain.Size=UDim2.fromScale(1,1)
curtain.BackgroundTransparency=.33
curtain.Visible=false
-- The CoreGui player list draws above every ScreenGui, regardless of
-- DisplayOrder. Suppress it only for the lifetime of the shared modal layer.
local setInventoryVisible
do
    local starter=game:GetService("StarterGui")
    local list=Enum.CoreGuiType.PlayerList
    local restoreList=false
    local function restore()
        if not restoreList then return end
        if pcall(function() starter:SetCoreGuiEnabled(list,true) end) then
            restoreList=false
        end
    end
    ui.Destroying:Connect(restore)
    setInventoryVisible=function(open)
        if open and not restoreList then
            pcall(function()
                if starter:GetCoreGuiEnabled(list) then
                    starter:SetCoreGuiEnabled(list,false)
                    restoreList=true
                end
            end)
        elseif not open then
            restore()
        end
        curtain.Visible=open
        hud.Visible=not open
        prompts.Enabled=not open
    end
end
local panel=el(curtain,0,0,0,0,nil)
local main=el(panel,0,0,776,544,deep)
main.AnchorPoint=Vector2.new(.5,.5)
main.Position=UDim2.fromScale(.5,.5)
main.Active=true
Instance.new("UICorner",main).CornerRadius=UDim.new(0,14)
local scale=Instance.new("UIScale",main)
local layout,layoutMode
local function resize()
    -- AbsoluteSize already excludes both insets. InputObject.Position and
    -- the grids' AbsolutePosition share the same core-safe origin.
    local available=ui.AbsoluteSize
    if available.X<=0 or available.Y<=0 then return end
    panel.Size=UDim2.fromScale(1,1)
    if layout then
        layoutMode=Layout.apply(layout,available,st and st.packLv or 1,tab)
    end
    flight:resize(available,Vector2.zero,input.TouchEnabled)
    actionScale.Scale=math.clamp(available.X/800,.87,1)
    action.Position=UDim2.new(1,-10,0,math.max(flight.minActionY,available.Y*.53))
end
local function viewportChanged()
    if press then sel=nil cancelDrag() end
    if active and render then render() else resize() end
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(viewportChanged)
-- LandscapeSensor can swap the cutout side without changing the pixel size.
playerGui:GetPropertyChangedSignal("CurrentScreenOrientation"):Connect(viewportChanged)
resize()
local bar=el(main,0,0,776,48,card)
local title=text(main,"",16,0,354,32,16,white)
title.Font=Enum.Font.GothamBold
local balance=text(bar,"",502,0,157,48,16,gold,true)
local closeButton=btn(bar,"ĐÓNG  ×",666,7,99,34,slot,white,function() close(true) end)
Instance.new("UICorner",closeButton).CornerRadius=UDim.new(0,9)
local tabs={}
for i,k in ipairs({"loot","safe","vault","shop"}) do
    local idx=k
    tabs[k]=btn(main,({"Rương","An toàn","Kho","Mua đồ"})[i],16+(i-1)*89,60,86,35,card,white,function() selectTab(idx) end)
    Instance.new("UICorner",tabs[k]).CornerRadius=UDim.new(0,8)
end
local skin=PackStyle.new(main,bar,{tabs.loot,tabs.safe,tabs.vault,tabs.shop},balance,closeButton,el,text)
flight:attachGuide(PackStyle.sprite)
local left=el(main,16,108,354,295,nil)
local right=el(main,403,108,354,295,nil)
local glints=el(main,16,108,354,236,nil)
glints.ZIndex=6
local leftBottom=text(main,"",17,350,350,48,13,dim)
local info=text(main,"",16,405,742,30,14,white)
info.Name="PackHint"
info.TextScaled=true
Instance.new("UITextSizeConstraint",info).MaxTextSize=15
local journal=Journal.new(panel,{input=input,shortcut=shortcut,cfg=cfg,el=el,text=text,btn=btn,deep=deep,card=card,slot=slot,white=white,
    dim=dim,accent=accent,art=Art,icon=icon,money=money,back=function()backJournal()end})
local footer=el(main,0,0,354,40,nil)
footer.Name="PackActions"
local function command(label,bg,fg,fn)
    local b=btn(footer,label,0,0,1,1,bg,fg,fn)
    local corner=Instance.new("UICorner",b)
    corner.CornerRadius=UDim.new(0,12)
    PackStyle.action(b,bg==accent or label=="Xếp gọn [G]" or label=="Gửi cả ba lô")
    b.Visible=false
    return b
end
local rot=command("Xoay [R]",card,white,function() rotate() end)
local store=command("Gửi cả ba lô",card,accent,function()
    if st.home then sel=nil net:FireServer("all",0,st.seq) end
end)
local takeAll=command("Nhặt tất cả",accent,deep,function()
    if tab~="loot" or not st.key or #st.loot==0 then return end
    stopSweep()
    net:FireServer("takeAll",{key=st.key,slot=st.slot,found=st.found},st.seq)
end)
takeAll.Name="TakeAll"
local goHome=command("Về nhà",accent,deep,function()
    if tab~="loot" or not st.bagBlocked then return end
    flight.returning=true
    close(true)
end)
goHome.Name="GoHome"
local queue={}
local take=command("Nhặt [E]",accent,deep,function()
    if sel and sel.src=="loot" and sel.it.order then
        table.insert(queue,sel.it.order)
        drain()
    end
end)
local suggestion
local suggestedEdge=Instance.new("UIStroke")
suggestedEdge.Color=gold
suggestedEdge.Thickness=2.5
local function secure()
    if suggestion and sel and sel.src=="loot" and tab=="loot" then
        stopSweep()
        net:FireServer("move",{src="loot",dst="bag",i=sel.i,key=st.key,slot=st.slot,
            order=sel.it.order,protect=suggestion,quick=true},st.seq)
        return
    end
    if sel and (sel.src=="bag" or sel.src=="safe") then
        local dst=if sel.src=="bag" then "safe" else "bag"
        net:FireServer("move",{src=sel.src,dst=dst,i=sel.i,quick=true},st.seq)
    else
        info.Text="Chọn món trong ba lô để cất vào túi an toàn 2 × 2, hoặc chọn trong túi để lấy ra."
    end
end
local flip=command("Kho 1/2",card,white,function()
    if tab=="vault" then
        page=page%(st.baseLv+1)+1
        if sel and sel.src~="bag" then sel=nil end
        render()
    else secure() end
end)
local perCell=false
local soundEnabled,lightEnabled=true,true
local reduced,lumi=false,true
local function toggleLock()
    if not sel or sel.src=="loot" or (sel.src=="vault" and not st.home) then
        info.Text="Chọn một món của bạn để khóa bán và bỏ."
        return
    end
    net:FireServer("lock",{src=sel.src,i=sel.i},st.seq)
end
local function sortBag()
    if #st.bag==0 then info.Text="Ba lô đang trống." return end
    net:FireServer(st.canUndo and "undo" or "sort",0,st.seq)
end
local sort=command("Xếp gọn [G]",hex("23453F"),accent,sortBag)
local menu=Menu.new(panel,{
    shortcut=shortcut,
    el=el,text=text,btn=btn,deep=deep,card=card,slot=slot,white=white,dim=dim,accent=accent,red=red,
    sort=sortBag,lock=toggleLock,journal=function() toggleJournal() end,
    clear=function() sel=nil cancelDrag() render() end,
    auto=function() net:FireServer("auto",0,st.seq) end,
    price=function() perCell=not perCell render() end,
    sound=function()
        soundEnabled=not soundEnabled
        if not soundEnabled then Feedback.silence() end
        render()
    end,
    motion=function()
        reduced=not reduced
        if reduced then glints:ClearAllChildren() end
        render()
    end,
    lumi=function()
        lumi=not lumi
        render()
    end,
    light=function()
        lightEnabled=not lightEnabled
        if not lightEnabled then glints:ClearAllChildren() end
        render()
    end,
})
local lock,trash=menu.lock,menu.trash
local confirmation
local options=command("Tùy chọn",card,white,function()
    stopSweep()
    cancelDrag()
    displaySelection()
    menu.overlay.Visible=true
end)
local tiles={}
local focus=Instance.new("UIStroke")
focus.Color=accent
focus.Thickness=2.5
local ghost=el(ui,0,0,1,1,accent)
ghost.BackgroundTransparency=.63 ghost.Visible=false ghost.ZIndex=40
local ghostEdge=Instance.new("UIStroke",ghost)
ghostEdge.Thickness=2
local floating=el(ui,0,0,52,52,deep)
floating.Visible=false
floating.ZIndex=42
floating.AnchorPoint=Vector2.new(0,1)
local floatingScale=Instance.new("UIScale",floating)
local floatingIcon=el(floating,0,0,52,52,nil)
local floatingEdge=Instance.new("UIStroke",floating)
floatingEdge.Thickness=2
cancelDrag=function()
    press=nil ghost.Visible=false floating.Visible=false
end
local toast=text(ui,"",0,0,0,48,14,gold,true)
-- Follow the safe viewport even while a notification is already visible.
toast.Size=UDim2.new(1,-16,0,48)
Instance.new("UISizeConstraint",toast).MaxSize=Vector2.new(386,48)
toast.TextWrapped=true
Instance.new("UICorner",toast).CornerRadius=UDim.new(0,12)
toast.AnchorPoint=Vector2.new(.5,.5) toast.Position=UDim2.fromScale(.5,.81)
toast.BackgroundColor3=deep toast.BackgroundTransparency=.05 toast.Visible=false toast.ZIndex=41
local serial=0
local function say(s)
    if active then info.Text=s return end
    serial=serial+1
    local code=serial
    toast.Text=s toast.Visible=true
    task.delay(3,function() if serial==code then toast.Visible=false end end)
end
-- Inspection uses a separate camera. Never place the held model in the inventory state.
local modal=el(panel,0,0,0,0,deep,"TextButton")
modal.Size=UDim2.fromScale(1,1)
modal.Text=""
modal.ZIndex=45
modal.AutoButtonColor=false
modal.Visible=false
modal.BackgroundTransparency=.05
local inspectCard=el(modal,0,0,418,478,card)
inspectCard.AnchorPoint=Vector2.new(.5,.5)
inspectCard.Position=UDim2.fromScale(.5,.5)
local inspectScale=Instance.new("UIScale",inspectCard)
local ribbon=el(inspectCard,0,0,418,4,gold)
local heading=text(inspectCard,"",14,13,390,28,19,white,true)
local subtitle=text(inspectCard,"",14,43,390,24,14,gold,true)
local viewport=el(inspectCard,16,76,386,260,deep,"ViewportFrame")
local cam=Instance.new("Camera")
cam.FieldOfView=34
cam.CFrame=CFrame.new(0,.05,3.68)
cam.Parent=viewport
viewport.CurrentCamera=cam
viewport.Ambient=Color3.fromRGB(185,189,209)
viewport.LightColor=Color3.fromRGB(255,243,218)
viewport.LightDirection=Vector3.new(-1,-1,-.7)
local viewed,model
local function magnify(amount)
    orbit:magnify(amount)
end
btn(inspectCard,"−",16,343,47,36,slot,white,function() magnify(1/1.2) end)
local zoomText=text(inspectCard,"100%",64,343,67,36,14,white,true)
btn(inspectCard,"+",132,343,47,36,slot,white,function() magnify(1.2) end)
local spinButton=btn(inspectCard,"Tạm dừng",186,343,111,36,slot,accent,function() orbit.auto=not orbit.auto end)
btn(inspectCard,"Đặt lại",304,343,98,36,slot,white,function() orbit:reset() orbit.auto=not reduced end)
text(inspectCard,"Kéo để xoay • Cuộn hoặc chụm hai ngón để thu phóng",6,382,406,26,13,dim,true)
local function dismiss()
    modal.Visible=false
    viewed=nil orbit:clear()
    if model then model:Destroy() model=nil end
end
btn(inspectCard,"Quay lại",16,416,154,45,slot,white,dismiss)
local hold=btn(inspectCard,"Cầm trên tay",179,416,223,45,accent,deep,function()
    if viewed then
        net:FireServer("hold",{src=viewed.src,i=viewed.i},st.seq)
        close(true)
    end
end)
local function inspect(src,i)
    local it=st[src][i]
    local id=cfg.displayId(it)
    if not id then return end
    dismiss()
    local request={src=src,i=i}
    viewed=request
    cancelDrag()
    heading.Text=it.name
    subtitle.Text=cfg.grades[it.grade].."    /    "..money(it.value).." xu    /    "..it.w.." × "..it.h
    subtitle.TextColor3=hex(cfg.colors[it.grade])
    ribbon.BackgroundColor3=subtitle.TextColor3
    local held=src=="bag" and st.heldBag==i or src=="safe" and st.heldSafe==i
    hold.Text=held and "Cất khỏi tay" or "Cầm trên tay"
    journal:hide()
    menu:hide()
    modal.Visible=true
    orbit:reset()
    orbit.auto=not reduced
    cam.CFrame=CFrame.new(0,0,3.68)
    zoomText.Text="100%"
    task.spawn(function()
        local ok,m=pcall(Art.model,id)
        if not ok or not m then
            if viewed==request then
                dismiss()
                say("Chưa tải được hình 3D. Bạn vẫn có thể xếp đồ.")
            end
            return
        end
        if viewed~=request then m:Destroy() return end
        model=m
        m.Parent=viewport
    end)
end
viewport.Active=true
viewport.InputBegan:Connect(function(ev)
    if ev.UserInputType==Enum.UserInputType.MouseButton1 or ev.UserInputType==Enum.UserInputType.Touch then
        local key=if ev.UserInputType==Enum.UserInputType.MouseButton1 then "mouse" else ev
        orbit:begin(key,ev.Position.X,ev.Position.Y)
    end
end)
local inspectButton=command("Ngắm 3D",gold,deep,function()
    if sel then inspect(sel.src,sel.i) end
end)

local function trackJob()
    journal.target=nil
    flight.radar=nil
    flight.skipped,flight.toShip,flight.returning=false,false,false
    close(false)
end
local board=require(script.Parent:WaitForChild("JobBoard"))(panel,el,text,btn,theme,cfg,money,
    function(op,arg,seq) net:FireServer(op,arg,seq) end,function() show("vault") end,trackJob)
local missions=command("Nhiệm vụ",accent,deep,function()
    if not st.home or not st.jobs or st.key then return end
    stopSweep()
    cancelDrag()
    main.Visible=false
    board:show(st,ui.AbsoluteSize)
end)
local robot=require(script.Parent:WaitForChild("RobotPanel"))(panel,el,text,btn,theme,cfg,
    function(cmd,seq) net:FireServer("robot",cmd,seq) end,
    function() show("safe") end,
    function() net:FireServer("radar",0,st.seq) end)
local robotMenu=command("Robot",accent,deep,function()
    if not st.bot or st.key then return end
    stopSweep()
    cancelDrag()
    main.Visible=false
    robot:show(st,ui.AbsoluteSize)
end)
local rescue=command("Cứu Lumi",accent,deep,function()
    if not st.key then return end
    stopSweep()
    net:FireServer("robot",{action="rescue",key=st.key,slot=st.slot},st.seq)
end)
local assist=command("Nhặt giúp",accent,deep,function()
    if not st.key then return end
    stopSweep()
    net:FireServer("assist",{key=st.key,slot=st.slot,found=st.found},st.seq)
end)
layout={main=main,bar=bar,title=title,close=closeButton,balance=balance,tabs={tabs.loot,tabs.safe,tabs.vault,tabs.shop},
    left=left,right=right,leftBottom=leftBottom,skin=skin,info=info,footer=footer,glints=glints,
    controls={sort,missions,robotMenu,rescue,assist,rot,store,take,takeAll,goHome,flip,inspectButton,options},menu=menu,
    scale=scale,inspectScale=inspectScale,journal=journal}

local function sizeOf(a)
    if a.turn then return a.it.h,a.it.w end
    return a.it.w,a.it.h
end
local function fits(g,x,y,w,h)
    if not sel or g.k=="loot" or (sel.src=="loot" and g.k~="bag") then return false end
    if not st.home and (sel.src=="vault" or g.k=="vault") then return false end
    if x<1 or y<=g.off or x+w-1>g.cols or y+h-1>g.off+g.rows then return false end
    for i,a in ipairs(st[g.k]) do
        if not (g.k==sel.src and i==sel.i) and x<a.x+a.w and x+w>a.x and y<a.y+a.h and y+h>a.y then return false end
    end
    return true
end
-- The same orientation and cell are used for both preview and release.
local function placement(g,x,y)
    local w,h=sizeOf(sel)
    if fits(g,x,y,w,h) then return true,sel.turn,w,h end
    if w~=h and fits(g,x,y,h,w) then return true,not sel.turn,h,w end
    return false,sel.turn,w,h
end
local function cursor(pos)
    for _,g in ipairs(grids) do
        local p,size=g.f.AbsolutePosition,g.f.AbsoluteSize
        local x,y=Grid.cell(pos.X,pos.Y,p.X,p.Y,size.X,size.Y,g.cols,g.rows,g.off)
        if x then return g,x,y end
    end
end
local function preview(pos)
    local g,x,y=cursor(pos)
    -- One sprite follows the actual pointer continuously. The rectangle snaps
    -- independently and always mirrors the coordinates sent on release.
    local valid,turn,w,h=false,sel.turn,0,0
    if g and g.k~="loot" then valid,turn,w,h=placement(g,x,y) end
    if not floating.Visible or floating:GetAttribute("Turn")~=turn then
        floatingIcon:ClearAllChildren()
        floating:SetAttribute("Turn",turn)
        local it=sel.it
        local rotated=(it.rotated==true)~=turn
        floatingEdge.Color=hex(cfg.colors[it.grade])
        if not Art.thumbnail(floatingIcon,it.icon,52,67,rotated) then
            icon(floatingIcon,it.icon,6,6,5,rotated)
        end
        floating.Visible=true
    end
    floatingScale.Scale=math.clamp(scale.Scale,.7,1.1)
    local origin=ui.AbsolutePosition
    local cx=pos.X-origin.X
    local cy=pos.Y-origin.Y
    floating.Position=UDim2.fromOffset(cx+(cx>ui.AbsoluteSize.X-79 and -70 or 14),cy+(cy<76 and 70 or -14))
    ghost.Visible=g~=nil and g.k~="loot"
    if not ghost.Visible then return end
    local leftPx,topPx,width,height=Grid.rect(x,y,w,h,g.off)
    ghost.Parent=g.f
    ghost.Position=UDim2.fromOffset(leftPx,topPx)
    ghost.Size=UDim2.fromOffset(width,height)
    ghost.BackgroundColor3=valid and accent or red
    ghostEdge.Color=ghost.BackgroundColor3
end
local function at(g,x,y)
    for i,it in ipairs(st[g.k] or {}) do
        if x>=it.x and x<it.x+it.w and y>=it.y and y<it.y+it.h then return i,it end
    end
end
local function commit(g,x,y)
    local valid,turn=placement(g,x,y)
    if not valid then say("Không vừa. Chọn ô trống hoặc xoay món đồ.") return end
    local cmd={src=sel.src,dst=g.k,i=sel.i,x=x,y=y,turn=turn,key=st.key,slot=st.slot}
    net:FireServer("move",cmd,st.seq)
end
local function commands(own,locked,free)
    local list={}
    local function add(button) table.insert(list,button) end
    local personal=sel and (sel.src=="bag" or sel.src=="safe")
    if not sel then
        if tab=="loot" and #st.loot>0 then
            add(if st.blockedThrough and st.blockedThrough>=st.found then goHome else takeAll)
        end
        local bot=st.bot
        if tab=="safe" and bot and not st.key then add(robotMenu) end
        local help=tab=="loot" and bot and bot.personal and bot.level>=3 and bot.mode=="follow" and #st.loot>0
        if tab=="loot" and bot and bot.personal and bot.ready and st.found>0 then
            rescue.Text=if bot.level==0 then "Cứu Lumi" else "Sửa trạm"
            add(rescue)
        end
        if help then add(assist)
        elseif tab=="vault" and st.home and st.jobs and not st.key then add(missions)
        else add(sort) end
        if st.home and (st.core or #st.bag>0) then add(store) end
    elseif sel.src=="loot" and not suggestion then
        if sel.blocked then add(if free>0 and #st.loot>1 then takeAll else goHome)
        else add(take) end
    end
    if tab=="vault" or suggestion or (personal and (sel.src=="safe" or (sel.it.w<=2 and sel.it.h<=2))) then
        add(flip)
    end
    if sel and sel.it.w~=sel.it.h and (own or sel.src=="loot") then add(rot) end
    if personal and cfg.displayId(sel.it) then add(inspectButton) end
    options.Text=if sel then "Thêm" else "Tùy chọn"
    add(options)
    Layout.commands(layout,layoutMode,list)
    local count=Journal.progress(cfg,st.discovered)
    local removable=own and not locked and (st.home or sel.src=="bag")
    menu:update(st,sel,own,removable,perCell,soundEnabled,lightEnabled,count,#cfg.collection,reduced,lumi)
end

-- Compare each goal to actual cash. Unsold loot and locked items are not funds.
local function shopGoals()
    local goals={}
    local function goal(label,price)
        local left=price-st.cash
        table.insert(goals,label.."  •  "..(if left>0 then "Thiếu "..money(left).." xu" else "Đủ xu"))
    end
    for i,weapon in ipairs(cfg.weapons) do
        if not st.owned[tostring(i)] and st.weapon~=i then
            goal(weapon[1],weapon[2])
            break
        end
    end
    local pack=cfg.packFee[st.packLv]
    if pack then goal("Ba lô cấp "..(st.packLv+1),pack) end
    if #goals<2 and cfg.baseFee[st.baseLv] then
        goal("Căn cứ cấp "..(st.baseLv+1),cfg.baseFee[st.baseLv])
    end
    return if #goals>0 then table.concat(goals,"\n") else "Đã nâng tối đa. Chọn vũ khí để trang bị."
end

displaySelection=function()
    focus.Parent=sel and tiles[sel.src] and tiles[sel.src][sel.i] or nil
    local own=sel and sel.src~="loot" and (sel.src~="vault" or st.home)
    local locked=own and sel.it.locked
    suggestion=if sel and tab=="loot" and sel.src=="loot"
        then Grid.suggest(st.bag,st.packLv+4,st.safe,sel.it) else nil
    suggestedEdge.Parent=if suggestion then tiles.bag[suggestion] else nil
    local free=6*(4+st.packLv)
    for _,it in st.bag do free-=it.w*it.h end
    if tab=="loot" then
        if suggestion then
            leftBottom.Text=(input.TouchEnabled and "Cất " or "Q  •  Cất ")..st.bag[suggestion].name.." vào túi an toàn"
            leftBottom.TextColor3=gold
        elseif st.bagBlocked and #st.loot>0 and (not sel or sel.blocked) then
            leftBottom.Text=if free==0 then "Ba lô đầy. Về kho để gửi đồ."
                else "Còn "..free.." ô trống. Thử món nhỏ hơn hoặc về kho."
            leftBottom.TextColor3=gold
        else
            leftBottom.Text=leftBottom:GetAttribute("NormalText") or ""
            leftBottom.TextColor3=leftBottom:GetAttribute("NormalColor") or dim
        end
    end
    if tab~="vault" then
        flip.Text=shortcut(sel and sel.src=="safe" and "Lấy ra [Q]" or "Cất [Q]")
        flip.TextColor3=own and accent or dim
        if suggestion then flip.Text="Cất & nhặt" flip.TextColor3=gold end
    end
    lock.Text=shortcut(locked and "Mở khóa [L]" or "Khóa [L]")
    lock.TextColor3=locked and gold or own and white or dim
    lock.BackgroundColor3=locked and hex("51412B") or card
    confirmation=nil
    trash.BackgroundColor3=st.home and gold or card
    trash.TextColor3=st.home and deep or red
    trash.Text=st.home and (sel and sel.src~="loot" and ("Bán  •  "..money(sel.it.value).." xu") or "Chọn món để bán") or "Bỏ"

    if locked then
        trash.Text="Đã khóa"
        trash.BackgroundColor3=card
        trash.TextColor3=dim
    end
    commands(own,locked,free)
    info.TextSize=if sel then 13 else 14
    if sel then
        local w,h=sizeOf(sel)
        local name=sel.it.name..(locked and "  •  Đã khóa" or "")
        local prices=money(sel.it.value).." xu  •  "..money(Grid.unitValue(sel.it)).." xu/ô"
        local detail=cfg.grades[sel.it.grade].."  "..w.."×"..h
        info.Text=if layoutMode=="wide" then name.."\n"..detail.."\n"..prices
            else name.."\n"..detail.."  •  "..prices
        if sel.it.risk then info.Text=info.Text.."  •  Rủi ro" end
    else
        local help=if tab=="safe" then "Chọn món rồi bấm Thêm để khóa hoặc bỏ."
            elseif tab=="vault" then "Về quầy căn cứ "..st.unit.." để chuyển đồ."
            elseif input.TouchEnabled then "Chạm để nhặt nhanh  •  Kéo để chọn ô"
            else "Kéo thả  •  E nhặt  •  Chuột phải hủy"
        if not flight.skipped and tab=="loot" and st.key:match("^Outer_") and st.cells<2 then
            if flight.visited[st.key] then help="Đã có 1 mảnh. Tìm rương khác hoặc chờ rương này có đồ mới."
            elseif #st.loot==0 and st.scan then help="Chờ kính lúp soi xong món đầu tiên."
            elseif #st.loot>0 then
                help=if input.TouchEnabled then "Chạm vào món vừa soi để lấy 1 mảnh pin." else "Kéo một món vào ba lô để lấy 1 mảnh pin."
            end
        end
        if tab=="shop" then info.Text=shopGoals()
        elseif st.core and st.home then info.Text="Bấm Gửi + pin để giao pin và cất đồ."
        elseif st.core then info.Text="Đang giữ pin lõi. Về kho để giao."
        elseif st.home and not st.baseLit and #st.bag==0 and #st.safe>0 and not (st.jobs and st.jobs.source) then
            info.Text="Chọn An toàn, lấy món ra ba lô rồi Gửi để bật đèn."
        elseif st.home and not st.baseLit and #st.bag>0 then info.Text="Gửi đồ để bật đèn. Đồ vẫn ở trong kho."
        elseif tab=="vault" and st.home and st.jobs and st.jobs.source then info.Text="Nhiệm vụ • Nộp "..cfg.jobs[st.jobs.id].item.." để nhận xu."
        elseif tab=="vault" and st.home and st.jobs and not st.jobs.id and st.jobs.count<8 then info.Text="Mở Nhiệm vụ để chọn khu tiếp theo. Chọn đồ để bán."
        elseif st.home then info.Text="Chọn món rồi bấm Thêm để bán hoặc khóa."
        elseif st.jobs and st.jobs.id and tab=="loot" and st.key==cfg.jobs[st.jobs.id].chest then
            info.Text=if st.jobs.source then "Đủ đồ nhiệm vụ. Về quầy để nộp."
                elseif st.jobs.waiting then "Chưa có món cần tìm. Đổi nhiệm vụ hoặc chờ đợt rương mới."
                else "Nhiệm vụ • Tìm "..cfg.jobs[st.jobs.id].item

        elseif st.bot and st.bot.ready and st.bot.personal and tab=="loot" and st.found>0 and st.bot.level==0 then
            info.Text="Cứu Lumi để mở robot đồng hành. Không tốn ô ba lô."
        else info.Text=help end
    end
end
local function grid(frame,k,w,h,off)
    local step=Grid.step
    local plane=el(frame,0,0,w*step,h*step,nil)
    plane.Name="Grid_"..k
    plane.ClipsDescendants=true
    tiles[k]={}
    table.insert(grids,{k=k,cols=w,rows=h,off=off,f=plane})
    for y=0,h-1 do for x=0,w-1 do
        PackStyle.slot(el,plane,x*step,y*step,step,k=="safe")
    end end
    for i,it in ipairs(st[k] or {}) do
        if it.y>off and it.y<=h+off then
            local color=hex(cfg.colors[it.grade])
            local tx,ty,tw,th=Grid.rect(it.x,it.y,it.w,it.h,off)
            local tile=el(plane,tx,ty,tw,th,nil)
            tiles[k][i]=tile
            PackStyle.tile(el,tile,it,color,tw,th)
            local image=el(tile,3,3,tw-6,th-26,nil)
            local S=math.min(7,math.floor(math.min(tw-6,th-26)/8))
            if not Art.thumbnail(image,it.icon,tw-6,th-11,it.rotated) then
                icon(image,it.icon,(tw-6)/2-4*S,(th-26)/2-4*S,S,it.rotated)
            end
            PackStyle.price(el,text,tile,it,money(if perCell then Grid.unitValue(it) else it.value),tw,th)
        end
    end
    if k=="loot" and st.scan then
        for _,a in ipairs(st.shapes) do
            local focus=a.order==st.found+1
            local w1,h1=a.w*step-2,a.h*step-2
            local f=el(plane,(a.x-1)*step+1,(a.y-1)*step+1,w1,h1,focus and hex("245675") or hex("25335D"))
            Instance.new("UICorner",f).CornerRadius=UDim.new(0,9)
            local shade=math.min(9,math.floor((math.min(w1,h1)-12)/8))
            icon(f,a.mask,w1/2-4*shade,h1/2-4*shade,shade,a.rotated)
            if focus then
                local ed=Instance.new("UIStroke",f) ed.Color=dim ed.Thickness=1
            end
            if focus and st.scan.glass then
                scanner=Feedback.lens(f,w1,h1,st.scan,accent,reduced)
                scanner()
            end
        end
    end
end
local function shop()
    -- A preview is valid only for this rendered balance and revision.
    local proposal
    local function row(y,id,label,sub,fee,enabled,op,number)
        local box=el(left,0,y,354,48,card)
        Instance.new("UICorner",box).CornerRadius=UDim.new(0,9)
        icon(box,id,10,8,4,false)
        text(box,label,51,3,182,21,14,white).Font=Enum.Font.GothamBold
        text(box,sub,51,24,182,20,12,dim)
        local cost=if type(fee)=="number" then fee else 0
        local price=if cost>0 then money(cost).." xu" else fee
        local revision,balanceNow=st.seq,st.cash
        local button
        button=btn(box,price,234,5,114,38,enabled and (balanceNow<cost and gold or accent) or slot,
            enabled and deep or dim,function()
                if not st.home or revision~=st.seq or balanceNow~=st.cash then return end
                if proposal and proposal.button~=button then
                    proposal.button.Text=proposal.price
                    proposal=nil
                end
                if not enabled then say("Không có thay đổi.") return end
                if balanceNow<cost then
                    say(label.."\nThiếu "..money(cost-balanceNow).." xu")
                    return
                end
                if cost>0 and not proposal then
                    proposal={button=button,price=price}
                    button.Text="Xác nhận"
                    say(label.."  •  "..price.."\nCòn lại "..money(balanceNow-cost).." xu")
                    return
                end
                proposal=nil
                button.Text=price
                net:FireServer(op,number,revision)
            end)
        Instance.new("UICorner",button).CornerRadius=UDim.new(0,8)
        button.Name="Buy_"..op..number
    end
    for i,k in ipairs({"base","pack"}) do
        local lv=st[k.."Lv"]
        local fee=cfg[k.."Fee"][lv]
        local cap=k=="base" and (lv+1)*30 or (lv+4)*6
        local add=k=="base" and 30 or 6
        row((i-1)*52,k=="base" and 3 or 12,(k=="base" and "Căn cứ" or "Ba lô").." cấp "..lv,cap..(fee and (" → "..(cap+add)) or "").." ô",fee or "Tối đa",fee~=nil,k,0)
    end
    text(left,"VŨ KHÍ   /   Giữ món đắt nhất khi bị hạ",2,106,351,26,13,gold)
    for i,rowInfo in ipairs(cfg.weapons) do
        local owned=st.owned[tostring(i)]
        row(136+(i-1)*53,rowInfo[3],rowInfo[1],cfg.field.combat[i].damage.." HP  •  Giữ "..i.." món",st.weapon==i and "Đang dùng" or owned and "Trang bị" or rowInfo[2],st.weapon~=i,"weapon",i)
    end
end
render=function()
    if not active or not st then return end
    if robot.panel.Visible then robot:draw(st,ui.AbsoluteSize) return end
    if board.panel.Visible then
        if st.home then board:draw(st,ui.AbsoluteSize) else close(false) end
        return
    end
    if not main.Visible then resize() return end
    if tab=="loot" and not st.key then tab="safe" end
    if tab=="shop" and not st.home then tab="vault" end
    resize()
    sort.Text=shortcut(st.canUndo and "Hoàn tác [G]" or "Xếp gọn [G]")
    rot.Text=shortcut("Xoay [R]")
    take.Text=shortcut("Nhặt [E]")
    sort.BackgroundColor3=st.canUndo and gold or accent
    -- Scan progress never changes the bag revision. Preserve its hit targets
    -- and existing thumbnails through each discovery and tab change.
    focus.Parent=nil
    suggestedEdge.Parent=nil
    ghost.Parent=nil
    ghost.Visible=false
    local reuse=bagPlane and bagRevision==st.seq and bagPrices==perCell
    left:ClearAllChildren()
    if not reuse then right:ClearAllChildren() end
    grids={}
    tiles=if reuse then {bag=tiles.bag} else {}
    scanner=nil
    local used,total=0,0
    for _,it in ipairs(st.bag) do used=used+it.w*it.h total=total+it.value end
    skin:update(layout,tabs[tab],used,(4+st.packLv)*6,money(total),money(st.cash),st.packLv,perCell)
    leftBottom.TextColor3=dim
    leftBottom.Visible=tab~="vault" and tab~="shop"
    flip.TextColor3=white
    flip.Text="Kho "..page.."/"..(st.baseLv+1)
    store.Text=if st.core then "Gửi + pin" elseif not st.baseLit then "Gửi + đèn" else "Gửi cả ba lô"
    title.TextColor3=tab=="safe" and accent or white
    if tab=="loot" then
        local location=st.label:gsub("^.-/%s*","")
        title.Text=location.."  •  "..(st.scan and (st.scan.glass and "Đang soi " or "Phát hiện ") or "Đã tìm ")..st.found.."/"..st.total
        grid(left,"loot",6,4,0)
        leftBottom.Text=st.scan and "Đồ càng hiếm, thời gian soi càng lâu." or (#st.loot==0 and "Rương trống." or "Đồ chưa lấy ở lại đến đợt tiếp theo.")
        local recent=st.loot[#st.loot]
        if recent and recent.order==st.found then
            local entry=cfg.byIcon[recent.icon]
            local new=entry and not (st.discovered and st.discovered[entry.code])
            leftBottom.Text=(new and "MỚI  •  " or "")..recent.name.."  •  "..cfg.grades[recent.grade].."  •  "..money(recent.value).." xu"
            leftBottom.TextColor3=hex(cfg.colors[recent.grade])
        end
        leftBottom:SetAttribute("NormalText",leftBottom.Text)
        leftBottom:SetAttribute("NormalColor",leftBottom.TextColor3)
    elseif tab=="safe" then
        title.Text="Túi an toàn"
        grid(left,"safe",2,2,0)
        skin:safe(left,lumi)
        leftBottom.Text=(st.persist and "Tự lưu  •  " or "Lưu trong phiên  •  ").."Đã giao "..st.delivered.." pin lõi."
    elseif tab=="shop" then
        title.Text="CĂN CỨ "..st.unit.."   /   CỬA HÀNG"
        shop()
    else
        local filled=0
        for _,it in ipairs(st.vault) do filled=filled+it.w*it.h end
        title.Text="Kho "..st.unit.." cấp "..st.baseLv.."  •  "..filled.."/"..((st.baseLv+1)*30).." ô"..(st.home and "" or "  •  Chỉ xem")
        grid(left,"vault",6,5,(page-1)*5)
    end
    if reuse then
        table.insert(grids,bagPlane)
    else
        grid(right,"bag",6,4+st.packLv,0)
        bagPlane,bagRevision,bagPrices=grids[#grids],st.seq,perCell
    end
    displaySelection()
    if sel and press and press.last then preview(press.last) end
end
selectTab=function(k)
    if k=="shop" and not st.home then say("Về quầy căn cứ "..st.unit.." để mua và nâng cấp.") return end
    if k=="loot" and not st.key then say(input.TouchEnabled and "Đến gần rương và giữ nút mở." or "Hãy tới gần rương và giữ E.") return end
    if sel and sel.src~="bag" then sel=nil end
    glints:ClearAllChildren()
    tab=k page=1 render()
end
rotate=function()
    if not sel then say("Chọn vật phẩm trước.") return end
    sel.turn=not sel.turn
    if press and press.last then preview(press.last) end
    displaySelection()
end
-- Bind the second press to the visible item and current inventory revision.
trash.Activated:Connect(function()
    if not menu.overlay.Visible or menu.preferences or not trash.Visible or not sel or sel.it.locked then return end
    local op=if st.home then "sell" else "discard"
    if confirmation and confirmation.selection==sel and confirmation.seq==st.seq
        and confirmation.op==op and os.clock()<confirmation.expires then
        confirmation=nil
        menu:hide()
        net:FireServer(op,if st.home then {src=sel.src,i=sel.i} else sel.i,st.seq)
        return
    end
    local pending={selection=sel,seq=st.seq,op=op,expires=os.clock()+3.5}
    confirmation=pending
    local original=trash.Text
    trash.Text=if st.home then "Xác nhận bán" else "Bỏ hẳn?"
    task.delay(3.5,function()
        if confirmation==pending then
            confirmation=nil
            trash.Text=original
        end
    end)
end)
local sweeping,lastOrder=false,nil
local pending
stopSweep=function()
    sweeping=false lastOrder=nil pending=nil
    table.clear(queue)
end
show=function(k)
    if st and st.evac and st.evac.aboard then return end
    board:hide()
    robot:hide()
    stopSweep()
    menu:hide()
    journal:hide()
    dismiss()
    if not st then return end
    action.Visible=false
    main.Visible=true index.Visible=false
    active=true tab=k page=1 sel=nil cancelDrag()
    toast.Visible=false
    setInventoryVisible(true)
    render()
end
close=function(tell)
    board:hide()
    robot:hide()
    Feedback.silence()
    glints:ClearAllChildren()
    stopSweep()
    menu:hide()
    journal:hide()
    dismiss()
    active=false
    setInventoryVisible(false)
    index.Visible=st~=nil
    sel=nil cancelDrag() scanner=nil
    if tell and st and st.key then net:FireServer("close") end
end
backJournal=function()
    if main.Visible then journal:hide() else close(false) end
end
toggleJournal=function()
    if not st or (st.evac and st.evac.aboard) then return end
    if journal.overlay.Visible then backJournal() return end
    flight.radar=nil
    menu:hide()
    if not active then
        -- Open from the island without constructing a bag behind the journal.
        active=true
        main.Visible=false index.Visible=false action.Visible=false
        toast.Visible=false
        setInventoryVisible(true)
        resize()
    end
    stopSweep()
    cancelDrag()
    journal:show(st.discovered)
end
local function point(k)
    return k==Enum.UserInputType.MouseButton1 or k==Enum.UserInputType.Touch
end
-- Removing a chest item changes its array index. Resolve each queued order
-- against the newest server state rather than sending multiple stale indices.
drain=function()
    if pending or #queue==0 then return end
    if not active or tab~="loot" or modal.Visible or not st.key then stopSweep() return end
    while #queue>0 do
        local order=table.remove(queue,1)
        for i,it in ipairs(st.loot) do
            if it.order==order then
                local request={src="loot",dst="bag",i=i,key=st.key,slot=st.slot,quick=true}
                local attempt={request=request,order=order,seq=st.seq}
                pending=attempt
                net:FireServer("move",request,st.seq)
                task.delay(2,function() if pending==attempt then stopSweep() end end)
                return
            end
        end
    end
end
local function quick(pos)
    if not active or tab~="loot" or modal.Visible or not st.key or not pos then return end
    local g,x,y=cursor(pos)
    if not g or g.k~="loot" then return end
    local i,it=at(g,x,y)
    if not it or it.order==lastOrder then return end
    lastOrder=it.order
    sel=nil cancelDrag()
    displaySelection()
    table.insert(queue,it.order)
    drain()
end
input.InputBegan:Connect(function(ev,used)
    if robot.panel.Visible then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then show("safe") end
        return
    end
    if board.panel.Visible then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then show("vault") end
        return
    end
    if modal.Visible then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then dismiss() end
        return
    end
    if ev.KeyCode==Enum.KeyCode.J and not used and not input:GetFocusedTextBox() then toggleJournal() return end
    if journal.overlay.Visible then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then backJournal() end
        return
    end
    if menu.overlay.Visible then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then menu:hide() end
        return
    end
    if active and ev.UserInputType==Enum.UserInputType.MouseButton2 then
        stopSweep()
        sel=nil cancelDrag() render() return
    end
    if active and not press and not input:GetFocusedTextBox() then
        if ev.KeyCode==Enum.KeyCode.Q then secure() return end
        if ev.KeyCode==Enum.KeyCode.L then toggleLock() return end
        if ev.KeyCode==Enum.KeyCode.G then sortBag() return end
    end
    if active and ev.KeyCode==Enum.KeyCode.E and not input:GetFocusedTextBox() then
        sweeping=true lastOrder=nil
        -- Read the current pointer after rotation. Only the raw mouse uses
        -- physical screen coordinates. Movement events already match the grid.
        quick(input:GetMouseLocation()+guiService:GetInsetArea(Enum.ScreenInsets.None).Min)
        return
    end
    if not active and not used and (ev.KeyCode==Enum.KeyCode.F or ev.KeyCode==Enum.KeyCode.ButtonR2) then
        act()
        return
    end
    if ev.KeyCode==Enum.KeyCode.B and not used then
        if active then close(true) else show("safe") end
    elseif ev.KeyCode==Enum.KeyCode.R and active and not used then rotate()
    elseif active and not press and point(ev.UserInputType) then
        local g,x,y=cursor(ev.Position)
        if not g then return end
        local i,it=at(g,x,y)
        if sel and g.k~="loot" and not it then
            commit(g,x,y)
            return
        end
        if i then
            if not sel or sel.src~=g.k or sel.i~=i then sel={src=g.k,i=i,it=it,turn=false} end
            press={input=ev,pos=ev.Position}
            displaySelection()
        elseif g.k=="loot" then say("Đợi kính lúp quét xong rồi chọn món.") end
    end
end)
local function within(ev)
    return press and (press.input==ev or (press.input.UserInputType==Enum.UserInputType.MouseButton1 and ev.UserInputType==Enum.UserInputType.MouseMovement))
end
input.InputChanged:Connect(function(ev)
    local isMouse=ev.UserInputType==Enum.UserInputType.MouseMovement
    if modal.Visible then
        if ev.UserInputType==Enum.UserInputType.MouseWheel then
            magnify(1.16^ev.Position.Z)
        else
            orbit:move(if isMouse then "mouse" else ev,ev.Position.X,ev.Position.Y,viewport.AbsoluteSize.X)
        end
        return
    end
    if isMouse and sweeping then quick(ev.Position) return end
    if not sel or not within(ev) then return end
    if not press.last and (ev.Position-press.pos).Magnitude<5 then return end
    press.last=ev.Position
    preview(ev.Position)
end)
input.InputEnded:Connect(function(ev)
    if modal.Visible then orbit:finish(if ev.UserInputType==Enum.UserInputType.MouseButton1 then "mouse" else ev) end
    if ev.KeyCode==Enum.KeyCode.E then sweeping=false lastOrder=nil end
    if not press or ev~=press.input then return end
    if sel and press.last and ev.UserInputState~=Enum.UserInputState.Cancel then
        local g,x,y=cursor(ev.Position)
        if g and g.k~="loot" then commit(g,x,y) end
    elseif sel and sel.src=="loot" and ev.UserInputType==Enum.UserInputType.Touch
        and ev.UserInputState~=Enum.UserInputState.Cancel then
        lastOrder=nil
        quick(ev.Position)
    end
    cancelDrag()
end)
input.WindowFocusReleased:Connect(function()
    orbit:clear() stopSweep()
    cancelDrag()
end)
local chests,lockers,signs={},{},{}
local function tag(part,txt,color,range,offset)
    local gui=Instance.new("BillboardGui")
    gui.Name="LocationTag"
    gui.Adornee=part
    gui.Size=UDim2.fromOffset(138,26)
    gui.AlwaysOnTop=true gui.MaxDistance=range
    gui.StudsOffsetWorldSpace=Vector3.new(0,offset,0)
    local t=text(gui,txt,0,0,138,26,13,color,true)
    t.BackgroundTransparency=.12 t.BackgroundColor3=deep
    Instance.new("UICorner",t).CornerRadius=UDim.new(0,9)
    gui.Parent=part
    return gui
end
local marker,markerKey
local function update()
    if not st then return end
    local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    for k,m in pairs(lockers) do
        -- At the dock the illuminated ID is readable. Keep the waypoint off the chart.
        local lid=m.tag.Adornee
        m.tag.Enabled=st.unit==k and lid~=nil and (not root or (root.Position-lid.Position).Magnitude>65)
        m.prompt.Enabled=st.unit==k
    end
    local returning=flight:route(st,journal.target)
    board:tick()
    robot:tick()
    local ship=st.evac and (flight.toShip or st.evac.aboard)
    local target=not returning and not ship and (flight.radar or journal.target) or nil
    if not target and not returning and not ship and not flight.skipped and st.jobs and st.jobs.id and not st.jobs.source then
        local job=cfg.jobs[st.jobs.id]
        target={chest=job.chest,source=job.source,row={job.item},job=job}
    end
    local nearest
    if root and not ship and not target and not returning and not flight.skipped then
        nearest=FlightHUD.nearest(st,flight.visited,chests,root.Position)
    end
    local waitingForLoot=target and target.job and (st.jobs.waiting or st.claimed[target.chest])
    local key=if waitingForLoot then nil else target and target.chest or nearest and nearest.key
    local canOpen=false
    local destination=returning and (lockers[st.unit] and lockers[st.unit].tag.Adornee or st.counter and {Position=st.counter}) or nil
    if ship then destination=if st.evac.aboard then nil else {Position=st.evac.position}
    elseif target and target.radar then destination={Position=target.position}
    elseif target and target.job and not waitingForLoot and st.jobs.position then destination={Position=st.jobs.position} end
    if marker and (active or key~=markerKey or not marker.Parent) then
        marker:Destroy()
        marker=nil
    end
    for _,v in ipairs(chests) do
        if not v.lid.Parent or not v.prompt.Parent then continue end
        if v.key==key then destination=v.lid end
        if not active and v.key==key and not marker then
            marker=tag(v.lid,"ĐÃ GHIM",gold,820,5.5)
            markerKey=key
            marker.Size=UDim2.fromOffset(212,30)
            marker:FindFirstChildOfClass("TextLabel").Size=UDim2.fromScale(1,1)
        end
        if v.key==key and marker then
            local distance=root and math.floor((v.lid.Position-root.Position).Magnitude+.5)
            local status
            if target then
                status=if st.claimed[key] then "Đã lấy" elseif v.kind=="Core" and not st.active then "Lõi đóng" else target.source
            else
                status=if v.kind=="Outer" then "▼  RƯƠNG" elseif v.kind=="Core" then "▼  LÕI" else "▼  PHÒNG MÁY"
            end
            marker:FindFirstChildOfClass("TextLabel").Text=status..(distance and "  •  "..distance.." stud" or "")
        end
        local ok=not st.claimed[v.key]
        local off=v.kind=="Core" and not st.active
        local good=true
        if root then
            local pt=v.lid.CFrame:PointToObjectSpace(root.Position)
            if v.kind=="Outer" then
                good=math.abs(pt.X+16.5*v.side)<22.5 and pt.Z> -5 and pt.Z<9.7
            elseif v.kind=="Inner" then good=math.abs(pt.X+5)<14 and pt.Z> -4.9 and pt.Z<7.3 end
        end
        if v.key==key then canOpen=ok and good and not off end
        v.prompt.Enabled=ok and good
        v.prompt.ActionText=off and "Chưa đến giờ" or v.kind~="Outer" and st.cells<2 and "Cần 2 mảnh pin" or "Lục tìm"
        v.lid.Color=(not ok or off) and slot or v.base
        for _,part in ipairs(v.neon) do part.LocalTransparencyModifier=(not ok or off) and .95 or 0 end
    end
    flight:render(st,cfg,workspace:GetServerTimeNow(),root and cfg.field.inCore(root.Position),
        destination,root,input.TouchEnabled,target,canOpen,lumi)
end
net.OnClientEvent:Connect(function(data)
    if data.effect then
        if data.effect=="strike" then
            FieldView.strike(data)
            Art.swing(data.actor,data.weapon)
        end
        if not data.actor or data.actor==plr.UserId then
            ready=data.ready
            actionDelay=math.max(.01,ready-workspace:GetServerTimeNow())
            say(data.msg)
        end
        return
    end
    local reveal=active and tab=="loot" and not journal.overlay.Visible and not menu.overlay.Visible and not modal.Visible and Feedback.discovery(st,data)
    local pickup=active and tab=="loot" and Feedback.pickup(st,data)
    journal:record(st and st.discovered,data.discovered)
    if not st or st.seq~=data.seq then
        if journal.overlay.Visible then journal:show(data.discovered) end
        dismiss() cancelDrag()
        if menu.overlay.Visible and not menu.preferences and sel and data.event~="locked" then menu:hide() end
        if data.event=="locked" and sel and data[sel.src] and data[sel.src][sel.i] then
            sel.it=data[sel.src][sel.i]
        else
            sel=nil
        end
    end
    -- A rejected quick pickup leaves the attempted item selected so touch
    -- players can see its value and any safe-pocket option.
    if data.event=="notice" and pending and pending.seq==data.seq and active and not press and not sel and tab=="loot" then
        local attempt=pending.request
        local it=data.loot and data.loot[attempt.i]
        if attempt.key==data.key and attempt.slot==data.slot and it and it.order==pending.order then
            sel={src="loot",i=attempt.i,it=it,turn=false,blocked=data.bagBlocked}
        end
    end
    -- A partial batch can leave several shapes behind. Highlight a useful
    -- swap among the items visible at the tap, without sending another move.
    if data.blockedThrough and active and tab=="loot" and not press and (not sel or sel.blocked)
        and data.key==st.key and data.slot==st.slot then
        sel=nil
        for i,it in ipairs(data.loot) do
            if it.order<=data.blockedThrough and Grid.suggest(data.bag,data.packLv+4,data.safe,it) then
                sel={src="loot",i=i,it=it,turn=false,blocked=true}
                break
            end
        end
    end
    local firstLight=st and not st.baseLit and data.baseLit and data.event=="moved" and data.jobs and not data.jobs.id
    local gotJob=st and data.jobs and data.jobs.source and not (st.jobs and st.jobs.source) and data.event=="moved"
    local firstCell=st and st.cells==0 and data.cells==1 and data.event=="moved"
    FlightHUD.record(flight.visited,st,data)
    if flight.radar and (data.event=="search" or data.event=="death" or data.claimed[flight.radar.chest]
        or (st and st.reset~=data.reset) or data.bot.mode~="follow") then flight.radar=nil end
    st=data
    if not active then index.Visible=true end
    FieldView.weather(data.disaster,data.coreNext)
    local rank,titleName=Journal.award(Journal.progress(cfg,data.discovered))
    FieldView.award(data.unit,rank,titleName,data.baseLit,data.baseLv,data.bot and data.bot.power)
    if data.evac and data.evac.aboard then
        if active then close(false) end
        index.Visible=false
    elseif data.event=="radar" and robot.panel.Visible then
        flight.radar=data.radar
        flight.returning,flight.toShip=false,false
        close(false)
    elseif data.event=="jobAccepted" then trackJob()
    elseif data.event=="jobDone" then
        if active and data.home then show("vault") end
    elseif data.event=="search" then show("loot")
    elseif data.event=="sample" then show("safe")
    elseif data.event=="locker" then show("vault")
    elseif data.event=="death" or data.event=="end" then close(false)
    elseif active then render() end
    update()
    if data.msg then
        if robot.panel.Visible then
            if data.event=="notice" or data.event=="robot" then robot:draw(st,ui.AbsoluteSize,data.msg) end
        elseif board.panel.Visible then
            if data.event=="notice" then show("vault") say(data.msg) end
        elseif active and tab=="loot" and sel and sel.blocked and suggestion then
            say(data.msg.."\nNhặt "..sel.it.name.." • "..money(sel.it.value).." xu")
        elseif firstLight then say("Đã bật đèn! Mở Nhiệm vụ để chọn khu mới và kiếm thêm xu.")
        elseif gotJob then say("Đã có "..cfg.jobs[data.jobs.id].item..". Về quầy → Nhiệm vụ → Nộp.")
        elseif active and tab=="loot" and not flight.skipped and firstCell then
            say(data.msg.."\nTìm rương khác hoặc chờ rương này có đồ mới.")
        else say(data.msg) end
    end
    if pickup and active and tab=="loot" then
        local color=hex(cfg.colors[pickup.grade])
        if not data.blockedThrough then
            leftBottom.Text="Đã nhặt  •  "..pickup.name.."  •  "..cfg.grades[pickup.grade]
            leftBottom.TextColor3=color
        end
        -- Both server transfer paths append the incoming item, even after packing.
        local tile=tiles.bag[#st.bag]
        if tile and lightEnabled and not reduced and pickup.grade>=5 then
            Feedback.glow(tile,0,0,tile.Size.X.Offset,tile.Size.Y.Offset,color,pickup.grade)
        end
    end
    if reveal then
        if soundEnabled then Feedback.play(reveal.grade) end
        if lightEnabled and not reduced and reveal.grade>=5 then
            local x,y,w,h=Grid.rect(reveal.x,reveal.y,reveal.w,reveal.h,0)
            Feedback.glow(glints,x,y,w,h,hex(cfg.colors[reveal.grade]),reveal.grade)
        end
    end
    if active and data.inspect then stopSweep() inspect("bag",data.inspect) end
    if pending and (data.event=="moved" or data.event=="notice") then
        local request=pending
        task.delay(.06,function()
            if pending==request then pending=nil drain() end
        end)
    end
end)
local function sync()
    net:FireServer("sync",input.TouchEnabled and "Touch" or input.KeyboardEnabled and "Keyboard" or "Other")
end
sync()
game:GetService("RunService").RenderStepped:Connect(function(dt)
    updateAction()
    if st and st.bot then FieldView.robot:step(st,cfg,dt,reduced,active) end
    flight:turn(workspace.CurrentCamera)
    if model then
        cam.CFrame=CFrame.new(0,0,orbit:step(dt))
        model:PivotTo(CFrame.Angles(orbit.pitch,orbit.yaw,0))
        zoomText.Text=math.round(orbit.shownZoom*100).."%"
        spinButton.Text=orbit.auto and "Tạm dừng" or "Tự xoay"
    end
    if scanner then scanner() end
end)
task.spawn(function()
    while ui.Parent do
        task.wait(.35)
        if st then
            update()
        else sync() end
    end
end)
local function watch(o)
    if not o:IsA("ProximityPrompt") then return end
    local lid=o.Parent
    local model=lid.Parent
    if o.Name=="Locker" then
        local k=model.Parent.Name:sub(-1)
        lockers[k]={tag=tag(lid,"CĂN CỨ  •  "..k,accent,720,5.5),prompt=o}
    elseif o.Name=="OpenChest" then
        local key=model.Name
        local kind=key:match("^(%a+)")
        local i=tonumber(key:sub(-2))
        local neon={}
        for _,u in ipairs(model:GetChildren()) do
            if u:IsA("BasePart") and u.Material==Enum.Material.Neon then table.insert(neon,u) end
        end
        table.insert(chests,{key=key,kind=kind,side=i%2==1 and -1 or 1,lid=lid,base=lid.Color,prompt=o,neon=neon})
        local cover=model.Parent:FindFirstChild("Cover")
        local header=cover and cover:FindFirstChild("Header")
        if header and not signs[header] then
            signs[header]=tag(header,kind=="Outer" and cfg.areas[math.ceil(i/2)] or "Phòng máy "..i,kind=="Outer" and accent or red,145,4)
        end
    end
end
local map=workspace:WaitForChild("LastCore")
for _,o in ipairs(map:GetDescendants()) do watch(o) end
map.DescendantAdded:Connect(watch)
local function dropped(o)
    if o.Name~="LostPack" then return end
    local kind=o:GetAttribute("Weather")
    if kind then
        local event=cfg.field.events[kind]
        local marker=tag(o,"TIẾP TẾ • "..o:GetAttribute("District"),hex(event.color),750,6)
        marker.Size=UDim2.fromOffset(212,26)
        marker:FindFirstChildOfClass("TextLabel").Size=UDim2.fromScale(1,1)
        FieldView.beacon(o,kind)
    else
        tag(o,"ĐỒ RƠI",gold,330,5)
    end
end
local packs=workspace:WaitForChild("LastCoreDrops")
for _,o in ipairs(packs:GetChildren()) do dropped(o) end
packs.ChildAdded:Connect(dropped)
update()
