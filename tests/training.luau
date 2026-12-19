-- Replay actual packaged prompt handlers and server time, including persistent profiles.
local server=require("./server")
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local island=place.Workspace.LastCore
local map=island.Training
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
assert(a.root.Anchored and a.OnTreadmill and a.state.fitness.started==0)
sim:step(15)
assert(a.state.fitness.xp==15 and a.SprintSpeed==26.5)
sim:step(19.4)
run(a,"A")
assert(not a.root.Anchored and a.state.fitness.xp==19)
run(a,"A")
sim:step(88)
assert(a.state.fitness.xp==49 and not a.root.Anchored)
run(a,"A")
a.root.Position=zero
sim:step(91)
assert(not a.root.Anchored and a.state.fitness.xp==49)
run(a,"A")
a.Character.Humanoid.Died.dispatch()
assert(not a.root.Anchored and not a.OnTreadmill)
sim:spawn(a)
sim:leave(a)
a=sim:join(1)
assert(a.state.fitness.xp==49 and a.SprintSpeed==28)

assert(#map:GetChildren()==12)
local players={a,b}
for j=3,12 do table.insert(players,sim:join(j)) end
for _,pl in players do
    local unit=pl.state.unit
    local belt=map["Treadmill_"..unit].Belt
    local localPos=island["02_Outposts"]["Base_"..unit].Landing["Spawn_"..unit].CFrame:PointToObjectSpace(belt.CFrame.Position)
    assert((belt.CFrame.Position-pl.RespawnLocation.CFrame.Position).Magnitude<18)
    assert(math.abs(localPos.Y)<1 and belt.Train.MaxActivationDistance==7)
    run(pl,unit)
    assert(pl.OnTreadmill and pl.root.Anchored)
end
sim:step(121.5)
for _,pl in players do
    assert(not pl.OnTreadmill and not pl.root.Anchored)
    assert(pl.state.fitness.xp==(if pl==a then 79 else 30))
end
local last=players[12]
sim:leave(last)
sim.data["p.12"].fitness=822
last=sim:join(12)
run(last,last.state.unit)
sim:step(125)
assert(last.state.fitness.xp==825 and last.SprintSpeed==40 and not last.root.Anchored)
run(last,last.state.unit)
assert(not last.root.Anchored)
print("PASS: private treadmills A-L, ownership, 30s cap, release, saved XP, 10 levels and 40 speed limit")
local gear=sim.gear
assert(gear.weapons[1][2]==4500 and gear.weapons[2][2]==18000 and gear.weapons[3][2]==60000)
assert(gear.packFee[1]==6500 and gear.packFee[2]==20000 and gear.packFee[3]==55000)
assert(gear.outerRate==.27 and gear.remoteRate==.55)
local function minRoll(lo,hi) return lo end
local function fresh(key,kind)
    local p=sim.loot.new()
    p.cells=2
    assert(sim.loot.open(p,{},key,kind,0,minRoll))
    return p.search.items[1]
end
local entry=fresh("Outer_01","Outer")
assert(entry.baseValue==math.round(gear.byIcon[entry.icon].row[2]*.27))
print("PASS: shop prices, local and remote chest rates")
