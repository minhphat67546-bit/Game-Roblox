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
local Movement=require(script.Parent:WaitForChild("Movement"))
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
    if input.TouchEnabled then return (s:gsub("%s*%[[^%]]+%]$","")) end
    return s
end
-- Input capability still drives touch controls and safe layout. Only the
-- shortcut decorations follow the current device on hybrid screens.
local keyboardOverride
local function keyboardHints()
    if keyboardOverride~=nil then return keyboardOverride end
    return not input.TouchEnabled and (not input.PreferredInput or input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse)
end
local function keyHint(target,key,padding)
    -- Optional String attributes on StarterPlayerScripts.LootHUD.
    local asset=script.GetAttribute and script:GetAttribute("Key"..key.."ImageId")
    return PackStyle.keyHint(target,key,asset,padding)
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
    o.Font=Enum.Font.BuilderSans
    o.TextSize=sz
    o.TextColor3=c
    o.TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    o.TextTruncate=Enum.TextTruncate.AtEnd
    return o
end
-- Only the action factory opts in. Raw TextButtons created by el are modal
-- surfaces, including the input catchers used by options and the journal.
local soundEnabled=true
local bindClick=Feedback.bindButtons(ui,script.Parent,function() return soundEnabled end)
local function btn(p,t,x,y,w,h,bg,c,cb)
    local b=el(p,x,y,w,h,bg,"TextButton")
    b.Active=true -- Only action buttons opt into activation and the shared click binder.
    b.Text=t b.Font=Enum.Font.BuilderSansBold b.TextSize=14 b.TextColor3=c
    bindClick(b,cb)
    return b
end
-- Shared legacy icon numbers describe material families. Give the variants
-- their own silhouettes without changing item IDs, prices or the art bank.
local variants={
    ["Bộ tời cáp"]=".S....S./.SOOOOS./.SYOOYS./WSYOOWSW/.SYOOYS./.SBBBBS./....O.../...OO...",
    ["Vali chống sốc"]="..SSSS../..S..S../SBBBBBBS/BSWSSWSB/SSYSSYSS/BSBBBBSB/BSSSSSSB/SBBBBBBS",
    ["Bản đồ vệ tinh"]="WW...WW./WCCWWCCW/WCCWYWCW/WCGYGWCW/WGYWGCWW/WCCWWCCW/.WW..WW./........",
    ["Chip giải mã"]=".Y.Y.Y../YGGGGGG./.GSWWSGY/YGCBBCG./.GCBBCGY/YGSSSSG./.GGGGGGY/..Y.Y.Y.",
    ["Kính quang học"]="..SSSS../.SWCCCS./SWCCCCCS/SCCGGGCS/SCGGGGCS/.SCGGCS./..SBBSB./......BB",
    ["Bộ điều áp"]="..SSSS../.SWWWWS./.SWWRWS./.SWRBWS./..SSSS../...YO.../.SSYYSS./.BB..BB.",
    ["Mô-tơ nhỏ"]="......../..SSSS../.SYOYOS./WSOYOOSB/SSOYOOSB/.SBBBBS./..S..S../........",
    ["Bộ ổn áp"]="...SS.../.SSWWS../.SCYCCS./.SYYCCS./.SCCYCS./.SCCYCS./.SBBBBS./..Y..Y..",
    ["Quạt tản nhiệt"]="SSSSSSSS/SBWWBBBS/SBBWCWWS/SCCYSWBS/SWWSYCCS/SBBWCWBS/SBBWBBBS/SSSSSSSS",
    ["Ắc quy công nghiệp"]=".RR..CC./.SSSSSS./SWWWWWSB/SBCCBCSB/SBCCBCSB/SBGBGGSB/SBBBBBSB/.BBBBBB.",
    ["Ổn định lõi"]="...YY.../.SSWWS../SCBYYBCS/SCYWWYCS/SCYWWYCS/SCBYYBCS/.SSBBS../...YY...",
    ["Pin phản vật chất"]="..RRRR../.SBBBBS./.SBWWBS./.SRCCRS./.SBCCBS./.SRWWRS./.SBBBBS./..RRRR..",
    ["Máy bộ đàm"]=".....B../.....S../..BBBBB./..SCCCB./..SBBBS./..SYSYB./..SSSSB./..BBBBB.",
    ["Tinh thể nhật thực"]="...W..../..WCY.../.WCCYY../.CWWYOO./.CWCYYO./..CYYO../...YO.../...O....",
    ["Hạt sao băng"]="......WW/....WYY./...WYO../..WYYO../.WCCYO../.CWWCO../.OCCO.../..OO....",
    ["Di vật Mặt Trời"]="...YY.../.Y.WW.Y./..WYYW../Y.WOOW.Y/Y.WOOW.Y/..WYYW../.Y.WW.Y./...YY...",
    ["Trái tim cực quang"]=".WW..WW./WCCWWCCW/CCGCCGCC/CGGCCGGC/.CGCCGC./..CGGC../...CC.../........",
}
local function icon(p,id,x,y,S,turn,name)
    local r=0
    local masked=type(id)=="string"
    local image=if masked then id else variants[name] or cfg.pix[id]
    -- Light the top faces and cool the underside, including rotated previews.
    -- Masked Index silhouettes never inherit the material or a variant.
    local shade=hex("0B192F")
    for row in image:gmatch("[^/]+") do
        local j=1
        while j<=#row do
            local k=j
            local ch=row:sub(j,j)
            repeat j=j+1 until j>#row or row:sub(j,j)~=ch
            if ch~="." then
                local a,b,w,h=k-1,r,j-k,1
                if turn then a,b,w,h=7-b,a,1,w end
                local tone=shade
                if not masked then
                    local light=math.clamp((6-a-b)*.045,-.36,.27)
                    tone=hex(cfg.palette[ch]):Lerp(if light>0 then white else shade,math.abs(light))
                end
                el(p,x+a*S,y+b*S,w*S+.25,h*S+.25,tone)
            end
        end
        r=r+1
    end
end
local drawItem=PackStyle.itemRenderer(cfg,Art,icon,RS)
local function money(n)
    local s=tostring(n):reverse():gsub("(%d%d%d)","%1.")
    return (s:reverse():gsub("^%.",""))
end
local st,sel,press,scanner
local coveredOrder
local sweeping,lastOrder,mouse,lastClick=false,nil,nil,nil
local active=false
local tab="safe"
local searching=false
local page=1
local grids={}
local bagPlane,bagRevision,bagPrices
local render,close,show,selectTab,rotate,displaySelection,stopSweep,toggleJournal,backJournal,cancelDrag,drain
local flight
flight=FlightHUD.new(ui,el,text,btn,{
    movement=Movement,style=PackStyle,
    bag=function() show("safe") end,
    settings=function()
        if st and not active then show("safe") flight.openSettings() end
    end,
    index=function() toggleJournal() end,
    test=function(op) net:FireServer(op) end,
    use=function(slotNum)
        if st and not active then net:FireServer("use",{slot=slotNum},st.seq) end
    end,
    insignia=Journal.insignia,money=money,
})
local hud,index=flight.root,flight.index
-- Local story fragments. Reading them has no inventory or persistence side effects.
local function makeArchive()
    local lines={
        {"GA BẮC","Bố bảo mỗi người chỉ được mang một túi. Mẹ đổ hết quần áo ra để lấy chỗ cho một hộp đất."},
        {"GA ĐÔNG","Khi cửa tàu khép lại, mẹ dúi vào tay mình ba hạt cà chua. Bà hái chúng trước lúc xe đến đón."},
        {"GA NAM","Mình đặt hộp đất cạnh cửa sổ toa số 3. Tối nào bố cũng nhường lại hai nắp nước uống để tưới."},
        {"GA TÂY","Sáng nay có một mầm xanh. Mình bế nó lên cho bà xem qua cửa kính. Trái Đất giờ bé xíu rồi."},
    }
    local seen,count,current={},0,nil
    local card=el(ui,0,0,420,176,hex("10243D"))
    card.Name="EvacuationLog"
    card.AnchorPoint=Vector2.new(.5,.5)
    card.Position=UDim2.fromScale(.5,.52)
    card.Visible=false
    card.ZIndex=30
    Instance.new("UICorner",card).CornerRadius=UDim.new(0,16)
    local title=text(card,"",20,8,332,32,15,hex("7CF0E2"))
    local note=text(card,"",20,42,380,84,17,hex("F5F8FF"))
    note.TextWrapped=true
    note.TextTruncate=Enum.TextTruncate.None
    local footer=text(card,"",20,134,380,32,14,hex("FFD587"))
    local scale=Instance.new("UIScale",card)
    local function hide()
        card.Visible=false
        current=nil
    end
    local close=btn(card,"×",365,6,46,39,hex("263E5F"),hex("FFFFFF"),hide)
    close.Name="CloseLog"
    close.TextSize=25
    Instance.new("UICorner",close).CornerRadius=UDim.new(0,11)
    local function sync(root)
        if not current then return end
        local size=ui.AbsoluteSize
        scale.Scale=math.min(1,(size.X-14)/420,(size.Y-14)/176)
        if not root or not current.Parent or (root.Position-current.Position).Magnitude>15
            or not hud.Visible or active then hide() end
    end
    local function attach(prompt)
        local unit=prompt.Parent
        local id=tonumber(unit.Name:match("^Log_(%d)$"))
        if not lines[id] then return end
        prompt.Triggered:Connect(function(who)
            if who~=plr or active or not hud.Visible then return end
            if unit==current then hide() return end
            if not seen[id] then
                seen[id]=true
                count+=1
            end
            current=unit
            prompt.ActionText="Đọc lại"
            title.Text=string.format("NHẬT KÝ CỦA AN   /   %02d   •   %s",id,lines[id][1])
            note.Text=lines[id][2]
            local nextStop
            for i=1,#lines do
                local key=(id+i-1)%#lines+1
                if not seen[key] then nextStop=lines[key][1] break end
            end
            footer.Text=if nextStop then count.." / 4    •    Tìm trang tiếp ở "..nextStop
                else "4 / 4    •    Hạt giống cuối cùng đã nảy mầm."
            card.Visible=true
            sync(plr.Character and plr.Character:FindFirstChild("HumanoidRootPart"))
        end)
    end
    return {sync=sync,attach=attach,hide=hide,isOpen=function() return card.Visible end}
end
local archive=makeArchive()
index.Visible=false
local ready,actionDelay=0,1
local function act()
    if not st or active or flight.receipt.open or press or searching or archive.isOpen() or input:GetFocusedTextBox()
        or (st.fitness and st.fitness.started~=nil) or plr:GetAttribute("OnTreadmill")
        or workspace:GetServerTimeNow()<ready then return end
    net:FireServer("act")
end
local action=btn(hud,shortcut("Va chạm  [Chuột trái]"),0,0,145,51,card,accent,act)
action.Name="FieldAction"
local actionRim=Instance.new("UIStroke",action)
actionRim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
actionRim.Color=accent
actionRim.Thickness=1
action.TextWrapped=true
action.TextScaled=true
local actionHint
do
    local fontSize=Instance.new("UITextSizeConstraint",action)
    fontSize.MinTextSize=11
    fontSize.MaxTextSize=14
    local padding=Instance.new("UIPadding",action)
    padding.PaddingLeft=UDim.new(0,8)
    padding.PaddingRight=UDim.new(0,8)
    padding.PaddingTop=UDim.new(0,4)
    padding.PaddingBottom=UDim.new(0,10)
    actionHint=PackStyle.keyHint(action,"MouseButton1",nil,padding)
end
action.Visible=false
action.AnchorPoint=Vector2.new(1,.5)
action.Position=UDim2.new(1,-22,.53,0)
local actionScale=Instance.new("UIScale",action)
Instance.new("UICorner",action).CornerRadius=UDim.new(0,14)
local refill=el(action,2,39,125,4,accent)
Instance.new("UICorner",refill).CornerRadius=UDim.new(0,2)
local function updateAction()
    local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    action.Visible=st~=nil and not active and root~=nil
    if not action.Visible then actionHint("",false) return end
    local weaponId=st.weapon or 0
    local spec=cfg.weapons[weaponId]
    local curDur=if spec and st.durability and type(st.durability[tostring(weaponId)])=="number"
        then math.clamp(math.floor(st.durability[tostring(weaponId)]),0,spec[4])
        elseif spec then spec[4] else 0
    local broken=spec~=nil and curDur<=0
    local inCore=cfg.field.inCore(root.Position)
    local style=cfg.field.action(root.Position,weaponId,broken)
    local remaining=math.max(0,ready-workspace:GetServerTimeNow())
    local color=if broken and inCore then red else hex(style.color)
    local labelText=if broken and inCore then "Hỏng • Đấm"
        elseif spec and inCore then style.label.." ("..curDur..")"
        else style.label
    actionHint(if remaining>0 then string.format("%.1f s",remaining) else labelText,
        remaining<=0 and keyboardHints())
    action.TextColor3=remaining>0 and dim or color
    actionRim.Color=remaining>0 and slot or color
    action.BackgroundColor3=style.damage>0 and hex("542431") or card
    refill.BackgroundColor3=color
    refill.Size=UDim2.fromOffset(125*math.clamp(1-remaining/actionDelay,0,1),4)
end
local curtain=el(ui,0,0,0,0,hex("030C12"))
curtain.Size=UDim2.fromScale(1,1)
curtain.BackgroundTransparency=.51
curtain.Visible=false
-- Release a first-person mouse while any inventory or trading view is open.
do
    local cursor=el(curtain,0,0,1,1,nil,"TextButton")
    cursor.Text=""
    cursor.Modal=true
    cursor.Selectable=false
end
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
        if open then archive.hide() end
        hud.Visible=not open
        prompts.Enabled=not open
        Movement.setBlocked(open)
        flight:updateMovement(Movement.getState(),0)
    end
end
local panel=el(curtain,0,0,0,0,nil)
local main=el(panel,0,0,776,544,deep)
main.AnchorPoint=Vector2.new(.5,.5)
main.Position=UDim2.fromScale(.5,.5)
main.Active=true
Instance.new("UICorner",main).CornerRadius=UDim.new(0,14)
local scale=Instance.new("UIScale",main)
local reduced,luna=false,true
local trade=require(script.Parent:WaitForChild("TradeUI")).new(panel,{
    orbit=require(script.Parent:WaitForChild("Inspection")).new(),reduced=function() return reduced end,
    cfg=cfg,money=money,style=PackStyle,drawItem=drawItem,art=Art,el=el,text=text,btn=btn,
    close=function() close(true) end,
    send=function(op,cmd,seq) net:FireServer(op,cmd,seq) end,
})
local toast=text(ui,"",0,0,386,48,14,gold,true)
toast.Name="FieldNotice"
toast.TextWrapped=true
toast.TextScaled=true
Instance.new("UITextSizeConstraint",toast).MaxTextSize=14
Instance.new("UICorner",toast).CornerRadius=UDim.new(0,12)
toast.AnchorPoint=Vector2.new(.5,.5) toast.Position=UDim2.fromScale(.5,.81)
toast.BackgroundColor3=deep toast.BackgroundTransparency=.05 toast.Visible=false toast.ZIndex=41
flight.receipt.modal=function(open)
    panel.Visible=not open
    if open then toast.Visible=false end
    setInventoryVisible(open or active)
end
local layout,layoutMode
local function resize()
    -- AbsoluteSize already excludes both insets. InputObject.Position and
    -- the grids' AbsolutePosition share the same core-safe origin.
    local available=ui.AbsoluteSize
    if available.X<=0 or available.Y<=0 then return end
    panel.Size=UDim2.fromScale(1,1)
    trade:resize(available)
    if layout then
        layoutMode=Layout.apply(layout,available,st and st.packLv or 1,tab)
    end
    local tlInset,brInset=guiService:GetGuiInset()
    local topbar=guiService.GetInsetArea and guiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
    flight:resize(available,Vector2.zero,input.TouchEnabled,tlInset,brInset,topbar)
    toast.Size=flight.noticeSize
    toast.Position=flight.noticePosition
    actionScale.Scale=math.clamp(available.X/800,.87,1)
    action.Position=UDim2.new(1,-flight.actionRight,0,flight.actionY)
end
local function viewportChanged()
    mouse=nil lastClick=nil
    if sweeping then stopSweep() end
    if press then sel=nil cancelDrag() end
    if active and render then render() else resize() end
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(viewportChanged)
-- Core buttons can expand without a viewport change. Never cancel a drag for this.
if guiService.GetPropertyChangedSignal then
    local changed=guiService:GetPropertyChangedSignal("TopbarInset"):Connect(resize)
    ui.Destroying:Connect(function() changed:Disconnect() end)
end
-- LandscapeSensor can swap the cutout side without changing the pixel size.
playerGui:GetPropertyChangedSignal("CurrentScreenOrientation"):Connect(viewportChanged)
resize()
local bar=el(main,0,0,776,48,card)
local title=text(main,"",16,0,354,32,16,white)
title.Font=Enum.Font.BuilderSansBold
title.TextScaled=true
local sectionLimit=Instance.new("UITextSizeConstraint",title)
local balance=text(bar,"",502,0,157,48,16,gold,true)
local closeButton=btn(bar,"ĐÓNG  ×",666,7,99,34,slot,white,function() close(true) end)
closeButton.Modal=true
Instance.new("UICorner",closeButton).CornerRadius=UDim.new(0,9)
local tabs={}
for i,k in ipairs({"loot","safe","vault"}) do
    local idx=k
    tabs[k]=btn(main,({"Rương","An toàn","Kho"})[i],16+(i-1)*89,60,86,35,card,white,function() selectTab(idx) end)
    Instance.new("UICorner",tabs[k]).CornerRadius=UDim.new(0,8)
end
local skin=PackStyle.new(main,bar,{tabs.loot,tabs.safe,tabs.vault},balance,closeButton,el,text)
flight:attachGuide()
local left=el(main,16,108,354,295,nil)
local right=el(main,403,108,354,295,nil)
local glints=el(main,16,108,354,236,nil)
glints.ZIndex=6
local leftBottom=text(main,"",17,350,350,48,13,dim)
leftBottom.Name="LootStatus"
leftBottom.TextScaled=true
local statusLimit=Instance.new("UITextSizeConstraint",leftBottom)
leftBottom.Font=Enum.Font.BuilderSansBold
local info=text(main,"",16,405,742,30,14,white)
info.Name="PackHint"
info.TextScaled=true
local hintLimit=Instance.new("UITextSizeConstraint",info)
info.Font=Enum.Font.BuilderSansBold
local journal=Journal.new(panel,{style=PackStyle,input=input,shortcut=shortcut,cfg=cfg,el=el,text=text,btn=btn,deep=deep,card=card,slot=slot,white=white,
    dim=dim,accent=accent,drawItem=drawItem,icon=icon,money=money,back=function()backJournal()end})
local footer=el(main,0,0,354,40,nil)
footer.Name="PackActions"
local function command(label,bg,fg,fn)
    local b=btn(footer,label,0,0,1,1,bg,fg,fn)
    b.TextScaled=true
    Instance.new("UITextSizeConstraint",b).MaxTextSize=17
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
local queue={}
local take=command("Nhặt [E]",accent,deep,function()
    if sel and sel.src=="loot" and sel.it.order then
        table.insert(queue,sel.it.order)
        drain()
    end
end)
local useButton=command("Dùng",hex("1F6F5E"),white,function()
    if sel and (sel.src=="bag" or sel.src=="safe") and cfg.consumableInfo(sel.it) then
        net:FireServer("use",{src=sel.src,i=sel.i},st.seq)
    end
end)
local suggestion
local suggestedEdge=Instance.new("UIStroke")
suggestedEdge.Color=gold
suggestedEdge.Thickness=2.5
local function secure()
    if suggestion and sel and sel.src=="loot" and tab=="loot" then
        net:FireServer("move",{src="bag",dst="safe",i=suggestion,quick=true},st.seq)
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
        if press then sel=nil cancelDrag() end
        if sel and sel.src~="bag" then sel=nil end
        render()
    else secure() end
end)
local perCell=false
local lightEnabled,musicEnabled=true,true
Movement.setAudio(function(kind) Feedback.sfx(kind,soundEnabled) end)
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
local sortHint=keyHint(sort,"G")
local takeHint=keyHint(take,"E")
local function packHints()
    local keyboard=keyboardHints()
    sortHint(if st and st.canUndo then "Hoàn tác" else "Xếp gọn",keyboard)
    takeHint("Nhặt",keyboard)
end
local discard
local menu=Menu.new(panel,{
    style=PackStyle,drawItem=drawItem,
    discard=function() discard() end,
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
    music=function()
        musicEnabled=not musicEnabled
        render()
    end,
    motion=function()
        reduced=not reduced
        PackStyle.reduceMotion(reduced)
        Art.reduceMotion(reduced)
        FieldView.reduceMotion(reduced)
        Movement.reduceMotion(reduced)
        if reduced then glints:ClearAllChildren() end
        render()
    end,
    camera=function()
        Movement.toggleCamera()
        flight:updateMovement(Movement.getState(),0)
        render()
    end,
    luna=function()
        luna=not luna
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
flight.openSettings=function()
    stopSweep()
    cancelDrag()
    displaySelection()
    menu:show()
end
local options=command("Tùy chọn",card,white,flight.openSettings)
local tiles={}
local focus=Instance.new("UIStroke")
focus.Color=accent
focus.Thickness=2.5
local ghost=el(ui,0,0,1,1,accent)
ghost.BackgroundTransparency=.63 ghost.Visible=false ghost.ZIndex=40
local ghostEdge=Instance.new("UIStroke",ghost)
ghostEdge.Thickness=2
-- Keep the mark in the first cell, even if the footprint crosses an edge.
local dropMark=text(ghost,"",5,5,24,24,20,deep,true)
dropMark.Name="DropMark"
dropMark.Font=Enum.Font.BuilderSansBold
dropMark.BackgroundTransparency=0
Instance.new("UICorner",dropMark).CornerRadius=UDim.new(0,6)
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
local function abortPress()
    if not press then return end
    sel=nil lastClick=nil
    cancelDrag()
    displaySelection()
end
local contracts={}
local serial=0
local function say(s)
    s=FlightHUD.metric(s)
    if active then
        -- Never leave a confirmation active under an unrelated message.
        if contracts.preview then contracts.preview=nil displaySelection() end
        info.Text=s
        return
    end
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
modal.BackgroundTransparency=.16
local inspectCard=el(modal,0,0,418,478,card)
inspectCard.AnchorPoint=Vector2.new(.5,.5)
inspectCard.Position=UDim2.fromScale(.5,.5)
inspectCard.Name="InspectCard"
Instance.new("UICorner",inspectCard).CornerRadius=UDim.new(0,12)
local inspectScale=Instance.new("UIScale",inspectCard)
local ribbon=el(inspectCard,16,4,386,2,gold)
local heading=text(inspectCard,"",14,13,390,28,19,white,true)
local subtitle=text(inspectCard,"",14,43,390,24,14,gold,true)
local viewport=el(inspectCard,16,76,386,260,deep,"ViewportFrame")
Instance.new("UICorner",viewport).CornerRadius=UDim.new(0,10)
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
    Feedback.sfx("inspect",soundEnabled)
    cancelDrag()
    heading.Text=it.name
    subtitle.Text=cfg.grades[it.grade].."    /    "..money(it.value).." xu    /    "..it.w.." × "..it.h
    ribbon.BackgroundColor3=hex(cfg.colors[it.grade])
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
        local m=Art.model(id)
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

local pending,batch,lootAll
lootAll=command("Nhặt tất cả",accent,deep,function()
    if batch or pending or sweeping or #queue>0 or press or sel or not active or tab~="loot"
        or not searching or not st or not st.key or not st.loot or #st.loot==0
        or modal.Visible or menu.overlay.Visible or journal.overlay.Visible then return end
    local request={key=st.key,slot=st.slot,seq=st.seq}
    batch=request
    lootAll.Interactable=false
    PackStyle.write(lootAll,"Đang nhặt…")
    net:FireServer("lootAll",{key=request.key,slot=request.slot},request.seq)
    -- Throttled requests may get no reply. Allow a manual retry only.
    task.delay(2,function()
        if batch~=request then return end
        batch=nil
        lootAll.Interactable=true
        PackStyle.write(lootAll,"Nhặt tất cả")
    end)
end)

-- A preview belongs to the exact pair (inventory revision, contract generation).
-- Only the server can replace the active card, even when inventory seq is unchanged.
function contracts.available()
    local c=st and st.contract
    if active and tab=="safe" and not sel and c and c.progress==0 and c.generation
        and c.choices and #c.choices>0 then return c end
end
function contracts.option()
    local c=contracts.available()
    local p=contracts.preview
    if c and p and p.seq==st.seq and p.generation==c.generation then return c.choices[p.index] end
end
contracts.open=command("Hợp đồng",card,white,function()
    local c=contracts.available()
    if not c or contracts.pending or press or not contracts.open.Visible then return end
    contracts.preview={generation=c.generation,seq=st.seq,index=1}
    displaySelection()
end)
contracts.next=command("Tiếp",card,white,function()
    if not contracts.option() then return end
    local p=contracts.preview
    p.index=p.index%#st.contract.choices+1
    displaySelection()
end)
contracts.cancel=command("Hủy",card,white,function()
    contracts.preview=nil
    displaySelection()
end)
contracts.confirm=command("Chọn",accent,deep,function()
    local option=contracts.option()
    if not option or contracts.pending or press or not contracts.confirm.Interactable
        or menu.overlay.Visible or journal.overlay.Visible or modal.Visible then return end
    local request=contracts.preview
    contracts.preview=nil
    contracts.pending=request
    displaySelection()
    net:FireServer("chooseContract",{kind=option.kind,generation=request.generation},request.seq)
    -- Throttled requests may be silent. Never resend automatically.
    task.delay(2,function()
        if contracts.pending~=request then return end
        contracts.pending=nil
        if contracts.available() then displaySelection() end
    end)
end)

layout={main=main,bar=bar,title=title,close=closeButton,balance=balance,tabs={tabs.loot,tabs.safe,tabs.vault},
    left=left,right=right,leftBottom=leftBottom,skin=skin,info=info,footer=footer,glints=glints,
    controls={sort,rot,store,take,lootAll,useButton,flip,inspectButton,options,
        contracts.open,contracts.next,contracts.confirm,contracts.cancel},menu=menu,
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
-- Count free cells separately from finding a contiguous footprint. Manual
-- drops never repack the bag. Quick pickup still goes through the server.
local function bagSpace(it)
    local free=bagPlane.cols*bagPlane.rows
    for _,a in ipairs(st.bag) do free-=a.w*a.h end
    if free==0 then return "Ba lô đầy." end
    local need=it.w*it.h-free
    if need>0 then return "Thiếu "..need.." ô." end
    for y=1,bagPlane.rows do
        for x=1,bagPlane.cols do
            if placement(bagPlane,x,y) then return nil end
        end
    end
    return "Cần vùng trống "..it.w.."×"..it.h..".",true
end
local function spaceHelp()
    if suggestion then return sel.space.." Bấm Cất gợi ý." end
    if sel.tryPack then return sel.space.." Thử Nhặt để tự xếp." end
    if sel.trySort then return sel.space.." Thử Xếp gọn." end
    return sel.space.." Dọn chỗ hoặc về kho."
end
local function invalidDrop(g,x,y,w,h)
    if not st.home and (g.k=="vault" or sel.src=="vault") then return "Kho chỉ xem. Về quầy kho." end
    if g.k=="bag" and sel.space then return spaceHelp() end
    if w>g.cols or h>g.rows then return "Món quá lớn cho ngăn này." end
    if x+w-1>g.cols or y+h-1>g.off+g.rows then return "Vượt mép. Dịch vào trong." end
    return "Ô đã có đồ. Chọn chỗ trống."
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
        drawItem(floatingIcon,it.icon,it.name,52,52,rotated)
        floating.Visible=true
    end
    floatingScale.Scale=math.clamp(scale.Scale,.7,1.1)
    local origin=ui.AbsolutePosition
    local cx=pos.X-origin.X
    local cy=pos.Y-origin.Y
    floating.Position=UDim2.fromOffset(cx+(cx>ui.AbsoluteSize.X-79 and -70 or 14),cy+(cy<76 and 70 or -14))
    ghost.Visible=g~=nil and g.k~="loot"
    if not ghost.Visible then
        info.Text=if sel.src=="loot" then "Kéo vào ba lô. Thả ngoài để hủy." else "Thả ngoài để hủy."
        return
    end
    info.Text=if valid then (if turn~=sel.turn then "Thả để xoay và đặt " else "Thả để đặt ")..w.."×"..h
        else invalidDrop(g,x,y,w,h)
    local leftPx,topPx,width,height=Grid.rect(x,y,w,h,g.off)
    ghost.Parent=g.f
    ghost.Position=UDim2.fromOffset(leftPx,topPx)
    ghost.Size=UDim2.fromOffset(width,height)
    ghost.BackgroundColor3=valid and accent or red
    ghostEdge.Color=ghost.BackgroundColor3
    dropMark.Text=if valid then "+" else "×"
    dropMark.BackgroundColor3=ghost.BackgroundColor3
end
local function at(g,x,y)
    for i,it in ipairs(st[g.k] or {}) do
        if x>=it.x and x<it.x+it.w and y>=it.y and y<it.y+it.h then return i,it end
    end
end
local function commit(g,x,y)
    local valid,turn,w,h=placement(g,x,y)
    if not valid then say(invalidDrop(g,x,y,w,h)) return end
    local cmd={src=sel.src,dst=g.k,i=sel.i,x=x,y=y,turn=turn,key=st.key,slot=st.slot}
    net:FireServer("move",cmd,st.seq)
end
local function commands(own,locked)
    local list={}
    local function add(button) table.insert(list,button) end
    local personal=sel and (sel.src=="bag" or sel.src=="safe")
    if not sel then
        add(sort)
        if st.home and (st.core or #st.bag>0) then add(store) end
    elseif sel.src=="loot" then
        if not sel.space or sel.tryPack then add(take) end
        if sel.trySort then add(sort) end
    end
    if tab=="vault" or suggestion or (personal and (sel.src=="safe" or (sel.it.w<=2 and sel.it.h<=2))) then
        add(flip)
    end
    if sel and not sel.space and sel.it.w~=sel.it.h and (own or sel.src=="loot") then add(rot) end
    if personal and not locked and cfg.consumableInfo(sel.it) then add(useButton) end
    if personal and cfg.displayId(sel.it) then add(inspectButton) end
    PackStyle.write(options,if sel then "Thêm" else "Tùy chọn")
    add(options)
    if not sel and tab=="loot" and searching and st.key and st.loot and #st.loot>0 then
        lootAll.Interactable=not batch
        PackStyle.write(lootAll,batch and "Đang nhặt…" or "Nhặt tất cả")
        add(lootAll)
    end
    local c=contracts.available()
    local option=contracts.option()
    if option then
        table.clear(list)
        add(contracts.next)
        add(contracts.cancel)
        local current=c.selected and c.kind==option.kind
        contracts.confirm.Interactable=not current
        PackStyle.write(contracts.confirm,current and "Đã chọn" or "Chọn")
        add(contracts.confirm)
    else
        contracts.preview=nil
        if c then
            contracts.open.Interactable=not contracts.pending
            PackStyle.write(contracts.open,contracts.pending and "Đang gửi…" or "Hợp đồng")
            add(contracts.open)
        end
    end
    Layout.commands(layout,layoutMode,list)
    local count=Journal.progress(cfg,st.discovered)
    local removable=own and not locked and not st.home and sel.src=="bag"
    menu:update(st,sel,own,removable,perCell,soundEnabled,lightEnabled,count,#cfg.collection,reduced,luna,Movement.getState().bodycam,musicEnabled)
end

displaySelection=function()
    focus.Parent=sel and tiles[sel.src] and tiles[sel.src][sel.i] or nil
    local own=sel and sel.src~="loot" and (sel.src~="vault" or st.home)
    local locked=own and sel.it.locked
    suggestion=nil
    if sel and tab=="loot" and sel.src=="loot" then
        local reason,fragmented=bagSpace(sel.it)
        sel.space=reason
        sel.tryPack=fragmented and st.autoPack and not sel.packFailed
        sel.trySort=fragmented and not st.autoPack and not st.canUndo
        if sel.space then suggestion=Grid.suggest(st.bag,st.packLv+4,st.safe,sel.it) end
    end
    suggestedEdge.Parent=if suggestion then tiles.bag[suggestion] else nil
    if tab=="loot" then
        if coveredOrder and not sel then
            leftBottom.Text="Chờ soi xong món này."
            leftBottom.TextColor3=dim
        elseif sel and sel.space then
            leftBottom.Text=if suggestion then (input.TouchEnabled and "Cất " or "Q  •  Cất ")..st.bag[suggestion].name.." để có chỗ"
                else sel.space
            leftBottom.TextColor3=gold
        else
            leftBottom.Text=leftBottom:GetAttribute("NormalText") or ""
            leftBottom.TextColor3=leftBottom:GetAttribute("NormalColor") or dim
        end
    end
    if tab~="vault" then
        PackStyle.write(flip,shortcut(sel and sel.src=="safe" and "Lấy ra [Q]" or "Cất [Q]"))
        flip.TextColor3=own and accent or dim
        if suggestion then PackStyle.write(flip,"Cất gợi ý") flip.TextColor3=gold end
    end
    PackStyle.write(lock,shortcut(locked and "Mở khóa [L]" or "Khóa [L]"))
    lock.TextColor3=locked and gold or own and white or dim
    lock.BackgroundColor3=locked and hex("51412B") or card
    confirmation=nil
    trash.BackgroundColor3=card
    trash.TextColor3=red
    PackStyle.write(trash,"Bỏ")
    if locked then
        PackStyle.write(trash,"Đã khóa")
        trash.BackgroundColor3=card
        trash.TextColor3=dim
    end
    commands(own,locked)
    sectionLimit.MaxTextSize=title.TextSize
    hintLimit.MaxTextSize=math.max(16,math.ceil(13/scale.Scale))
    statusLimit.MaxTextSize=math.max(15,math.ceil(12/scale.Scale))
    info.TextSize=hintLimit.MaxTextSize
    if sel then
        local w,h=sizeOf(sel)
        local cond=sel.it.cond or 100
        local condInfo=cfg.conditionInfo(cond)
        local name=sel.it.name..(locked and "  •  Đã khóa" or "")
        local prices=money(sel.it.value).." xu  •  "..money(Grid.unitValue(sel.it)).." xu/ô"
        local detail=cfg.grades[sel.it.grade].."  "..w.."×"..h.."  •  "..cond.."% ("..condInfo.label..")"
        info.Text=if layoutMode=="wide" then name.."\n"..detail.."\n"..prices
            else name.."\n"..detail.."  •  "..prices
        if sel.it.risk then info.Text=info.Text.."  •  Rủi ro" end
    else
        local help=if tab=="safe" then "Chọn món rồi bấm Thêm để khóa hoặc bỏ."
            elseif tab=="vault" then "Về quầy căn cứ "..st.unit.." để chuyển đồ."
            elseif input.TouchEnabled then "Chạm để nhặt nhanh  •  Kéo để chọn ô"
            else "Kéo thả  •  Nhấp đúp / E nhặt  •  Chuột phải hủy"
        if tab=="loot" and st.key:match("^Outer_") and st.cells<2 then
            if flight.visited[st.key] then help="Đã có 1 mảnh. Đổi rương hoặc chờ đợt mới."
            elseif #st.loot==0 and st.scan then help="Chờ kính lúp soi xong món đầu tiên."
            elseif #st.loot>0 then
                help=if input.TouchEnabled then "Chạm vào món vừa soi để lấy 1 mảnh pin." else "Kéo một món vào ba lô để lấy 1 mảnh pin."
            end
        end
        local option=contracts.option()
        if option then
            info.Text=option.risk.."  •  +"..money(option.reward).." xu\n"..option.title
        elseif st.core and st.home then info.Text="Bấm Gửi + pin để giao pin và cất đồ."
        elseif st.core then info.Text="Đang giữ pin lõi. Về kho để giao."
        elseif st.home then info.Text="Bán đồ và nâng cấp tại gian hàng bên sàn đáp."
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
    -- Empty slots stay visible. One neutral cover spans each unrevealed item.
    if k=="loot" and st.scan then
        for _,area in ipairs(st.shapes or {}) do
            local x,y,width,height=Grid.rect(area.x,area.y,area.w,area.h,off)
            local activeScan=area.order==st.found+1 and st.scan.glass
            local cover=el(plane,x+1,y+1,width-2,height-2,hex("444953"))
            cover.Name="SearchCover"
            cover.ClipsDescendants=true
            Instance.new("UICorner",cover).CornerRadius=UDim.new(0,8)
            local edge=Instance.new("UIStroke",cover)
            edge.Color=hex(activeScan and "C6CED7" or "717885")
            if activeScan then
                local stops={}
                for n=0,16 do
                    stops[n+1]=ColorSequenceKeypoint.new(n/16,hex(n%2==0 and "ACACAC" or "FFFFFF"))
                end
                local hatch=Instance.new("UIGradient",cover)
                hatch.Rotation=45
                hatch.Color=ColorSequence.new(stops)
                scanner=Feedback.lens(cover,width-2,height-2,st.scan,accent,reduced)
                scanner()
            end
        end
    end
    for i,it in ipairs(st[k] or {}) do
        if it.y>off and it.y<=h+off then
            local color=hex(cfg.colors[it.grade])
            local tx,ty,tw,th=Grid.rect(it.x,it.y,it.w,it.h,off)
            local tile=el(plane,tx,ty,tw,th,nil)
            tiles[k][i]=tile
            PackStyle.tile(el,tile,it,color,tw,th)
            local image=el(tile,3,3,tw-6,th-26,nil)
            image.Name="ItemArt2D"
            drawItem(image,it.icon,it.name,tw-6,th-26,it.rotated)
            PackStyle.price(el,text,tile,it,money(if perCell then Grid.unitValue(it) else it.value),tw,th)
        end
    end
end
render=function()
    if not active or not st then return end
    if not main.Visible then resize() return end
    if not st.key then searching=false end
    if not searching or not st.scan or (coveredOrder and st.found>=coveredOrder) then coveredOrder=nil end
    glints.Visible=searching and tab=="loot"
    tabs.loot.Visible=searching
    if tab=="loot" and not searching then tab="safe" end
    resize()
    packHints()
    PackStyle.write(rot,shortcut("Xoay [R]"))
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
    leftBottom.Visible=tab~="vault"
    flip.TextColor3=white
    PackStyle.write(flip,"Kho "..page.."/"..(st.baseLv+1))
    PackStyle.write(store,st.core and "Gửi + pin" or "Gửi cả ba lô")
    title.TextColor3=if tab=="safe" then hex("8FFFF0") elseif tab=="vault" then hex("ABD6FF") else hex("FFDA99")
    if tab=="loot" then
        local location=st.label:gsub("^.-/%s*","")
        title.Text=location.."  •  "..(st.scan and (st.scan.glass and "Đang soi " or "Phát hiện ") or "Đã tìm ")..st.found.."/"..st.total
        grid(left,"loot",6,4,0)
        leftBottom.Text=st.scan and "Đồ càng hiếm, thời gian soi càng lâu." or (#st.loot==0 and "Rương trống." or "Đồ chưa lấy ở lại đến đợt tiếp theo.")
        local recent=st.loot[#st.loot]
        if recent and recent.order==st.found then
            local entry=cfg.byIcon[recent.icon]
            local new=entry and not (st.discovered and st.discovered[entry.code])
            leftBottom.Text=(new and "MỚI  •  " or "")..recent.name.."  •  "..cfg.grades[recent.grade].." ("..(recent.cond or 100).."%)  •  "..money(recent.value).." xu"
            leftBottom.TextColor3=hex(cfg.colors[recent.grade])
        end
        leftBottom:SetAttribute("NormalText",leftBottom.Text)
        leftBottom:SetAttribute("NormalColor",leftBottom.TextColor3)
    elseif tab=="safe" then
        title.Text="Túi an toàn"
        grid(left,"safe",2,2,0)
        skin:safe(left,st.contract,money)
        leftBottom.Text=(st.persist and "Tự lưu  •  " or "Lưu trong phiên  •  ").."Đã giao "..st.delivered.." pin lõi."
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
    if k=="loot" and (not searching or not st.key) then say(input.TouchEnabled and "Đến gần rương và giữ nút mở." or "Hãy tới gần rương và giữ E.") return end
    if press then sel=nil cancelDrag() end
    if sel and sel.src~="bag" then sel=nil end
    glints:ClearAllChildren()
    tab=k page=1
    Movement.setLooting(active and tab=="loot")
    render()
end
rotate=function()
    if not sel then say("Chọn vật phẩm trước.") return end
    sel.turn=not sel.turn
    displaySelection()
    if press and press.last then preview(press.last) end
end
-- Bind the second press to the visible item and current inventory revision.
discard=function()
    if not menu.overlay.Visible or menu.preferences or not trash.Visible or not sel or sel.it.locked then return end
    if st.home or sel.src~="bag" then return end
    local op="discard"
    if confirmation and confirmation.selection==sel and confirmation.seq==st.seq
        and confirmation.op==op and os.clock()<confirmation.expires then
        confirmation=nil
        menu:hide()
        net:FireServer(op,sel.i,st.seq)
        return
    end
    local pending={selection=sel,seq=st.seq,op=op,expires=os.clock()+3.5}
    confirmation=pending
    local original=trash.Text
    PackStyle.write(trash,"Bỏ hẳn?")
    task.delay(3.5,function()
        if confirmation==pending then
            confirmation=nil
            PackStyle.write(trash,original)
        end
    end)
end
stopSweep=function()
    sweeping=false lastOrder=nil pending=nil lastClick=nil
    table.clear(queue)
end
show=function(k)
    flight.receipt:close()
    contracts.preview=nil
    trade:hide()
    stopSweep()
    coveredOrder=nil
    glints:ClearAllChildren()
    menu:hide()
    journal:hide()
    dismiss()
    if not st then return end
    action.Visible=false
    main.Visible=k~="market" index.Visible=false
    searching=k=="loot" and st.key~=nil
    active=true tab=k page=1 sel=nil cancelDrag()
    Movement.setLooting(tab=="loot")
    toast.Visible=false
    setInventoryVisible(true)
    if k=="market" then
        scanner=nil
        resize()
        trade:update(st,true)
    else
        render()
    end
end
close=function(tell)
    contracts.preview=nil
    batch=nil
    trade:hide()
    Feedback.silence()
    glints:ClearAllChildren()
    stopSweep()
    menu:hide()
    journal:hide()
    dismiss()
    active=false
    searching=false
    Movement.setLooting(false)
    flight.receipt:present()
    setInventoryVisible(flight.receipt.open)
    index.Visible=st~=nil
    sel=nil cancelDrag() scanner=nil
    if tell and st and (st.key or st.stall) then net:FireServer("close") end
end
backJournal=function()
    if main.Visible then journal:hide() else close(false) end
end
toggleJournal=function()
    if not st then return end
    if journal.overlay.Visible then backJournal() return end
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
    abortPress()
    journal:show(st.discovered)
end
local activePing
-- Limit the lifetime of input helpers in this large LocalScript.
do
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
local function dropPing()
    local camObj=workspace.CurrentCamera
    local ch=plr.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    if not camObj or not root then return end
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances={ch}
    local hit=workspace:Raycast(camObj.CFrame.Position,camObj.CFrame.LookVector*240,rp)
    local pos=if hit then hit.Position else camObj.CFrame.Position+camObj.CFrame.LookVector*70
    local label,tone="Đánh dấu",gold
    if hit and hit.Instance then
        local cur=hit.Instance
        while cur and cur~=workspace do
            if cur.Name=="LostPack" then
                label=if cur:GetAttribute("Orbital") then "Kiện hàng rơi" else "Đồ rơi"
                tone=accent break
            elseif cur.Name:match("^Outer_%d%d$") or cur.Name:match("^Inner_%d%d$") or cur.Name:match("^Core_%d%d$") then
                label="Rương đồ" tone=accent break
            elseif cur.Name:match("^Base_[A-L]$") then
                label="Căn cứ" tone=accent break
            end
            cur=cur.Parent
        end
    end
    local dist=FlightHUD.distance((pos-root.Position).Magnitude)
    if label~="Rương đồ" then FieldView.ping(pos,label.." • "..dist,tone) end
    activePing={pos=pos,untilTime=os.clock()+10}
    Feedback.sfx("ping",soundEnabled)
    say(if label=="Rương đồ" then "Đã ghim trên bản đồ." else "Đã đánh dấu: "..label.." ("..dist..")")
end
local function hintInput(kind,keyDown)
    -- A simulated touch may also report mouse motion/clicks. Only a real
    -- key press can bring the decorations back after touch or gamepad.
    if not kind then return end
    local keyboard=kind==Enum.UserInputType.Keyboard and keyDown==true and not input:GetFocusedTextBox()
    if not keyboard and kind~=Enum.UserInputType.Touch and not kind.Name:match("^Gamepad") then return end
    if keyboardOverride==keyboard then return end
    keyboardOverride=keyboard
    -- Never rebuild a grid, move a hit target or fire an action here.
    packHints()
    updateAction()
end
if input.LastInputTypeChanged then
    local changed=input.LastInputTypeChanged:Connect(function(kind) hintInput(kind,false) end)
    ui.Destroying:Connect(function() changed:Disconnect() end)
end
if input.GetPropertyChangedSignal then
    local changed=input:GetPropertyChangedSignal("TouchEnabled"):Connect(function()
        if input.TouchEnabled then hintInput(Enum.UserInputType.Touch,false) end
    end)
    ui.Destroying:Connect(function() changed:Disconnect() end)
end
input.InputBegan:Connect(function(ev,used)
    -- Processed grid touches and overlays can precede LastInputTypeChanged.
    hintInput(ev.UserInputType,not used)
    if flight.receipt.open then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then
            flight.receipt:close()
        end
        return
    end
    if trade.body.Visible then
        if ev.KeyCode==Enum.KeyCode.B or ev.UserInputType==Enum.UserInputType.MouseButton2 then close(true) end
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
        if contracts.preview and (ev.KeyCode==Enum.KeyCode.Q or ev.KeyCode==Enum.KeyCode.L
            or ev.KeyCode==Enum.KeyCode.G) then return end
        if ev.KeyCode==Enum.KeyCode.Q then secure() return end
        if ev.KeyCode==Enum.KeyCode.L then toggleLock() return end
        if ev.KeyCode==Enum.KeyCode.G then sortBag() return end
    end
    if active and ev.KeyCode==Enum.KeyCode.E and not input:GetFocusedTextBox() then
        if press or batch then return end
        sweeping=true lastOrder=nil
        if not mouse then mouse=input:GetMouseLocation()-guiService:GetGuiInset() end
        quick(mouse)
        return
    end
    if not active and not used and not input:GetFocusedTextBox() then
        if ev.UserInputType==Enum.UserInputType.MouseButton1 then
            if not Movement.getState().bodycam or input.MouseBehavior~=Enum.MouseBehavior.LockCenter then
                for _,gui in playerGui:GetGuiObjectsAtPosition(ev.Position.X,ev.Position.Y) do
                    if gui.Name=="CenterDot" or gui.Name=="Hitmarker"
                        or (gui.Parent and gui.Parent.Name=="Hitmarker") then continue end
                    if gui:IsA("GuiButton") or gui:IsA("TextBox") or gui.Active or gui.BackgroundTransparency<1
                        or (gui:IsA("TextLabel") and gui.Text~="") or (gui:IsA("ImageLabel") and gui.Image~="") then return end
                end
            end
            act()
            return
        elseif ev.KeyCode==Enum.KeyCode.ButtonR2 then
            act()
            return
        elseif ev.KeyCode==Enum.KeyCode.One and st then
            net:FireServer("use",{slot=1},st.seq) return
        elseif ev.KeyCode==Enum.KeyCode.Two and st then
            net:FireServer("use",{slot=2},st.seq) return
        elseif ev.KeyCode==Enum.KeyCode.Three and st then
            net:FireServer("use",{slot=3},st.seq) return
        elseif ev.KeyCode==Enum.KeyCode.G then
            dropPing() return
        end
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
            coveredOrder=nil
            if not sel or sel.src~=g.k or sel.i~=i then sel={src=g.k,i=i,it=it,turn=false} end
            press={input=ev,pos=ev.Position}
            displaySelection()
        elseif g.k=="loot" then
            lastClick=nil
            for _,a in ipairs(st.shapes or {}) do
                if x>=a.x and x<a.x+a.w and y>=a.y and y<a.y+a.h then
                    -- Forget even an in-flight quick pickup. Its late rejection
                    -- must not restore the previous item or its safe suggestion.
                    stopSweep()
                    sel=nil
                    coveredOrder=a.order
                    cancelDrag()
                    displaySelection()
                    say("Chờ soi xong món này.")
                    return
                end
            end
            say("Ô trống.")
        end
    end
end)
local function within(ev)
    return press and (press.input==ev or (press.input.UserInputType==Enum.UserInputType.MouseButton1 and ev.UserInputType==Enum.UserInputType.MouseMovement))
end
input.InputChanged:Connect(function(ev)
    local isMouse=ev.UserInputType==Enum.UserInputType.MouseMovement
    if isMouse then mouse=ev.Position end
    trade:move(ev,isMouse)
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
    lastClick=nil
    press.last=ev.Position
    preview(ev.Position)
end)
input.InputEnded:Connect(function(ev)
    trade:finish(ev)
    if modal.Visible then orbit:finish(if ev.UserInputType==Enum.UserInputType.MouseButton1 then "mouse" else ev) end
    if ev.KeyCode==Enum.KeyCode.E then sweeping=false lastOrder=nil end
    if not press or ev~=press.input then return end
    if ev.UserInputState==Enum.UserInputState.Cancel or not sel or not active
        or modal.Visible or menu.overlay.Visible or journal.overlay.Visible then
        abortPress()
        return
    end
    local g,x,y=cursor(ev.Position)
    if press.last then
        if not g or g.k=="loot" then abortPress() return end
        displaySelection()
        commit(g,x,y)
    elseif sel.src=="loot" then
        -- The scan can finish between down and up. Never quick-pick a
        -- neighbour that happened to appear under the releasing finger.
        if tab~="loot" or not g or g.k~="loot" then abortPress() return end
        local i,it=at(g,x,y)
        if not it or i~=sel.i or it.order~=sel.it.order then abortPress() return end
        local now=os.clock()
        if ev.UserInputType==Enum.UserInputType.Touch or
            (lastClick and lastClick.order==sel.it.order and now-lastClick.time<=.4 and (ev.Position-lastClick.pos).Magnitude<=12) then
            lastClick=nil
            lastOrder=nil
            quick(ev.Position)
        else
            lastClick={order=sel.it.order,time=now,pos=ev.Position}
        end
    end
    cancelDrag()
end)
input.WindowFocusReleased:Connect(function()
    orbit:clear() stopSweep()
    abortPress()
end)
end -- input bindings
local machines,treads={},{}
local function refreshMachines()
    for prompt,unit in pairs(machines) do
        if not prompt.Parent then machines[prompt]=nil continue end
        prompt.Enabled=st.unit==unit
        local data=st.fitness
        if prompt.Enabled and data then
            local f=cfg.field
            local elapsed=if data.started then math.clamp(math.floor(workspace:GetServerTimeNow()-data.started),0,f.session) else 0
            local xp=if data.started then math.min(data.limit,data.initial+elapsed) else data.xp
            local level,speed,cap,nextXP=f.fitness(xp)
            prompt.ActionText=if data.started then "Dừng tập  •  "..elapsed.."s" elseif xp>=data.limit then "Đã đạt tối đa" else "Bắt đầu tập"
            prompt.ObjectText=string.format("Cấp %d • %s/s • %d thể lực",level,FlightHUD.distance(speed),cap)
            local machine=prompt.Parent.Parent
            local screen=machine:FindFirstChild("Readout")
            local sign=screen and screen:FindFirstChild("Sign")
            if sign and sign:FindFirstChild("Title") then
                sign.Title.Text=if nextXP then xp.." / "..nextXP.." XP" else "CẤP 10"
            end
            if data.started and not next(treads) then
                for _,strip in machine:GetChildren() do
                    if strip.Name=="Tread" then treads[strip]=strip.CFrame end
                end
            end
        end
    end
end
local function moveBelt()
    if not next(treads) then return end
    local running=st and st.fitness and st.fitness.started
    local offset=if running and not reduced then (workspace:GetServerTimeNow()*6)%1 else 0
    for strip,cf in pairs(treads) do
        if strip.Parent then strip.CFrame=cf*CFrame.new(0,0,offset) end
        if not running or not strip.Parent then treads[strip]=nil end
    end
end
-- Movement owns recon and targeting. Only format its visible range field.
if workspace.DescendantAdded then
    workspace.DescendantAdded:Connect(function(obj)
        if obj.Name~="BodycamReconTag" then return end
        local title=obj:FindFirstChildWhichIsA("TextLabel",true)
        if not title then return end
        local function formatRange()
            local value=title.Text:gsub(" • (%d+) stud %[",function(n)
                return " • "..FlightHUD.distance(tonumber(n)).." ["
            end)
            if title.Text~=value then title.Text=value end
        end
        title:GetPropertyChangedSignal("Text"):Connect(formatRange)
        formatRange()
    end)
end
local chests,lockers,desks={},{},{}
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
local function update()
    if not st then return end
    local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    archive.sync(root)
    refreshMachines()
    for prompt,unit in pairs(desks) do
        if not prompt.Parent then desks[prompt]=nil else prompt.Enabled=unit==st.unit end
    end
    for k,m in pairs(lockers) do
        if not m.prompt.Parent then lockers[k]=nil else m.prompt.Enabled=st.unit==k end
    end
    local pin=journal.target
    local target=not st.core and pin or nil
    local nearest
    if root and not target and not st.core then
        nearest=FlightHUD.nearest(st,flight.visited,chests,root.Position)
    end
    if target and target.isle and root then
        local isle=target.isle
        local function used(id) return st.claimed[id] or flight.visited[id] end
        target.done=used(isle.first) and used(isle.second)
        target.chest=if used(isle.first) and not target.done then isle.second else isle.first
    end
    flight:mapState(st,cfg,chests,lockers,target,nearest)
    for _,v in ipairs(chests) do
        if not v.lid.Parent or not v.prompt.Parent then continue end
        local ok=not st.claimed[v.key]
        local off=v.kind=="Core" and not st.active
        local good=true
        if root then
            local pt=v.baseCF:PointToObjectSpace(root.Position)
            if v.workshop then
                good=cfg.atWorkshop(v.workshop,root.Position,pt)
            elseif v.kind=="Outer" then
                good=math.abs(pt.X+16.5*v.side)<22.5 and pt.Z> -5 and pt.Z<9.7
            elseif v.kind=="Inner" then good=math.abs(pt.X+5)<14 and pt.Z> -4.9 and pt.Z<7.3 end
        end
        v.prompt.Enabled=ok and good
        v.prompt.ActionText=off and "Chưa đến giờ" or v.kind~="Outer" and st.cells<2 and "Cần 2 mảnh pin" or "Lục tìm"
        v.lid.Color=(not ok or off) and slot or v.base
        for _,part in ipairs(v.neon) do part.LocalTransparencyModifier=(not ok or off) and .95 or 0 end
        local shouldOpen=(st.key==v.key) or (not ok)
        if shouldOpen~=v.isOpen then
            v.isOpen=shouldOpen
            local hinge=v.baseCF*CFrame.new(0,-v.lid.Size.Y*.5,-v.lid.Size.Z*.5)
            local goal=if shouldOpen then hinge*CFrame.Angles(math.rad(-68),0,0)*CFrame.new(0,v.lid.Size.Y*.5,v.lid.Size.Z*.5) else v.baseCF
            local tw=game:GetService("TweenService")
            local infoT=TweenInfo.new(reduced and 0 or (shouldOpen and .32 or .26),shouldOpen and Enum.EasingStyle.Back or Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
            tw:Create(v.lid,infoT,{CFrame=goal}):Play()
            for _,extra in ipairs(v.lidExtras) do
                tw:Create(extra.part,infoT,{CFrame=goal*extra.rel}):Play()
            end
            if st.key==v.key or (not shouldOpen and v.wasMine) then
                Feedback.sfx(shouldOpen and "chestOpen" or "chestClose",soundEnabled)
            end
            v.wasMine=st.key==v.key
        end
    end
    flight:render(st,cfg,workspace:GetServerTimeNow(),root and cfg.field.inCore(root.Position),target,luna)
end
-- Input only requests an action. An accepted strike or whiff plays once,
-- including on the originating client. A retransmitted cue cannot restart it.
do
local lastSwing=setmetatable({},{__mode="k"})
local function playAccepted(data)
    local char=data.character
    if not char or not data.actor or type(data.ready)~="number" then return end
    local owner=game:GetService("Players"):GetPlayerByUserId(data.actor)
    if not owner or owner.Character~=char or (lastSwing[char] or -math.huge)>=data.ready then return end
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health<=0 then return end
    lastSwing[char]=data.ready
    Movement.playStrike(char,data.actor,data.swingWeapon or data.weapon or 0,Art,data.effect~="strike")
end
net.OnClientEvent:Connect(function(data)
    if data.effect then
        if data.effect=="robbery" then
            flight:robbery(data)
            return
        end
        if data.effect=="boost" then
            if data.kind=="stamina" then Movement.applyBoost(data.duration) end
            Feedback.sfx(data.kind,soundEnabled)
            say(data.msg)
            return
        end
        if data.effect=="reward" then
            Feedback.sfx("reward",soundEnabled)
            say(data.msg)
            return
        end
        if data.effect=="strike" or data.effect=="miss" or data.effect=="whiff" then playAccepted(data) end
        if data.effect=="whiff" then return end
        if data.effect=="miss" then Feedback.sfx("swing",soundEnabled) end
        if data.effect=="strike" then
            FieldView.strike(data)
            if data.actor==plr.UserId then
                Feedback.sfx("swing",soundEnabled)
                Feedback.sfx(data.weapon==-1 and "jostle" or "hit",soundEnabled)
                flight:hitmarker(data.weapon~=-1)
            end
        end
        if not data.actor or data.actor==plr.UserId then
            ready=data.ready
            actionDelay=math.max(.01,ready-workspace:GetServerTimeNow())
            say(data.msg)
        end
        return
    end
    local request=contracts.pending
    if request and (not data.contract or data.contract.generation~=request.generation
        or data.event=="contract" or data.event=="notice") then contracts.pending=nil end
    -- Scan updates can arrive while the server is processing the request.
    if batch and (batch.key~=data.key or batch.slot~=data.slot or batch.seq~=data.seq
        or data.event=="moved" or data.event=="notice" or data.event=="search") then
        batch=nil
    end
    local reveal=active and tab=="loot" and not journal.overlay.Visible and not menu.overlay.Visible and not modal.Visible and Feedback.discovery(st,data)
    local pickup=active and tab=="loot" and Feedback.pickup(st,data)
    if data.scan and data.scan.glass and (data.event=="search" or (active and tab=="loot"))
        and (not st or st.key~=data.key or st.slot~=data.slot or st.found~=data.found
            or not st.scan or not st.scan.glass) then
        Feedback.sfx("scan",soundEnabled)
    end
    if data.event=="moved" and data.stall=="sell" and st and data.seq~=st.seq and data.cash>st.cash then
        Feedback.sfx("sale",soundEnabled)
    end
    journal:record(st and st.discovered,data.discovered)
    if st and (st.key~=data.key or st.slot~=data.slot) then
        stopSweep()
        coveredOrder=nil
        if sel and sel.src=="loot" then sel=nil cancelDrag() end
    elseif sel and sel.src=="loot" then
        local current=data.loot and data.loot[sel.i]
        if not current or current.order~=sel.it.order then
            sel=nil cancelDrag()
        end
    end
    if not st or st.seq~=data.seq then
        -- Rebuilding destroys pressed buttons before Activated on unrelated revisions.
        if journal.overlay.Visible then
            local known=data.discovered or {}
            local shown=journal.known or {}
            for _,entry in ipairs(cfg.collection) do
                if known[entry.code]~=shown[entry.code] then
                    journal:show(known)
                    break
                end
            end
        end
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
    local noRoom=false
    if data.event=="notice" and pending and pending.seq==data.seq and active and not press and tab=="loot" then
        local attempt=pending.request
        local it=data.loot and data.loot[attempt.i]
        -- The footer button retains the selection, while a tap clears it.
        local same=not sel or (sel.src=="loot" and sel.i==attempt.i and sel.it.order==pending.order)
        if same and attempt.key==data.key and attempt.slot==data.slot and it and it.order==pending.order then
            noRoom=data.msg=="Balo chưa đủ chỗ. Món đồ vẫn ở trong rương."
            sel=sel or {src="loot",i=attempt.i,it=it,turn=false}
            if noRoom then sel.packFailed=data.autoPack end
        end
    end
    FlightHUD.record(flight.visited,st,data)
    if data.fitness then
        if data.fitness.started and active then close(false) end
        Movement.setFitness(data.fitness)
    end
    st=data
    flight.receipt:sync(data)
    flight:supplySnapshot(data.supplyEvent)
    if not active then index.Visible=true end
    FieldView.weather(data.disaster,data.coreNext)
    if data.event=="market" and data.stall then show("market")
    elseif data.event=="search" then show("loot")
    elseif data.event=="sample" then show("safe")
    elseif data.event=="locker" then show("vault")
    elseif data.event=="death" or data.event=="end" then close(false)
    elseif trade.body.Visible then
        if data.stall then trade:update(data,false) else close(false) end
    elseif active then render() end
    update()
    if not active then flight.receipt:present() end
    -- The scheduled orbital message and the active cue describe the same
    -- landing. Keep unrelated server notices (including the Studio test drop).
    local orbital=data.supplyEvent and data.msg and data.msg:find("^Kiện hàng quỹ đạo .- đang rơi tại ")
    if data.msg and not orbital and not trade.body.Visible and not flight.receipt.open then
        say(if noRoom and sel and sel.space then spaceHelp() else data.msg)
    end
    if pickup and active and tab=="loot" then
        Feedback.sfx("pickup",soundEnabled)
        leftBottom.Text="Đã nhặt  •  "..pickup.name.."  •  "..cfg.grades[pickup.grade]
        leftBottom.TextColor3=hex(cfg.colors[pickup.grade])
        -- Both server transfer paths append the incoming item, even after packing.
        local tile=tiles.bag[#st.bag]
        if tile and lightEnabled and not reduced and pickup.grade>=5 then
            Feedback.glow(tile,0,0,tile.Size.X.Offset,tile.Size.Y.Offset,leftBottom.TextColor3,pickup.grade)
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
end -- state listener
net:FireServer("sync")
game:GetService("RunService").RenderStepped:Connect(function(dt)
    Feedback.musicStep(dt,musicEnabled)
    local mov=if Movement.bound then Movement.getState() else Movement.step(dt)
    moveBelt()
    flight:updateMovement(mov,dt)
    trade:step(dt)
    updateAction()
    local ch=plr.Character
    local rp=ch and ch:FindFirstChild("HumanoidRootPart")
    if rp and st then
        flight:health(ch:FindFirstChildOfClass("Humanoid"))
        local homeLocker=st.unit and lockers[st.unit]
        local homePos=homeLocker and homeLocker.prompt and homeLocker.prompt.Parent and homeLocker.prompt.Parent.Position
        local pingPos=if activePing and os.clock()<activePing.untilTime then activePing.pos else nil
        flight:mapPlayer(rp,workspace.CurrentCamera,pingPos)
        flight:updateCompass(workspace.CurrentCamera,rp,{home=homePos})
    end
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
        else net:FireServer("sync") end
    end
end)
local function watch(o)
    if not o:IsA("ProximityPrompt") then return end
    local lid=o.Parent
    local model=lid.Parent
    if o.Name=="Train" then
        local unit=model.Name:match("^Treadmill_([A-L])$")
        machines[o]=unit
        o.Enabled=st~=nil and st.unit==unit
    elseif o.Name=="ReadLog" then
        archive.attach(o)
    elseif o.Name=="TradeSell" or o.Name=="TradeUpgrade" then
        local unit=model.Name:match("^Market_([A-L])$")
        if unit then
            desks[o]=unit
            o.Enabled=st~=nil and st.unit==unit
        end
    elseif o.Name=="Locker" then
        local k=model.Parent.Name:sub(-1)
        lockers[k]={prompt=o}
    elseif o.Name=="OpenChest" then
        local key=model.Name
        local kind=key:match("^(%a+)")
        local i=tonumber(key:sub(-2))
        local neon,lidExtras={},{}
        local lidTop=lid.Position.Y+lid.Size.Y*.5
        for _,u in ipairs(model:GetChildren()) do
            if u:IsA("BasePart") then
                if u.Material==Enum.Material.Neon then table.insert(neon,u) end
                if u~=lid and math.abs(u.Position.Y-lidTop)<.45 and (u.Position-lid.Position).Magnitude<lid.Size.X then
                    table.insert(lidExtras,{part=u,rel=lid.CFrame:ToObjectSpace(u.CFrame)})
                end
            end
        end
        table.insert(chests,{key=key,kind=kind,workshop=kind=="Outer" and i>16 and i,
            side=i%2==1 and -1 or 1,lid=lid,baseCF=lid.CFrame,lidExtras=lidExtras,isOpen=false,wasMine=false,base=lid.Color,prompt=o,neon=neon})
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
    elseif o:GetAttribute("Orbital") then
        local marker=tag(o,"KIỆN QUỸ ĐẠO • "..(o:GetAttribute("District") or "").." (100%)",accent,780,6)
        marker.Size=UDim2.fromOffset(248,26)
        marker:FindFirstChildOfClass("TextLabel").Size=UDim2.fromScale(1,1)
        FieldView.orbitalDrop(o)
        Feedback.sfx("drop",soundEnabled)
    else
        tag(o,"ĐỒ RƠI",gold,330,5)
    end
end
local packs=workspace:WaitForChild("LastCoreDrops")
for _,o in ipairs(packs:GetChildren()) do dropped(o) end
packs.ChildAdded:Connect(dropped)
update()

-- LastCore 0.9 | Local power and emergency lighting
task.spawn(function()
    local grid=workspace:WaitForChild("CityPower")
    local lighting=game:GetService("Lighting")
    local run=game:GetService("RunService")
    local gui=Instance.new("ScreenGui")
    gui.Name="PowerHUD"
    gui.ResetOnSpawn=false
    gui.Parent=plr.PlayerGui
    local function label(parent,kind,size)
        local l=Instance.new(kind)
        l.Size=size
        l.AnchorPoint=Vector2.new(.5,.5)
        l.BackgroundColor3=Color3.fromRGB(10,18,33)
        l.BackgroundTransparency=.11
        l.Font=Enum.Font.GothamBold
        l.TextColor3=Color3.fromRGB(255,209,94)
        l.TextSize=14
        l.TextWrapped=true
        l.Visible=false
        l.Parent=parent
        Instance.new("UICorner",l).CornerRadius=UDim.new(0,10)
        return l
    end
    local banner=label(gui,"TextLabel",UDim2.fromScale(.62,.085))
    banner.Position=UDim2.fromScale(.5,.735)
    local limit=Instance.new("UISizeConstraint")
    limit.MaxSize=Vector2.new(440,54)
    limit.MinSize=Vector2.new(205,44)
    limit.Parent=banner
    local button=label(gui,"TextButton",UDim2.fromOffset(94,35))
    button.Position=UDim2.fromScale(.86,.64)
    local marker=Instance.new("BillboardGui")
    marker.Size=UDim2.fromOffset(142,29)
    marker.StudsOffsetWorldSpace=Vector3.new(0,4,0)
    marker.AlwaysOnTop=true
    marker.Parent=gui
    local tag=label(marker,"TextLabel",UDim2.fromScale(1,1))
    tag.Position=UDim2.fromScale(.5,.5)
    local mount=Instance.new("Part")
    mount.Name="LocalTorch"
    mount.Anchored=true
    mount.Transparency=1
    mount.CanCollide=false
    mount.CanTouch=false
    mount.CanQuery=false
    mount.Size=Vector3.one*.1
    mount.Parent=workspace
    local beam=Instance.new("SpotLight")
    beam.Enabled=false
    beam.Angle=46
    beam.Range=60
    beam.Brightness=6
    beam.Color=Color3.fromRGB(255,245,222)
    beam.Shadows=true
    beam.Parent=mount
    local function toggle()
        beam.Enabled=not beam.Enabled
        button.Text=beam.Enabled and "Tắt đèn" or "Bật đèn"
        Feedback.sfx("ping",soundEnabled)
    end
    button.Text="Bật đèn"
    button.Activated:Connect(toggle)
    input.InputBegan:Connect(function(ev,used)
        if not used and not input:GetFocusedTextBox() and (ev.KeyCode==Enum.KeyCode.T or ev.KeyCode==Enum.KeyCode.DPadUp) then toggle() end
    end)
    run:BindToRenderStep("CityTorch",Enum.RenderPriority.Camera.Value+5,function()
        if beam.Enabled and workspace.CurrentCamera then
            local cam=workspace.CurrentCamera
            local head=plr.Character and plr.Character:FindFirstChild("Head")
            local from=head and head.Position or cam.CFrame.Position
            mount.CFrame=CFrame.lookAt(from,cam.CFrame.Position+cam.CFrame.LookVector*38)*CFrame.new(.25,-.28,-.85)
        end
    end)
    local tone=Instance.new("ColorCorrectionEffect")
    tone.Name="Blackout"
    tone.Enabled=false
    tone.TintColor=Color3.fromRGB(177,202,247)
    tone.Contrast=.09
    tone.Brightness=-.035
    tone.Parent=lighting
    local saved
    local off={}
    local function dark(on)
        if on and not saved then
            saved={Brightness=lighting.Brightness,Ambient=lighting.Ambient,OutdoorAmbient=lighting.OutdoorAmbient,ExposureCompensation=lighting.ExposureCompensation}
            lighting.Brightness=.35
            lighting.Ambient=Color3.fromRGB(19,23,39)
            lighting.OutdoorAmbient=Color3.fromRGB(34,41,59)
            lighting.ExposureCompensation=-.8
            for _,p in workspace.LastCore:GetDescendants() do
                if p:IsA("Light") and p.Enabled then off[p]="light" p.Enabled=false
                elseif p:IsA("BasePart") and p.Material==Enum.Material.Neon and
                    (p.Name=="Lamp" or p.Name=="Light" or p.Name=="SideWindow" or p.Name=="Lit" or p.Name=="Strip") then
                    off[p]="lamp"
                    p.Material=Enum.Material.SmoothPlastic
                end
            end
        elseif not on and saved then
            for k,value in saved do lighting[k]=value end
            for p,kind in off do
                if p.Parent then
                    if kind=="light" then p.Enabled=true else p.Material=Enum.Material.Neon end
                end
            end
            table.clear(off)
            saved=nil
        end
        tone.Enabled=on
    end
    local alarm=Instance.new("Sound")
    alarm.SoundId="rbxasset://sounds/electronicpingshort.wav"
    alarm.Volume=.45
    alarm.Parent=gui
    local previous,last
    while gui.Parent do
        local phase=grid:GetAttribute("Phase") or "Normal"
        local seconds=math.max(0,math.ceil((grid:GetAttribute("Until") or 0)-workspace:GetServerTimeNow()))
        if phase~=previous then
            dark(phase=="Dark")
            if phase=="Restored" then Feedback.sfx("reward",soundEnabled) end
            previous=phase
        end
        banner.Visible=phase~="Normal"
        button.Visible=input.TouchEnabled
        tag.Visible=false
        if phase=="Warning" then
            banner.Text="⚡  CẢNH BÁO MẤT ĐIỆN  •  "..seconds.."s\nĐi chậm để tránh Kẻ Lắng Nghe"
            if last~=seconds then
                if soundEnabled then alarm.PlaybackSpeed=seconds%2==0 and .72 or .98 alarm:Play() end
                last=seconds
            end
            dark(not reduced and lightEnabled and seconds<=4 and seconds%2==0 and seconds>0)
        elseif phase=="Dark" then
            local key=input.TouchEnabled and "Nút đèn" or (input.GamepadEnabled and not input.KeyboardEnabled and "↑ Đèn" or "[T] Đèn pin")
            banner.Text=string.format("MẤT ĐIỆN   %d:%02d   •   %s\nĐi chậm  ·  Sửa 1 máy phát để bật điện",math.floor(seconds/60),seconds%60,key)
            local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            local nearest,dist=nil,math.huge
            if root then
                for _,obj in grid:GetChildren() do
                    local beacon=obj:FindFirstChild("Beacon")
                    if beacon then
                        local d=(beacon.Position-root.Position).Magnitude
                        if d<dist then nearest,dist=beacon,d end
                    end
                end
            end
            marker.Adornee=nearest
            tag.Visible=nearest~=nil and dist>10
            if nearest then tag.Text="⚡ Máy phát  "..math.floor(dist).." stud" end
        elseif phase=="Restored" then
            banner.Text="⚡  Đã khôi phục điện thành phố"
        end
        task.wait(.2)
    end
end)
