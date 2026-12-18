-- Replay actual packaged prompt handlers and server time, including persistent profiles.
local server=require("./server")
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local island=place.Workspace.LastCore
local map=island.Circuit
local sim=server(false)
local rules=sim.field
local zero=rb.Vector3.zero
local function near(p,part)
    p.root.Position=part.Position
end
local function run(p,unit)
    local belt=sim.ports["Treadmill_"..unit]
    near(p,belt)
    belt.Train.Triggered.dispatch(p)
end
local function scan(p,id)
    local panel=sim.ports[string.format("Relay_%02d",id)]
    near(p,panel)
    panel.ScanRelay.Triggered.dispatch(p)
end
local function home(p,unit)
    near(p,sim.stores[unit])
    sim.stores[unit].Locker.Triggered.dispatch(p)
end

assert(#map:GetChildren()==32 and rules.maxSpeed==40)
for i=1,8 do
    local unit=string.char(64+i)
    local id=string.format("%02d",i)
    local bridge=map["Bridge_"..id].Road
    local link=map["Link_"..id].Road
    local station=map["Relay_"..id]
    local nextDeck=map[string.format("Relay_%02d",i%8+1)].Deck
    local belt=map["Treadmill_"..unit].Belt
    local spawn=island["02_Outposts"]["Base_"..unit].Landing["Spawn_"..unit]
    assert(belt.Anchored and belt.Train.HoldDuration>.2 and (spawn.CFrame.Position-belt.CFrame.Position).Magnitude>12)
    assert(station.Console.ScanRelay.MaxActivationDistance==7)
    assert(station["Outer_"..(16+i)].Lid.OpenChest)
    assert(bridge.CanCollide and link.CanCollide and station.Deck.CanCollide)
    local function joins(road,point,deck)
        local pt=deck.CFrame:PointToObjectSpace(road.CFrame:PointToWorldSpace(point))
        assert(math.abs(pt.X)<deck.Size.X/2 and math.abs(pt.Z)<deck.Size.Z/2)
        assert(math.abs(deck.Size.Y/2-pt.Y)<.2)
    end
    for k=-6,6 do
        joins(bridge,rb.Vector3.new(k,1.2,-116),station.Deck)
        joins(link,rb.Vector3.new(-link.Size.X/2,1.2,k),station.Deck)
        joins(link,rb.Vector3.new(link.Size.X/2,1.2,k),nextDeck)
    end
    local p=sim.loot.new()
    p.uid=i
    local key="Outer_"..(16+i)
    assert(sim.loot.open(p,{},key,"Outer",0,function(a) return a end))
    assert(p.search.label:find(id) and p.search.items[1].value==math.round(sim.gear.spec[i][2]*.55))
end
print("PASS: 8 private gyms, 8 relay chests, 8 spokes and 8 links with continuous deck seams")

for level=0,10 do
    local xp=rules.thresholds[level+1]
    local lv,speed,cap=rules.fitness(xp)
    assert(lv==level and cap==100+10*level and speed==25+1.5*level and speed<=2.5*rules.walkSpeed)
    if level>0 then assert(rules.fitness(xp-1)==level-1) end
end
local a,b=sim:join(1),sim:join(2)
sim.ports.Treadmill_A.Train.Triggered.dispatch(a)
assert(not a.root.Anchored)
run(b,"A")
assert(not b.root.Anchored)
run(a,"A")
assert(a.root.Anchored and a.OnTreadmill and a.state.circuit.started==0)
sim:step(15)
assert(a.state.circuit.xp==15 and a.SprintSpeed==26.5)
sim:step(19.4)
run(a,"A")
assert(not a.root.Anchored and a.state.circuit.xp==19)
run(a,"A")
sim:step(88)
assert(a.state.circuit.xp==49 and not a.root.Anchored)
run(a,"A")
a.root.Position=zero
sim:step(91)
assert(not a.root.Anchored and a.state.circuit.xp==49)
run(a,"A")
a.Character.Humanoid.Died.dispatch()
assert(not a.root.Anchored and not a.OnTreadmill)
sim:spawn(a)
sim:leave(a)
a=sim:join(1)
assert(a.state.circuit.xp==49 and a.SprintSpeed==28)
print("PASS: ownership, distance, stop, session limit, death, respawn, saved fitness and 10 levels")

sim.ports.Relay_01.ScanRelay.Triggered.dispatch(a)
assert(#a.state.circuit.route==0)
scan(a,1)
scan(a,1)
scan(a,2)
assert(#a.state.circuit.route==1 and #b.state.circuit.route==0)
sim:step(101)
scan(a,2)
assert(#a.state.circuit.route==2 and a.state.cash==0)
home(a,"A")
assert(a.state.cash==0)
sim:step(133)
home(a,"E")
assert(a.state.cash==0)
home(a,"A")
home(a,"A")
assert(a.state.cash==360 and a.state.circuit.xp==109 and a.state.circuit.stamps==3)
sim:leave(a)
a=sim:join(1)
scan(a,3)
assert(a.state.cash==360 and #a.state.circuit.route==0 and a.state.circuit.stamps==3)
sim:step(433)
scan(a,2)
sim:step(445)
scan(a,1)
sim:step(493)
home(a,"A")
assert(a.state.cash==720 and a.state.circuit.xp==139)
scan(b,1)
b.Character.Humanoid.Died.dispatch()
sim:spawn(b)
assert(#b.state.circuit.route==0)
assert(sim:open(a,"Outer_17").key=="Outer_17" and sim:open(b,"Outer_17").key=="Outer_17")
sim:step(503)
sim:take(a)
sim:take(b)
assert(#a.state.bag==1 and #b.state.bag==1 and a.state.cells==1 and b.state.cells==1)
print("PASS: unique scans, timing, own locker, replay, cooldown across rejoin, one-off stamps and private loot")

sim.data["p.3"]={version=1,fitness=822,stamps=511}
local c=sim:join(3)
assert(c.state.circuit.stamps==255)
run(c,"C")
sim:step(507)
assert(c.state.circuit.xp==825 and c.SprintSpeed==40 and not c.root.Anchored)
run(c,"C")
assert(not c.root.Anchored)
print("PASS: cap releases runner, ignores further sessions and clamps invalid stored progress")

sim.data["p.4"]={version=1,bag={{name="Full",w=6,h=5,x=1,y=1,value=100,icon=1,grade=1}}}
local full=sim:join(4)
scan(full,8)
sim:step(527)
scan(full,7)
sim:step(570)
home(full,full.state.unit)
assert(full.state.cash==360 and full.state.circuit.xp==60 and #full.state.bag==1)
assert(full.state.bag[1].name=="Full" and full.state.bag[1].value==100)
print("PASS: no free slot or chest pickup needed for delivery, existing inventory value preserved")
