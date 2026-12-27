-- Run the HUD's real event handlers with deterministic GUI geometry, no Studio needed.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local E = r.Enum
local function signal()
    return {Connect=function(self,fn) self.fire=fn end}
end
local function mock(obj)
    obj.WaitForChild=function(self,k) return self[k] end
    return obj
end
local ghost,actionButton,floating
local planes={}
local named,buttons,orientation={},{},signal()
local covers,lenses={},{}
local clicks=0
local function new(class,parent)
    local obj={ClassName=class,Parent=parent,Destroying=signal(),AbsolutePosition=r.Vector2.zero,
        IsA=function(_,kind) return class==kind or (kind=="GuiButton" and class=="TextButton") end,
        GetAttribute=function(self,key)return self["attr"..key] end,
        SetAttribute=function(self,key,value) self["attr"..key]=value end,AbsoluteSize=r.Vector2.new(900,710),
        Activated=signal(),InputBegan=signal(),GetPropertyChangedSignal=signal,
        ClearAllChildren=function() end,Destroy=function() end}
    if class=="ImageLabel" then
        obj.IsLoaded=false
        obj.loaded=signal()
        function obj:GetPropertyChangedSignal(prop)
            assert(prop=="IsLoaded")
            return self.loaded
        end
    elseif class=="Sound" then
        obj.IsLoaded=true
        function obj:Play()
            assert(self.Name=="ArkUIClick")
            clicks+=1
        end
    end
    return setmetatable(obj,{__newindex=function(self,k,v)
        rawset(self,k,v)
        if k=="Name" then
            named[v]=self
            if v=="Grid_loot" then table.clear(covers) table.clear(lenses) end
            if v=="SearchCover" then table.insert(covers,self) end
            if v=="Lens" then table.insert(lenses,self) end
        end
        if k=="Parent" and v and class=="TextButton" and v==named.PackActions then table.insert(buttons,self) end
        if k=="Text" and v=="Va chạm  [Chuột trái]" then actionButton=self end
        if k=="ZIndex" and v==40 then ghost=self end
        if k=="ZIndex" and v==42 then floating=self end
        if k=="Parent" and class=="Frame" and self.Size and self.Size.X.Offset==354 then
            if self.Size.Y.Offset==236 then
                if planes.left then
                    self.AbsoluteSize=planes.left.AbsoluteSize
                    self.AbsolutePosition=planes.left.AbsolutePosition
                end
                planes.left=self
            end
            if self.Size.Y.Offset==295 then planes.right=self end
        end
    end})
end
local net={OnClientEvent=signal(), FireServer=function(self,op,cmd,seq)
    self.op=op
    if op=="move" then self.cmd=cmd self.seq=seq end
end}
local rs=mock({Gear={consumableInfo=function() end,consumableSlots={},collectorMilestones={1,8,16,32},conditionInfo=function(cond) assert(cond==100) return {label="Nguyên vẹn"} end,weapons={[2]={"Trượng băng",8100,15,35}},byIcon={},chapters={},collection={},field=require("../src/shared/Field"),colors={"ffffff"},grades={"Thường"},displayId=function() end},
    SlotGrid=require("../src/shared/SlotGrid"),LastCoreEvents=net})
local input={GetFocusedTextBox=function()return nil end,InputBegan=signal(), InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
input.LastInputTypeChanged=signal()
local touchChanged=signal()
function input:GetPropertyChangedSignal(property)
    assert(property=="TouchEnabled")
    return touchChanged
end
local world=mock({FindFirstChild=function()end,GetServerTimeNow=function() return 101 end,LastCore={GetDescendants=function()return {}end,DescendantAdded=signal()},
    LastCoreDrops={GetChildren=function()return {}end,ChildAdded=signal()}})
local services={Players={LocalPlayer=mock({PlayerGui=new("PlayerGui")})},ReplicatedStorage=rs,UserInputService=input,
    ProximityPromptService={},GuiService={GetGuiInset=function()return r.Vector2.new(0,36),r.Vector2.zero end},RunService={RenderStepped=signal(),PreSimulation=signal()}}
function services.Players.LocalPlayer.PlayerGui:GetPropertyChangedSignal(prop)
    assert(prop=="CurrentScreenOrientation")
    return orientation
end
local env=table.clone(r)
env.Instance={new=new}
env.game={GetService=function(_,k) return services[k] end}
env.require=function(m) return m end
env.workspace=world
env.task={spawn=function()end,defer=function(fn)fn()end}
env.script={Parent=mock({Movement=luau.load(fs.readFile("src/client/Movement.luau"),{environment=env})(),TradeUI=luau.load(fs.readFile("src/client/TradeUI.luau"),{environment=env})(),PackStyle=luau.load(fs.readFile("src/client/PackStyle.luau"),{environment=env})(),FlightHUD=luau.load(fs.readFile("src/client/FlightHUD.luau"),{environment=env})(),PackMenu=luau.load(fs.readFile("src/client/PackMenu.luau"),{environment=env})(),PackLayout=luau.load(fs.readFile("src/client/PackLayout.luau"),{environment=env})(),Journal=luau.load(fs.readFile("src/client/Journal.luau"),{environment=env})(),Inspection=require("../src/client/Inspection"),LootFeedback={musicStep=function()end,pickup=function()end,discovery=function()end,silence=function()end,sfx=function()end},FieldView={reduceMotion=function()end,weather=function()end,award=function()end,orbitalDrop=function()end,ping=function()end},ItemModels={reduceMotion=function()end,thumbnail=function()return true end}})}
services.SoundService={FindFirstChild=function() end}
env.script.Parent.FindFirstChild=function(self,k) return self[k] end
local feedback=luau.load(fs.readFile("src/client/LootFeedback.luau"),{environment=env})()
env.script.Parent.LootFeedback.bindButtons=feedback.bindButtons
env.script.Parent.LootFeedback.lens=feedback.lens
-- In-memory image handles only. No ContentProvider, Roblox uploads or network.
function env.script:GetAttribute(name)
    local key=name:match("^Key([BEFG])ImageId$")
    if key then return tostring(E.KeyCode[key].Value) end
end
local source=fs.readFile("src/client/LootHUD.client.luau")
luau.load(source,{environment=env,debugName="LootHUD"})()
local state={event="search",seq=1,unit="A",bag={},safe={},vault={},claimed={},loot={},label="Outer_01",
    key="Outer_01",slot=0,total=1,found=1,cash=0,weapon=0,cells=0,packLv=1,baseLv=1}
local cases=0
do
    local now=101
    local getTime=world.GetServerTimeNow
    world.GetServerTimeNow=function() return now end
    local first=table.clone(state)
    first.event=nil first.key=nil first.tripComplete=false first.reset=120
    net.OnClientEvent.fire(first)
    assert(named.GoalTitle.Text=="Mở rương ngoài" and not named.CompassBar.Visible)
    assert(not named.Event.Visible and named.FirstBase.Visible and named.FirstBase.Text:find("A") and not named.Coins.Visible and named.Cells.Text=="0/2")
    assert(named.Vitals.Visible and named.Risk.Text~="" and named.Luna.Visible)
    now+=59
    net.OnClientEvent.fire(first)
    assert(not named.CompassBar.Visible)
    now+=1
    net.OnClientEvent.fire(first)
    assert(named.Home.Visible and named.Coins.Visible and named.CompassBar.Visible and named.GoalTitle.Text=="Tìm mảnh pin")
    world.GetServerTimeNow=getTime
    print("PASS: first chest priority, vitals, home, cells and 60s deadline")
end
for _,device in {E.UserInputType.MouseButton1,E.UserInputType.Touch} do
    for _,pitch in {28,47.5,59,70} do
        local function layout()
            for k,f in planes do
                f.AbsoluteSize=r.Vector2.new(6*pitch,(k=="left" and 4 or 5)*pitch)
                f.AbsolutePosition=r.Vector2.new(k=="left" and 10 or 480,75)
            end
        end
        for row=1,5 do
            local height=if row==5 then 1 else 2
            state.loot={{name="Test",icon=1,x=1,y=1,w=1,h=height,value=1,grade=1}}
            state.event="search"
            net.OnClientEvent.fire(state)
            layout()
            -- Grab the bottom of a tall item. Its top should snap to the pointer's row.
            local down={Position=r.Vector3.new(10+pitch*.5,75+pitch*(height-.25),0),UserInputType=device}
            input.InputBegan.fire(down,false)
            layout()
            local motion=if device==E.UserInputType.Touch then down else {UserInputType=E.UserInputType.MouseMovement}
            motion.Position=r.Vector3.new(480+pitch*2.3,75+pitch*(row-.5),0)
            input.InputChanged.fire(motion)
            assert(ghost.Visible and ghost.Parent==planes.right)
            assert(ghost.Position.Y.Offset==59*(row-1)+1)
            -- A discovery packet can arrive during a gesture. It must not
            -- recreate the bag, move the preview or clear the active finger.
            local cached=planes.right
            state.event=nil
            net.OnClientEvent.fire(state)
            assert(planes.right==cached and ghost.Visible and ghost.Parent==cached)
            assert(ghost.Position.Y.Offset==59*(row-1)+1 and floating.Visible)
            down.Position=motion.Position
            net.cmd=nil
            input.InputEnded.fire(down)
            assert(net.cmd and net.cmd.y==row and net.cmd.x==3 and net.seq==1)
            assert(not ghost.Visible and not floating.Visible)
            cases+=1
        end
    end
end
assert(clicks==0,"grid drags emitted a button click")
print("PASS:",cases,"HUD mouse and touch drags from press to preview to server request")

-- Two items swept before the first response. Second changes from index 2 to 1.
local delayed
env.task.delay=function(t,fn) if t<1 then delayed=fn end end
input.GetFocusedTextBox=function()return nil end
state.loot={
    {name="A",x=1,y=1,w=1,h=1,grade=1,value=1,icon=1,order=1},
    {name="B",x=2,y=1,w=1,h=1,grade=1,value=1,icon=2,order=2},
}
state.event="search"
state.found=2 state.total=2
net.OnClientEvent.fire(state)
planes.left.AbsolutePosition=r.Vector2.new(10,75)
planes.left.AbsoluteSize=r.Vector2.new(354,236)
local function point(x)
    input.InputChanged.fire({UserInputType=E.UserInputType.MouseMovement,Position=r.Vector3.new(x,95,0)})
end
point(30)
input.InputBegan.fire({KeyCode=E.KeyCode.E,UserInputType=E.UserInputType.Keyboard},false)
assert(net.cmd.quick and net.cmd.i==1 and net.seq==1)
point(95)
assert(net.cmd.i==1 and net.seq==1)
table.remove(state.loot,1)
state.event="moved" state.seq=2
net.OnClientEvent.fire(state)
delayed()
assert(net.cmd.quick and net.cmd.i==1 and net.seq==2)
print("PASS: rapid E sweep waits for server and resolves shifted indices")


-- Pressing F while looting must not attack another player. Combat packets
-- must neither replace the inventory state nor interrupt pending transfers.
local key={KeyCode=E.KeyCode.F,UserInputType=E.UserInputType.Keyboard}
input.InputBegan.fire(key,false)
assert(net.op=="move")
input.InputBegan.fire({KeyCode=E.KeyCode.B},false)
assert(net.op=="close")
local localPlayer=services.Players.LocalPlayer
localPlayer.UserId=7
function localPlayer:GetAttribute(k) return self[k] end
function localPlayer.PlayerGui:GetGuiObjectsAtPosition() return {} end
local root={Position=r.Vector3.new(0,2,121)}
localPlayer.Character=mock({HumanoidRootPart=root})
localPlayer.Character.FindFirstChild=localPlayer.Character.WaitForChild
localPlayer.Character.FindFirstChildOfClass=function() return nil end
local draw=services.RunService.RenderStepped.fire
draw(.016)
assert(actionButton.Visible and actionButton.Text=="Va chạm  [Chuột trái]")
net.op=nil
input.InputBegan.fire(key,false)
assert(not net.op,"F must not fire an attack")
assert(not named.KeyHintF,"attack must never use an F keycap")
input.InputBegan.fire({KeyCode=E.KeyCode.ButtonR2},false)
assert(net.op=="act")
net.op=nil
state.weapon=2
root.Position=r.Vector3.new(0,2,119)
draw(.016)
assert(actionButton.Text=="Trượng băng (35)  [Chuột trái]")
actionButton.Activated.fire()
assert(net.op=="act")
net.op=nil
local clickWorld={UserInputType=E.UserInputType.MouseButton1,Position=r.Vector3.new(20,30,0)}
input.InputBegan.fire(clickWorld,false)
assert(net.op=="act")
net.op=nil
localPlayer.PlayerGui.GetGuiObjectsAtPosition=function()
    return {{IsA=function(_,cls)return cls=="GuiButton" end}}
end
input.InputBegan.fire(clickWorld,false)
assert(not net.op,"attack through GUI")
input.MouseBehavior=E.MouseBehavior.LockCenter
local cameraState=env.script.Parent.Movement.getState()
assert(not cameraState.bodycam)
input.InputBegan.fire(clickWorld,false)
assert(not net.op,"stale LockCenter after Bodycam sent attack through Index")
cameraState.bodycam=true
input.InputBegan.fire(key,false)
assert(not net.op,"F must not attack in Bodycam")
input.InputBegan.fire(clickWorld,false)
cameraState.bodycam=false
assert(net.op=="act","bodycam LockCenter must allow world click")
net.op=nil
input.MouseBehavior=E.MouseBehavior.Default
localPlayer.PlayerGui.GetGuiObjectsAtPosition=function()
    return {
        {Name="CenterDot",BackgroundTransparency=0,IsA=function()return false end},
        {Name="Tick",Parent={Name="Hitmarker"},BackgroundTransparency=0,IsA=function()return false end},
    }
end
input.InputBegan.fire(clickWorld,false)
assert(net.op=="act","reticle overlays must not block world click")
net.op=nil
localPlayer.PlayerGui.GetGuiObjectsAtPosition=function() return {} end
input.InputBegan.fire(clickWorld,true)
assert(not net.op,"processed input")
input.GetFocusedTextBox=function() return {} end
input.InputBegan.fire(key,false)
actionButton.Activated.fire()
assert(not net.op,"attack through chat")
input.GetFocusedTextBox=function() end
localPlayer.OnTreadmill=true
actionButton.Activated.fire()
input.InputBegan.fire(clickWorld,false)
assert(not net.op,"attack on treadmill")
localPlayer.OnTreadmill=false
input.InputBegan.fire({KeyCode=E.KeyCode.ButtonR2},false)
assert(net.op=="act"); net.op=nil
local swingCount=0
local savedPlay=env.script.Parent.Movement.playStrike
env.script.Parent.Movement.playStrike=function() swingCount+=1 end
localPlayer.Character.FindFirstChildOfClass=function()return {Health=100} end
services.Players.GetPlayerByUserId=function()return localPlayer end
local cue={effect="whiff",character=localPlayer.Character,actor=7,swingWeapon=4,ready=100}
net.OnClientEvent.fire(cue);net.OnClientEvent.fire(cue)
assert(swingCount==1,"replayed whiff")
cue.character={};cue.ready=102;net.OnClientEvent.fire(cue)
assert(swingCount==1,"stale character after respawn")
env.script.Parent.Movement.playStrike=savedPlay
localPlayer.Character.FindFirstChildOfClass=function() end
net.OnClientEvent.fire({effect="miss",ready=101.4,msg="Miss"})
draw(.016)
assert(actionButton.Text=="0.4 s")
input.InputBegan.fire(key,false)
assert(net.op==nil)
print("PASS: world click, F disabled, R2, touch button, GUI/chat/training blocks, cooldown, duplicate and stale actor cues")

-- Source-level checks. A scan can reveal another item without changing seq.
local touch=E.UserInputType.Touch
local function item(x,y,w,h,order)
    return {name="Test",x=x,y=y,w=w,h=h,order=order,icon=1,grade=1,value=10}
end
local function openChest(bag,loot,safe)
    state=table.clone(state)
    state.delivered=0
    state.seq+=1
    state.event="search"
    state.scan=nil state.shapes=nil
    state.bag=bag state.safe=safe or {} state.loot=loot
    state.found=#loot state.total=#loot
    net.OnClientEvent.fire(state)
    planes.left.AbsolutePosition=r.Vector2.new(10,75)
    planes.left.AbsoluteSize=r.Vector2.new(354,236)
    planes.right.AbsolutePosition=r.Vector2.new(480,75)
    planes.right.AbsoluteSize=r.Vector2.new(354,295)
    net.op=nil net.cmd=nil
end
local function begin(x,y,device)
    local ev={UserInputType=device or touch,Position=r.Vector3.new(x,y,0)}
    input.InputBegan.fire(ev,false)
    return ev
end
local function drag(ev,x,y)
    ev.Position=r.Vector3.new(x,y,0)
    input.InputChanged.fire(if ev.UserInputType==touch then ev else
        {UserInputType=E.UserInputType.MouseMovement,Position=ev.Position})
end
local function button(text)
    for _,b in buttons do
        if b.Visible and b.Text==text then return b end
    end
end
local function hint(s) return named.PackHint.Text:find(s,1,true) end
input.TouchEnabled=true
touchChanged.fire()
world.GetServerTimeNow=function()return 104 end
openChest({},{item(1,1,1,1,1)})
state.event=nil state.total=3
state.scan={glass=true,remaining=.7,duration=1}
state.shapes={{x=2,y=1,w=2,h=2,order=2},{x=4,y=1,w=1,h=1,order=3}}
net.OnClientEvent.fire(state)
assert(#covers==2 and #lenses==1)
local cover=covers[1]
assert(covers[2].Position==r.UDim2.fromOffset(179,2) and covers[2].Size==r.UDim2.fromOffset(54,54))
assert(cover.Parent==planes.left and cover.ClipsDescendants and cover.Size==r.UDim2.fromOffset(113,113))
assert(named.Lens.Parent==cover and cover.BackgroundColor3==r.Color3.fromHex("444953"))
do
    local before=clicks
    input.InputEnded.fire(begin(30,95,E.UserInputType.MouseButton1))
    assert(button("Nhặt") and hint("xu/ô"))
    input.InputEnded.fire(begin(110,160))
    assert(hint("soi") and not button("Nhặt") and not hint("xu"))
    net.OnClientEvent.fire(state)
    assert(not button("Nhặt") and not hint("xu") and not named.LootStatus.Text:find("xu"))
    input.InputEnded.fire(begin(500,95))
    assert(not net.op and clicks==before,"covered tap retained a transfer or emitted a click")
    -- A rejected quick pickup can arrive after the next tap hit a cover.
    input.InputEnded.fire(begin(30,95))
    assert(net.cmd.quick and net.cmd.i==1)
    net.op=nil
    input.InputEnded.fire(begin(210,95))
    state.event="notice" state.msg="Balo chưa đủ chỗ. Món đồ vẫn ở trong rương."
    net.OnClientEvent.fire(state)
    state.event=nil state.msg=nil
    net.OnClientEvent.fire(state)
    input.InputEnded.fire(begin(500,95))
    assert(not net.op and not button("Nhặt") and not hint("xu") and clicks==before)
    print("PASS: covered taps clear selection, price and pending retry across refresh")
end
input.InputEnded.fire(begin(110,160))
assert(not net.op and hint("soi"))
input.InputEnded.fire(begin(320,200))
assert(not net.op and hint("trống"),"empty chest cell reported as scanning")
-- A touch which ends on a newly revealed neighbour must not pick it up.
local tap=begin(30,95)
state.shapes={state.shapes[2]} state.found=2
state.loot[2]=item(2,1,2,2,2)
net.OnClientEvent.fire(state)
assert(#covers==1 and #lenses==1 and lenses[1].Parent==covers[1])
tap.Position=r.Vector3.new(100,95,0)
input.InputEnded.fire(tap)
assert(not net.op,"picked a different item on touch release")
state.scan=nil state.shapes={} state.found=3
state.loot[3]=item(4,1,1,1,3)
net.OnClientEvent.fire(state)
assert(#covers==0 and #lenses==0)
print("PASS: grey item, empty slot and reveal between touch down/up")

-- A replacement in the same array slot is not the item the player selected.
for _,change in {"order","slot"} do
    openChest({},{item(1,1,1,1,1)})
    input.InputEnded.fire(begin(30,95,E.UserInputType.MouseButton1))
    assert(button("Nhặt"))
    state=table.clone(state)
    state.event=nil
    if change=="order" then state.loot={item(1,1,1,1,2)} state.found=2 state.total=2
    else state.slot+=1 end
    net.OnClientEvent.fire(state)
    input.InputEnded.fire(begin(500,95))
    assert(not net.op and not button("Nhặt") and not hint("xu/ô"),change)
end
print("PASS: same-revision item replacement and new chest slot cancel selection")

for _,device in {touch,E.UserInputType.MouseButton1} do
    input.TouchEnabled=device==touch
    for _,reason in {"cancel","focus","rotate","tab","outside"} do
        openChest({},{item(1,1,2,1,1)})
        local ev=begin(30,95,device)
        drag(ev,800,95)
        assert(ghost.Visible and floating.Visible)
        if reason=="cancel" then ev.UserInputState=E.UserInputState.Cancel
        elseif reason=="focus" then input.WindowFocusReleased.fire()
        elseif reason=="tab" then named.Tab2.Activated.fire()
        elseif reason=="outside" then drag(ev,410,95)
        else orientation.fire() end
        input.InputEnded.fire(ev)
        assert(not ghost.Visible and not floating.Visible and not net.op)
        input.InputEnded.fire(begin(500,95,device))
        assert(not net.op,"stale selection after "..reason)
    end
end
openChest({},{item(1,1,1,1,1)})
input.InputEnded.fire(begin(30,95,E.UserInputType.MouseButton1))
orientation.fire()
input.InputEnded.fire(begin(30,95,E.UserInputType.MouseButton1))
assert(not net.op,"double click carried across rotation")
input.InputEnded.fire(begin(30,95,E.UserInputType.MouseButton1))
assert(net.op=="move" and net.cmd.quick and net.cmd.i==1)
print("PASS: pointer cancellation, focus loss, tab change, outside drop, rotation and double click")

input.TouchEnabled=true
openChest({},{item(1,1,1,1,1)})
draw(.016)
assert(not actionButton.Visible)
actionButton.Activated.fire()
input.InputBegan.fire(key,false)
input.InputBegan.fire({KeyCode=E.KeyCode.ButtonR2},false)
assert(not net.op,"attack through chest")
button("Tùy chọn").Activated.fire()
actionButton.Activated.fire()
input.InputEnded.fire(begin(30,95))
assert(not net.op,"input through options")
input.InputBegan.fire({KeyCode=E.KeyCode.B},false)
rs.Gear.collection={{code="LC48",row={"Test",10,1,1},grade=1}}
rs.Gear.chapters={{title="Test",items=rs.Gear.collection}}
local interrupted=begin(30,95)
drag(interrupted,500,95)
local journalKey={KeyCode=E.KeyCode.J,UserInputType=E.UserInputType.Keyboard}
input.InputBegan.fire(journalKey,false)
assert(named.CollectionJournal.Visible)
input.InputEnded.fire(interrupted)
actionButton.Activated.fire()
input.InputBegan.fire(journalKey,false)
input.InputEnded.fire(begin(500,95))
assert(not net.op and not hint("Thả"),"drag survived Index")
rs.Gear.chapters={} rs.Gear.collection={}
input.InputBegan.fire({KeyCode=E.KeyCode.B},false)
draw(.016)
net.op=nil
actionButton.Activated.fire()
assert(net.op=="act","attack should work after dismissal")
print("PASS: attack blocked with chest/options/Index open and restored on close")

-- Preview, rotation and release must agree, even across scan packets.
local theme=env.script.Parent.FlightHUD.theme
for _,device in {touch,E.UserInputType.MouseButton1} do
    input.TouchEnabled=device==touch
    openChest({item(1,1,1,1)},{item(1,1,2,1,1)})
    local ev=begin(30,95,device)
    drag(ev,500,95)
    assert(ghost.BackgroundColor3==theme.red and named.DropMark.Text=="×" and hint("đã có đồ"))
    drag(ev,800,350)
    assert(ghost.Visible and ghost.BackgroundColor3==theme.red and hint("mép"))
    input.InputEnded.fire(ev)
    assert(not net.op and not ghost.Visible and hint("mép"))
    ev=begin(30,95,device)
    drag(ev,800,95)
    state.event=nil state.total=3 state.found=2
    state.loot[2]=item(3,1,1,1,2)
    state.shapes={{x=4,y=1,w=1,h=2,order=3}}
    state.scan={glass=true,remaining=.4,duration=1}
    net.OnClientEvent.fire(state)
    assert(named.Lens.Parent==named.SearchCover and ghost.Parent==planes.right)
    assert(ghost.Visible and ghost.BackgroundColor3==theme.accent and named.DropMark.Text=="+" and hint("1×2"))
    assert(ghost.Size==r.UDim2.fromOffset(56,115) and floating:GetAttribute("Turn"))
    input.InputEnded.fire(ev)
    assert(net.op=="move" and net.cmd.x==6 and net.cmd.y==1 and net.cmd.turn and not net.cmd.quick)
    assert(net.cmd.key==state.key and net.cmd.slot==state.slot and net.seq==state.seq)
    assert(not hint("Thả") and not ghost.Visible and not floating.Visible)
end
print("PASS: occupied, edge and rotated previews match the actual drop during scanning")

local full={}
for y=1,5 do for x=1,6 do table.insert(full,item(x,y,1,1)) end end
full[9].value=500
input.TouchEnabled=true
openChest(full,{item(1,1,1,1,1)})
input.InputEnded.fire(begin(30,95))
assert(net.cmd.quick and net.cmd.src=="loot")
state.event="notice"
state.msg="Balo chưa đủ chỗ. Món đồ vẫn ở trong rương."
net.OnClientEvent.fire(state)
assert(hint("đầy") and button("Cất gợi ý") and net.cmd.src=="loot")
button("Cất gợi ý").Activated.fire()
assert(net.cmd.src=="bag" and net.cmd.dst=="safe" and net.cmd.i==9 and net.seq==state.seq)
state.msg=nil
local safe={item(1,1,2,2)}
table.remove(full)
openChest(full,{item(1,1,2,2,1)},safe)
local ev=begin(30,95)
drag(ev,500,95)
input.InputEnded.fire(ev)
assert(hint("Thiếu 3 ô") and not button("Cất gợi ý") and not button("Xếp gọn") and not net.op)

-- Four isolated free cells cannot take a 2x2. Sorting requires explicit intent.
for _,i in {25,6,1} do table.remove(full,i) end
openChest(full,{item(1,1,2,2,1)},safe)
ev=begin(30,95)
drag(ev,500,95)
input.InputEnded.fire(ev)
assert(not net.op and hint("2×2") and hint("Xếp gọn") and not button("Cất gợi ý"))
button("Xếp gọn").Activated.fire()
assert(net.op=="sort")
state.canUndo=true
openChest(full,{item(1,1,2,2,1)},safe)
ev=begin(30,95)
drag(ev,500,95)
input.InputEnded.fire(ev)
assert(not net.op and not button("Xếp gọn") and not hint("Xếp gọn"))
state.autoPack=true
openChest(full,{item(1,1,2,2,1)},safe)
ev=begin(30,95)
drag(ev,500,95)
input.InputEnded.fire(ev)
assert(not net.op and button("Nhặt"))
button("Nhặt").Activated.fire()
assert(net.cmd.quick and net.cmd.src=="loot")
state.event="notice"
state.msg="Balo chưa đủ chỗ. Món đồ vẫn ở trong rương."
net.OnClientEvent.fire(state)
assert(not button("Nhặt") and not hint("Thử Nhặt"))
-- A response from a prior inventory revision cannot offer the wrong item.
state.msg=nil
openChest(full,{item(1,1,2,2,1)},safe)
input.InputEnded.fire(begin(30,95))
state=table.clone(state)
state.seq+=1 state.event="notice"
net.OnClientEvent.fire(state)
assert(not button("Thêm") and not button("Cất gợi ý"))
print("PASS: explicit safe suggestion, insufficient area, fragmented slots, undo and opt-in quick packing")

-- Open a standalone bag while the last snapshot still has a chest key.
do
    local function activate(b,delta)
        local before=clicks
        b.Activated.fire()
        assert(clicks==before+delta,b.Name or b.Text)
    end
    state.event=nil
    activate(named.ClosePack,1)
    activate(named.Hotbar1,0)
    activate(named.PackButton,1)
    net.OnClientEvent.fire(state)
    assert(not named.Tab1.Visible and named.Grid_safe)
    local a,b=named.Tab2,named.Tab3
    local gap=b.Position.X.Offset-a.Position.X.Offset-a.Size.X.Offset
    assert(math.abs(a.Size.X.Offset-b.Size.X.Offset)<=1 and gap>=8 and a.Size.X.Offset+b.Size.X.Offset+gap==354)
    activate(named.Tab3,1)
    activate(named.Tab2,1)
    activate(button("Tùy chọn"),1)
    activate(named.DiscoverySound,0)
    activate(named.DiscoveryGlow,0)
    activate(named.DiscoverySound,1)
    activate(named.PackOptions,0)
    for _,size in {r.Vector2.new(750,344),r.Vector2.new(800,302)} do
        named.PackHUD.AbsoluteSize=size
        for level=1,4 do
            state.packLv=level
            state.seq+=1
            net.OnClientEvent.fire(state)
            orientation.fire()
            local panel=named.Backpack.Size
            local scale=math.min((size.X-14)/panel.X.Offset,(size.Y-18)/panel.Y.Offset)
            local close=named.ClosePack
            assert(close.Size.X.Offset*scale>=44 and close.Size.Y.Offset*scale>=44)
            local levelTag=named.PackLevel
            assert(levelTag.Position.X.Offset+levelTag.Size.X.Offset<=close.Position.X.Offset)
            assert(close.Parent.Position.Y.Offset+close.Position.Y.Offset+close.Size.Y.Offset
                <=named.PackHint.Position.Y.Offset)
        end
    end
    assert(named.Advice.TextScaled and named.FieldNotice.TextScaled and named.LootStatus.TextScaled)
    rs.Gear.collection={{code="LC48",source="Test",row={"Test",10,1,1},grade=1}}
    rs.Gear.chapters={{title="Test",items=rs.Gear.collection}}
    input.InputBegan.fire(journalKey,false)
    assert(named.IslandGuide.TextScaled)
    assert(named.IslandGuide.Position.X.Offset+named.IslandGuide.Size.X.Offset<named.CloseIndex.Position.X.Offset)
    local first=named.Card_LC48
    activate(first,1)
    assert(named.Card_LC48~=first)
    activate(named.Card_LC48,1)
    activate(named.CloseIndex,1)
    print("PASS: standalone bag, tabs, mute, silent backdrop and new Index buttons after redraw")
end

do
    local before=clicks
    local change=input.LastInputTypeChanged.fire
    local function keyboard()
        change(E.UserInputType.Keyboard)
        input.InputBegan.fire({UserInputType=E.UserInputType.Keyboard,KeyCode=E.KeyCode.LeftShift},false)
    end
    local function loaded(key,ready)
        local image=assert(named["KeyHint"..key])
        assert(image.ClassName=="ImageLabel" and not image.Active and not image.Selectable)
        assert(image.Image=="rbxassetid://"..E.KeyCode[key].Value and not image.Activated.fire)
        image.IsLoaded=ready
        image.loaded.fire()
        return image
    end
    for _,missing in {"","invalid","rbxassetid://"} do
        local caption=new("TextLabel")
        local show=env.script.Parent.PackStyle.keyHint(caption,"B",missing)
        show("Ba lô",true)
        assert(caption.Text=="Ba lô [B]")
        show("Ba lô",false)
        assert(caption.Text=="Ba lô")
    end
    input.InputBegan.fire({KeyCode=E.KeyCode.B},false)
    net.op=nil
    input.TouchEnabled=true
    keyboard()
    draw(.016)
    -- Ptpt's labelled buttons keep their names across input modes.
    local bagSize,fieldSize=named.PackButton.Size,actionButton.Size
    assert(actionButton.Text:find("[Chuột trái]",1,true))
    for _,kind in {touch,E.UserInputType.MouseMovement,E.UserInputType.Keyboard,E.UserInputType.Gamepad1} do
        change(kind)
        assert(named.PackLabel.Text=="Ba lô" and named.IndexLabel.Text=="Index" and named.OptionsLabel.Text=="Tùy chọn")
        assert(not named.KeyHintF and not named.KeyHintB)
        assert(named.PackButton.Size==bagSize and actionButton.Size==fieldSize and not net.op)
    end
    input.TouchEnabled=false
    input.PreferredInput=E.PreferredInput.KeyboardAndMouse
    keyboard()
    state.canUndo=false state.packLv=1
    openChest({item(1,1,1,1)},{item(1,1,1,1,1)})
    local g=assert(button("Xếp gọn [G]"))
    -- Studio can leave PreferredInput at KeyboardAndMouse and deliver the
    -- processed grid tap without a LastInputTypeChanged(Touch) transition.
    input.TouchEnabled=true
    touchChanged.fire()
    assert(g.Text=="Xếp gọn","touch capability changed while chest was open")
    orientation.fire()
    keyboard()
    assert(g.Text=="Xếp gọn [G]")
    local original=planes.right
    local tap={UserInputType=touch,Position=r.Vector3.new(322,271,0)}
    input.InputBegan.fire(tap,true)
    assert(g.Text=="Xếp gọn" and not named.KeyHintG.Visible,"processed grid touch left G visible")
    change(E.UserInputType.MouseMovement)
    change(E.UserInputType.MouseButton1)
    input.InputEnded.fire(tap)
    change(E.UserInputType.Keyboard)
    assert(g.Text=="Xếp gọn" and original==planes.right and not net.op and clicks==before)
    assert(not loaded("G",true).Visible and g.Text=="Xếp gọn")
    state.event=nil
    net.OnClientEvent.fire(state)
    assert(not named.KeyHintG.Visible and button("Xếp gọn")==g)
    keyboard()
    assert(named.KeyHintG.Visible)
    print("PASS: open PC chest to touch, processed grid tap, emulated mouse, late icon, refresh and real key")
    assert(loaded("G",true).Parent==g and g.Text=="Xếp gọn")
    state.event=nil state.canUndo=true
    net.OnClientEvent.fire(state)
    assert(g.Text=="Hoàn tác" and named.KeyHintG.Visible)
    loaded("G",false)
    assert(g.Text=="Hoàn tác [G]")
    local ev=begin(30,95,E.UserInputType.MouseButton1)
    local take=assert(button("Nhặt [E]"))
    local e=loaded("E",true)
    assert(e.Parent==take and take.Text=="Nhặt" and e.Visible)
    drag(ev,800,95)
    local grid=planes.right
    change(touch)
    assert(not e.Visible and take.Text=="Nhặt" and g.Text=="Hoàn tác")
    assert(ghost.Visible and planes.right==grid and not net.op)
    orientation.fire()
    input.InputEnded.fire(ev)
    assert(not ghost.Visible and not floating.Visible and not net.op and clicks==before)
    keyboard()
    input.InputEnded.fire(begin(30,95,E.UserInputType.MouseButton1))
    assert(e.Visible and button("Nhặt")==take)
    take.Activated.fire()
    assert(net.op=="move" and net.cmd.quick and clicks==before+1)
    print("PASS: B/E/G load, text fallback, hybrid input, silent orientation cancel and one pickup click")
end

-- #52. Exercise the real LocalScript and shared button binder, including
-- the transition out of a locker. No place, network, or profile writes.
do
    local now=200
    world.GetServerTimeNow=function() return now end
    local snap={unit="A",bag={},safe={},vault={},claimed={},cash=0,weapon=0,cells=0,
        packLv=1,baseLv=1,seq=100,tripComplete=false}
    local function push(event)
        snap.event=event
        net.OnClientEvent.fire(snap)
    end
    push("end")
    local originalInsets=services.GuiService.GetGuiInset
    local report={id=2,revision=1,status="partial",stored={{name="A",value=3333}},
        sold={},lost={},remaining=1,pins=0,sales=0,bonus=0,contracts=0,contractCoins=0,earned=0,streak=0}
    snap.home=true
    push("locker")
    snap.tripSummary=report
    push("moved")
    assert(named.TripSummary and not named.TripSummary.Visible,"defer receipt until locker closes")
    named.ClosePack.Activated.fire()
    assert(named.TripSummary.Visible and named.TripStatus.Text=="Cất được một phần")
    assert(named.TripEarned.Text=="0 xu" and named.TripStored.Text=="1")
    net.op=nil
    input.MouseBehavior=E.MouseBehavior.LockCenter
    cameraState.bodycam=true
    input.InputBegan.fire(clickWorld,false)
    input.InputBegan.fire(journalKey,false)
    input.InputBegan.fire({KeyCode=E.KeyCode.One},false)
    assert(named.TripSummary.Visible and cameraState.blocked and not net.op)
    local sale=table.clone(report)
    sale.revision=2 sale.sales=173 sale.sold={{name="B"}} sale.earned=173
    sale.remaining=0 sale.status="success"
    snap.tripSummary=sale
    push()
    assert(named.TripStatus.Text=="Chuyến đi thành công" and named.TripSales.Text=="173 xu")
    snap.tripSummary=report
    push()
    assert(named.TripEarned.Text=="173 xu","stale revision")
    local before=clicks
    named.TripClose.Activated.fire()
    assert(not named.TripSummary.Visible and not cameraState.blocked and clicks==before+1)
    snap.tripSummary=sale
    push()
    assert(not named.TripSummary.Visible and named.TripReview.Visible)
    named.TripReview.Activated.fire()
    for i,size in {{609,258},{609,258},{705,338},{705,338},{750,344},{750,344},{874,402},{874,402},{1120,684},{320,444}} do
        local gui=named.PackHUD
        local swapped=i%2==0
        services.GuiService.GetGuiInset=function()
            return r.Vector2.new(if swapped then 62 else 0,36),r.Vector2.new(if swapped then 0 else 62,0)
        end
        gui.AbsoluteSize=r.Vector2.new(size[1],size[2])
        orientation.fire()
        local card=named.TripCard
        assert(card.Size.X.Offset<=size[1]-8 and card.Size.Y.Offset<=size[2]-8)
        for _,b in {named.TripClose,named.TripNext} do
            assert(b.Size.X.Offset>=44 and b.Size.Y.Offset>=44 and b.Position.Y.Offset+b.Size.Y.Offset<=card.Size.Y.Offset)
        end
    end
    services.GuiService.GetGuiInset=originalInsets
    named.TripNext.Activated.fire()
    assert(not net.op and not named.TripSummary.Visible and clicks==before+3)
    sale.revision=3
    push()
    assert(not named.TripSummary.Visible,"amendment reopened receipt")
    snap.tripSummary={id=3,revision=1,status="loss",lost={{name="A"}},lostPin=true}
    push("death")
    assert(named.TripSummary.Visible and named.TripEarned.Text=="Chưa ghi nhận")
    assert(named.TripLost.Text:find("1") and named.TripLost.Text:find("pin"))
    named.TripClose.Activated.fire()
    push()
    assert(not named.TripSummary.Visible,"respawn replay")
    snap.tripSummary=sale
    push()
    assert(not named.TripSummary.Visible and named.TripEarned.Text=="Chưa ghi nhận")
    for i,status in {"full","empty"} do
        snap.tripSummary={id=3+i,revision=1,status=status}
        push()
        assert(named.TripStatus.Text==({"Kho đã đầy","Chưa giao đồ"})[i])
        named.TripClose.Activated.fire()
    end
    -- #66, Phụng's example. The 785 is historical item value, not income.
    snap.tripSummary={id=6,revision=1,status="success",stored={{value=120},{value=180},{value=200},
        {value=135},{value=150}},bonus=39,sales=0,earned=39,contractCoins=0,remaining=0}
    snap.cash=739 snap.cells=1
    push()
    assert(named.TripStored.Text=="5" and named.TripValue.Text=="785 xu")
    assert(named.TripBonus.Text=="39 xu" and named.TripEarned.Text=="39 xu" and named.TripBalance.Text=="739 xu")
    assert(named.TripAdvice.Text:find("1/2") and named.TripAdvice.Text:find("rương"))
    snap.cells=2 snap.cash=800
    push()
    assert(not named.TripAdvice.Text:find("mảnh") and named.TripBalance.Text=="800 xu")
    snap.core=true
    push()
    assert(named.TripAdvice.Text:find("nhà A"))
    named.TripClose.Activated.fire()
    snap.core=false snap.tripSummary.revision=2 snap.tripSummary.stored={{value=785},{}}
    push()
    assert(not named.TripSummary.Visible and named.TripValue.Text=="Chưa ghi nhận")
    print("PASS: stored value vs income and balance, 1/2, 2/2, Core and missing value")
    snap.tripSummary=nil
    push()
    assert(not named.TripReview.Visible and not net.op)
    print("PASS: receipts, stale/replay, loss, safe sizes, Index/Bodycam guards and silent transactions")
end

-- #55. Two server snapshots may arrive in the same tick. Exercise the
-- LocalScript + render clock, without relying on the periodic inventory poll.
do
    local now=565
    world.GetServerTimeNow=function() return now end
    local snap={unit="A",bag={},safe={},vault={},claimed={},cash=700,weapon=0,cells=0,
        packLv=1,baseLv=1,seq=110,tripComplete=true,contract={kind="supply",selected=true,progress=0,goal=1}}
    local alert=named.Event
    local before=clicks
    local function send(e,msg)
        snap.supplyEvent=e
        snap.msg=msg
        net.OnClientEvent.fire(snap)
        draw(.016)
    end
    local warning={id=2,phase="upcoming",startsAt=600,notify=true,areas={"SECRET"}}
    send(warning)
    assert(alert.Visible and alert.Text:find("00:35") and not alert.Text:find("SECRET"),"warning clock")
    local highlight=alert.BackgroundColor3
    now=569
    send(warning)
    assert(alert.BackgroundColor3~=highlight and alert.Text:find("00:31"),"duplicate pulse")
    now=600 draw(.016)
    assert(not alert.Visible,"never infer an active drop")
    local live={id=2,phase="active",endsAt=720,areas={"Cảng hàng"},notify=true}
    snap.supplyAvailable=true
    send(live,"Kiện hàng quỹ đạo (100% nguyên bản) đang rơi tại Cảng hàng!")
    assert(alert.Visible and alert.Text:find("02:00") and alert.Text:find("Cảng hàng"))
    assert(alert.BackgroundColor3==highlight and not named.FieldNotice.Visible)
    assert(named.MapDistance.Text=="Tìm kiện tiếp tế")
    now=610
    live.notify=false
    snap.event="death" send(live) snap.event=nil
    send(live)
    assert(alert.BackgroundColor3~=highlight and alert.Text:find("01:50"))
    now=720 draw(.016)
    assert(not alert.Visible and alert.Text=="" and named.MapDistance.Text~="Tìm kiện tiếp tế")
    send(live)
    assert(not alert.Visible)
    now=3610
    local weather={id=12,phase="active",endsAt=3900,areas={"Cảng hàng","Bệnh viện","Trạm xăng"},notify=false}
    send(weather)
    assert(alert.Visible and alert.BackgroundColor3~=highlight and alert.Text:find("04:50"))
    assert(alert.Text:find("Bệnh viện") and alert.Text:find("Trạm xăng"))
    local function selectOption(button)
        named.SupplyOptions.Activated.fire()
        assert(named.SupplyFollow.Visible and named.SupplyIgnore.Visible)
        assert(named.SupplyFollow.Size.Y.Offset>=44 and named.SupplyIgnore.Size.Y.Offset>=44)
        button.Activated.fire()
        assert(not named.SupplyFollow.Visible and not named.SupplyIgnore.Visible)
    end
    selectOption(named.SupplyFollow)
    assert(named.MapDistance.Text:find("Cảng hàng") and not net.op)
    snap.core=true
    send(weather)
    assert(named.MapDistance.Text:find("Nhà A"),"core must override voluntary tracking")
    snap.core=nil
    send(weather)
    local prior=table.clone(weather)
    weather.areas={"Cảng hàng","Trạm xăng"}
    send(weather)
    assert(not alert.Text:find("Bệnh viện") and alert.Text:find("Trạm xăng"))
    assert(named.MapDistance.Text:find("Cảng hàng"))
    weather.areas={"Trạm xăng"}
    send(weather)
    assert(named.MapDistance.Text:find("Trạm xăng"))
    assert(not named.MapDistance.Text:find("Cảng hàng"))
    send(prior)
    assert(not alert.Text:find("Bệnh viện"),"depleted site resurrected")
    local original=services.GuiService.GetGuiInset
    for i,size in {{1120,684},{705,338},{609,258},{609,258},{874,402},{750,344}} do
        services.GuiService.GetGuiInset=function()
            return r.Vector2.new(if i%2==1 then 62 else 0,36),r.Vector2.new(if i%2==1 then 0 else 62,0)
        end
        named.PackHUD.AbsoluteSize=r.Vector2.new(size[1],size[2])
        orientation.fire()
        local right=alert.Position.X.Offset+alert.Size.X.Offset
        assert(alert.Position.X.Offset>=0 and right<=size[1]/2-12 and right<named.Minimap.Position.X.Offset)
        assert(alert.Position.Y.Offset+alert.Size.Y.Offset<size[2]-90)
        assert(right<=named.CenterDot.Position.X.Offset-12,"cue crosses offset reticle")
    end
    services.GuiService.GetGuiInset=original
    send({id=12,phase="expired",notify=true})
    assert(not alert.Visible and alert.Text=="" and named.MapDistance.Text~="Tìm kiện tiếp tế")
    send(prior)
    assert(not alert.Visible)
    send({id=14,phase="upcoming",startsAt=3640,notify=false})
    assert(alert.Visible and alert.Text:find("00:30") and alert.BackgroundColor3~=highlight)
    selectOption(named.SupplyIgnore)
    send({id=14,phase="active",endsAt=3780,areas={"Bệnh viện"},notify=true})
    assert(not alert.Visible and not named.MapDistance.Text:find("kiện") and not net.op)
    send({id=16,phase="upcoming",startsAt=3860,notify=true})
    assert(alert.Visible and named.SupplyOptions.Visible)
    named.SupplyOptions.Activated.fire()
    now+=6 draw(.016)
    assert(not named.SupplyFollow.Visible and named.SupplyOptions.Visible and alert.TextTransparency==0)
    send(nil)
    assert(not alert.Visible and alert.Text=="" and not named.SupplyOptions.Visible)
    send({id=16,phase="active",endsAt=3980,notify=true,areas={}})
    assert(not alert.Visible and clicks==before+5 and not net.op and snap.contract.progress==0)
    print("PASS: supply warning, dedup, no toast, late sync, respawn, deadline, depletion and safe areas")
end
