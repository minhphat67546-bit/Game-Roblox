-- Test the same packaged server prompts and saved profile paths as the rest of the game.
local server=require("./server")
local sim=server(false)
local a,b=sim:join(1),sim:join(2)
local function collect(p,n,rev)
    local s=p.state
    return sim:request(p,"takeAll",{key=s.key,slot=s.slot,found=n},rev)
end
local function close(p) sim:step(sim.time+.1) sim:request(p,"close") end
local function locker(p)
    local store=sim.stores[p.state.unit]
    p.root.Position=store.Position
    store.Locker.Triggered.dispatch(p)
end
assert(a.state.autoPack and not a.state.baseLit)
sim:open(a,"Outer_01")
assert(collect(a,50).event=="notice" and #a.state.bag==0)
sim:step(3)
local rev=a.state.seq
local state=collect(a,50,rev)
assert(state.cells==1 and state.firstZone==1 and #state.bag==1 and state.found==1)
sim:step(13)
assert(collect(a,3,rev).event=="notice" and #a.state.bag==1)
sim:step(14)
assert(#collect(a,2).bag==2 and #a.state.loot==1)
close(a)
sim:open(a,"Outer_02")
sim:step(30)
assert(sim:take(a).cells==1)
assert(sim:open(a,"Inner_01").event=="notice")
close(a)
sim:step(305)
sim:open(a,"Outer_01")
sim:step(315)
assert(sim:take(a).cells==1 and a.state.firstZone==1)
close(a)
sim:open(a,"Outer_03")
sim:step(335)
assert(collect(a,1).cells==2 and sim:open(a,"Inner_01").event=="search")
close(a)
locker(a)
sim:step(336)
assert(sim:request(a,"all",0).baseLit and #a.state.vault==5 and #a.state.bag==0)
sim:step(337)
assert(not sim:request(a,"auto",0).autoPack)
sim:leave(a)
a=sim:join(1)
assert(a.state.baseLit and not a.state.autoPack and a.state.cells==0 and not a.state.firstZone)
print("PASS: observed items only, replay, two districts including reset, first deposit and user preference")

-- Fill 29 slots so the big item fails and a later 1x1 can still be transferred.
sim.data["p.3"]={version=1,bag={{name="Wide",w=6,h=4,x=1,y=1,value=10,grade=1,icon=1},
    {name="Strip",w=5,h=1,x=1,y=5,value=20,grade=1,icon=1}}}
local c=sim:join(3)
sim:open(c,"Outer_01")
sim:step(355)
local partly=collect(c,3)
assert(partly.bagBlocked and #partly.bag==3 and #partly.loot==2 and partly.cells==1)
assert(partly.loot[1].order==1 and partly.loot[2].order==2)
close(c)
locker(c)
sim:step(356)
assert(not sim:request(c,"all",0).bagBlocked)
print("PASS: bulk pickup skips oversize items without moving or losing them")

local field=sim.field
for letter,store in sim.stores do
    assert(field.safeMargin(store.Position)>0)
    assert(field.safeMargin(sim.ports["Treadmill_"..letter].Position)>0)
end
local v=require("@lune/roblox").Vector3.new
local cf=require("@lune/roblox").CFrame
local function allowed(z,t)
    local origin=v(0,4,z)
    local other=v(0,4,t)
    return field.target({CFrame=cf.lookAt(origin,other),Position=origin},field.outside,
        {{root={Position=other}}},function() return true end)
end
assert(not allowed(284,287) and not allowed(287,284) and not allowed(310,313))
assert(allowed(280,283))
print("PASS: safe zones on A–H, both directions at the boundary and normal jostle outside")

local function scan(p,id)
    local part=sim.ports["Relay_0"..id]
    p.root.Position=part.Position
    part.ScanRelay.Triggered.dispatch(p)
    return part
end
scan(a,1)
sim:step(381)
local panel=scan(a,2)
assert(panel.PowerUntil==441 and a.state.circuit.installed)
panel.ScanRelay.Triggered.dispatch(b)
assert(b.state.circuit.repairs==0)
scan(b,2)
assert(not panel.PowerUntil and not a.state.circuit.installed)
for _,p in {a,b} do
    assert(p.state.circuit.repairs==1 and p.state.circuit.xp==10 and p.state.cash==0)
end
scan(a,2)
assert(a.state.circuit.repairs==1 and a.state.circuit.xp==10)
sim:step(405)
locker(a)
assert(a.state.cash==360 and a.state.circuit.xp==70)
sim:leave(b)
b=sim:join(2)
assert(b.state.circuit.repairs==1 and b.state.circuit.repairReady==681)
scan(c,4)
sim:step(433)
scan(c,5)
scan(b,5)
assert(c.state.circuit.installed and b.state.circuit.repairs==1)
scan(c,5)
assert(c.state.circuit.repairs==1 and c.state.circuit.xp==10)
print("PASS: solo and two-player activation, remote rejection, personal bonus, rejoin and cooldown")

local d=sim:join(4)
scan(d,1)
sim:step(458)
local terminal=scan(d,2)
sim:step(518)
assert(not terminal.PowerUntil and not d.state.circuit.installed and d.state.circuit.repairs==0)
locker(d)
assert(d.state.cash==360)
local e=sim:join(5)
scan(e,1)
sim:step(540)
scan(e,2)
e.Character.Humanoid.Died.dispatch()
assert(not terminal.PowerUntil)
sim:spawn(e)
scan(e,1)
sim:step(565)
scan(e,2)
sim:leave(e)
assert(not terminal.PowerUntil)
print("PASS: expiry preserves trip reward, cleanup after death and departure")
