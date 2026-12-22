-- Boot the packaged server with a simulated solo Studio player and clock.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local function signal()
    return {Connect=function(self,cb)self.dispatch=cb end}
end
local function mock(t)
    t.WaitForChild=function(self,name)return assert(self[name],name) end
    return t
end
local clock=0
local request
local queue={}
local items={}
local function instance(class)
    local obj={ClassName=class,Destroying=signal()}
    function obj:Clone()return instance(class) end
    function obj:IsDescendantOf()return self.Parent~=nil end
    function obj:Destroy() if self.Destroying.dispatch then self.Destroying.dispatch() end self.Parent=nil end
    function obj:SetAttribute(k,v)self[k]=v end
    if class=="ProximityPrompt" then
        obj.Triggered=signal()
        obj.PromptButtonHoldBegan=signal()
        obj.PromptButtonHoldEnded=signal()
    end
    return setmetatable(obj,{__newindex=function(self,k,v)
        rawset(self,k,v)
        if k=="Parent" and class=="ProximityPrompt" then v.prompt=self end
        if k=="Parent" and self.Name=="LostPack" then table.insert(items,self) end
        if k=="Position" then rawset(self,"CFrame",rb.CFrame.new(v)) end
    end})
end
local players={PlayerAdded=signal(),PlayerRemoving=signal()}
local player={Name="A",UserId=1,Parent=players,CharacterAdded=signal(),CharacterRemoving=signal(),SetAttribute=function()end}
local function root()
    return {Position=rb.Vector3.new(0,0,0),IsDescendantOf=function() return true end}
end
local torso=root()
function players:GetPlayers()return {player} end
local base=mock({Name="Base_A",IsA=function()return true end})
base.Shelter=mock({Trim=place.Workspace.LastCore["02_Outposts"].Base_A.Shelter.Trim,Store=mock({Position=rb.Vector3.zero,Locker={Triggered=signal()},IsDescendantOf=function()return true end})})
base.Landing=mock({Spawn_A={}})
-- Use the packaged booth geometry and native-like prompt events.
local function market(unit)
    local model=place.Workspace.LastCore.TradeStations["Market_"..unit]
    local copy=mock({Name=model.Name,IsA=function()return true end})
    for _,name in {"Sell","Upgrade"} do
        local cf=model["Counter"..name].CFrame
        copy["Counter"..name]=mock({Position=cf.Position,CFrame=cf,IsDescendantOf=function()return true end,
            ["Trade"..name]={Triggered=signal()}})
    end
    return copy
end
local own,other=market("A"),market("E")
local world=mock({LastCore={SetAttribute=function()end,GetDescendants=function()return {base,own,other} end},GetServerTimeNow=function()return clock end})
local remote={OnServerEvent=signal(),FireAllClients=function() end,FireClient=function(_,p,s)assert(p==player) if not s.effect then request=s end end}
local services={
    ReplicatedStorage=mock({LastCoreEvents=remote,Field="Field",Gear="Gear",Collection="Collection"}),
    Players=players,RunService={IsStudio=function()return true end},
}
local env=table.clone(rb)
env.Instance={new=instance}
env.workspace=world
env.game={GetService=function(_,k)return services[k]end,BindToClose=function()end}
env.task={
    defer=function(cb) cb() end,
    spawn=function(cb,...)
        local t=coroutine.create(cb)
        assert(coroutine.resume(t,...))
        table.insert(queue,t)
    end,
    wait=coroutine.yield,
}
env.script={Parent=mock({BaseAppearance="BaseAppearance",Packing="Packing",Career="Career",Training="Training",Encounter="Encounter",Loot="Loot"})}
env.Random={new=function()return {NextInteger=function(_,a)return a end}end}
env.os={clock=function()return clock end}
local mods={}
env.require=function(name)
    if not mods[name] then
        local obj=place.ReplicatedStorage:FindFirstChild(name) or place.ServerScriptService[name]
        local e=table.clone(env)
        if obj.Parent==place.ReplicatedStorage then e.script={Parent=services.ReplicatedStorage} end
        mods[name]=luau.load(obj.Source,{environment=e,debugName=name})()
    end
    return mods[name]
end
luau.load(place.ServerScriptService.LootServer.Source,{environment=env})()
player.Character={FindFirstChild=function()return torso end, FindFirstChildOfClass=function()return {Health=100} end}
assert(request.test and not request.disaster)
local existingTasks=#queue
clock=1
remote.OnServerEvent.dispatch(player,"hour")
assert(request.disaster==1 and request.active and #items==0 and request.incomingDrops and #request.incomingDrops==4)
clock+=mods.Field.dropLead
assert(coroutine.resume(queue[existingTasks]))
assert(#items==4 and not request.incomingDrops)
assert(items[1].Weather==1 and items[1].District==mods.Field.dropRing[1].name)
torso.Position=items[1].Position
-- Instant trigger without holding must be rejected server-side.
items[1].prompt.Triggered.dispatch(player)
assert(request.event=="notice" and not request.key)
items[1].prompt.PromptButtonHoldBegan.dispatch(player)
clock+=mods.Field.dropHold
items[1].prompt.PromptButtonHoldEnded.dispatch(player)
items[1].prompt.Triggered.dispatch(player)
assert(request.event=="search" and #request.loot==0 and #request.shapes==2 and request.found==0)
clock+=10
for _=1,2 do
    clock+=.12
    remote.OnServerEvent.dispatch(player,"move",{src="loot",dst="bag",i=1,quick=true,key=request.key,slot=request.slot},request.seq)
end
assert(#request.bag==2 and not items[1].Parent)
items[1].prompt.Triggered.dispatch(player)
assert(#request.bag==2)
clock+=1
remote.OnServerEvent.dispatch(player,"skip")
assert(not request.disaster and not request.active)
torso.Position=items[2].Position
items[2].prompt.Triggered.dispatch(player)
assert(#request.bag==2)
for i=existingTasks+1,#queue do assert(coroutine.resume(queue[i])) end
assert(not items[2].Parent and not items[3].Parent and not items[4].Parent)
print("PASS: actual LootServer hour button, 35s lead, 4 Core-ring packs, 1.5s hold check, pickup, expiry and cleanup")

-- Exercise the actual server handler, including proximity and sequence checks.
local function command(op,cmd,seq)
    clock+=.12
    remote.OnServerEvent.dispatch(player,op,cmd,seq or request.seq)
end
local function approach(counter)
    torso.Position=counter.CFrame:PointToWorldSpace(rb.Vector3.new(0,1,4))
end
local sale={src="bag",i=1}
local bulk={src="bag",below=6}
torso.Position=rb.Vector3.zero
command("sample")
local balance=request.cash
sale.i=#request.bag
local amount=request.bag[sale.i].value
assert(request.home and amount>=50000)
command("sell",sale)
assert(request.event=="notice" and request.cash==balance)
command("sellAll",bulk)
assert(request.event=="notice" and request.cash==balance)
approach(other.CounterSell)
other.CounterSell.TradeSell.Triggered.dispatch(player)
assert(not request.stall)
approach(own.CounterSell)
own.CounterSell.TradeSell.Triggered.dispatch(player)
assert(request.event=="market" and request.stall=="sell" and not request.home)
command("pack",0)
assert(request.event=="notice" and request.packLv==1)
command("all",0)
assert(request.event=="notice" and #request.vault==0)
command("lock",sale)
command("sell",sale)
assert(request.event=="notice" and request.cash==balance)
command("lock",sale)
local old=request.seq
command("sell",sale)
assert(request.event=="moved" and request.cash==balance+amount)
command("sell",sale,old)
assert(request.event=="notice" and request.cash==balance+amount)
approach(own.CounterUpgrade)
own.CounterUpgrade.TradeUpgrade.Triggered.dispatch(player)
assert(request.stall=="upgrade")
command("sell",sale)
assert(request.event=="notice")
command("sellAll",bulk)
assert(request.event=="notice" and request.cash==balance+amount)
command("pack",0)
command("base",0)
command("weapon",1)
assert(request.weapon==1 and request.packLv==2 and request.baseLv==2)
assert(request.cash==balance+amount-6500-1800-4500)
command("close")
assert(not request.stall)
command("pack",0)
assert(request.event=="notice" and request.packLv==2)
own.CounterUpgrade.TradeUpgrade.Triggered.dispatch(player)
torso.Position=rb.Vector3.zero
command("base",0)
assert(request.event=="notice" and request.baseLv==2)
assert(coroutine.resume(queue[existingTasks]))
assert(request.event=="end" and not request.stall)
print("PASS: server enforces owner, separate counters, distance, locks, duplicate sale, fees, close and departure")

approach(own.CounterSell)
own.CounterSell.TradeSell.Triggered.dispatch(player)
local prev=request.seq
local expected=request.cash+request.bag[1].value+request.bag[2].value
torso.Position=rb.Vector3.zero
command("sellAll",bulk)
assert(request.event=="notice" and request.seq==prev)
approach(own.CounterSell)
own.CounterSell.TradeSell.Triggered.dispatch(player)
command("sellAll",bulk)
assert(request.event=="moved" and #request.bag==0 and request.cash==expected and request.seq==prev+1)
command("sellAll",bulk,prev)
assert(request.event=="notice" and request.cash==expected)
print("PASS: bulk sale restricted to the selling counter, with distance and stale request checks")

local server=require("./server")
-- GP-05: race the 80 ms refresh loop with a prompt right on the boundary.
local live=server(false)
local a,b=live:join(1),live:join(2)
live:step(1799.99)
assert(not a.state.active and not a.state.redArea and #live.drops==0)
live.time=1800
local first=live:open(a,"Outer_01")
assert(first.active and first.redArea=="Bệnh viện" and first.total==1,"red chest missing at the opening tick")
assert(not b.state.key and not b.state.loot and not b.state.redKey and not next(b.state.claimed))
assert(live:open(b,"Outer_01").total==1)
live:step(1800.1)
assert(a.state.total==1 and not a.state.disaster)
live:step(1808)
assert(live:take(a).bag[1].icon==79)
assert(#live:take(b).bag==0 and not b.state.redArea)
live:step(1950)
local late=live:join(3)
assert(late.state.active and not late.state.redArea and not late.state.discovered.LC79)
assert(live:open(late,"Outer_01").event=="notice")
live:step(2099.99)
assert(live:open(late,"Outer_01").event=="notice")
live.time=2100
local ordinary=live:open(late,"Outer_01")
assert(not ordinary.active and ordinary.total==3 and not ordinary.redArea)
live:request(late,"close")
print("PASS: GP-05 exact 30/35 minute prompts, one LC79, announcement and late join after claim")

live:step(3599.99)
assert(not a.state.active and #live.drops==1 and live.drops[1].Orbital and not live.drops[1].Parent)
table.clear(live.drops)
table.clear(live.beacons)
live.time=3600
local hour=live:join(4)
assert(hour.state.disaster==1 and hour.state.active and hour.state.redArea=="Bệnh viện")
assert(hour.state.incomingDrops and #hour.state.incomingDrops==4 and #live.beacons==4 and #live.drops==0)
assert(not hour.state.key and not hour.state.redKey and not next(hour.state.claimed))
live:step(3600+live.field.dropLead)
local seen={}
for _,pack in live.drops do
    assert(pack.Weather==1 and pack.Parent and not seen[pack.District])
    seen[pack.District]=true
end
assert(#live.drops==4 and not hour.state.incomingDrops)
live:step(3635.2)
assert(#live.drops==4 and live:open(hour,"Outer_01").total==1)
live:step(3645)
assert(live:take(hour).bag[1].icon==79 and not a.state.redArea)
-- A full bag must not consume a revealed shared item.
live.data["p.5"]={version=1,bag={{x=1,y=1,w=6,h=5}}}
live:step(3700)
local partial=live:join(5)
assert(partial.state.disaster==1 and partial.state.active and not partial.state.redArea)
local pack=live.drops[1]
local open=live:pickup(partial,pack)
assert(#open.loot==0 and #open.shapes==2)
live:step(3715)
assert(#partial.state.loot==2 and live:take(partial).event=="notice" and #partial.state.bag==1)
assert(pack.Parent)
live:step(3880)
assert(#live:pickup(b,live.drops[2]).loot==0)
live:step(3899.7)
assert(#live:take(b).bag==1)
live:step(3899.99)
assert(#live:take(b).bag==2)
live.time=3900
assert(#live:pickup(b,pack).bag==2)
live:step(3903)
assert(not pack.Parent and not live.drops[4].Parent and not b.state.disaster and not b.state.active)
live:step(7200)
assert(b.state.disaster==1 and b.state.active and b.state.redArea and b.state.incomingDrops and #b.state.incomingDrops==4)
live:step(7200+live.field.dropLead)
assert(#live.drops==8 and b.state.disaster==1 and b.state.active and b.state.redArea)
assert(live:open(b,"Outer_01").total==1)
live:step(7200+live.field.dropLead+8)
assert(live:take(b).bag[3].icon==79 and not b.state.redArea)
print("PASS: GP-05 hour join, 35s lead, four symmetric Core-ring packs, partial supply, cutoff, cleanup and next hour")

-- All 32 outcomes publish the district while unclaimed. Only the player
-- inspecting the selected chest sees its key, shapes or revealed item.
local Loot,gear=live.loot,live.gear
assert(#gear.labels==32)
for i=1,#gear.labels do
    local world={}
    local area=Loot.redDrop(world,6,function(lo,hi)
        assert(lo==1)
        if hi==100 then return 50 end -- condition roll
        assert(hi==#gear.labels)
        return i
    end)
    local key=string.format("Outer_%02d",i)
    local box=world[key]
    assert(box and #box.items==1 and box.items[1].icon==79 and next(world,key)==nil and next(world)==key)
    local visitor=Loot.new()
    visitor.uid=100
    local state=Loot.view(visitor,world,1800)
    assert(state.redArea==gear.areas[math.ceil(i/2)] and state.redArea==area)
    assert(not state.key and not state.shapes and not state.loot and not next(state.claimed))
    for _,value in state do assert(value~=key) end
    assert(not Loot.view(visitor,world,1799.99).redArea)
    assert(Loot.view(visitor,world,2099.99).redArea==area)
    assert(not Loot.view(visitor,world,2100).redArea)
end
print("PASS: GP-05 all 32 red chest locations and public district only")

-- An unclaimed red item was visible just before the cutoff. The late
-- request arrives before the scheduler has had a chance to close the UI.
local cutoff=server(false)
local delayed=cutoff:join(7)
cutoff:step(1800)
cutoff:open(delayed,"Outer_01")
cutoff:step(2099.99)
assert(delayed.state.loot[1].icon==79)
local stale={src="loot",dst="bag",i=1,quick=true,key=delayed.state.key,slot=delayed.state.slot}
cutoff.time=2100
local expired=cutoff:request(delayed,"move",stale)
assert(expired.event=="end" and not expired.active and not expired.key and #expired.bag==0)
assert(not expired.discovered.LC79 and expired.cells==0)
cutoff:open(delayed,"Outer_01")
cutoff:step(2120)
local ordinaryAgain=cutoff:request(delayed,"move",stale)
assert(ordinaryAgain.event=="notice" and #ordinaryAgain.loot==3 and #ordinaryAgain.bag==0)
print("PASS: stale LC79 pickup denied at 35 minutes and after reopening a regular chest")
