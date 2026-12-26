-- #53. Mock store only. Buy through the normal merchant endpoint.
local sim=require("./server")(false)
sim.data["p.1"]={version=1,cash=26500}
sim.data["p.2"]={version=1,cash=1799,fitness=825}
local a,b=sim:join(1),sim:join(2)
local function buy(p,op,arg,seq)
    sim:step(sim.time+.2)
    return sim:request(p,op,arg or 0,seq)
end
local function counter(p)
    local desk=sim.markets[p.state.unit].CounterUpgrade
    p.root.Position=desk.CFrame:PointToWorldSpace(require("@lune/roblox").Vector3.new(0,1,3))
    desk.TradeUpgrade.Triggered.dispatch(p)
end
local u=assert(a.state.upgrades,"missing progression")
assert(u.pack.slots==30 and u.pack.nextSlots==36 and u.pack.cost==6500 and u.pack.missing==0)
assert(u.training.nextXP==15 and u.training.nextSpeed==26.5 and u.training.nextStamina==110)
assert(u.weapons[4].owned and u.weapons[4].cost==0 and u.weapons[3].missing==33500)
assert(b.state.upgrades.training.maxed and b.state.upgrades.base.missing==1)
assert(buy(a,"pack").cash==26500)
counter(b)
assert(buy(b,"base").cash==1799 and b.state.baseLv==1)
counter(a)
local seq=a.state.seq
local s=buy(a,"pack",0,seq)
assert(s.cash==20000 and s.packLv==2 and s.upgrades.pack.slots==36)
assert(buy(a,"pack",0,seq).cash==20000 and a.state.packLv==2)
assert(buy(a,"pack").cash==0 and a.state.packLv==3)
assert(buy(a,"pack").cash==0 and a.state.upgrades.pack.missing==55000)
assert(b.state.cash==1799 and b.state.packLv==1)
print("PASS wrong counter, short by one, exact funds, replay and two profiles")
sim.data["p.3"]={version=1,cash=6300,packLv=4}
local c=sim:join(3)
counter(c)
assert(c.state.upgrades.pack.maxed and not c.state.upgrades.pack.cost)
assert(buy(c,"base").cash==4500 and c.state.upgrades.base.slots==90)
assert(buy(c,"weapon",1).cash==0 and c.state.upgrades.weapons[1].owned)
for _,id in {1,4,1,3} do assert(buy(c,"weapon",id).cash==0) end
assert(c.state.weapon==1 and #c.state.bag==0 and #c.state.vault==0)
print("PASS max level, vault upgrade, weapon re-equip, no duplicate charge")
