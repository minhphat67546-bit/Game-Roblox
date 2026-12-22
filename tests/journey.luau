-- GP-02/03: drive the shipped server through prompts, remotes and lifecycle events.
local server=require("./server")
do
    local sim=server(false)
    local a,b=sim:join(301),sim:join(302)
    local key="Gallery_"..a.state.unit
    local other="Gallery_"..b.state.unit
    assert(key~=other and sim.gallery[key]==0 and sim.gallery[other]==0)
    sim:open(a,"Outer_01")
    sim:step(25)
    assert(sim:take(a).cells==1 and sim:take(a).cells==1)
    assert(sim.gallery[key]==1 and sim.gallery[other]==0 and not next(b.state.discovered))
    sim:request(a,"close")
    sim:step(301)
    sim:open(a,"Outer_01")
    sim:step(325)
    assert(sim:take(a).cells==2 and sim.gallery[key]==1)
    sim:leave(a)
    assert(sim.gallery[key]==nil)
    local replacement=sim:join(303)
    assert("Gallery_"..replacement.state.unit==key and sim.gallery[key]==0)
    print("PASS: same chest after renewal, private discoveries, gallery cleanup and new owner")
end
local v=require("@lune/roblox").Vector3.new
local function item(name,w,h,x,y,value)
    return {name=name,w=w,h=h,x=x,y=y,value=value or 200,icon=1,grade=1}
end
local function full()
    return {item("A",6,5,1,1),item("B",6,5,1,6)}
end
local function close(sim,p)
    assert(not sim:request(p,"close").key)
end
local function charge(sim,players)
    for n,key in {"Outer_01","Outer_02"} do
        sim:step(n*30)
        for _,p in players do
            assert(p.state.cells==n-1)
            assert(sim:open(p,"Inner_01").event=="notice")
            assert(sim:open(p,key).event=="search")
        end
        sim:step(n*30+20)
        for _,p in players do
            assert(p.state.found==3 and p.state.cells==n-1)
            close(sim,p)
            assert(p.state.cells==n-1 and sim:open(p,key).found==3)
            assert(sim:take(p).cells==n and p.state.event=="moved")
            close(sim,p)
        end
    end
end

local sim=server(false)
local a,b=sim:join(1),sim:join(2)
assert(a.state.unit=="A" and b.state.unit=="E" and #a.state.bag==0 and a.state.persist)
charge(sim,{a,b})
sim:step(81)
assert(sim:open(a,"Outer_02").found==3)
assert(sim:take(a).cells==2 and #a.state.bag==3)
close(sim,a)
assert(sim:open(a,"Inner_01").event=="search" and sim.field.inCore(a.root.Position))
sim:step(105)
assert(sim:take(a).cells==2 and #a.state.bag==4)
close(sim,a)
sim:step(1799.99)
assert(sim:open(a,"Core_01").event=="notice" and not a.state.active)
sim:step(1800)
for _,p in {a,b} do assert(sim:open(p,"Core_01").event=="search") end
sim:step(1830)
assert(sim:take(a).core and #a.state.bag==5)
assert(not sim:take(b).core and #b.state.bag==2 and not b.state.key)
close(sim,a)
local function locker(player,unit)
    local store=sim.stores[unit]
    player.root.Position=store.Position
    store.Locker.Triggered.dispatch(player)
end
sim:step(1850)
locker(a,"E")
assert(not a.state.home and sim:request(a,"all",0).event=="notice")
assert(a.state.core and a.state.delivered==0 and #a.state.bag==5)
sim:step(1860)
locker(a,"A")
assert(a.state.home and a.state.event=="locker")
local seq=a.state.seq
a.root.Position+=v(13.1,0,0) -- leave after opening the locker, before the remote
assert(sim:request(a,"all",0,seq).event=="notice" and not a.state.home)
assert(a.state.core and #a.state.bag==5 and a.state.seq==seq)
sim:step(1861)
locker(a,"A")
local done=sim:request(a,"all",0,seq)
assert(done.delivered==1 and not done.core and #done.vault==5 and #done.bag==0)
sim:step(1862)
assert(sim:request(a,"all",0,seq).event=="notice")
sim:step(1863)
assert(sim:request(a,"all",0).delivered==1 and #a.state.vault==5)
sim:leave(a)
local again=sim:join(1)
assert(again.state.delivered==1 and not again.state.core and again.state.cells==0 and #again.state.vault==5)
print("PASS: GP-02 first trip, private outer chests, shared core, own counter, distance, replay and saved delivery")

local blocked=server(false)
blocked.data["p.3"]={version=1,bag={item("Full",6,5,1,1)}}
local stuck=blocked:join(3)
blocked:open(stuck,"Outer_03")
blocked:step(25)
assert(blocked:take(stuck).event=="notice" and stuck.state.cells==0 and #stuck.state.loot==3)
close(blocked,stuck)
blocked:step(1800)
local one=blocked:join(4)
for _,p in {stuck,one} do
    assert(blocked:open(p,"Core_01").event=="notice" and p.state.active and blocked.field.inCore(p.root.Position))
end
blocked:open(one,"Outer_02")
blocked:step(1820)
assert(blocked:take(one).cells==1)
close(blocked,one)
assert(blocked:open(one,"Core_01").event=="notice")
print("PASS: GP-02 full bag, zero and one cell inside PvP during an active window")

local function start()
    local s=server(false)
    local rare=item("Protected",1,1,1,1,50000)
    rare.risk=true
    local loose=item("Loose",1,1,2,1,500)
    loose.risk=true
    local locked=item("Locked",1,1,3,1)
    locked.locked=true
    s.data["p.10"]={version=1,bag={rare,loose,locked},safe={item("Safe",1,1,1,1)},vault=full(),
        cash=3210,weapon=1,owned={["1"]=true},delivered=7,discovered={LC79=true}}
    local p=s:join(10)
    charge(s,{p})
    s:step(1801)
    assert(s:open(p,"Core_01").event=="search")
    s:step(1830)
    assert(s:take(p).core and #p.state.bag==6 and p.state.discovered.LC73)
    close(s,p)
    return s,p
end
local fullSim,owner=start()
fullSim:step(1850)
owner.root.Position=fullSim.stores.A.Position
local before=owner.state.bag
local stored=fullSim:request(owner,"all",0)
assert(not stored.core and stored.delivered==8 and #stored.vault==2 and #stored.bag==6)
for i,it in before do
    local kept=stored.bag[i]
    assert(it.name==kept.name and it.x==kept.x and it.y==kept.y and it.locked==kept.locked)
end
print("PASS: GP-02 delivery counts with full vault and preserves unsent items")

local function die(ch)
    ch.Humanoid.Health=0
    ch.Humanoid.Died.dispatch()
end
for _,order in {"death","character","exit"} do
    local s,p=start()
    local ch=p.Character
    if order=="death" then
        die(ch)
        p.CharacterRemoving.dispatch(ch)
        s:spawn(p)
        assert(not p.state.core and p.state.cells==2 and #p.state.bag==4)
        die(ch) -- stale callback for the previous life
        s:leave(p)
    elseif order=="character" then
        p.CharacterRemoving.dispatch(ch)
        s:leave(p)
        die(ch)
    else
        s:leave(p)
        p.CharacterRemoving.dispatch(ch)
        die(ch)
    end
    assert(#s.drops==2 and s.drops[1].Orbital and s.drops[2].Parent)
    local pack=s.drops[2]
    -- Only the 1x1 fits. The core and one item go to the first player,
    -- the other item to the second, even with both callbacks in one tick.
    s.data["p.20"]={version=1,bag={item("Top",6,4,1,1),item("Bottom",5,1,1,5)}}
    local first,second=s:join(20),s:join(30)
    local claim=s:pickup(first,pack)
    assert(claim.core and #claim.bag==3 and claim.bag[3].name=="Loose" and pack.Parent)
    local rest=s:pickup(second,pack)
    assert(not rest.core and #rest.bag==1 and rest.bag[1].icon==73 and not pack.Parent)
    assert(#s:pickup(first,pack).bag==3 and #s:pickup(second,pack).bag==1)
    local restored=s:join(10).state
    assert(not restored.core and restored.cells==0 and restored.delivered==7 and #restored.bag==4)
    assert(restored.weapon==1 and restored.owned["1"] and restored.cash==3210+700)
    assert(restored.discovered.LC73 and restored.discovered.LC79 and restored.discovered.LC48 and restored.discovered.LC52)
    assert(#restored.safe==1 and restored.safe[1].name=="Safe" and #restored.vault==2)
    assert(restored.vault[1].name=="A" and restored.vault[2].name=="B" and not restored.autoPack)
    local byName={}
    for _,it in restored.bag do byName[it.name]=it end
    assert(byName.Protected and byName.Locked.locked and not byName.Loose)
    assert(byName["Bình oxy y tế"] and byName["Lọ sát khuẩn"])
    assert(not s.data["p.10"].core and not s.data["p.10"].cells)
end
print("PASS: GP-03 death, removal or exit first, respawn, one pack, split pickup, profile and Index reload")

for _,elapsed in {119.999,120,120.001} do
    local s,p=start()
    p.root.Position=s.stores.A.Position
    die(p.Character)
    assert(#p.state.bag==6 and not p.state.core and #s.drops==2)
    local visitor=s:join(11)
    local pack=s.drops[2]
    s.time+=elapsed -- trigger before the cleanup coroutine gets its next tick
    assert(s:pickup(visitor,pack).core==(elapsed<120))
    s:step(s.time)
    assert(not pack.Parent and #visitor.state.bag==0)
end
print("PASS: GP-03 outside death drops only the core, strict 120-second cutoff and cleanup")

-- GP-01 under server prompts: carry last window's core to the next window.
local race=server(false)
local donor,carrier,rival=race:join(41),race:join(42),race:join(43)
charge(race,{donor,carrier,rival})
race:step(1801)
race:open(donor,"Core_01")
race:step(1830)
assert(race:take(donor).core)
close(race,donor)
race:step(3601)
race:open(carrier,"Core_01")
race:open(rival,"Core_01")
die(donor.Character)
assert(#race.drops==5) -- one orbital, three supplies and one player drop
local received=race:pickup(carrier,race.drops[5])
assert(received.core and received.key=="Core_01" and #received.bag==3)
race:leave(donor)
local rejoined=race:join(41)
assert(#rejoined.state.bag==2 and not rejoined.state.core)
race:step(3630)
local denied=race:take(carrier)
assert(denied.event=="notice" and denied.msg:find("giao pin") and #denied.loot==3 and #denied.bag==3)
assert(race:take(rival).core and #rival.state.loot==2)
print("PASS: GP-01 carried core across two windows, real server prompt, notice, rival and donor reload")

-- P0 02: exactly two players. The previous carrier respawns and wins the
-- next window after the other player picked up the loose core mid-scan.
local duo=server(true)
local former,searcher=duo:join(51),duo:join(52)
charge(duo,{former,searcher})
duo:step(1800)
duo:open(former,"Core_01")
duo:step(1825)
assert(duo:take(former).core)
close(duo,former)
duo:step(3600)
assert(duo:open(searcher,"Core_01").found==0)
die(former.Character)
local loose=duo.drops[5]
assert(duo:pickup(searcher,loose).core and not loose.Parent)
duo:spawn(former)
assert(duo:open(former,"Core_01").event=="search")
duo:step(3630)
local pending=searcher.state
for i,quick in {false,true} do
    duo:step(3630+i)
    local result=duo:request(searcher,"move",{src="loot",dst="bag",i=1,x=1,y=4,
        turn=true,quick=quick,key=pending.key,slot=pending.slot})
    assert(result.event=="notice" and result.msg:find("giao pin") and result.seq==pending.seq)
    assert(#result.loot==3 and #result.bag==#pending.bag and result.core)
end
for i=1,3 do
    duo:step(3640+i)
    local result=duo:take(former)
    assert(result.core and #result.loot==3-i and #result.bag==2+i)
end
for _,p in {former,searcher} do
    close(duo,p)
    p.root.Position=duo.stores[p.state.unit].Position
    duo:step(duo.time+1)
    local revision=p.state.seq
    assert(duo:request(p,"all",0).delivered==1 and not p.state.core)
    duo:step(duo.time+1)
    assert(duo:request(p,"all",0,revision).event=="notice" and p.state.delivered==1)
    duo:step(duo.time+1)
    assert(duo:request(p,"all",0).delivered==1)
end
print("PASS: two-player respawn race, manual and quick rejection, rival empties chest, two unique deliveries")

-- P0 03: one 1x1 opening on the second page. Skip a larger item and
-- store only the one that fits without changing the other's location.
local partial=server(false)
local small=item("Small",1,1,3,1)
small.locked=true
partial.data["p.60"]={version=1,bag={item("Big",2,2,1,1),small},
    vault={item("Page1",6,5,1,1),item("Page2",6,4,1,6),item("Row",5,1,1,10)}}
local client=partial:join(60)
client.root.Position=partial.stores.A.Position
local sent=partial:request(client,"all",0)
assert(#sent.vault==4 and sent.vault[4].locked and sent.vault[4].x==6 and sent.vault[4].y==10)
assert(#sent.bag==1 and sent.bag[1].name=="Big" and sent.bag[1].x==1 and sent.bag[1].y==1)
print("PASS: partial vault keeps oversized item in place and stores the locked item on page two")

-- A snapshot itself must invalidate the old array index, even before the
-- normal LootServer viewer broadcast. A failed quick take consumes nothing.
do
    local Loot=sim.loot
    local world={}
    local a,b=Loot.new(),Loot.new()
    a.uid,b.uid=601,602
    local low=function(lo) return lo end
    assert(Loot.open(a,world,"Outer_01","Outer",1,low))
    assert(Loot.open(b,world,"Outer_01","Outer",1,low))
    local sa,sb=Loot.view(a,world,25),Loot.view(b,world,25)
    local command={src="loot",dst="bag",i=1,quick=true,key=sa.key,slot=sa.slot}
    local first,second=world.Outer_01.items[1],world.Outer_01.items[2]
    assert(Loot.manage(a,"move",command,false,sa.seq,25))
    local updated=Loot.view(b,world,25)
    assert(updated.seq==sb.seq+1 and #updated.loot==#sb.loot-1,
        string.format("shared snapshot seq %d -> %d, loot %d -> %d",sb.seq,updated.seq,#sb.loot,#updated.loot))
    assert(Loot.view(b,world,25).seq==updated.seq,"same revision must not consume a second seq")
    assert(not Loot.manage(b,"move",command,false,sb.seq,25))
    assert(#b.bag==0 and b.cells==0 and world.Outer_01.items[1]==second)
    assert(Loot.manage(b,"move",command,false,updated.seq,25))
    assert(a.bag[1]==first and b.bag[1]==second and a.cells==1 and b.cells==1)
    print("PASS: refreshed shared snapshot rejects stale tile, conserves distinct items and fragments")
end

-- CharacterRemoving may fire while Roblox still reports Health > 0 and the
-- root at a home locker. Reject both the old-life remote and its replay
-- after respawn, even when no pin or risky item was dropped.
do
    local s=server(false)
    s.data["p.61"]={version=1,bag={item("Keep",1,1,1,1)}}
    local p=s:join(61)
    p.root.Position=s.stores.A.Position
    local old=p.state.seq
    p.CharacterRemoving.dispatch(p.Character)
    assert(p.state.seq>old and not p.state.home)
    s:step(1)
    assert(#s:request(p,"all",0,p.state.seq).bag==1 and #p.state.vault==0)
    s:spawn(p)
    p.root.Position=s.stores.A.Position
    s:step(2)
    assert(#s:request(p,"all",0,old).bag==1 and #p.state.vault==0)
    s:step(3)
    assert(#s:request(p,"all",0).vault==1 and #p.state.bag==0)
    print("PASS: healthy retiring avatar and stale pre-respawn deposit cannot mutate inventory")
end

-- A new carrier picks up a loose pin and immediately loses the root before
-- any heartbeat. The server remembers the acquisition position; one new
-- pack owns the pin, and repeated removal/exit callbacks cannot duplicate it.
do
    local s,donor=start()
    die(donor.Character)
    local loose=s.drops[2]
    local carrier,observer=s:join(71),s:join(72)
    assert(s:pickup(carrier,loose).core)
    local position=carrier.root.Position
    local old=carrier.Character
    old.HumanoidRootPart=nil
    carrier.CharacterRemoving.dispatch(old)
    assert(#s.drops==3 and not carrier.state.core)
    local pack=s.drops[3]
    assert(pack.Parent and (pack.Position-position).Magnitude<=2)
    carrier.CharacterRemoving.dispatch(old)
    s:leave(carrier)
    assert(#s.drops==3)
    assert(s:pickup(observer,pack).core and not pack.Parent)
    local rejoined=s:join(71)
    assert(not rejoined.state.core and not s:pickup(rejoined,pack).core)
    observer.root.Position=s.stores[observer.state.unit].Position
    s:step(s.time+1)
    assert(s:request(observer,"all",0).delivered==1 and not observer.state.core)
    s:step(s.time+1)
    assert(s:request(observer,"all",0).delivered==1)
    print("PASS: pickup then missing root/removal/exit transfers exactly one pin at its last interaction location")
end

-- A15: three clients select the same tile. Reopening a chest in the same
-- generation and reconnecting with the same user ID must not revive requests.
do
    local s=server(false)
    local a,b,c=s:join(801),s:join(802),s:join(803)
    for _,p in {a,b,c} do assert(s:open(p,"Outer_01").event=="search") end
    s:step(25)
    local staleB,staleC=b.state.seq,c.state.seq
    local slot=a.state.slot
    local cmd={src="loot",dst="bag",key="Outer_01",slot=slot,i=1,quick=true}
    assert(#a.state.loot==3 and #b.state.loot==3 and #c.state.loot==3)
    close(s,b)
    assert(s:open(b,"Outer_01").slot==slot and b.state.seq>staleB)
    assert(s:request(b,"move",cmd,staleB).event=="notice" and #b.state.bag==0)
    assert(s:take(a).cells==1 and a.state.bag[1].order==1)
    assert(s:request(c,"move",cmd,staleC).event=="notice" and c.state.cells==0)
    assert(#b.state.loot==2 and #c.state.loot==2 and c.state.loot[1].order==2)
    local latest=c.state.seq
    s:leave(c)
    local replacement=s:join(803)
    s:request(c,"move",cmd,latest)
    assert(#replacement.state.bag==0 and replacement.state.cells==0)
    assert(#s:open(replacement,"Outer_01").shapes==2)
    s:step(50)
    assert(s:take(b).bag[1].order==2 and #replacement.state.loot==1)
    assert(s:take(replacement).bag[1].order==3)
    for _,p in {a,b,replacement} do
        assert(p.state.cells==1 and #p.state.bag==1 and not p.state.key)
        assert(p.state.chests.Outer_01.depleted)
    end
    print("PASS A15: close/reopen, contested tile, disconnect, old endpoint rejected, orders 1/2/3 conserved")
end
