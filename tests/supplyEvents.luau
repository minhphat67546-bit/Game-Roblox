-- #55. Observe every state packet, including multiple sends in one tick.
local server=require("./server")
for _,start in {600,3600} do
    local sim=server(false)
    local notices={}
    function sim.onState(p,s)
        local e=s.supplyEvent
        if not e then return end
        assert(not e.items and not e.loot and not e.position)
        if e.notify then
            local key=p.UserId.."/"..e.id.."/"..e.phase
            assert(not notices[key],"duplicate "..key)
            notices[key]=true
        end
    end
    local a,b=sim:join(1),sim:join(2)
    sim:step(start-36)
    assert(not a.state.supplyEvent or a.state.supplyEvent.phase=="expired")
    sim:step(start-35)
    local warning=assert(a.state.supplyEvent,"missing supply warning")
    assert(warning.phase=="upcoming" and warning.startsAt==start and not warning.areas)
    assert(b.state.supplyEvent.id==warning.id and #sim.drops==0)
    sim:spawn(a)
    sim:request(a,"sync")
    sim:step(start)
    local e=a.state.supplyEvent
    local deadline=start+(if start==600 then 120 else 300)
    assert(e.id==warning.id and e.phase=="active" and e.endsAt==deadline)
    assert(#e.areas==#sim.drops and #e.areas==(if start==600 then 1 else 3))
    for _,box in sim.drops do assert(table.find(e.areas,box.District)) end
    sim:step(start+10)
    local c=sim:join(3)
    assert(c.state.supplyEvent.endsAt==deadline and b.state.supplyEvent.endsAt==deadline)
    local late=sim:request(c,"sync").supplyEvent
    assert(late.phase=="active" and late.endsAt==deadline and late.notify==false)
    sim.drops[1].prompt.Triggered.dispatch(a)
    assert(not a.state.key and a.state.cash==0)
    sim:spawn(b)
    sim:step(deadline)
    for _,p in {a,b,c} do
        local last=p.state.supplyEvent
        assert(last.phase=="expired" and not last.areas and last.endsAt==deadline)
        local prefix=p.UserId.."/"..e.id.."/"
        assert(notices[prefix.."active"] and notices[prefix.."expired"])
        assert(notices[prefix.."upcoming"]==(p~=c or nil))
    end
    print("PASS countdown, late join, respawn, range and expiry",start,deadline)
end
local sim=server(false)
local a,b=sim:join(1),sim:join(2)
sim:step(600)
sim:pickup(a,sim.drops[1])
sim:step(620)
assert(#sim:request(a,"lootAll",{key=a.state.key,slot=a.state.slot}).bag==3)
assert(b.state.supplyEvent.phase=="expired","stale guidance after final pickup")
sim:step(620.2)
assert(b.state.supplyEvent.phase=="expired" and not b.state.supplyEvent.areas)
assert(not b.state.supplyAvailable)
print("PASS depleted pod stops guidance before cleanup")
sim:step(3565)
assert(b.state.supplyEvent.phase=="upcoming")
sim:step(3600)
local first=sim.drops[2]
sim:pickup(b,first)
sim:pickup(a,first)
sim:step(3620)
function sim.onState(_,state)
    local event=state.supplyEvent
    assert(not table.find(event.areas,first.District),"viewer received depleted area")
end
sim:request(b,"lootAll",{key=b.state.key,slot=b.state.slot})
local rest=a.state.supplyEvent
assert(rest.phase=="active" and #rest.areas==2 and not table.find(rest.areas,first.District))
assert(not rest.notify and rest.endsAt==3900)
print("PASS partial weather wave removes only the exhausted area")

-- A RemoteEvent may arrive before the next scheduled cleanup tick.
for _,start in {600,3600} do
    local s=server(false)
    local x,y=s:join(1),s:join(2)
    s:step(start)
    local deadline=x.state.supplyEvent.endsAt
    local alerts={}
    function s.onState(p,state)
        local ev=state.supplyEvent
        if not ev then return end
        assert(ev.phase=="expired" and not ev.areas)
        if ev.notify then alerts[p]=(alerts[p] or 0)+1 end
    end
    s.time=deadline
    local event=s:request(x,"sync").supplyEvent
    assert(event.phase=="expired" and not event.areas,"sync leaked expired guidance")
    s:step(deadline+.1)
    assert(y.state.supplyEvent.phase=="expired" and not y.state.supplyEvent.areas)
    assert(not s:join(3).state.supplyEvent)
    assert(alerts[x]==1 and alerts[y]==1)
    print("PASS sync before cleanup, other viewer and post-expiry join",deadline)
end
