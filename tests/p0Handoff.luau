-- #24 / #38. Run from repo root with lune run tests/p0Handoff.luau.
-- server(false) exercises persistence using tests/server's in-memory UpdateAsync.
local server=require("./server")
local v=require("@lune/roblox").Vector3.new

local function quick(state)
    return {src="loot",dst="bag",i=1,quick=true,key=state.key,slot=state.slot}
end

-- A delayed command can be submitted with the latest UI sequence but an old slot.
do
    local s=server(false)
    local a,b=s:join(1),s:join(2)
    s:open(a,"Outer_02")
    s:open(b,"Outer_02")
    s:step(25)
    local old=quick(b.state)
    assert(s:take(a).cells==1 and s:take(b).cells==1)
    s:step(26)
    assert(#s:take(a).bag==2 and not b.state.key)
    local reset=b.state.chests.Outer_02.resetAt
    assert(reset==176)
    s:step(reset)
    assert(s:open(b,old.key).slot~=old.slot)
    s:step(reset+25)
    local seq=b.state.seq
    local denied=s:request(b,"move",old,seq)
    assert(denied.event=="notice" and #denied.bag==1 and denied.cells==1,"old Outer slot accepted")
    assert(denied.seq==seq and #denied.loot==3)
    s:step(reset+26)
    assert(#s:take(b).bag==2 and b.state.cells==2 and #b.state.loot==2)
    print("PASS Outer: stale generation rejected with current seq, fresh selection succeeds")
end

local function item(name,x,y,w,h)
    return {name=name,value=200,icon=1,grade=1,x=x,y=y,w=w or 1,h=h or 1}
end

-- Death and exit occur in the same tick. The recipient has no space in either container.
for _,elapsed in {119.999,120} do
    local s=server(false)
    local a=s:join(1)
    s.data["p.2"]={version=1,delivered=4,bag={item("Bag",1,1,6,5)},
        vault={item("First",1,1,6,5),item("Second",1,6,6,5)}}
    local b=s:join(2)
    for n,key in {"Outer_01","Outer_02"} do
        s:open(a,key)
        s:step(n*25)
        assert(s:take(a).cells==n)
        s:request(a,"close")
    end
    s:step(1800)
    assert(s:open(a,"Core_01").event=="search")
    s:step(1830)
    assert(s:take(a).core)
    s:request(a,"close")
    a.root.Position=s.stores.A.Position
    local ch=a.Character
    ch.Humanoid.Health=0
    ch.Humanoid.Died.dispatch()
    s:leave(a)
    a.CharacterRemoving.dispatch(ch)
    assert(#s.drops==2 and s.drops[1].Orbital)
    local pack=s.drops[2]
    s.time+=elapsed -- before the cleanup tick
    local got=s:pickup(b,pack)
    assert(got.core==(elapsed<120) and #got.bag==1,"wrong pin cutoff")
    s:step(s.time)
    assert(not pack.Parent and not s:join(1).state.core)
    local seq=b.state.seq
    local home=s.stores[b.state.unit]
    for _,pos in {s.stores.A.Position,home.Position+v(13.1,0,0)} do
        b.root.Position=pos
        s:step(s.time+.2)
        local denied=s:request(b,"all",0,seq)
        assert(denied.event=="notice" and denied.delivered==4 and denied.core==got.core and denied.seq==seq)
    end
    b.root.Position=home.Position+v(13,0,0)
    s:step(s.time+.2)
    local done=s:request(b,"all",0,seq)
    local expected=if elapsed<120 then 5 else 4
    assert(done.home and not done.core and done.delivered==expected,"delivery at 13 studs")
    s:step(s.time+.2)
    local replay=s:request(b,"all",0,seq)
    assert(replay.event=="notice" and replay.delivered==expected and replay.cash==done.cash)
    s:leave(b)
    local reloaded=s:join(2).state
    assert(reloaded.delivered==expected and not reloaded.core and reloaded.cash==done.cash)
    assert(#reloaded.bag==1 and #reloaded.vault==2 and reloaded.bag[1].name=="Bag")
    print("PASS pin: death+exit, full bag/vault, own locker, replay and reload",elapsed,expected)
end

do
    local s=server(false)
    local a=s:join(1)
    s:step(3600)
    local pack=s.drops[#s.drops]
    assert(pack.Weather and s:pickup(a,pack).event=="search")
    s:step(3880)
    local b=s:join(2)
    assert(s:pickup(b,pack).key==a.state.key)
    s:step(3898)
    local stale=b.state
    assert(#stale.loot==2 and #s:take(a).bag==1)
    assert(#s:request(b,"move",quick(stale),stale.seq).bag==0 and #b.state.loot==1)
    s.time=3900
    local expired=s:take(b)
    assert(not expired.key and #expired.bag==0 and #a.state.bag==1,"late supply transfer")
    s:step(3901)
    assert(not pack.Parent and not a.state.key and not b.state.key)
    print("PASS supply: late join, contested first item, second denied at exact cutoff")
end

do
    local s=server(false)
    local max=s.gear.weapons[1][4]
    local locked=item("Dây đồng",2,1)
    locked.locked,locked.cond=true,73
    s.data["p.1"]={version=1,cash=5000,weapon=1,owned={["1"]=true},durability={["1"]=max-1},
        discovered={LC79=true},bag={item("Sale",1,1),locked,item("Dây đồng",3,1)}}
    local a=s:join(1)
    local function visit(side)
        local desk=s.markets.A["Counter"..side]
        a.root.Position=desk.CFrame:PointToWorldSpace(v(0,1,4))
        desk["Trade"..side].Triggered.dispatch(a)
    end
    visit("Sell")
    assert(s:request(a,"sell",{src="bag",i=1}).cash==5200)
    s:step(1)
    visit("Upgrade")
    local plan=s.gear.repairPlan(1,max-1,a.state.bag,a.state.vault)
    assert(plan.mats==1)
    local repaired=s:request(a,"repair",1)
    assert(repaired.durability["1"]==max and repaired.cash==5200-plan.cash)
    local attempts=0
    s.onWarn=function(msg) assert(msg:find("offline",1,true)) end
    s.beforeUpdate=function(key)
        assert(key=="p.1")
        attempts+=1
        if attempts==1 then error("offline") end
    end
    s:leave(a)
    assert(attempts==1)
    s:step(3)
    assert(attempts==2 and not s.data["p.1"].lock)
    local state=s:join(1).state
    assert(state.cash==repaired.cash and state.durability["1"]==max and state.discovered.LC79)
    assert(#state.bag==1 and state.bag[1].locked and state.bag[1].cond==73)
    print("PASS persistence: sale, repair, failed exit write, retry, locked condition and Index")
end
