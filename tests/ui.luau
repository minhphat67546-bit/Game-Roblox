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
    return {WaitForChild=function(_,name)return assert(p[name],name) end}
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
    [client.FieldView]={robot={step=function()end},weather=function()end,award=function()end},
    [client.ItemModels]={thumbnail=function(parent,id,w,h,rotated,silhouette)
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
        for _,child in obj.children do
            if child.ClassName=="UISizeConstraint" and child.MaxSize then
                w=math.min(w,child.MaxSize.X)
                h=math.min(h,child.MaxSize.Y)
            end
        end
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
services.Players.LocalPlayer.Character={FindFirstChild=function() return root end}
local function chest(key,x,z)
    local model={Name=key,GetChildren=function()return {} end,Parent={FindFirstChild=function()end}}
    local lid=new("Part")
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
assert(line("NextStep"):find("65 stud") and find(one,"LocationTag"))
assert(find(screen,"Lumi"))
assert(line("Risk"):find("An toàn") and line("FieldAction")=="An toàn")
click("Bỏ qua")
notify(first)
assert(not find(one,"LocationTag") and not find(screen,"Lumi") and line("Objective")=="Khám phá tự do")
click("Chỉ đường")
notify(first)
assert(find(one,"LocationTag"))
first.claimed.Outer_01=true
notify(first)
assert(find(two,"LocationTag") and not find(one,"LocationTag"))
first.claimed.Outer_01=nil
for z,word in {[-292]="vạch xanh",[-278]="rơi đồ",[-138]="vạch đỏ",[-120]="mất máu"} do
    root.Position=r.Vector3.new(0,4,z)
    notify(first)
    assert(line("Risk"):find(word))
end
root.Position=r.Vector3.new(0,4,-305)
notify(first)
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
assert(find(one,"LocationTag"))
root.Position=r.Vector3.new(0,4,-237)
notify(first)
assert(line("NextStep"):find("Giữ E"))
local pickup=sample()
pickup.cells=0 pickup.key="Outer_01"
notify(pickup)
assert(find(screen,"Kéo một món vào ba lô để lấy 1 mảnh pin."))
pickup=table.clone(pickup)
pickup.cells=1 pickup.event="moved"
pickup.msg="Đã nhặt 2 món + 1 mảnh pin"
notify(pickup)
assert(line("PackHint"):find("Đã nhặt") and line("PackHint"):find("rương này có đồ mới"))
pickup.msg=nil
notify(pickup)
assert(line("PackHint"):find("rương khác") and line("PackHint"):find("rương này có đồ mới"))
key("B")
pickup.key=nil pickup.event=nil
notify(pickup)
assert(line("Cells")=="1/2" and not find(one,"LocationTag") and find(two,"LocationTag"))
assert(line("Advice"):find("chờ đợt mới"))
local enough=table.clone(pickup)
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
click("Tìm tiếp")
notify(enough)
assert(line("Objective")=="Đang giữ pin lõi" and line("NextStep"):find("phòng máy"))
click("Về nhà C")
notify(enough)
assert(line("Objective"):find("Giao pin"))
local blocked=table.clone(first)
blocked.unit="D"
blocked.bagBlocked=true
blocked.counter=r.Vector3.new(230,4,230)
notify(blocked)
click("Về nhà D")
notify(blocked)
assert(line("Objective")=="Về nhà D" and line("NextStep"):find("quầy kho"))
blocked.home=true
notify(blocked)
assert(line("NextStep"):find("Gửi"))
click("Tìm tiếp")
notify(blocked)
assert(line("Objective")=="Tìm mảnh pin")
root.Position=r.Vector3.new(0,4,-240)
local lamp=table.clone(enough)
lamp.baseLit=false lamp.core=false lamp.active=false
notify(lamp)
assert(line("Objective")=="Về nhà C" and line("Advice"):find("bật đèn"))
click("Tìm tiếp")
notify(lamp)
assert(line("NextStep"):find("phòng máy"))
first.reset=600
notify(first)
assert(find(one,"LocationTag"))
root.Position=r.Vector3.new(0,4,-305)
print("PASS: first chest, cell earned, next chest, room, PvP, core return and reset")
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
assert(commands(3)==3 and find(screen,"Nhặt tất cả") and not find(screen,"IndexButton"))
assert(not find(screen,"Tự xếp khi nhặt nhanh") and not find(screen,"Kho C ở xa"))
print("PASS: chest actions, standalone Index button and J return directly to island")
services.RunService.RenderStepped.fire(.016)
frame("loot")
assert(atlases==1 and find(screen,"PackIcon0").ImageContent)
assert(line("BagSpace")=="26 / 30 ô" and line("BagValue")=="209.355 xu")
assert(math.abs(find(screen,"CapacityMeter").Size.X.Scale-26/30)<.001)

assert(find(find(screen,"Grid_bag"),"52.480"))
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
assert(find(find(screen,"Grid_bag"),"13.120"))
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
            idle.bagBlocked=true
            if weather then idle.disaster=1 end
            notify(idle)
            frame()
            local index=find(screen,"IndexButton")
            local a,w=index.AbsolutePosition,index.AbsoluteSize
            assert(a.X>=0 and a.Y>=0 and a.X+w.X<=screen.AbsoluteSize.X and a.Y+w.Y<=screen.AbsoluteSize.Y)
            local controls={"PackButton","IndexButton","Wallet","Mission","Risk","RouteChoice"}
            if weather then table.insert(controls,"Event") end
            if testing then table.insert(controls,"Studio") end
            table.insert(controls,"FieldAction")
            for i,id in ipairs(controls) do
                local item=assert(find(screen,id),id)
                local pos,sz=item.AbsolutePosition,item.AbsoluteSize
                assert(pos.X>=0 and pos.Y>=0 and pos.X+sz.X<=screen.AbsoluteSize.X+.01 and pos.Y+sz.Y<=screen.AbsoluteSize.Y+.01,id)
                if id=="IndexButton" or id=="PackButton" or id=="FieldAction" or id=="RouteChoice" then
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
        for _,name in {"PackButton","Mission","NextStep","Advice"} do
            local f=assert(find(screen,name),name)
            local x=f.AbsolutePosition.X
            assert(x>=0 and x+f.AbsoluteSize.X<=screen.AbsoluteSize.X+.01,name)
        end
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
        click("Nhặt tất cả")
        assert(net.op=="takeAll" and net.cmd.key=="Outer_01" and net.cmd.slot==1 and net.seq==pick.seq and net.cmd.found==2)
        key("B")
        root.Position=r.Vector3.new(0,4,-305)
    end
    click("IndexButton")
    frame()
    if input.TouchEnabled then
        local button=assert(find(screen,"CloseIndex"))
        assert(button.AbsoluteSize.X>=44 and button.AbsoluteSize.Y>=44,"Index target too small")
        if size[1]==800 then print("PASS: Galaxy A06 simulated Index close size",button.AbsoluteSize) end
        assert(button.AbsolutePosition.Y+button.AbsoluteSize.Y<=find(screen,"Bệnh viện").Parent.AbsolutePosition.Y)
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
        assert(commands(3)==3 and find(screen,"Nhặt tất cả"))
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
        assert(find(screen,"Bán  •  52.480 xu"))
        net.op=nil
        click("Bán  •  52.480 xu")
        assert(not net.op)
        click("Xác nhận bán")
        assert(net.op=="sell" and net.cmd.i==2 and net.seq==state.seq)
        assert(not find(screen,"PackOptions"))
        click("Thêm")
        click("Bỏ chọn")
        click("Mua đồ")
        frame(if level==1 then "shop"..size[1] else nil)
        if level==1 then
            assert(line("PackHint"):find("Kiếm sao  •  Đủ xu") and line("PackHint"):find("Ba lô cấp 2  •  Đủ xu"))
            assert(find(find(screen,"Buy_weapon1"),"4.500 xu"))
            net.op=nil
            click("Buy_pack0")
            assert(not net.op and find(screen,"Xác nhận"))
            click("Buy_base0")
            assert(not net.op and find(find(screen,"Buy_pack0"),"6.500 xu"))
            click("Buy_pack0")
            assert(line("PackHint"):find("Còn lại 367.520 xu",1,true))
            frame("buy"..size[1])
            click("Buy_pack0")
            assert(net.op=="pack" and net.seq==state.seq)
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
full.bagBlocked=true
full.msg="Ba lô thiếu chỗ."
net.OnClientEvent.fire(full)
assert(find(screen,"Cất & nhặt") and net.cmd.src=="loot" and not net.cmd.protect)
assert(line("PackHint"):find(full.loot[1].name,1,true))
full.msg=nil
click("Cất & nhặt")
assert(net.cmd.src=="loot" and net.cmd.i==1 and net.cmd.protect==23 and net.cmd.dst=="bag" and net.seq==full.seq)
assert(net.cmd.order==1 and net.cmd.key==full.key and net.cmd.slot==full.slot and net.cmd.quick)
tapChest()
full.seq+=1
net.OnClientEvent.fire(full)
assert(not find(screen,"Cất & nhặt"))
-- Only the blocked batch may select a retry, never a later discovery.
full.event="moved"
full.blockedThrough=1
full.loot[1].order=2
full.found,full.total=2,2
full.seq+=1
notify(full)
assert(not find(screen,"Cất & nhặt") and find(screen,"Nhặt tất cả"))
full.blockedThrough=2
notify(full)
assert(find(screen,"Cất & nhặt") and not net.cmd.protect)
key("Q")
assert(net.cmd.order==2 and net.cmd.protect==23)
full.blockedThrough=nil
full.safe={specimen(49,1,1),specimen(49,2,1),specimen(49,1,2),specimen(49,2,2)}
full.seq+=1
tapChest()
notify(full)
assert(not find(screen,"Cất & nhặt") and find(screen,"GoHome"))
click("GoHome")
assert(net.op=="close" and listEnabled)
full.key=nil
full.event=nil
notify(full)
assert(line("Objective")=="Về nhà C" and line("Advice"):find("Ba lô đầy"))
click("Tìm tiếp")
key("B")
print("PASS: deliberate safe pickup, stale or unseen item excluded, full bag route home")

assert(atlases==1 and line("BagSpace")=="Đầy  30/30")
print("PASS: shared bag icons, wallet and capacity indicators")

key("B")
local fresh=sample()
fresh.seq=full.seq+1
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
do
    local check=table.clone(first)
    check.seq=fresh.seq
    check.counter=r.Vector3.new(0,0,-320)
    for _,size in {r.Vector2.new(1096,605),r.Vector2.new(800,600),r.Vector2.new(750,323),r.Vector2.new(1096,605)} do
        screen.AbsoluteSize=size
        resize.fire()
        for _,route in {"Bỏ qua","Chỉ đường","Về nhà A","Tìm tiếp"} do
            check.bagBlocked=route=="Về nhà A" or route=="Tìm tiếp"
            notify(check)
            frame()
            assert(listEnabled and line("RouteChoice")==route)
            for _,name in {"Mission","RouteChoice"} do
                local gui=assert(find(screen,name))
                local right=size.X-gui.AbsolutePosition.X-gui.AbsoluteSize.X
                assert(right>=200 and (size.X~=1096 or right==216),name.." roster margin "..right)
            end
            click(route)
        end
    end
    notify(fresh)
    print("PASS: 216 px mission and route margin at 1096x605, all four actions outside player list")
end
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
-- Test the actual HUD message, with the same instance kept across resize.
net.OnClientEvent.fire({effect="miss",ready=1,msg="Đi tới mặt trước rương"})
for _,size in {r.Vector2.new(750,323),r.Vector2.new(320,444),r.Vector2.new(1096,605)} do
    screen.AbsoluteSize=size
    resize.fire()
    frame()
    local toast=assert(find(screen,"Đi tới mặt trước rương"))
    local width=math.min(size.X-16,386)
    assert(toast.AbsoluteSize.X==width and toast.AbsolutePosition.X==(size.X-width)/2)
end
print("PASS: HUD notification fits the safe area before and after rotation")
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
    return {name="Túi cứu thương",value=820,grade=2,w=2,h=2,x=x,y=1,icon=11}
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
assert(line("BagSpace")=="10 / 30 ô" and line("BagValue")=="10.280 xu")
assert(line("PackHint")=="Bấm Gửi + pin để giao pin và cất đồ.")
click("ClosePack")
assert(line("NextStep")=="Mở kho và chọn Gửi + pin" and listEnabled)
local afterWindow=table.clone(core)
afterWindow.active=false
afterWindow.event=nil
notify(afterWindow)
assert(line("Advice")=="Mở kho và chọn Gửi + pin.")
notify(core)
assert(not listEnabled and find(screen,"Gửi + pin"))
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
core.event="search"
core.key="Outer_01"
core.home=false
notify(core)
assert(not listEnabled)
core.event="end"
core.key=nil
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

fresh.event="locker"
fresh.home=true
fresh.cash=100
fresh.weapon=0
fresh.seq+=1
notify(fresh)
click("Mua đồ")
assert(line("PackHint")=="Kiếm sao  •  Thiếu 4.400 xu\nBa lô cấp 2  •  Thiếu 6.400 xu")
net.op=nil
click("Buy_pack0")
assert(not net.op and not find(screen,"Xác nhận") and line("PackHint"):find("Thiếu 6.400 xu",1,true))
fresh.event="moved"
fresh.cash=4500
fresh.seq+=1
notify(fresh)
assert(line("PackHint")=="Kiếm sao  •  Đủ xu\nBa lô cấp 2  •  Thiếu 2.000 xu")
click("Buy_weapon1")
assert(not net.op and line("PackHint"):find("Còn lại 0 xu",1,true))
click("Buy_weapon1")
assert(net.op=="weapon" and net.cmd==1 and net.seq==fresh.seq)
fresh.owned={["1"]=true}
fresh.weapon=1
fresh.cash=0
fresh.seq+=1
notify(fresh)
assert(line("PackHint"):find("Trượng băng  •  Thiếu 18.000 xu",1,true))
fresh.owned={["1"]=true,["2"]=true,["3"]=true}
fresh.packLv,fresh.baseLv=4,4
fresh.seq+=1
notify(fresh)
assert(line("PackHint"):find("Đã nâng tối đa"))
print("PASS: album badges and ranks, Lumi and motion toggles, shop price change, confirmation and insufficient funds")

key("B")
-- P0 01: feed both Studio players' server responses through the packaged HUD.
do
    local sim=require("./server")(true)
    local a,b=sim:join(101),sim:join(102)
    assert(a.state.unit=="A" and b.state.unit=="E" and a.RespawnLocation~=b.RespawnLocation)
    for _,p in {a,b} do
        assert(p.RespawnLocation.Name=="Spawn_"..p.state.unit)
        assert((p.root.Position-p.RespawnLocation.CFrame.Position).Magnitude==4)
        assert(not p.state.test and not p.state.persist)
        net.OnClientEvent.fire(p.state)
        click("PackButton")
        frame()
        assert(find(screen,"Grid_bag") and find(screen,"Grid_safe"))
        key("B")
        net.OnClientEvent.fire(sim:open(p,"Outer_01"))
        frame()
        assert(find(screen,"Grid_bag") and find(screen,"Grid_loot"))
        key("B")
        assert(net.op=="close")
        sim:request(p,net.op)
        assert(not p.state.key)
    end
    assert(not next(sim.data))
    print("PASS: two Studio profiles, separate spawns, both backpack and chest views open and close")
end

-- Use the replicated storm state in a small landscape HUD. Exercise the
-- actual modal failure path without a mesh provider or a working thumbnail.
do
    input.TouchEnabled=true
    notch,rightNotch,top=44,44,36
    screen.AbsoluteSize=r.Vector2.new(568-notch-rightNotch,320-top)
    resize.fire()
    local sim=require("./server")(true)
    local crew={}
    for i=1,8 do crew[i]=sim:join(i) end
    sim:step(3600)
    assert(#sim.drops==3)
    for _,p in crew do
        root.Position=p.root.Position
        assert(p.state.disaster==1)
        notify(p.state)
        frame()
        assert(find(screen,"Event") and find(screen,"RouteChoice") and find(screen,"PackButton"))
        click("PackButton")
        frame()
        assert(find(screen,"Grid_bag"))
        key("B")
    end
    local art=cache[client.ItemModels]
    art.model=function() error("mesh unavailable") end
    art.thumbnail=function() return false end
    env.task.spawn=function(cb) cb() end
    local failed=sample()
    failed.seq=1234
    failed.disaster=2
    failed.inspect=2
    notify(failed)
    frame()
    assert(not find(screen,"Đặt lại") and find(screen,"Chưa tải được hình 3D. Bạn vẫn có thể xếp đồ."))
    click("Nhặt tất cả")
    assert(net.op=="takeAll" and net.seq==failed.seq)
    key("B")
    assert(find(screen,"PackButton") and services.ProximityPromptService.Enabled)
    print("PASS: eight storm profiles at 568x320, missing thumbnail and failed 3D modal, touch pickup and exit")
end

do
    local sim=require("./server")(true)
    local p=sim:join(101)
    local home=sim.stores.A
    local function counter()
        p.root.Position=home.Position
        root.Position=p.root.Position
        home.Locker.Triggered.dispatch(p)
        notify(p.state)
        click("Nhiệm vụ")
        assert(find(screen,"JobBoard") and not find(screen,"Grid_bag"))
    end
    local function send()
        sim:step(sim.time+.1)
        notify(sim:request(p,net.op,net.cmd,net.seq))
    end
    counter()
    for _,size in {{1120,684},{480,284},{320,625},{390,760}} do
        screen.AbsoluteSize=r.Vector2.new(size[1],size[2])
        resize.fire()
        frame("jobs-"..size[1])
        assert(line("District1")=="Nhận")
        if size[2]<375 then
            assert(not find(screen,"District3") and find(screen,"District1").AbsoluteSize.Y>=44)
            click("Khu 3–4  ›")
            click("Khu 5–6  ›")
            click("Khu 7–8  ›")
        else click("Khu 5–8  ›") end
        frame()
        assert(find(screen,"Trạm sóng  •  Nối lại tín hiệu"))
        click(if size[2]<375 then "Khu 1–2  ›" else "Khu 1–4  ›")
        local prev=net.op
        key("G") key("Q") key("J")
        assert(net.op==prev)
    end
    click("District2")
    assert(net.op=="acceptJob" and net.cmd.id==2)
    send()
    assert(line("Objective")=="Cảng hàng" and line("NextStep"):find("Bộ tời cáp"))
    notify(sim:open(p,"Outer_03"))
    sim:step(20)
    notify(sim:take(p))
    key("B")
    assert(net.op=="close")
    send()
    assert(line("Objective")=="Về nhà A")
    counter()
    assert(line("District2")=="Nộp")
    click("District2")
    assert(line("District2")=="Xác nhận" and net.op=="close")
    click("District2")
    assert(net.op=="finishJob" and net.cmd.id==2)
    send()
    assert(p.state.cash==1020 and #p.state.bag==0 and find(screen,"Nhiệm vụ"))
    click("Nhiệm vụ")
    assert(line("District2")=="Đã xong")
    key("B")
    key("B")
    local state=table.clone(p.state)
    state.event,state.msg=nil,nil
    state.evac={phase="board",closes=now+22,position=sim.gate.Position,energy=1,count=1}
    notify(state)
    assert(line("RouteChoice")=="Đến tàu" and line("Event"):find("00:22"))
    click("RouteChoice")
    notify(state)
    assert(line("Objective")=="Bãi sơ tán")
    state.evac.aboard=true
    notify(state)
    key("B")
    assert(line("Objective")=="Đã lên tàu" and not find(screen,"PackButton") and not find(screen,"Grid_bag"))
    print("PASS: packaged daily board, 4 viewport sizes, keyboard isolation, guidance, hand-in confirmation and shuttle HUD")
end

-- Robot actions must stay reachable without replacing the quick pickup,
-- lock, shop, or menu controls, including the smallest supported landscape.
do
    local sim=require("./server")(false)
    sim.data["p.65"]={version=1,vault={
        {name="Pin plasma",icon=8,x=1,y=1,w=1,h=2,value=2160,grade=3},
        specimen(68,2,1),
        {name="Cảm biến",icon=6,x=3,y=1,w=1,h=2,value=540,grade=2},
    }}
    local p=sim:join(65)
    local function send()
        sim:step(sim.time+.1)
        notify(sim:request(p,net.op,net.cmd,net.seq))
    end
    now=0
    screen.AbsoluteSize=r.Vector2.new(480,284)
    resize.fire()
    notify(p.state)
    notify(sim:open(p,"Outer_03"))
    assert(not find(screen,"Cứu Lumi"))
    sim:step(9)
    notify(p.state)
    frame()
    assert(find(screen,"Nhặt tất cả") and find(screen,"Cứu Lumi") and commands(4)==4)
    click("Cứu Lumi")
    assert(net.op=="robot" and net.cmd.action=="rescue")
    send()
    assert(p.state.bot.level==1 and not find(screen,"Cứu Lumi") and find(screen,"Nhặt tất cả"))
    key("B") send()
    p.root.Position=sim.stores.A.Position
    sim.stores.A.Locker.Triggered.dispatch(p)
    notify(p.state)
    click("An toàn")
    click("Robot")
    for _,size in {{480,284},{320,626},{1120,684},{788,322}} do
        screen.AbsoluteSize=r.Vector2.new(size[1],size[2])
        resize.fire()
        frame("robot-"..size[1])
        assert(find(screen,"BotBack").AbsoluteSize.Y>=44 and not find(screen,"Grid_safe"))
        local prev=net.op
        key("G") key("Q") key("J")
        assert(prev==net.op)
    end
    click("BotName") send()
    assert(p.state.bot.name==2)
    click("BotColor") send()
    assert(p.state.bot.paint==2)
    click("BotDock") send()
    assert(p.state.bot.mode=="home")
    click("BotHide") send()
    assert(p.state.bot.mode=="hide")
    click("BotHide") send()
    assert(p.state.bot.mode=="follow")
    click("BotUpgrade")
    assert(line("RobotHint"):find("1 Pin plasma") and line("BotRadar")=="Xác nhận")
    click("Hủy")
    assert(#p.state.vault==3 and line("BotRadar")=="Dò rương")
    for _,target in {"BotUpgrade","BotPower","BotUpgrade"} do
        click(target)
        click("Xác nhận")
        assert(net.op=="robot" and net.cmd.action=="use" and net.cmd.src=="vault")
        send()
    end
    assert(p.state.bot.level==3 and #p.state.vault==0 and line("BotUpgrade")=="Đã đủ cấp")
    click("BotRadar") send()
    assert(net.op=="radar" and line("Objective"):find("Radar") and find(screen,"Tắt radar"))
    notify(sim:open(p,p.state.radar.chest))
    sim:step(30)
    notify(p.state)
    frame()
    assert(find(screen,"Nhặt giúp") and find(screen,"Nhặt tất cả"))
    click("Nhặt giúp")
    assert(net.op=="assist" and net.cmd.key==p.state.key)
    send()
    assert(#p.state.bag==1)
    key("B") send()
    print("PASS: packaged rescue, robot menu on four viewports, cancel/confirm, preferences, radar and assist")
end
