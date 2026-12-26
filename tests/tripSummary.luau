-- #52. All profile writes use tests/server's in-memory store.
local server=require("./server")
local function item(name,x,y,w,h)
    return {name=name,x=x,y=y,w=w or 1,h=h or 1,value=173,cond=73,grade=1,icon=1}
end
local function home(s,p)
    local store=s.stores[p.state.unit]
    p.root.Position=store.Position
    store.Locker.Triggered.dispatch(p)
end
local function deposit(s,p,seq)
    s:step(s.time+.2)
    return s:request(p,"all",0,seq)
end
local s=server(false)
local a,b=s:join(1),s:join(2)
home(s,b)
local empty=assert(deposit(s,b).tripSummary,"missing trip receipt")
assert(empty.status=="empty" and empty.earned==0 and not a.state.tripSummary)
for i=1,3 do
    s:open(a,"Outer_0"..i)
    s:step(s.time+20)
    assert(s:take(a).cells==i)
    s:request(a,"close")
end
assert(a.state.cash==700)
s:step(1800)
s:open(a,"Core_01")
s:step(1825)
assert(s:take(a).core)
s:request(a,"close")
a.root.Position=s.stores.E.Position
assert(not deposit(s,a).tripSummary)
home(s,a)
local seq=a.state.seq
local done=deposit(s,a,seq)
local report=done.tripSummary
assert(report.id~=empty.id and report.status=="success" and #report.stored==4 and report.pins==1)
assert(report.streak==1 and report.contracts==2 and report.contractCoins==1600 and report.bonus==done.cash-1600)
assert(report.earned==done.cash and report.sales==0 and #done.vault==4)
for i,it in done.vault do assert(report.stored[i].name==it.name and report.stored[i].value==it.value) end
s:request(a,"close")
home(s,a)
for _,state in {a.state,deposit(s,a,seq),deposit(s,a)} do
    assert(state.tripSummary.id==report.id and state.tripSummary.revision==report.revision)
    assert(state.cash==done.cash and state.delivered==1 and #state.vault==4)
end
assert(b.state.tripSummary.id==empty.id)
s:leave(a)
assert(not s.data["p.1"].tripSummary and not s:join(1).state.tripSummary)
print("PASS own home, four stored, one pin, actual bonus/contract, replay and session isolation")

for _,full in {false,true} do
    local t=server(false)
    t.data["p.3"]={version=1,bag={item("big",1,1,2,2),item("small",3,1)},
        vault={item("top",1,1,6,5),item("middle",1,6,6,4),item("row",1,10,if full then 6 else 5,1)}}
    local p=t:join(3)
    home(t,p)
    local r=deposit(t,p).tripSummary
    assert(r.status==(if full then "full" else "partial"))
    assert(#r.stored==(if full then 0 else 1) and r.remaining==#p.state.bag and r.earned==0)
    assert(#p.state.vault+#p.state.bag==5 and deposit(t,p).tripSummary.revision==r.revision)
    local desk=t.markets.A.CounterSell
    p.root.Position=desk.CFrame:PointToWorldSpace(require("@lune/roblox").Vector3.new(0,1,4))
    desk.TradeSell.Triggered.dispatch(p)
    t:step(2)
    local old=p.state.seq
    local sale=t:request(p,"sellAll",{src="bag",below=2})
    assert(sale.tripSummary.id==r.id and sale.tripSummary.revision==r.revision+1)
    assert(sale.tripSummary.sales==173*r.remaining and sale.tripSummary.earned==sale.cash)
    assert(#sale.tripSummary.sold==r.remaining and sale.tripSummary.sold[1].cond==73)
    t:step(3)
    assert(t:request(p,"sellAll",{src="bag",below=2},old).cash==sale.cash)
end
print("PASS partial/full, actual sale proceeds, no estimate, stale sale")

local d=server(false)
d.data["p.4"]={version=1,bag={item("lost",1,1)}}
d.data["p.4"].bag[1].risk=true
local p=d:join(4)
p.root.Position=d.lids.Core_01.Position
local ch=p.Character
ch.Humanoid.Health=0
ch.Humanoid.Died.dispatch()
local loss=p.state.tripSummary
assert(loss.status=="loss" and #loss.lost==1 and loss.lost[1].name=="lost" and loss.earned==0)
p.CharacterRemoving.dispatch(ch)
d:spawn(p)
assert(p.state.tripSummary.id==loss.id and #d.drops==1)
d:open(p,"Outer_01")
d:step(20)
d:take(p)
d:request(p,"close")
home(d,p)
assert(deposit(d,p).tripSummary.id~=loss.id)
print("PASS death, repeated callback, respawn and next trip")

local kept=server(false)
kept.data["p.5"]={version=1,bag={item("kept",1,1)}}
local k=kept:join(5)
kept:open(k,"Outer_01")
k.Character.Humanoid.Health=0
k.Character.Humanoid.Died.dispatch()
assert(k.state.tripSummary.status=="empty" and #k.state.bag==1,"death outside Core is not a full vault")
