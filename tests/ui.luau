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
        AbsolutePosition=r.Vector2.zero,AbsoluteSize=r.Vector2.new(1120,720),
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
local services={
    Players={LocalPlayer=wrap({PlayerGui=playerGui})},
    UserInputService=input,ProximityPromptService={},GuiService={GetGuiInset=function()return r.Vector2.new(0,36),r.Vector2.zero end},
    ReplicatedStorage=wrap({LastCoreEvents=net,Gear=place.ReplicatedStorage.Gear,SlotGrid=place.ReplicatedStorage.SlotGrid}),
    RunService={RenderStepped=signal()},SoundService=new("SoundService"),
    TweenService={Create=function() return {Play=function()end} end},
}
local env=table.clone(r)
env.Instance={new=new}
env.TweenInfo={new=function() return {} end}
env.workspace=wrap({LastCore={GetDescendants=function()return {} end,DescendantAdded=signal()},
    LastCoreDrops={GetChildren=function()return {} end,ChildAdded=signal()}})
env.workspace.GetServerTimeNow=function()return now end
env.game={GetService=function(_,name) return services[name] end}
env.task={spawn=function()end,delay=function()end}
env.os={clock=function()return now end}
local cache={
    [client.FieldView]={weather=function()end},
    [client.ItemModels]={thumbnail=function(parent,id,w,h,rotated)
        if id<48 then return false end
        local f=new("ImageLabel",parent)
        f.icon=id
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
        if obj.ClassName=="TextButton" and obj.Text~="" then
            assert(x>=-1 and x+w<=screen.AbsoluteSize.X+1 and y>=-1 and y+h<=screen.AbsoluteSize.Y+1,
                string.format("%s: (%.1f,%.1f) %.1fx%.1f",obj.Text,x,y,w,h))
        end
        if out then
            local record={x=x,y=y,w=w,h=h,text=obj.Text,align=obj.TextXAlignment~=E.TextXAlignment.Left,
                cls=obj.ClassName,alpha=1-obj.BackgroundTransparency,bg=color(obj.BackgroundColor3),
                font=(obj.TextSize or 14)*scale,icon=obj.icon,rotation=obj.Rotation,fg=color(obj.TextColor3),
                wrap=obj.TextWrapped,bold=obj.Font==E.Font.GothamBlack or obj.Font==E.Font.GothamBold}
            for _,c in ipairs(obj.children) do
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
        fs.writeFile(dump.."/"..name..".json",serde.encode("json",{w=sz.X,h=sz.Y,items=out}))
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
    return {event="search",seq=1,unit="C",bag=bag,safe={},vault={},claimed={},loot=loot,label="Nhà máy điện  /  Tủ biến áp",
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
click("An toàn")
frame("pack")
click("Rương")
key("J")
assert(find(screen,"CollectionJournal"))
frame("journal")
click("Bình oxy y tế")
assert(find(screen,"Bỏ ghim"))
click("Tín hiệu đỏ")
frame("signal")
click("Lõi Xích Nhật")
assert(find(screen,"Bỏ ghim"))
key("G")
assert(net.op=="sync")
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
click("Tự xếp khi nhặt nhanh")
assert(net.op=="auto")
state.autoPack=true
state.seq+=1
net.OnClientEvent.fire(state)
assert(find(find(screen,"AutoPack"),"Bật"))
click("Giá mỗi ô")
assert(find(find(screen,"ShowPrices"),"Tắt"))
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

local sizes={{1366,768},{1024,768},{812,375},{390,844},{360,740},{320,568},{640,360}}
for _,size in ipairs(sizes) do
    screen.AbsoluteSize=r.Vector2.new(size[1],size[2])
    input.TouchEnabled=size[1]<900
    resize.fire()
    key("B")
    assert(find(screen,"IndexButton"))
    frame("index"..size[1])
    -- Left-side shortcut must never cover the Studio controls or event banner.
    for _,testing in {false,true} do
        for _,weather in {false,true} do
            local idle=sample()
            idle.event=nil
            idle.test=testing
            if weather then idle.disaster=1 end
            net.OnClientEvent.fire(idle)
            frame()
            local index=find(screen,"IndexButton")
            local a,w=index.AbsolutePosition,index.AbsoluteSize
            assert(a.X>=0 and a.Y>=0 and a.X+w.X<=size[1] and a.Y+w.Y<=size[2])
            local hud=find(screen,"BALO   [B]").Parent
            local function separate(obj)
                local b,h=obj.AbsolutePosition,obj.AbsoluteSize
                assert(a.X>=b.X+h.X or a.Y>=b.Y+h.Y or a.X+w.X<=b.X or a.Y+w.Y<=b.Y)
            end
            separate(hud)
            for _,c in ipairs(hud.children) do if c.Visible and c.Size then separate(c) end end
        end
    end
    click("IndexButton")
    frame()
    click("Đóng  [J]")
    assert(not find(screen,"PackActions"))
    for level=1,4 do
        state.packLv=level
        state.seq+=1
        state.event="search"
        net.OnClientEvent.fire(state)
        frame(if level==4 then "bag"..size[1] else nil)
        assert(commands(2)==2)
        click("Tùy chọn")
        frame()
        click("Xong")
        touchDrag(level)
        click("An toàn")
        frame()
        key("J")
        frame(if level==4 then "journal"..size[1] else nil)
        key("J")
        state.event="sample" state.inspect=2
        net.OnClientEvent.fire(state)
        assert(find(screen,"Đặt lại"))
        frame(if level==4 then "view"..size[1] else nil)
        key("B")
        state.inspect=nil state.event="locker" state.home=true
        net.OnClientEvent.fire(state)
        frame()
        assert(commands(4)==4)
        click("Kho 1/3")
        frame()
        assert(find(screen,"Kho 2/3"))
        local choice={UserInputType=E.UserInputType.Touch,Position=coordinate("bag",4,1,level+4)}
        input.InputBegan.fire(choice,false)
        input.InputEnded.fire(choice)
        click("Thêm")
        frame()
        assert(find(screen,"Bán  •  104.960 xu"))
        net.op=nil
        click("Bán  •  104.960 xu")
        assert(not net.op)
        click("Xác nhận bán")
        assert(net.op=="sell" and net.cmd.i==2 and net.seq==state.seq)
        assert(not find(screen,"PackOptions"))
        click("Thêm")
        click("Bỏ chọn")
        click("Mua đồ")
        frame()
        state.home=false
    end
end
print("PASS: drag targets and control bounds on 7 screens and 4 bag levels")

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
        click("BALO   [B]")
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
