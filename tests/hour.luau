local server=require("./server")
local sim=server(true)
local player=sim:join(1)
assert(player.state.test and not player.state.disaster)
local items=sim.drops
sim:step(1)
local request=sim:request(player,"hour")
assert(request.disaster==1 and request.active and #items==3)
assert(items[1].Weather==1 and items[1].District=="Bệnh viện")
assert(#sim:pickup(player,items[1]).bag==2 and not items[1].Parent)
assert(#sim:pickup(player,items[1]).bag==2)
sim:step(2)
request=sim:request(player,"skip")
assert(not request.disaster and not request.active)
assert(#sim:pickup(player,items[2]).bag==2)
sim:step(3)
assert(not items[2].Parent and not items[3].Parent)
print("PASS: actual LootServer hour button, red window, 3 world packs, pickup, expiry and cleanup")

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
assert(not a.state.active and #live.drops==0)
live.time=3600
local hour=live:join(4)
assert(hour.state.disaster==1 and hour.state.active and hour.state.redArea=="Bệnh viện")
assert(not hour.state.key and not hour.state.redKey and not next(hour.state.claimed))
local seen={}
for _,pack in live.drops do
    assert(pack.Weather==1 and pack.Parent and not seen[pack.District])
    seen[pack.District]=true
end
assert(#live.drops==3)
live:step(3600.2)
assert(#live.drops==3 and live:open(hour,"Outer_01").total==1)
live:step(3610)
assert(live:take(hour).bag[1].icon==79 and not a.state.redArea)
-- Leave one 2x1 hole for the second supply item. The 2x2 stays behind.
live.data["p.5"]={version=1,bag={{x=1,y=1,w=6,h=4},{x=1,y=5,w=4,h=1}}}
live:step(3700)
local partial=live:join(5)
assert(partial.state.disaster==1 and partial.state.active and not partial.state.redArea)
local pack=live.drops[1]
assert(#live:pickup(partial,pack).bag==3 and pack.Parent)
assert(#live:pickup(partial,pack).bag==3 and pack.Parent)
live:step(3899.99)
assert(#live:pickup(b,live.drops[2]).bag==2)
live.time=3900
assert(#live:pickup(b,pack).bag==2)
live:step(3901)
assert(not pack.Parent and not live.drops[3].Parent and not b.state.disaster and not b.state.active)
live:step(7200)
assert(#live.drops==6 and b.state.disaster==1 and b.state.active and b.state.redArea)
assert(live:open(b,"Outer_01").total==1)
live:step(7208)
assert(live:take(b).bag[3].icon==79 and not b.state.redArea)
print("PASS: GP-05 hour join, three districts, partial supply, cutoff, cleanup and next hour")

-- All 16 outcomes publish the district while unclaimed. Only the player
-- inspecting the selected chest sees its key, shapes or revealed item.
local Loot,gear=live.loot,live.gear
assert(#gear.labels==16)
for i=1,16 do
    local world={}
    local area=Loot.redDrop(world,6,function(lo,hi) assert(lo==1 and hi==16) return i end)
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
print("PASS: GP-05 all 16 red chest locations and public district only")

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
