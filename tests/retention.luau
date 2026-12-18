-- Exercise the shipped modules. Simulated clients, server clock and storage.
local server=require("./server")
local function atHome(s,p)
    local store=s.stores[p.state.unit]
    p.root.Position=store.Position
    store.Locker.Triggered.dispatch(p)
    assert(p.state.event=="locker")
end
local function act(s,p,op,arg,seq)
    s:step(s.time+.1)
    return s:request(p,op,arg,seq)
end
local function job(id) return {id=id,day=0} end
local function collect(s,p,key)
    assert(s:open(p,key).event=="search")
    s:step(s.time+20)
    assert(s:take(p).event=="moved")
    s:request(p,"close")
end
local function startJob(s,p)
    atHome(s,p)
    assert(act(s,p,"acceptJob",job(2)).jobs.id==2)
    collect(s,p,"Outer_03")
    assert(p.state.jobs.source=="bag")
    atHome(s,p)
end

do
    local s=server(false)
    local p=s:join(11)
    local paid=0
    for id,def in ipairs(s.gear.jobs) do
        atHome(s,p)
        local cmd=job(id)
        cmd.reward=1e9
        assert(act(s,p,"acceptJob",cmd).event=="jobAccepted")
        assert(p.state.jobs.position==s.lids[def.chest].Position)
        local roll=1
        for _,entry in s.gear.drops[def.chest] or {} do
            if entry.row[5]==def.icon then break end
            roll+=entry.weight
        end
        s.roll=roll
        collect(s,p,def.chest)
        assert(p.state.jobs.source=="bag",def.item)
        assert(p.state.bag[1].value+def.bonus==def.reward)
        atHome(s,p)
        local src="bag"
        if id==1 then
            assert(act(s,p,"move",{src="bag",dst="safe",i=1,quick=true}).jobs.source=="safe")
            src="safe"
        elseif id==2 then
            assert(act(s,p,"all").jobs.source=="vault")
            src="vault"
        end
        local seq=p.state.seq
        assert(act(s,p,"lock",{src=src,i=1}).jobs.locked)
        assert(act(s,p,"finishJob",cmd).cash==paid)
        act(s,p,"lock",{src=src,i=1})
        assert(act(s,p,"finishJob",cmd,seq).cash==paid)
        local done=act(s,p,"finishJob",cmd)
        paid+=def.reward
        assert(done.cash==paid and #done[src]==0 and done.jobs.count==id and done.event=="jobDone")
        assert(act(s,p,"finishJob",cmd).event=="notice" and p.state.cash==paid)
    end
    s:leave(p)
    p=s:join(11)
    assert(p.state.jobs.count==8 and p.state.cash==paid)
    atHome(s,p)
    assert(act(s,p,"acceptJob",job(2)).event=="notice")
    s:step(86400)
    assert(p.state.jobs.count==0 and act(s,p,"acceptJob",job(2)).event=="notice")
    assert(act(s,p,"acceptJob",{day=1,id=2}).event=="jobAccepted")
    print("PASS: all 8 jobs, buyer totals, lock, safe, vault, stale/replayed requests, rejoin, UTC reset")
end

do
    local s=server(true)
    local p=s:join(1)
    collect(s,p,"Outer_03")
    assert(act(s,p,"acceptJob",job(2)).event=="notice")
    atHome(s,p)
    for _,bad in {0,-1,1.2,"2",99} do assert(act(s,p,"acceptJob",job(bad)).event=="notice") end
    act(s,p,"acceptJob",job(2))
    assert(act(s,p,"finishJob",job(2)).cash==0)
    collect(s,p,"Outer_04") -- same item, wrong chest
    assert(not p.state.jobs.source)
    atHome(s,p)
    assert(act(s,p,"finishJob",job(2)).cash==0 and #p.state.bag==2)
    s:step(300)
    collect(s,p,"Outer_03")
    p.root.Position=s.stores.E.Position
    assert(act(s,p,"finishJob",job(2)).cash==0)
    s:step(86400)
    atHome(s,p)
    act(s,p,"acceptJob",{id=2,day=1})
    assert(not p.state.jobs.source and act(s,p,"finishJob",{id=2,day=1}).cash==0)
    assert(not next(s.data))
    print("PASS: no credit for old stock, wrong chest, wrong counter, invalid IDs or expired pickup")
end

for _,lostAck in {false,true} do
    local s=server(false)
    local p=s:join(13)
    startJob(s,p)
    local reward=s.gear.jobs[2].reward
    s.onWarn=function() end
    local failures=0
    local function fail()
        failures+=1
        error("simulated loss")
    end
    if lostAck then s.afterWrite=fail else s.beforeUpdate=fail end
    s:step(21)
    s.spawnTask(function() s:request(p,"finishJob",job(2)) end)
    s:step(21.1)
    s:request(p,"sell",{src="bag",i=1})
    assert(p.state.cash==0 and #p.state.bag==1)
    if lostAck then
        s.afterWrite=nil
        s:leave(p)
        s:step(23) s:step(24)
        assert(failures==1 and not s.data["p.13"].lock)
    else
        s:step(23) s:step(25)
        assert(failures==3 and p.state.cash==0 and #p.state.bag==1 and p.state.jobs.source)
        s.beforeUpdate=nil
        assert(act(s,p,"finishJob",job(2)).cash==reward)
        s:leave(p)
    end
    p=s:join(13)
    assert(p.state.cash==reward and p.state.jobs.count==1 and #p.state.bag==0)
end
print("PASS: failed hand-in, concurrent sell, retry, missing write reply, exit and reload pay once")

local function charge(s,p)
    collect(s,p,"Outer_03")
    collect(s,p,"Outer_05")
    s:step(1800)
    collect(s,p,"Core_01")
    assert(p.state.core and p.state.evac.energy==0)
    atHome(s,p)
    s:step(1821)
    assert(s:request(p,"all").evac.energy==1)
    assert(act(s,p,"all").evac.energy==1)
    return 1821
end
local function board(s,p)
    p.root.Position=s.gate.Position
    s.gate.prompt.Triggered.dispatch(p)
end
do
    local s=server(false)
    local p=s:join(1)
    local q=s:join(2)
    startJob(s,q)
    local t=charge(s,p)
    assert(q.state.evac.phase=="alert" and q.state.evac.closes==t+120)
    board(s,q)
    assert(not q.root.Anchored)
    s:step(t+15)
    assert(q.state.evac.phase=="gather")
    s:step(t+75)
    assert(q.state.evac.phase=="charge" and not s.gate.prompt.Enabled)
    s:step(t+90)
    assert(s.gate.prompt.Enabled)
    s.gate.prompt.Triggered.dispatch(p)
    assert(not p.root.Anchored)
    board(s,q)
    board(s,q)
    assert(q.root.Anchored and q.state.evac.aboard and p.state.evac.count==1)
    local rev=q.state.seq
    assert(act(s,q,"discard",1).seq==rev and #q.state.bag==1)
    assert(not s:open(q,"Outer_04").key)
    local team={q,p}
    board(s,p)
    for i=3,8 do
        local late=s:join(i)
        assert(late.state.evac.phase=="board" and late.state.evac.closes==t+120)
        board(s,late)
        table.insert(team,late)
    end
    assert(q.state.evac.count==8 and not s.gate.prompt.Enabled)
    s:step(t+120)
    assert(q.state.evac.energy==0 and p.state.evac.phase=="flight")
    s:step(t+123)
    assert(q.root.Position.Y>16)
    s:step(t+126)
    for _,passenger in team do
        assert(not passenger.root.Anchored and passenger.state.flights==1 and passenger.state.evac.phase=="idle")
        assert((passenger.root.Position-passenger.RespawnLocation.CFrame.Position).Magnitude==4)
    end
    assert(q.state.cash==0 and q.state.jobs.source=="bag" and #q.state.vault==0)
    s:leave(q)
    q=s:join(2)
    assert(q.state.flights==1 and q.state.jobs.source=="bag" and q.state.evac.energy==0)
    print("PASS: delivered core only, 5 phases, late joins, duplicates, 8 seats, own spawns, no auto-sale or deposit")
end
do
    local s=server(true)
    local p=s:join(1)
    local t=charge(s,p)
    assert(act(s,p,"hour").evac.phase=="alert")
    local q=s:join(2)
    s:step(t+91)
    board(s,p) board(s,q)
    q.Character.Humanoid.Health=0
    q.Character.Humanoid.Died.dispatch()
    s:leave(p)
    s:step(t+93)
    assert(not q.root.Anchored and q.state.evac.count==0)
    s:spawn(q)
    s.time=t+120 -- prompt arrives before the regular tick
    board(s,q)
    assert(not q.root.Anchored and q.state.evac.energy==1 and q.state.evac.phase=="idle")
    atHome(s,q)
    assert(act(s,q,"recall").event=="notice")
    s:step(t+180)
    q.root.Position=s.gate.Position
    assert(s:request(q,"recall").event=="notice")
    atHome(s,q)
    assert(act(s,q,"recall").evac.phase=="alert" and q.state.evac.energy==1)
    print("PASS: jump clock isolated, death and exit release seats, exact cutoff, empty flight, recall cooldown and distance")
end

do
    local s=server(true)
    local p=s:join(1)
    local t=charge(s,p)
    s:step(t+92)
    board(s,p)
    assert(p.root.Anchored)
    s.gate.Parent=nil
    s:step(t+93)
    assert(p.state.evac.phase=="idle" and p.state.evac.energy==1 and not p.root.Anchored)
    assert(p.state.flights==0 and p.state.delivered==1)
    print("PASS: interrupted boarding releases passengers without spending energy")
end

do
    local s=server(false)
    local p=s:join(1)
    atHome(s,p)
    act(s,p,"acceptJob",job(1))
    s:open(p,"Outer_01")
    assert(not p.state.jobs.waiting)
    s:step(20)
    assert(p.state.jobs.waiting)
    s:step(300)
    assert(not p.state.jobs.waiting)
    local loot=s.loot
    local donor,other=loot.new(),loot.new()
    donor.bag={{icon=49,name="Băng cuộn",jobDay=0,jobId=1,value=100,w=1,h=1,x=1,y=1}}
    other.jobId,other.jobDay=1,0
    other.jobsDone={}
    assert(loot.pickup(other,loot.jostle(donor,0)))
    assert(not s.contracts.view(other,0,s.lids).source)
    for i,title in {[0]="Tân binh",[1]="Người vận chuyển",[5]="Người giữ lõi",[15]="Hoa tiêu"} do
        assert(s.gear.pilot(i)==title)
    end
    print("PASS: full scan before wait hint, chest renewal, loot loses job stamp on drop, delivery titles")
end
