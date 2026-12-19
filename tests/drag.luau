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
local function new(class,parent)
    local obj={ClassName=class,Parent=parent,Destroying=signal(),AbsolutePosition=r.Vector2.zero,
        GetAttribute=function(self,key)return self["attr"..key] end,
        SetAttribute=function(self,key,value) self["attr"..key]=value end,AbsoluteSize=r.Vector2.new(900,710),
        Activated=signal(),InputBegan=signal(),GetPropertyChangedSignal=signal,
        ClearAllChildren=function() end,Destroy=function() end}
    return setmetatable(obj,{__newindex=function(self,k,v)
        rawset(self,k,v)
        if k=="Name" and v=="FieldAction" then actionButton=self end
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
local rs=mock({Gear={conditionInfo=function(cond) assert(cond==100) return {label="Nguyên vẹn"} end,weapons={[2]={"Trượng băng",8100,15,35}},byIcon={},chapters={},collection={},field=require("../src/shared/Field"),colors={"ffffff"},grades={"Thường"},displayId=function() end},
    SlotGrid=require("../src/shared/SlotGrid"),LastCoreEvents=net})
local input={GetFocusedTextBox=function()return nil end,InputBegan=signal(), InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
local clock=101
local world=mock({GetServerTimeNow=function() return clock end,LastCore={GetDescendants=function()return {}end,DescendantAdded=signal()},
    LastCoreDrops={GetChildren=function()return {}end,ChildAdded=signal()}})
local services={Players={LocalPlayer=mock({PlayerGui=new("PlayerGui")})},ReplicatedStorage=rs,UserInputService=input,
    ProximityPromptService={},GuiService={GetGuiInset=function()return r.Vector2.new(0,36),r.Vector2.zero end},RunService={RenderStepped=signal()}}
local env=table.clone(r)
env.Instance={new=new}
env.game={GetService=function(_,k) return services[k] end}
env.require=function(m) return m end
env.workspace=world
env.script={Parent=mock({WeaponMotion={new=function()
    return {play=function() end,stop=function() end,clear=function() end}
end,confirm=function(_,effect) effect() end}})}
env.script={Parent=mock({CombatFeel=luau.load(fs.readFile("src/client/CombatFeel.luau"),{environment=env})(),JobBoard=luau.load(fs.readFile("src/client/JobBoard.luau"),{environment=env})(),RobotPanel=luau.load(fs.readFile("src/client/RobotPanel.luau"),{environment=env})(),Movement=luau.load(fs.readFile("src/client/Movement.luau"),{environment=env})(),TradeUI=luau.load(fs.readFile("src/client/TradeUI.luau"),{environment=env})(),PackStyle=luau.load(fs.readFile("src/client/PackStyle.luau"),{environment=env})(),FlightHUD=luau.load(fs.readFile("src/client/FlightHUD.luau"),{environment=env})(),PackMenu=luau.load(fs.readFile("src/client/PackMenu.luau"),{environment=env})(),PackLayout=luau.load(fs.readFile("src/client/PackLayout.luau"),{environment=env})(),Journal=luau.load(fs.readFile("src/client/Journal.luau"),{environment=env})(),Inspection=require("../src/client/Inspection"),LootFeedback={combat=function()end,pickup=function()end,discovery=function()end,silence=function()end},FieldView={reduceMotion=function()end,weather=function()end,guardian=function()end,award=function()end},ItemModels={swing=function()end,reduceMotion=function()end,thumbnail=function()return true end}})}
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


-- Clicking while looting must not attack another player. Combat packets
-- must neither replace the inventory state nor interrupt pending transfers.
local key={UserInputType=E.UserInputType.MouseButton1,Position=r.Vector3.new(-100,-100,0)}
input.InputBegan.fire(key,false)
assert(net.op=="move")
input.InputBegan.fire({KeyCode=E.KeyCode.B},false)
assert(net.op=="close")
state.key=nil
state.event="end"
net.OnClientEvent.fire(state)
local localPlayer=services.Players.LocalPlayer
local overGui=false
function localPlayer.PlayerGui:GetGuiObjectsAtPosition()
    return if overGui then {{IsA=function(_,kind)return kind=="GuiButton" end}} else {}
end
localPlayer.UserId=7
local root={Position=r.Vector3.new(0,2,121)}
localPlayer.Character=mock({HumanoidRootPart=root})
localPlayer.Character.FindFirstChild=localPlayer.Character.WaitForChild
localPlayer.Character.FindFirstChildOfClass=function() return nil end
local draw=services.RunService.RenderStepped.fire
draw(.016)
assert(actionButton.Visible and actionButton.Text=="Va chạm\n")
net.op=nil
input.InputBegan.fire({KeyCode=E.KeyCode.F,UserInputType=E.UserInputType.Keyboard},false)
input.InputBegan.fire(key,true)
overGui=true
input.InputBegan.fire(key,false)
overGui=false
input.InputBegan.fire({UserInputType=E.UserInputType.Touch},false)
input.GetFocusedTextBox=function()return {} end
input.InputBegan.fire(key,false)
input.GetFocusedTextBox=function()return nil end
assert(net.op==nil)
input.InputBegan.fire(key,false)
assert(net.op=="act")
net.op=nil
state.weapon=2
root.Position=r.Vector3.new(0,2,119)
draw(.016)
assert(actionButton.Text=="Trượng băng (35)\n")
actionButton.Activated.fire()
assert(net.op=="act")
net.op=nil
net.OnClientEvent.fire({effect="miss",ready=101.4,msg="Miss"})
draw(.016)
assert(actionButton.Text=="0.4 s\n")
input.InputBegan.fire(key,false)
assert(net.op==nil)
clock=101.31
input.InputBegan.fire(key,false)
input.InputBegan.fire(key,false)
assert(not net.op)
clock=101.41
draw(.016)
assert(net.op=="act")
net.op=nil
draw(.016)
assert(not net.op)
clock=103
draw(.016)
input.InputBegan.fire({KeyCode=E.KeyCode.ButtonR2},false)
assert(net.op=="act")
print("PASS: mouse, R2, touch button, inventory, processed UI, focus, removed F, recovery buffer")

-- A buffered attack must not cross a boundary or wait through an inventory.
local timing=env.script.Parent.CombatFeel.timing()
timing:confirm({ready=8,delay=.85})
assert(not timing:step(7.75,"core1",true) and not timing.queued)
assert(not timing:step(7.95,"core1",true) and timing.queued)
assert(not timing:step(8.01,"push",false) and not timing.queued)
timing:confirm({ready=10})
timing:step(9.9,"core1",true)
timing:clear()
assert(not timing:step(10,"core1",false))
timing:confirm({ready=12})
timing:step(11.95,"core1",true)
assert(not timing:step(12.5,"core1",false))
print("PASS: buffer cancels after zone change, menu open or stale frame")
