-- GP-05. Run against the actual guidance module, simulated profiles and clock.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local src=fs.readFile("src/client/FlightHUD.luau")
if table.find(require("@lune/process").args,"--packaged") then
    assert(require("./gameplayPlace").StarterPlayer.StarterPlayerScripts.FlightHUD.Source==src)
end
local hud=require("@lune/luau").load(src,{environment=table.clone(rb)})()
local sim=require("./server")(false)
local a,b=sim:join(1),sim:join(2)
local chests={}
for _,key in {"Outer_01","Outer_02","Inner_01","Core_01"} do
    table.insert(chests,{key=key,kind=key:match("^%a+"),lid={Parent=true},baseCF=sim.lids[key].CFrame})
end
local origin=chests[1].baseCF.Position
local pin={chest="Outer_02"}
local function route(s,target)
    return hud.route(s,{},chests,origin,target,hud.nearest(s,{},chests,origin))
end
local function choose(p,kind)
    sim:step(sim.time+.5)
    return sim:request(p,"chooseContract",{kind=kind,generation=p.state.contract.generation})
end
assert(a.state.tripComplete==false,"first trip status missing")
local first=choose(a,"grade2")
for n=0,2 do
    local snap=table.clone(first)
    snap.cells=n
    local pinned,near=route(snap,pin)
    assert(not pinned and near.kind==(if n==2 then "Inner" else "Outer"))
    snap.active=true
    local _,active=route(snap,pin)
    assert(active.kind==(if n==2 then "Core" else "Outer"))
end
for i=1,12 do
    local snap=table.clone(first)
    snap.unit=string.char(64+i)
    snap.core=true
    snap.tripComplete=true
    local target,near=route(snap,pin)
    assert(not target and not near)
end
a.root.Position=sim.stores.A.Position
sim:step(1)
assert(not sim:request(a,"all",0).tripComplete)
sim:open(a,"Outer_01")
sim:step(25)
assert(#sim:take(a).bag==1)
sim:request(a,"close")
a.root.Position=sim.stores.A.Position
sim:step(26)
local done=sim:request(a,"all",0)
assert(done.tripComplete and not b.state.tripComplete)
local cash,seq=done.cash,done.seq
local pinned,near=route(done,pin)
assert(pinned==pin and not near)
local _,unpin,label=route(done)
assert(unpin.kind=="Outer" and label=="Tìm hạng 2+")
assert(done.cash==cash and done.seq==seq and pin.chest=="Outer_02")
print("PASS first-trip priorities, A-L carriers, deposit, independent players, pin/unpin")

local stale=table.clone(done)
stale.contract={kind="open",selected=true}
assert(select(3,route(stale))=="Khám phá")
stale.contract={kind="unknown",selected=true,progress=0,goal=1}
local _,explore,title=route(stale)
assert(explore.kind=="Outer" and title=="Khám phá")
stale.chests={Outer_01={depleted=true},Outer_02={depleted=false}}
stale.claimed={Outer_02=true}
local invalid,none,why=route(stale,pin)
assert(not invalid and not none and why=="Khám phá")
stale.claimed={}
stale.chests.Outer_01.depleted=false
assert(select(2,route(stale)).key=="Outer_01")
sim:step(300)
local fresh=sim:request(a,"sync")
assert(not fresh.chests.Outer_01.opened)
sim:open(a,"Outer_02")
sim:step(325)
assert(sim:request(a,"lootAll",{key=a.state.key,slot=a.state.slot}).cash==cash+900)
local _,_,fallback=route(a.state)
assert(fallback=="Khám phá")
sim:request(a,"close")
local safe=choose(a,"open")
local _,nextBox,reason=route(safe)
assert(nextBox.key=="Outer_01" and reason=="Mở rương")
sim:open(a,"Outer_01")
assert(a.state.chests.Outer_01.opened and a.state.contract.progress==1)
assert(not sim:request(b,"sync").chests.Outer_01.opened)
assert(select(2,route(a.state))==nil,"both chests already opened")
sim:step(600)
local _,renew=route(sim:request(a,"sync"))
assert(renew.key=="Outer_01")
print("PASS invalid and finished contracts, unavailable targets, per-player opens and renewal")

local item={name="Test",w=1,h=1,x=1,y=1,value=100,grade=1,icon=1}
sim.data["p.3"]={version=1,bag={item}}
local c=sim:join(3)
local desk=sim.markets[c.state.unit].CounterSell
c.root.Position=desk.CFrame:PointToWorldSpace(rb.Vector3.new(0,1,4))
desk.TradeSell.Triggered.dispatch(c)
assert(sim:request(c,"sell",{src="bag",i=1}).tripComplete)
local supply=choose(c,"supply")
local _,goal,message=route(supply)
assert(not goal and message=="Tìm kiện tiếp tế")
sim:step(720)
local _,wander,waitLabel=route(sim:request(c,"sync"))
assert(wander.kind=="Outer" and waitLabel=="Chờ kiện")
print("PASS sale, public supply opportunity, expiry and fallback")
