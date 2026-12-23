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
local function new(class,parent)
    local obj={ClassName=class,Parent=parent,Destroying=signal(),AbsolutePosition=r.Vector2.zero,
        GetAttribute=function(self,key)return self["attr"..key] end,
        SetAttribute=function(self,key,value) self["attr"..key]=value end,AbsoluteSize=r.Vector2.new(900,710),
        Activated=signal(),InputBegan=signal(),GetPropertyChangedSignal=signal,
        ClearAllChildren=function() end,Destroy=function() end}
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
env.script={Parent=mock({Movement=luau.load(fs.readFile("src/client/Movement.luau"),{environment=env})(),TradeUI=luau.load(fs.readFile("src/client/TradeUI.luau"),{environment=env})(),PackStyle=luau.load(fs.readFile("src/client/PackStyle.luau"),{environment=env})(),FlightHUD=luau.load(fs.readFile("src/client/FlightHUD.luau"),{environment=env})(),PackMenu=luau.load(fs.readFile("src/client/PackMenu.luau"),{environment=env})(),PackLayout=luau.load(fs.readFile("src/client/PackLayout.luau"),{environment=env})(),Journal=luau.load(fs.readFile("src/client/Journal.luau"),{environment=env})(),Inspection=require("../src/client/Inspection"),LootFeedback={musicStep=function()end,pickup=function()end,discovery=function()end,silence=function()end,sfx=function()end},FieldView={reduceMotion=function()end,weather=function()end,award=function()end,orbitalDrop=function()end,ping=function()end},ItemModels={reduceMotion=function()end,thumbnail=function()return true end}})}
env.script.Parent.LootFeedback.bindButtons=function()
    return function(button,action) button.Activated:Connect(action) end
end
env.task={spawn=function()end}
local source=fs.readFile("src/client/LootHUD.client.luau")
luau.load(source,{environment=env,debugName="LootHUD"})()
local state={event="search",seq=1,unit="A",bag={},safe={},claimed={},loot={},label="Outer_01",
    key="Outer_01",slot=0,total=1,found=1,cash=0,weapon=0,cells=0,packLv=1,baseLv=1}
local cases=0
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
input.InputBegan.fire(key,false)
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
input.InputBegan.fire(clickWorld,false)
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
print("PASS: world click, F, R2, touch button, GUI/chat/training blocks, cooldown, duplicate and stale actor cues")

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
world.GetServerTimeNow=function()return 104 end
env.script.Parent.LootFeedback.lens=luau.load(fs.readFile("src/client/LootFeedback.luau"),{environment=env})().lens
openChest({},{item(1,1,1,1,1)})
state.event=nil state.total=3
state.scan={glass=true,remaining=.7,duration=1}
state.shapes={{x=2,y=1,w=2,h=2,order=2},{x=4,y=1,w=1,h=1,order=3}}
net.OnClientEvent.fire(state)
assert(#covers==2 and #lenses==1)
local cover=covers[1]
assert(covers[2].Position==r.UDim2.fromOffset(179,2) and covers[2].Size==r.UDim2.fromOffset(54,54))
assert(cover.Parent==planes.left and cover.Size==r.UDim2.fromOffset(113,113))
assert(named.Lens.Parent==cover and cover.BackgroundColor3==r.Color3.fromHex("444953"))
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
