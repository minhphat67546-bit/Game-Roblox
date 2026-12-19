-- Run the packaged LocalScript with a small GUI tree. Exercise real button
-- callbacks on both form factors. This does not simulate fonts or 3D rendering.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local dump=require("@lune/process").args[1]
local place=r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local client=place.StarterPlayer.StarterPlayerScripts
local E=r.Enum
local function signal()
    return {Connect=function(self,f)self.fire=f end}
end
local function wrap(p)
    return {FindFirstChild=function(_,name)return p[name] end,WaitForChild=function(_,name)return assert(p[name],name) end}
end
local screen,resize,now=nil,signal(),0
local function new(class,parent)
    local props={ClassName=class,Name=class,children={},Activated=signal(),InputBegan=signal(),
        AbsolutePosition=r.Vector2.zero,AbsoluteSize=r.Vector2.new(1120,684),Destroying=signal(),
        Visible=true,BackgroundTransparency=0,ZIndex=1}
    local t=setmetatable({},{
        __index=props,
        __newindex=function(self,k,v)
            if k=="Parent" then
                if props.Parent then
                    local old=props.Parent.children
                    table.remove(old,assert(table.find(old,self)))
                end
                if v then table.insert(v.children,self) end
            end
            props[k]=v
        end,
    })
    function t:FindFirstChildOfClass(kind)
        for _,child in self.children do if child.ClassName==kind then return child end end
    end
    function t:GetPropertyChangedSignal() return resize end
    function t:Destroy() self:ClearAllChildren() self.Parent=nil end
    function t:ClearAllChildren()
        while #self.children>0 do self.children[#self.children]:Destroy() end
    end
    function t:GetAttribute(key) return props[key] end
    function t:SetAttribute(key,value) props[key]=value end
    if class=="ScreenGui" then screen=t end
    t.Parent=parent
    return t
end
local net={OnClientEvent=signal()}
function net:FireServer(op,cmd,seq) self.op=op self.cmd=cmd self.seq=seq end
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),
    WindowFocusReleased=signal(),GetFocusedTextBox=function()return nil end}
local playerGui=new("PlayerGui")
local flip=signal()
function playerGui:GetPropertyChangedSignal(property)
    assert(property=="CurrentScreenOrientation")
    return flip
end
local notch,rightNotch,top=0,0,36
local listEnabled=true
local starter={}
function starter:GetCoreGuiEnabled(kind)
    assert(kind==E.CoreGuiType.PlayerList)
    return listEnabled
end
function starter:SetCoreGuiEnabled(kind,enabled)
    assert(kind==E.CoreGuiType.PlayerList)
    listEnabled=enabled
end
local services={
    StarterGui=starter,Players={LocalPlayer=wrap({PlayerGui=playerGui})},
    UserInputService=input,ProximityPromptService={},GuiService={GetGuiInset=function()return r.Vector2.new(0,top),r.Vector2.zero end},
    ReplicatedStorage=wrap({PackArt=place.ReplicatedStorage.PackArt,LastCoreEvents=net,Gear=place.ReplicatedStorage.Gear,SlotGrid=place.ReplicatedStorage.SlotGrid}),
    RunService={RenderStepped=signal()},SoundService=new("SoundService"),
    TweenService={Create=function() return {Play=function()end} end},
}
local atlases=0
services.EncodingService={Base64Decode=require("./base64"),DecompressBuffer=function(_,data,method)
    assert(method==E.CompressionAlgorithm.Zstd)
    local packed=buffer.tostring(data)
    assert(packed==fs.readFile("assets/ui/Pack.zst"))
    return buffer.fromstring(serde.decompress("zstd",packed))
end}
services.AssetService={CreateEditableImage=function(_,options)
    return {WritePixelsBuffer=function(_,_,size,data)
        assert(options.Size==size and buffer.len(data)==size.X*size.Y*4)
        atlases+=1
    end}
end}
local mockMap={GetDescendants=function()return {} end,DescendantAdded=signal()}
local env=table.clone(r)
env.Instance={new=new}
env.Content={fromObject=function(image)return image end}
env.TweenInfo={new=function() return {} end}
env.workspace=wrap({LastCore=mockMap,
    LastCoreDrops={GetChildren=function()return {} end,ChildAdded=signal()}})
env.workspace.GetServerTimeNow=function()return now end
env.game={GetService=function(_,name) return services[name] end}
env.task={spawn=function()end,delay=function()end}
env.os={clock=function()return now end}
local cache={
    [client.FieldView]={reduceMotion=function()end,weather=function()end},
    [client.ItemModels]={reduceMotion=function() end,previewSword=function(_,id)
        assert(id>=1 and id<=6)
        return function(orbit,dt) assert(orbit:step(dt)>0) end
    end,thumbnail=function(parent,id,w,h,rotated,silhouette)
        if id<48 then return false end
        local f=new("ImageLabel",parent)
        f.icon=id
        f.silhouette=silhouette
        f.BackgroundTransparency=1
        f.Position=r.UDim2.fromOffset(w/2,(h-15)/2)
        f.AnchorPoint=r.Vector2.new(.5,.5)
        local side=math.min(w-4,h-14)
        f.Size=r.UDim2.fromOffset(side,side)
        f.Rotation=rotated and 90 or 0
        return true
    end},
}
env.require=function(obj)
    if not cache[obj] then
        local scope=table.clone(env)
        scope.script={Parent=wrap(obj.Parent)}
        cache[obj]=luau.load(obj.Source,{debugName=obj.Name,environment=scope})()
    end
    return cache[obj]
end
local cfg=env.require(place.ReplicatedStorage.Gear)
env.require(client.LootHUD)
assert(screen.ScreenInsets==E.ScreenInsets.CoreUISafeInsets and screen.ClipToDeviceSafeArea)
assert(screen.SafeAreaCompatibility==E.SafeAreaCompatibility.None)
local function color(c)
    if c then return "#"..c:ToHex() end
    return "#FFFFFF"
end
local function layout(obj,x,y,w,h,scale,out)
    if not obj.Visible then return end
    local parentScale=scale
    for _,f in ipairs(obj.children) do
        if f.ClassName=="UIScale" then scale*=f.Scale end
    end
    if obj.Size then
        local pos,sz=obj.Position,obj.Size
        x+=w*pos.X.Scale+parentScale*pos.X.Offset
        y+=h*pos.Y.Scale+parentScale*pos.Y.Offset
        w=(w*sz.X.Scale+parentScale*sz.X.Offset)*scale/parentScale
        h=(h*sz.Y.Scale+parentScale*sz.Y.Offset)*scale/parentScale
        if obj.AnchorPoint then x-=w*obj.AnchorPoint.X y-=h*obj.AnchorPoint.Y end
        obj.AbsolutePosition=r.Vector2.new(x,y)
        obj.AbsoluteSize=r.Vector2.new(w,h)
        if input.TouchEnabled and obj.Text then
            assert(not obj.Text:match("%[%u%]"),"touch shortcut "..obj.Text)
        end
        if obj.ClassName=="TextButton" then
            assert(x>=-1 and x+w<=screen.AbsoluteSize.X+1 and y>=-1 and y+h<=screen.AbsoluteSize.Y+1,
                string.format("%s: (%.1f,%.1f) %.1fx%.1f",obj.Text,x,y,w,h))
        end
        if out then
            local record={x=x+notch,y=y+top,w=w,h=h,text=if obj.TextTransparency==1 then "" else obj.Text,align=obj.TextXAlignment~=E.TextXAlignment.Left,
                cls=obj.ClassName,alpha=1-obj.BackgroundTransparency,bg=color(obj.BackgroundColor3),
                font=(obj.TextSize or 14)*scale,icon=obj.icon,silhouette=obj.silhouette,rotation=obj.Rotation,fg=color(obj.TextColor3),
                wrap=obj.TextWrapped,bold=obj.Font==E.Font.GothamBlack or obj.Font==E.Font.GothamBold}
            if obj.ImageRectOffset then
                local off,rect=obj.ImageRectOffset,obj.ImageRectSize
                record.sheet={off.X,off.Y,rect.X,rect.Y}
            end
            for _,c in ipairs(obj.children) do
                if c.ClassName=="UIGradient" then
                    record.gradient={color(c.Color.Keypoints[1].Value),color(c.Color.Keypoints[2].Value),c.Rotation}
                end
                if c.ApplyStrokeMode==E.ApplyStrokeMode.Border then record.rim=true end
                if c.ClassName=="UICorner" then
                    record.corner=math.min(w/2,h/2,scale*c.CornerRadius.Offset+math.min(w,h)*c.CornerRadius.Scale)
                end
                if c.ClassName=="UIStroke" then record.stroke=color(c.Color) record.line=scale*c.Thickness end
            end
            table.insert(out,record)
        end
    end
    for z=0,50 do
        for _,child in ipairs(obj.children) do
            if child.ZIndex==z then layout(child,x,y,w,h,scale,out) end
        end
    end
end
local function frame(name)
    local out=dump and {} or nil
    local sz=screen.AbsoluteSize
    layout(screen,0,0,sz.X,sz.Y,1,out)
    if dump and name then
        fs.writeFile(dump.."/"..name..".json",serde.encode("json",{w=sz.X+notch+rightNotch,h=sz.Y+top,items=out}))
    end
end
local function find(obj,label)
    if not obj.Visible then return nil end
    if obj.Text==label or obj.Name==label then return obj end
    for _,f in ipairs(obj.children) do
        local hit=find(f,label)
        if hit then return hit end
    end
end
local function click(label)
    local b=assert(find(screen,label),label)
    if b.ClassName=="TextLabel" then b=b.Parent end
    b.Activated.fire()
end
local function key(code)
    input.InputBegan.fire({KeyCode=E.KeyCode[code],UserInputType=E.UserInputType.Keyboard},false)
end
local function specimen(id,x,y)
    local entry=cfg.byIcon[id]
    local a=entry.row
    return {x=x,y=y,name=a[1],value=a[2],w=a[3],h=a[4],icon=id,grade=entry.grade}
end
local function sample()
    local bag={specimen(78,1,1),specimen(76,4,1),specimen(77,6,1),specimen(74,1,4),
        specimen(48,5,3),specimen(49,4,3),specimen(70,3,4)}
    bag[2].locked=true
    local loot={specimen(79,1,1),specimen(68,4,1)}
    loot[1].order=1 loot[2].order=2
    return {event="search",reset=300,coreNext=1800,seq=1,unit="C",bag=bag,safe={},vault={},claimed={},loot=loot,label="Nhà máy điện  /  Tủ biến áp",
        key="Outer_07",slot=1,total=4,found=2,cash=374020,weapon=2,owned={},cells=3,delivered=2,packLv=1,baseLv=2,discovered={LC48=true,LC49=true,LC54=true},
        scan={glass=true,duration=3.1,remaining=1.7},shapes={
            {x=1,y=3,w=2,h=2,mask=cfg.pix[76]:gsub("%a","#"),order=3},
            {x=5,y=1,w=2,h=3,mask=cfg.pix[54]:gsub("%a","#"),order=4}}}
end
local function commands(maximum)
    local bar=assert(find(screen,"PackActions"))
    local visible=0
    for _,b in ipairs(bar.children) do
        if b.Visible then visible+=1 end
    end
    assert(visible>0 and visible<=maximum,"crowded action bar")
    return visible
end
-- Two real HUD prompt listeners and a moving local character, including a
-- partly looted chest that is deliberately absent from the claimed set.
local root={Position=r.Vector3.new(0,4,-305)}
services.Players.LocalPlayer.Character={FindFirstChild=function() return root end,FindFirstChildOfClass=function() return nil end}
local function chest(key,x,z)
    local model={Name=key,GetChildren=function()return {} end,Parent={FindFirstChild=function()end}}
    local lid=new("Part")
    lid.Size=r.Vector3.new(6.93,.88,4.18)
    model.children={}
    lid.Parent=model
    lid.Position=r.Vector3.new(x,4,z)
    lid.CFrame=r.CFrame.new(lid.Position)
    local prompt={Name="OpenChest",Parent=lid,IsA=function(_,k)return k=="ProximityPrompt" end}
    mockMap.DescendantAdded.fire(prompt)
    return lid
end
local one=chest("Outer_01",0,-240)
local two=chest("Outer_02",86,-240)
chest("Inner_01",0,-104)
chest("Core_01",0,0)
env.workspace.CurrentCamera={CFrame=r.CFrame.identity}
local function notify(s)
    net.OnClientEvent.fire(s)
    services.RunService.RenderStepped.fire(.016)
end
local function line(name)return assert(find(screen,name),name).Text end
local first=sample()
first.seq=0 first.event=nil first.key=nil first.cells=0 first.unit="A" first.cash=0 first.bag={}
notify(first)
assert(line("Capacity")=="0/30 ô" and line("Cells")=="0/2")
assert(line("NextStep"):find("65 stud") and not find(one,"LocationTag"))
assert(find(screen,"Lumi") and line("Advice"):find("1 mảnh mỗi đợt"))
frame("first")
assert(math.abs(math.abs(find(screen,"Direction").Rotation)-180)<.1)
env.workspace.CurrentCamera.CFrame=r.CFrame.Angles(0,math.pi,0)
services.RunService.RenderStepped.fire(.016)
assert(math.abs(find(screen,"Direction").Rotation%360)<.1 or find(screen,"Direction").Rotation%360>359.9)
click("PackButton")
assert(find(screen,"Grid_bag"))
key("B")
click("IndexButton")
click("Tín hiệu đỏ")
click("Lõi Xích Nhật")
click("Đóng  [J]")
notify(first)
assert(line("Objective")=="Đang ghim" and not find(one,"LocationTag"))
key("J")
click("Bỏ ghim")
click("Bệnh viện")
key("J")
notify(first)
assert(not find(one,"LocationTag"))
root.Position=r.Vector3.new(0,4,-237)
notify(first)
assert(line("NextStep"):find("Giữ E"))
local pickup=sample()
pickup.cells=0 pickup.key="Outer_01"
notify(pickup)
assert(find(screen,"Kéo một món vào ba lô để lấy 1 mảnh pin."))
pickup=table.clone(pickup)
pickup.cells=1 pickup.event="moved"
notify(pickup)
assert(find(screen,"Đã có 1 mảnh. Đổi rương hoặc chờ đợt mới."))
key("B")
pickup.key=nil pickup.event=nil
notify(pickup)
assert(line("Cells")=="1/2" and not find(one,"LocationTag") and not find(two,"LocationTag"))
assert(line("Advice"):find("chờ đợt mới"))
local renewed=table.clone(pickup)
renewed.reset+=300
notify(renewed)
assert(not find(one,"LocationTag") and not find(two,"LocationTag"))
local enough=table.clone(renewed)
enough.cells=2
notify(enough)
assert(line("NextStep"):find("phòng máy"))
root.Position=r.Vector3.new(0,4,45)
enough.active=true
notify(enough)
assert(line("NextStep"):find("rương lõi") and line("Risk"):find("PvP"))
enough.core=true
notify(enough)
assert(line("Objective"):find("Giao pin"))
first.reset=600
notify(first)
assert(not find(one,"LocationTag"))
root.Position=r.Vector3.new(0,4,-305)
print("PASS: first chest, cell earned, next chest, room, PvP, core return and reset")
do
    for i,id in {3,3,4,1,2} do
        local unit={Name="Log_"..id,Position=root.Position,Parent={}}
        local prompt={Name="ReadLog",Parent=unit,IsA=function(_,k)return k=="ProximityPrompt" end,Triggered=signal()}
        mockMap.DescendantAdded.fire(prompt)
        prompt.Triggered.fire(services.Players.LocalPlayer)
        assert(find(screen,"EvacuationLog") and prompt.ActionText=="Đọc lại")
        if i==5 then assert(find(screen,"4 / 4    •    Hạt giống cuối cùng đã nảy mầm.")) end
        click("CloseLog")
        assert(not find(screen,"EvacuationLog"))
    end
    print("PASS: four local evacuation logs, repeat visit, out-of-order reading, closure")
end
do
    local isle=cfg.isles[1]
    local a=chest("Outer_17",isle.x*457+26*isle.z,isle.z*457-26*isle.x)
    local b=chest("Outer_18",isle.x*481-9*isle.z,isle.z*481+9*isle.x)
    local inward=r.Vector3.new(-isle.z,0,isle.x)
    a.CFrame=r.CFrame.lookAt(a.Position,a.Position-inward)
    click("IndexButton")
    click("IslandGuide")
    for i=1,8 do assert(find(screen,"Isle"..i)) end
    click("Isle1")
    click("CloseIndex")
    notify(first)
    assert(line("Objective")=="Đài thiên văn" and line("NextStep"):find("cổng khu ở"))
    root.Position=r.Vector3.new(isle.x*300,4,isle.z*300)
    notify(first)
    assert(line("NextStep"):find("Theo đại lộ"))
    root.Position=r.Vector3.new(cfg.isles[6].x*440,4,cfg.isles[6].z*440)
    notify(first)
    assert(line("NextStep"):find("Theo đường vành đai"))
    root.Position=r.Vector3.new(isle.x*410,4,isle.z*410)
    notify(first)
    assert(not find(a,"LocationTag") and line("NextStep"):find("Vào cửa chính"))
    root.Position=r.Vector3.new(isle.x*458,4,isle.z*458)
    notify(first)
    assert(line("NextStep"):find("Đến rương trong phố"))
    root.Position=a.Position+inward*6
    notify(first)
    assert(line("NextStep"):find("Giữ E") and not find(a,"LocationTag"))
    local taken=table.clone(first)
    taken.claimed={Outer_17=true}
    notify(taken)
    assert(not find(a,"LocationTag") and not find(b,"LocationTag") and line("NextStep"):find("38 stud"))
    taken.core=true
    notify(taken)
    assert(line("Objective"):find("Giao pin"))
    click("IndexButton")
    click("IslandGuide")
    click("Isle1")
    click("CloseIndex")
    root.Position=r.Vector3.new(0,4,-305)
    notify(first)
    assert(not find(one,"LocationTag"))
    print("PASS: eight shop pins, entrance, rotated chest, HUD-only guidance, second chest and delivery priority")
end
local state=sample()
state.event=nil
net.OnClientEvent.fire(state)
frame("index")
assert(find(screen,"IndexButton") and not find(screen,"PackActions"))
click("IndexButton")
frame("standalone")
assert(find(screen,"CollectionJournal") and not find(screen,"Grid_bag"))
click("Đóng  [J]")
assert(find(screen,"IndexButton") and not find(screen,"PackActions"))
key("J")
assert(find(screen,"CollectionJournal"))
key("B")
assert(find(screen,"IndexButton") and services.ProximityPromptService.Enabled)
state.event="search"
net.OnClientEvent.fire(state)
assert(commands(2)==2 and not find(screen,"IndexButton"))
assert(not find(screen,"Tự xếp khi nhặt nhanh") and not find(screen,"Kho C ở xa"))
print("PASS: two default actions, standalone Index button and J return directly to island")
services.RunService.RenderStepped.fire(.016)
frame("loot")
assert(atlases==1 and find(screen,"PackIcon0").ImageContent)
assert(line("BagSpace")=="26 / 30 ô" and line("BagValue")=="418.710 xu")
assert(math.abs(find(screen,"CapacityMeter").Size.X.Scale-26/30)<.001)

assert(find(find(screen,"Grid_bag"),"104.960"))
assert(find(find(screen,"Grid_bag"),"Locked") and find(find(screen,"Grid_bag"),"Rarity"))
click("An toàn")
frame("pack")
click("Rương")
key("J")
assert(find(screen,"CollectionJournal"))
assert(find(screen,"Card_LC48") and not find(screen,"MỚI"))
assert(find(find(screen,"Card_LC51"),"?"))
assert(line("CrystalHint")=="Thêm 5 món mới")
frame("journal")
click("Bình oxy y tế")
assert(find(screen,"Bỏ ghim"))
click("Tín hiệu đỏ")
frame("signal")
click("Lõi Xích Nhật")
assert(find(screen,"Bỏ ghim"))
local beforeKey=net.op
key("G")
assert(net.op==beforeKey)
click("Lõi Xích Nhật")
key("J")
key("G")
assert(net.op=="sort" and net.seq==1)
state.event="moved"
state.seq+=1
state.canUndo=true
net.OnClientEvent.fire(state)
click("Hoàn tác [G]")
assert(net.op=="undo")
click("Tùy chọn")
frame("options")
click("Giảm chuyển động")
click("Lời nhắc của Lumi")
assert(find(find(screen,"ReduceMotion"),"Bật") and find(find(screen,"LumiHints"),"Tắt"))
click("Giảm chuyển động")
click("Lời nhắc của Lumi")
click("Tự xếp khi nhặt nhanh")
assert(net.op=="auto")
state.autoPack=true
state.seq+=1
net.OnClientEvent.fire(state)
assert(find(find(screen,"AutoPack"),"Bật"))
click("Giá mỗi ô")
assert(find(find(screen,"ShowPrices"),"Bật"))
assert(find(find(screen,"Grid_bag"),"26.240"))
click("Giá mỗi ô")
click("Âm thanh tìm đồ")
click("Ánh sáng đồ vàng, đỏ")
assert(find(find(screen,"DiscoverySound"),"Tắt") and find(find(screen,"DiscoveryGlow"),"Tắt"))
key("G")
assert(net.op=="auto")
click("OpenIndex")
assert(find(screen,"CollectionJournal") and not find(screen,"PackOptions"))
key("J")
assert(find(screen,"PackActions") and not find(screen,"IndexButton"))
print("PASS: packaged controls, journal, tracking, modal keyboard capture, sort/undo and toggles")
local function coordinate(name,col,row,rows)
    local g=assert(find(screen,"Grid_"..name))
    local origin,sz=g.AbsolutePosition,g.AbsoluteSize
    return r.Vector3.new(origin.X+(col-.5)*sz.X/6,origin.Y+(row-.5)*sz.Y/rows,0)
end
local function touchDrag(level)
    local finger={UserInputType=E.UserInputType.Touch,Position=coordinate("loot",4,2,4)}
    input.InputBegan.fire(finger,false)
    finger.Position=coordinate("bag",6,level+3,level+4)
    input.InputChanged.fire(finger)
    net.op=nil
    input.InputEnded.fire(finger)
    assert(net.op=="move" and net.cmd.i==2 and net.cmd.x==6 and net.cmd.y==level+3 and not net.cmd.quick)
    assert(net.seq==state.seq)
end
frame()
local selectFinger={UserInputType=E.UserInputType.Touch,Position=coordinate("bag",4,1,5)}
input.InputBegan.fire(selectFinger,false)
input.InputEnded.fire(selectFinger)
assert(find(screen,"Ngắm 3D") and not find(screen,"Bỏ") and commands(3)==3)
frame("selected")
key("Q")
assert(net.op=="move" and net.cmd.dst=="safe" and net.cmd.i==2 and net.cmd.quick)
key("L")
assert(net.op=="lock" and net.cmd.src=="bag" and net.cmd.i==2)
click("Thêm")
assert(find(screen,"Mở khóa [L]") and not find(screen,"Bỏ"))
frame("locked")
assert(not find(screen,"AutoPack"))
click("Tùy chọn")
assert(find(screen,"AutoPack") and not find(screen,"Mở khóa [L]"))
click("Xong")
click("Thêm")
assert(net.op=="lock")
state.event="locked" state.seq+=1 state.bag[2].locked=false
net.OnClientEvent.fire(state)
assert(find(screen,"Khóa [L]") and find(screen,"Bỏ"))
click("Bỏ")
assert(find(screen,"Bỏ hẳn?") and net.op=="lock")
click("Xong")
click("Thêm")
assert(find(screen,"Bỏ") and not find(screen,"Bỏ hẳn?"))
click("Bỏ")
assert(net.op=="lock")
click("Bỏ hẳn?")
assert(net.op=="discard" and net.cmd==2 and not find(screen,"PackOptions"))
click("Cất [Q]")
assert(net.op=="move" and net.cmd.dst=="safe" and net.seq==state.seq)
print("PASS: selecting a locked gold item, blocked discard, Q, lock state refresh and quick safe button")

-- The Studio report showed GetGuiInset = (0,58), yet only 750 of 874
-- horizontal pixels were usable. Mock the actual ScreenGui contract, keeping
-- InputObject and AbsolutePosition coordinates relative to that safe region.
local sizes={{874,402,62,62,58},{800,360,0,0,58},{844,390,44,0},{844,390,0,44},{1366,768},{1024,768},{812,375},{390,844},{360,740},{320,480},{320,568},{640,360},{568,320,44},{896,414,44}}
for _,size in ipairs(sizes) do
    notch=size[3] or 0
    rightNotch=size[4] or notch
    top=size[5] or 36
    screen.AbsoluteSize=r.Vector2.new(size[1]-notch-rightNotch,size[2]-top)
    input.TouchEnabled=size[1]<900
    resize.fire()
    key("B")
    assert(find(screen,"IndexButton"))
    frame()
    -- Left-side shortcut must never cover the Studio controls or event banner.
    for _,testing in {false,true} do
        for _,weather in {false,true} do
            local idle=sample()
            idle.event=nil
            idle.test=testing
            if not testing and not weather then idle.msg="Bạn đã rời quầy." end
            if weather then idle.disaster=1 end
            notify(idle)
            frame()
            if idle.msg then
                local notice=assert(find(screen,"FieldNotice"))
                assert(notice.Text==idle.msg and notice.AbsoluteSize.X==math.min(386,screen.AbsoluteSize.X-16))
                assert(notice.AbsolutePosition.Y+notice.AbsoluteSize.Y<=find(screen,"StaminaBar").AbsolutePosition.Y)
            end
            local index=find(screen,"IndexButton")
            local a,w=index.AbsolutePosition,index.AbsoluteSize
            assert(a.X>=0 and a.Y>=0 and a.X+w.X<=screen.AbsoluteSize.X and a.Y+w.Y<=screen.AbsoluteSize.Y)
            if screen.AbsoluteSize.X>=760 then
                local mission=find(screen,"Mission")
                assert(mission.AbsolutePosition.X+mission.AbsoluteSize.X<=screen.AbsoluteSize.X-200)
            end
            local controls={"PackButton","IndexButton","Wallet","Mission","Risk","StaminaBar"}
            if input.TouchEnabled then
                table.insert(controls,"SprintButton")
                table.insert(controls,"BurstButton")
            end
            if weather then table.insert(controls,"Event") end
            if testing then table.insert(controls,"Studio") end
            table.insert(controls,"FieldAction")
            for i,id in ipairs(controls) do
                local item=assert(find(screen,id),id)
                local pos,sz=item.AbsolutePosition,item.AbsoluteSize
                assert(pos.X>=0 and pos.Y>=0 and pos.X+sz.X<=screen.AbsoluteSize.X+.01 and pos.Y+sz.Y<=screen.AbsoluteSize.Y+.01,id)
                if id=="IndexButton" or id=="PackButton" or id=="FieldAction" then
                    assert(sz.Y>=44 and sz.X>=44,"small "..id)
                end
                for j=1,i-1 do
                    local other=find(screen,controls[j])
                    local origin,extent=other.AbsolutePosition,other.AbsoluteSize
                    assert(pos.X>=origin.X+extent.X or pos.Y>=origin.Y+extent.Y or
                        origin.X>=pos.X+sz.X or origin.Y>=pos.Y+sz.Y,id.." overlaps "..controls[j])
                end
            end
            if testing then
                click("Studio")
                frame()
                click("Tua 1 đợt")
                assert(net.op=="skip")
            end
        end
    end
    notify(first)
    frame("index"..size[1])
    if size[1]==874 then
        assert(screen.AbsoluteSize==r.Vector2.new(750,344))
        local nextChest=table.clone(first)
        nextChest.cells=1
        notify(nextChest)
        frame("next874")
        local hint=find(screen,"NextStep")
        assert(hint.Text:find("rương có mảnh") and hint.AbsolutePosition.X+hint.AbsoluteSize.X<=750)
    end
    if input.TouchEnabled then
        root.Position=r.Vector3.new(0,4,-237)
        notify(first)
        assert(line("NextStep")=="Giữ nút Lục tìm")
        local pick=sample()
        pick.seq=state.seq+1
        pick.key="Outer_01"
        pick.cells=0
        notify(pick)
        assert(find(screen,"Chạm vào món vừa soi để lấy 1 mảnh pin."))
        key("B")
        root.Position=r.Vector3.new(0,4,-305)
    end
    click("IndexButton")
    frame()
    if input.TouchEnabled then
        local button=assert(find(screen,"CloseIndex"))
        assert(button.AbsoluteSize.X>=44 and button.AbsoluteSize.Y>=44,"Index target too small")
        assert(button.AbsolutePosition.Y+button.AbsoluteSize.Y<=find(screen,"Bệnh viện").Parent.AbsolutePosition.Y)
        click("IslandGuide")
        frame()
        for i=1,8 do
            local tile=find(screen,"Isle"..i)
            assert(tile.AbsoluteSize.Y>=44 and tile.AbsoluteSize.X>=44,"small island tile "..size[1])
            assert(tile.AbsolutePosition.Y+tile.AbsoluteSize.Y<=screen.AbsoluteSize.Y)
        end
        click("IslandGuide")
    end
    click(input.TouchEnabled and "Đóng" or "Đóng  [J]")
    assert(not find(screen,"PackActions"))
    for level=1,4 do
        state.packLv=level
        state.seq+=1
        state.event="search"
        net.OnClientEvent.fire(state)
        frame(if level==4 then "bag"..size[1] elseif level==1 then "starter"..size[1] else nil)
        if size[1]==844 or size[1]==874 then
            local function checkLandscape()
                local loot,bag=find(screen,"Grid_loot"),find(screen,"Grid_bag")
                assert(loot.AbsolutePosition.X+loot.AbsoluteSize.X<=bag.AbsolutePosition.X)
                local pack=find(screen,"Backpack")
                local center=pack.AbsolutePosition.X+pack.AbsoluteSize.X/2
                assert(math.abs(center-screen.AbsoluteSize.X/2)<.1)
                assert(loot.AbsolutePosition.X>=0 and bag.AbsolutePosition.X+bag.AbsoluteSize.X<=screen.AbsoluteSize.X)
                return bag.AbsolutePosition.X
            end
            local oldX=checkLandscape()
            local finger={UserInputType=E.UserInputType.Touch,Position=coordinate("loot",4,2,4)}
            input.InputBegan.fire(finger,false)
            finger.Position=coordinate("bag",6,level+3,level+4)
            input.InputChanged.fire(finger)
            notch,rightNotch=rightNotch,notch
            flip.fire()
            frame()
            assert(math.abs(checkLandscape()-oldX)<.1)
            net.op=nil
            input.InputEnded.fire(finger)
            assert(not net.op,"turning the phone must cancel the old drag")
            notch,rightNotch=rightNotch,notch
            flip.fire()
            frame()
            checkLandscape()
        end
        assert(commands(2)==2)
        click("Tùy chọn")
        frame()
        click("Xong")
        touchDrag(level)
        click("An toàn")
        frame(if level==1 then "safe"..size[1] else nil)
        key("J")
        if not find(screen,"Card_LC48") then click("Bệnh viện") end
        frame(if level==4 then "journal"..size[1] else nil)
        key("J")
        state.event="sample" state.inspect=2
        net.OnClientEvent.fire(state)
        assert(find(screen,"Đặt lại"))
        frame(if level==4 then "view"..size[1] else nil)
        key("B")
        state.inspect=nil state.event="locker" state.home=true
        net.OnClientEvent.fire(state)
        frame(if level==1 then "store"..size[1] else nil)
        assert(commands(4)==4)
        click("Kho 1/3")
        frame()
        assert(find(screen,"Kho 2/3"))
        local choice={UserInputType=E.UserInputType.Touch,Position=coordinate("bag",4,1,level+4)}
        input.InputBegan.fire(choice,false)
        input.InputEnded.fire(choice)
        click("Thêm")
        frame()
        assert(not find(screen,"Bán  •  104.960 xu") and not find(screen,"Bỏ"))
        click("Xong")
        assert(not find(screen,"Mua đồ"))
        local offer=sample()
        offer.event="market"
        offer.stall="sell"
        offer.key=nil
        offer.seq=state.seq+1
        offer.packLv=level
        net.OnClientEvent.fire(offer)
        assert(find(screen,"TradingDesk") and not find(screen,"Backpack") and not find(screen,"Storage"))
        net.op=nil
        key("G") key("J")
        assert(not net.op and not find(screen,"CollectionJournal"))
        if level==1 then
            frame("sell"..size[1])
            click("Bán tất cả")
            assert(line("TradeAction")=="Bán 3 món" and find(screen,"5.910 xu") and find(screen,"379.930 xu"))
            assert(find(screen,"Preview3") and not find(screen,"Preview4") and not find(screen,"Offer1"))
            frame("bulk"..size[1])
            click("TradeAction")
            assert(not net.op and find(screen,"Xác nhận bán 3 món"))
            click("Below5")
            assert(not net.op and line("TradeAction")=="Bán 4 món" and find(screen,"32.150 xu"))
            click("Below6")
            assert(find(screen,"Sẽ bán cả 2 món vàng!") and find(screen,"313.750 xu") and not find(screen,"104.960"))
            click("TradeAction")
            assert(not net.op and find(screen,"Xác nhận bán 6 món"))
            frame("gold"..size[1])
            click("Source_safe")
            click("TradeAction")
            assert(not net.op and find(screen,"Không có món phù hợp"))
            click("Source_bag")
            assert(line("TradeAction")=="Bán 3 món")
            click("Bán từng món")
            click("Offer2")
            click("TradeAction")
            assert(not net.op and find(screen,"Đang khóa"))
            assert(find(screen,"Giá món") and find(screen,"Số dư hiện tại") and not find(screen,"Số dư mới"))
            click("Source_safe")
            assert(find(screen,"Ngăn này đang trống") and not find(screen,"TradeAction"))
            click("Source_bag")
            click("TradeAction")
            assert(not net.op and find(screen,"Xác nhận bán"))
            click("Offer3")
            assert(not net.op and not find(screen,"Xác nhận bán"))
            click("TradeAction")
            click("TradeAction")
            assert(net.op=="sell" and net.cmd.src=="bag" and net.cmd.i==3 and net.seq==offer.seq)
            net.op=nil
            click("TradeAction")
            assert(not net.op)
        end
        click("CloseMarket")
        assert(net.op=="close" and not find(screen,"TradingDesk"))
        offer.stall="upgrade"
        notify(offer)
        frame(if level==1 then "shop"..size[1] else nil)
        assert(not find(screen,"Source_bag") and not find(screen,"BulkMode"))
        net.op=nil
        click("SwordRack")
        for i=1,6 do
            click("Tier"..i)
            assert(find(screen,"SwordName") and not find(screen,"TradeAction"))
            if i==5 then assert(line("SwordRecipe")=="Trụ nhật hoa    1 / 1") end
        end
        frame(if level==1 then "swords"..size[1] else nil)
        click("ZoomIn") click("ZoomOut") click("ResetSword")
        services.RunService.RenderStepped.fire(.016)
        assert(not net.op)
        click("SwordRack")
        net.op=nil
        click("TradeAction")
        if level==1 then
            assert(not net.op and find(screen,"Xác nhận mua") and find(screen,"367.520 xu"))
            click("Upgrade2")
            assert(not net.op and find(screen,"Nâng cấp"))
            click("Upgrade1")
            click("TradeAction")
            click("TradeAction")
            assert(net.op=="pack" and net.seq==offer.seq)
        elseif level==4 then
            assert(not net.op and find(screen,"Đã tối đa"))
            click("Weapons")
            frame("arms"..size[1])
            click("Upgrade2")
            click("TradeAction")
            assert(not net.op and find(screen,"Đang dùng"))
            click("Upgrade1")
            click("TradeAction")
            click("TradeAction")
            assert(net.op=="weapon" and net.cmd==1)
        end
        state.home=false
    end
end
print("PASS: drag targets and control bounds on 14 configurations including left and right cutouts and 4 bag levels")

-- After a failed touch pickup, a suggestion must require a second, deliberate tap.
local full=sample()
full.seq=state.seq+1
full.bag={}
for y=1,5 do for x=1,6 do table.insert(full.bag,specimen(49,x,y)) end end
full.bag[23].value=500
full.loot={specimen(49,1,1)}
full.loot[1].order=1
full.total,full.found,full.scan=1,1,nil
local function tapChest()
    full.event="search"
    net.OnClientEvent.fire(full)
    frame()
    local tap={UserInputType=E.UserInputType.Touch,Position=coordinate("loot",1,1,4)}
    input.InputBegan.fire(tap,false)
    input.InputEnded.fire(tap)
    assert(net.cmd.quick and net.cmd.src=="loot" and net.cmd.dst=="bag")
    full.event="notice"
end
tapChest()
net.OnClientEvent.fire(full)
assert(find(screen,"Cất gợi ý") and net.cmd.src=="loot")
click("Cất gợi ý")
assert(net.cmd.src=="bag" and net.cmd.i==23 and net.cmd.dst=="safe" and net.seq==full.seq)
tapChest()
full.seq+=1
net.OnClientEvent.fire(full)
assert(not find(screen,"Cất gợi ý"))
print("PASS: explicit quick-safe suggestion after touch rejection, stale response ignored")

assert(atlases==1 and line("BagSpace")=="Đầy  30/30")
print("PASS: shared bag icons, wallet and capacity indicators")

key("B")
-- Double-click on a revealed chest item quick-loots on desktop without breaking single click.
input.TouchEnabled=false
net.op,net.cmd=nil,nil
local dblState=sample()
dblState.seq=full.seq+1
dblState.loot={specimen(49,1,1)}
dblState.loot[1].order=1
dblState.total,dblState.found,dblState.scan=1,1,nil
dblState.event="search"
notify(dblState)
local clickPos=coordinate("loot",1,1,4)
local click1={UserInputType=E.UserInputType.MouseButton1,Position=clickPos}
input.InputBegan.fire(click1,false)
input.InputEnded.fire(click1)
assert(not net.op)
local click2={UserInputType=E.UserInputType.MouseButton1,Position=clickPos}
input.InputBegan.fire(click2,false)
input.InputEnded.fire(click2)
assert(net.op=="move" and net.cmd.quick and net.cmd.src=="loot" and net.cmd.dst=="bag")
dblState.event="end"
notify(dblState)
print("PASS: mouse double-click quick loot in chest")

local fresh=sample()
fresh.seq=dblState.seq+1
fresh.event=nil
fresh.discovered.LC51=true
notify(fresh)
click("IndexButton")
if not find(screen,"Card_LC51") then click("Bệnh viện") end
assert(find(find(screen,"Card_LC51"),"MỚI") and line("CrystalHint")=="Thêm 4 món mới")
key("J")
click("IndexButton")
assert(not find(screen,"MỚI"))
key("J")
local award=env.require(client.Journal).award
for n,expected in pairs({[0]=0,[1]=1,[7]=1,[8]=2,[15]=2,[16]=3,[31]=3,[32]=4}) do
    assert(award(n)==expected)
end
-- A long CoreGui list can consume clicks over the inventory at any resolution.
-- Check the on/off state across child dialogs, forced closes, and destruction.
assert(listEnabled)
input.TouchEnabled=false
notch,rightNotch,top=0,0,58
screen.AbsoluteSize=r.Vector2.new(1096,605)
resize.fire()
for _,enabled in {false,true} do
    listEnabled=enabled
    click("PackButton")
    frame()
    assert(not listEnabled)
    key("J")
    click("CloseIndex")
    assert(not listEnabled and find(screen,"ClosePack"))
    click("ClosePack")
    assert(listEnabled==enabled)
    click("IndexButton")
    assert(not listEnabled)
    click("CloseIndex")
    assert(listEnabled==enabled)
end
local core=sample()
core.seq=fresh.seq+1
core.unit="A"
core.cash=0
core.active=true
core.cells=2
core.baseLv=1
core.autoPack=false
core.canUndo=false
core.delivered=0
local function medkit(x)
    return {name="Túi cứu thương",value=1640,grade=2,w=2,h=2,x=x,y=1,icon=11}
end
core.bag={medkit(1),medkit(4),specimen(73,6,1)}
core.bag[3].locked=true
core.safe={specimen(49,1,1)}
core.key=nil
core.core=true
core.event=nil
notify(core)
click("PackButton")
assert(line("PackHint")=="Đang giữ pin lõi. Về kho để giao.")
core.home=true
core.event="locker"
screen.AbsoluteSize=r.Vector2.new(812,605)
resize.fire()
notify(core)
frame("homeQA")
assert(line("BagSpace")=="10 / 30 ô" and line("BagValue")=="20.560 xu")
assert(line("PackHint")=="Bấm Gửi + pin để giao pin và cất đồ.")
click("Gửi + pin")
assert(net.op=="all" and net.seq==core.seq)
core.event="moved"
core.seq+=1
core.core=false
core.delivered=1
core.vault,core.bag=core.bag,{}
notify(core)
assert(line("BagSpace")=="0 / 30 ô" and find(find(screen,"Grid_vault"),"Locked"))
assert(not line("PackHint"):find("Gửi + pin",1,true))
core.event="death"
notify(core)
assert(listEnabled)
click("PackButton")
assert(not listEnabled)
screen.Destroying.fire()
assert(listEnabled)
key("B")
input.TouchEnabled=true
fresh.seq=core.seq
print("PASS: player list restored on dismiss, death and teardown, correct core handoff before/at/after counter")

fresh.event="market"
fresh.stall="upgrade"
fresh.key=nil
fresh.cash=100
fresh.owned={["1"]=true}
fresh.seq+=1
notify(fresh)
net.op=nil
click("TradeAction")
assert(not net.op and find(screen,"Chưa đủ xu") and find(screen,"6.400 xu"))
click("Weapons")
click("TradeAction")
assert(net.op=="weapon" and net.cmd==1)
local repairState=table.clone(fresh)
repairState.seq+=1
repairState.cash=200
repairState.weapon=4
repairState.owned={["1"]=true,["4"]=true}
repairState.durability={["1"]=20,["4"]=10}
repairState.bag={
    {name="Dây đồng",icon=1,grade=1,value=200,w=1,h=1,x=1,y=1},
    {name="Ốc titan",icon=2,grade=1,value=200,w=1,h=1,x=2,y=1},
}
repairState.vault={}
repairState.event=nil
notify(repairState)
click("Upgrade4")
net.op,net.cmd=nil,nil
click("TradeAction")
assert(not net.op and find(screen,"Xác nhận sửa"))
click("TradeAction")
assert(net.op=="repair" and net.cmd==4)
-- The next action is enabled only after the server acknowledges dagger repair.
local repaired=table.clone(repairState)
repaired.seq+=1
repaired.cash-=50
repaired.bag={repairState.bag[1]}
repaired.durability={["1"]=20,["4"]=20}
repaired.event="moved"
notify(repaired)
click("Upgrade1")
net.op,net.cmd=nil,nil
assert(line("RepairWeapon")=="Sửa vũ khí (134 xu + 1 VL)")
click("RepairWeapon")
click("RepairWeapon")
assert(net.op=="repair" and net.cmd==1)
fresh.seq=repaired.seq+1
fresh.stall="sell"
fresh.safe={specimen(49,1,1)}
for i=1,9 do table.insert(fresh.vault,specimen(49,1,1)) end
notify(fresh)
click("Source_vault")
net.op=nil
click("BulkMode")
assert(find(screen,"1.800 xu") and find(screen,"Bán 9 món"))
click("NextPage")
assert(find(screen,"Preview9") and not find(screen,"Preview1"))
click("TradeAction")
assert(find(screen,"Xác nhận bán 9 món") and not net.op)
local refresh=table.clone(fresh)
refresh.seq+=1
refresh.event=nil
notify(refresh)
assert(not find(screen,"Xác nhận bán 9 món"))
click("TradeAction")
click("TradeAction")
assert(net.op=="sellAll" and net.seq==refresh.seq and net.cmd.src=="vault" and net.cmd.below==4)
net.op=nil
click("TradeAction")
assert(not net.op)
refresh.event="moved"
refresh.seq+=1
refresh.vault={}
notify(refresh)
assert(find(screen,"Bán tất cả") and not find(screen,"Below4"))
fresh.seq=refresh.seq+1
notify(fresh)
click("Source_vault")
click("NextPage")
assert(find(screen,"Offer9") and not find(screen,"Offer1"))
click("TradeAction")
local changed=table.clone(fresh)
changed.event=nil
changed.seq+=1
notify(changed)
assert(not find(screen,"Xác nhận bán"))
click("TradeAction")
click("TradeAction")
assert(net.op=="sell" and net.cmd.src=="vault" and net.cmd.i==9)
changed.event="moved"
changed.seq+=1
changed.vault={}
notify(changed)
click("Source_safe")
click("TradeAction")
click("TradeAction")
assert(net.op=="sell" and net.cmd.src=="safe")
local wornSell=table.clone(changed)
wornSell.seq+=1
wornSell.event="market"
wornSell.stall="sell"
local wornGold=specimen(76,1,1)
wornGold.baseValue=104960
wornGold.cond=80
wornGold.value=83968
wornSell.bag={wornGold}
notify(wornSell)
assert(find(screen,"80%") and find(screen,"83.968 xu") and
    find(screen,cfg.grades[wornGold.grade].."  •  "..wornGold.w.."×"..wornGold.h.."  •  80% (gốc 104.960)"))
changed.seq=wornSell.seq+1
changed.event="end"
changed.stall=nil
notify(changed)
assert(not find(screen,"TradingDesk") and find(screen,"PackButton") and listEnabled)
key("B")
key("B")
local Movement=env.require(client.Movement)
for _,pair in {{0,5,25},{825,10,40}} do
    Movement.setFitness({xp=pair[1]})
    local runner=table.clone(Movement.getState())
    runner.sprintHeld=true
    runner.blocked=false
    assert(runner.stamina==pair[2]*20 and runner.maxStamina==runner.stamina)
    for _=1,pair[2]*10-1 do
        assert(Movement.stepState(runner,.1,true)==pair[3] and not runner.exhausted)
    end
    Movement.stepState(runner,.1,true)
    assert(runner.stamina==0 and runner.exhausted)
end
local upgraded=Movement.getState()
upgraded.stamina=1
Movement.applyBoost(6)
assert(upgraded.stamina==200 and upgraded.boostTimer==6)
local boosted=table.clone(upgraded)
boosted.sprintHeld=true
boosted.blocked=false
assert(Movement.stepState(boosted,.1,true)==40 and math.abs(boosted.stamina-199.1)<.001)
upgraded.boostTimer=0
Movement.setFitness({xp=0})
print("PASS: continuous sprint lasts 5s at 25 and 10s at 40 stud/s")
local sim=Movement.createState()
sim.sprintHeld=true
for _=1,10 do assert(Movement.stepState(sim,.1,true)==Movement.sprintSpeed) end
assert(sim.stamina==80 and sim.mode=="sprint")
local slid,kind=Movement.trySlide(sim,true,r.Vector3.new(0,0,-1),r.Vector3.new(0,0,-1))
assert(slid and kind=="slide" and sim.stamina==58 and sim.mode=="slide")
Movement.stepState(sim,0.1,true)
assert(sim.burstSpeed>Movement.sprintSpeed)
Movement.zoom(sim,3)
for _=1,5 do Movement.stepState(sim,0.1,false) end
assert(sim.zoomRatio>1.3)

local live=Movement.getState()
local player=services.Players.LocalPlayer
player.CameraMode=E.CameraMode.Classic
player.CameraMinZoomDistance=.5
player.CameraMaxZoomDistance=400
env.workspace.CurrentCamera.Focus=r.CFrame.new(0,0,-12)
env.workspace.CurrentCamera.FieldOfView=70
input.MouseDeltaSensitivity=.85
input.MouseIconEnabled=true
assert(not live.bodycam and not find(screen,"BodycamBadge") and not find(screen,"CenterDot"))
input.TouchEnabled=false
screen.AbsoluteSize=r.Vector2.new(1200,680)
resize.fire()
Movement.toggleCamera()
assert(live.bodycam and live.reticle and input.MouseIconEnabled==false and input.MouseBehavior==E.MouseBehavior.LockCenter)
local fill=assert(find(screen,"StaminaFill"))
assert(fill.Position.X.Offset==0 and fill.Size.X.Offset==164 and line("StaminaText")=="100%")
live.stamina=50
live.zoomRatio=2.2
live.spotted=2
services.RunService.RenderStepped.fire(0.05)
assert(find(screen,"CenterDot") and input.MouseIconEnabled==false)
assert(fill.Position.X.Offset==0 and fill.Size.X.Offset==82 and line("StaminaText")=="50%")
assert(line("BodycamText"):match("^ZOOM 2%.2×"))
key("B")
assert(live.blocked and not live.reticle and live.zoomRatio==1 and not live.sprintHeld)
assert(input.MouseIconEnabled==true and input.MouseBehavior==E.MouseBehavior.Default and not find(screen,"CenterDot"))
services.RunService.RenderStepped.fire(.05)
assert(player.CameraMode==E.CameraMode.Classic and input.MouseBehavior==E.MouseBehavior.Default and input.MouseIconEnabled==true)
key("B")
assert(not live.blocked and live.bodycam and live.reticle and input.MouseIconEnabled==false and input.MouseBehavior==E.MouseBehavior.LockCenter and find(screen,"CenterDot"))
Movement.toggleCamera()
assert(not live.bodycam and not live.reticle and input.MouseIconEnabled==true)
assert(player.CameraMode==E.CameraMode.Classic and player.CameraMinZoomDistance==12)
services.RunService.RenderStepped.fire(.05)
assert(not find(screen,"CenterDot"))
assert(player.CameraMinZoomDistance==.5 and env.workspace.CurrentCamera.FieldOfView==70)
local tired=Movement.createState()
tired.stamina=17
assert(not Movement.trySlide(tired,true,r.Vector3.xAxis))
tired.stamina=21
tired.sprintHeld=true
assert(not Movement.trySlide(tired,true,r.Vector3.xAxis))
local camera={WorldToViewportPoint=function() return r.Vector3.zero,true end}
local target=r.Vector3.new(0,0,-12)
env.workspace.Raycast=function() return nil end
assert(Movement.canSpot(camera,r.Vector3.zero,target,{},{}))
env.workspace.Raycast=function() return {Instance={IsDescendantOf=function()return false end}} end
assert(not Movement.canSpot(camera,r.Vector3.zero,target,{},{}))
env.workspace.Raycast=nil
print("PASS: album badges and ranks, Lumi and motion toggles, shop price change, confirmation, stamina right-to-left bar and bodycam zoom")
