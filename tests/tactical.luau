-- Exercise the actual packaged server with all 12 docks occupied.
local server=require("./server")
local sim=server(false)
local Loot,cfg=sim.loot,sim.gear
local players={}
for id=1,12 do players[id]=sim:join(id) end
local function first(lo) return lo end
for district=1,16 do
    local picks=0
    local pod=Loot.supplyDrop(2,function(lo)
        picks+=1
        return if picks==1 then district else lo
    end)
    assert(pod.drop.area==cfg.areas[district])
    local radius=math.sqrt(pod.x^2+pod.z^2)
    assert(math.abs(radius-(district>8 and 433 or 188))<.01)
    for _,it in pod.drop.items do assert(it.grade>=3 and it.grade<=5 and it.cond==100 and it.value==it.baseValue) end
end
assert(cfg.consumables["Ống tăng lực"].icon==26 and cfg.consumables["Lõi giáp tạm"].icon==27)
for i=18,27 do
    assert(cfg.pix[i])
    for j=i+1,27 do assert(cfg.pix[i]~=cfg.pix[j]) end
end
sim:step(600)
assert(#sim.drops==1 and sim.drops[1].Orbital)
local pack=sim.drops[1]
local stale={}
for i,actor in players do
    local view=sim:pickup(actor,pack)
    assert(view.event=="search" and view.found==0 and #view.loot==0 and #view.shapes==3)
    stale[i]=view.seq
end
local actor=players[1]
assert(#sim:take(actor).bag==0 and actor.state.event=="notice")
local part=players[12]
sim:request(part,"close")
sim:step(605.16) -- deterministic low-roll first item is gold: 0.55 + 4.6 s
assert(#actor.state.loot==1 and #actor.state.shapes==2)
for _,rect in actor.state.shapes do
    for key in rect do assert(key=="x" or key=="y" or key=="w" or key=="h" or key=="order") end
end
local reopened=sim:pickup(part,pack)
assert(#reopened.loot==0 and #reopened.shapes==3)
stale[12]=reopened.seq
assert(#sim:take(players[1]).bag==1)
for i=2,12 do
    local user=players[i]
    local s=user.state
    assert(#s.loot==0 and #s.shapes==2 and s.seq~=stale[i])
    local moved=sim:request(user,"move",{src="loot",dst="bag",i=1,quick=true,key=s.key,slot=s.slot},stale[i])
    assert(moved.event=="notice" and #moved.bag==0)
end
sim:step(616)
assert(#sim:take(players[12]).bag==1)
assert(#sim:take(players[7]).bag==1 and not pack.Parent)
local total=0
for _,user in players do
    assert(not user.state.key and user.state.cells==0 and not user.state.core)
    total+=#user.state.bag
end
assert(total==3)
sim:step(1200)
local waiting=players[4]
local nextPack=sim.drops[2]
assert(sim:pickup(waiting,nextPack).key)
sim.time=1320
assert(not sim:take(waiting).key and #waiting.state.bag==0)
print("PASS: 16 sites, 12 simultaneous viewers, 11 stale selections, 3 unique claims and exact cutoff")

-- Reopening, moving, and depositing the same item cannot generate money again.
local p=Loot.new()
assert(Loot.open(p,{},"Outer_01","Outer",0,first))
local box=p.search
assert(Loot.manage(p,"move",{src="loot",dst="bag",i=1,quick=true,key=box.key,slot=box.slot},false,p.seq,20))
Loot.close(p)
local expected=math.floor(p.bag[1].value*.05)
assert(expected>0)
for i=1,6 do
    assert(Loot.manage(p,"all",0,true,p.seq,20))
    assert(p.cash==expected and p.streak==1)
    assert(Loot.manage(p,"move",{src="vault",i=1,dst="bag",x=1,y=1},true,p.seq,20))
end
local d=Loot.new()
d.contract={kind="open",goal=3,title="Test",progress=0,reward=700}
assert(Loot.contractProgress(d,"open",3,first) and d.cash==700)
assert(not Loot.contractProgress(d,"open",1,first) and d.cash==700)
print("PASS: one bonus in six deposits and single contract payout")

local live=server(false)
local function consumable(idx)
    local name=cfg.consumableSlots[idx]
    return {name=name,icon=cfg.consumables[name].icon,x=idx,y=1,w=1,h=1,grade=2,cond=100,value=50}
end
live.data["p.30"]={version=1,fitness=825,bag={consumable(1),consumable(2),consumable(3)}}
local actor=live:join(30)
local function use(t,slot)
    live:step(t)
    return live:request(actor,"use",{slot=slot})
end
assert(use(0,1).event=="notice" and #actor.state.bag==3)
actor.Character.Humanoid.Health=20
assert(#use(1,1).bag==2 and actor.Character.Humanoid.Health==60)
assert(use(1.8,2).event=="notice" and #actor.state.bag==2)
assert(#use(3,2).bag==1 and actor.effect.kind=="stamina" and actor.effect.duration==6)
assert(use(5,3).shield==30 and #actor.state.bag==0)
live:step(25)
assert(actor.state.shield==0)
print("PASS: full HP guard, heal 40, cooldown, stamina boost 6s and shield expiry")
