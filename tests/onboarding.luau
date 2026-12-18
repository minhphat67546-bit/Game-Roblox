-- P1. Exercise the packaged client routing helper against the eight real
-- spawn/counter positions and the authoritative server's prompt handlers.
local server=require("./server")
local rb=require("@lune/roblox")
local place=rb.deserializePlace(require("@lune/fs").readFile("LastCore.rbxlx"))
local Flight=require("@lune/luau").load(place.StarterPlayer.StarterPlayerScripts.FlightHUD.Source,
    {environment=table.clone(rb)})()
local sim=server(false)
local candidates={}
for key,lid in sim.lids do
    lid.Parent=true
    table.insert(candidates,{key=key,kind=key:match("^(%a+)_"),lid=lid})
end
local players={}
for uid=1,8 do
    local p=sim:join(uid)
    local s=p.state
    assert(s.autoPack and not s.baseLit and s.counter==sim.stores[s.unit].Position)
    assert(sim.field.safeMargin(p.root.Position)>10 and sim.field.safeMargin(s.counter)>13)
    local first=Flight.nearest(s,{},candidates,p.root.Position)
    assert(first and first.kind=="Outer" and (first.lid.Position-p.root.Position).Magnitude<125)
    s.claimed[first.key]=true
    assert(Flight.nearest(s,{},candidates,p.root.Position).key~=first.key)
    p.first=first.key
    table.insert(players,p)
end
local function take(sim,p,found,seq)
    return sim:request(p,"takeAll",{key=p.state.key,slot=p.state.slot,found=found or p.state.found},seq)
end
for _,p in players do
    sim:open(p,p.first)
    assert(take(sim,p,999).event=="notice" and #p.state.bag==0)
end
sim:step(20)
for _,p in players do
    local prev=p.state
    local s=take(sim,p,1)
    assert(s.cells==1 and #s.bag==1 and #s.loot==2)
    local visited={}
    Flight.record(visited,prev,s)
    local second=Flight.nearest(s,visited,candidates,p.root.Position)
    assert(second and second.key~=p.first and second.kind=="Outer")
    p.second,p.prev=second.key,prev.seq
end
sim:step(21)
for _,p in players do
    assert(take(sim,p,3,p.prev).event=="notice" and #p.state.bag==1)
end
sim:step(22)
for _,p in players do
    local s=take(sim,p)
    assert(s.cells==1 and #s.bag==3 and #s.loot==0)
    sim:request(p,"close")
    sim:open(p,p.second)
end
sim:step(42)
for _,p in players do
    local s=take(sim,p,1)
    assert(s.cells==2 and s.msg=="Đủ 2 mảnh để mở rương phòng máy" and not s.baseLit)
    sim:request(p,"close")
    p.root.Position=s.counter
    sim.stores[s.unit].Locker.Triggered.dispatch(p)
    assert(p.state.home and p.state.event=="locker")
end
sim:step(43)
for _,p in players do
    local s=sim:request(p,"all",0)
    assert(s.baseLit and s.msg:find("bật đèn") and #s.vault==4 and #s.bag==0 and s.cash==0)
end
sim:step(44)
for _,p in players do
    assert(not sim:request(p,"all",0).msg:find("bật đèn"))
end
sim:step(45)
sim:request(players[1],"auto")
sim:leave(players[1])
local again=sim:join(1)
assert(again.state.baseLit and #again.state.vault==4 and not again.state.autoPack)
sim:open(again,"Outer_01")
sim:step(65)
assert(take(sim,again,1).cells==1)
sim:request(again,"close")
again.root.Position=again.state.counter
sim:step(66)
assert(not sim:request(again,"all",0).msg:find("bật đèn") and #again.state.vault==5)
print("PASS: A-H routes, retarget, scan cap, same-chest cell, stale revision, counter, lamp once, opt-out persisted")

local old=server(false)
old.data["p.1"]={version=1}
old.data["p.2"]={version=1,autoPack=false}
old.data["p.3"]={version=1,autoPack=true}
assert(not old:join(1).state.autoPack and not old:join(2).state.autoPack and old:join(3).state.autoPack)
local loot=old.loot
local function item(w,h,x,y,n)
    return {name="item"..n,icon=1,grade=1,value=40,w=w,h=h,x=x,y=y,order=n}
end
local p=loot.new()
p.uid=44
p.autoPack=true
p.bag={item(6,4,1,1,1),item(5,1,1,5,2)}
assert(loot.open(p,{},"Outer_01","Outer",0,function(lo)return lo end))
local b=p.search
b.items={item(2,2,1,1,1),item(1,1,3,1,2),item(1,1,4,1,3)}
b.ends={1,2,3}
local function batch(cmd,t)
    return loot.manage(p,"takeAll",cmd,false,p.seq,t)
end
local cmd={key=b.key,slot=0,found=3}
assert(not batch({key="Outer_02",slot=0,found=3},2))
assert(not batch({key=b.key,slot=1,found=3},2))
assert(not batch({key=b.key,slot=0,found=-1},2))
local ok,_,_,_,blocked=batch(cmd,2)
assert(ok and blocked and #p.bag==3 and p.bag[3].order==2 and p.cells==1)
assert(#b.items==2 and b.items[1].order==1 and b.items[2].order==3 and b.owner==44)
assert(not batch(cmd,3) and #p.bag==3 and p.cells==1)
assert(not batch(cmd,300))
print("PASS: legacy packing preferences, mixed shapes, hidden items, invalid key/slot/count, full bag and rollover")

do
    local reset=server(false)
    local u=reset:join(2)
    assert(reset:open(u,"Inner_01").msg:find("mỗi đợt"))
    reset:open(u,"Outer_01")
    reset:step(20)
    assert(reset:take(u).cells==1)
    reset:step(21)
    assert(reset:take(u).cells==1 and #u.state.bag==2)
    reset:request(u,"close")
    assert(reset:open(u,"Inner_01").msg:find("chờ rương cũ có đồ mới"))
    reset:step(300)
    assert(reset:open(u,"Outer_01").slot==1)
    reset:step(320)
    assert(reset:take(u).cells==2)
    reset:request(u,"close")
    assert(reset:open(u,"Inner_01").event=="search")
    print("PASS: one fragment per outer chest per window, same chest valid at 300 seconds")
end

do
    local q=loot.new()
    q.uid=81
    q.bag={item(6,4,1,1,1),item(4,1,1,5,2),item(2,1,5,5,3)}
    q.safe={item(1,2,1,1,4)}
    local keep=q.bag[3]
    keep.locked=true
    assert(loot.open(q,{},"Outer_01","Outer",0,function(lo)return lo end))
    local box=q.search
    local incoming=item(1,2,1,1,1)
    box.items={incoming,item(1,1,2,1,2),item(1,1,3,1,3)}
    box.ends={1,2,3}
    local request={src="loot",dst="bag",key=box.key,slot=box.slot,i=1,quick=true,order=1,protect=3}
    local revision=q.seq
    local function reject(changes,t)
        local attempt=table.clone(request)
        for k,v in changes do attempt[k]=v end
        assert(not loot.manage(q,"move",attempt,false,revision,t or 5))
        assert(q.seq==revision and q.cells==0 and not box.owner and box.items[1]==incoming)
        assert(q.bag[3]==keep and keep.x==5 and keep.y==5 and not keep.rotated and #q.safe==1)
    end
    reject({},.5) -- scan not complete
    reject({order=2})
    reject({protect=20})
    reject({protect=1}) -- shape too large for safe
    reject({protect=1.5})
    reject({quick=false})
    reject({slot=1})
    q.safe[1].w=2
    reject({}) -- full safe
    q.safe[1].w=1
    incoming.w=2
    reject({}) -- bag still too small after moving the selected item
    incoming.w=1
    assert(loot.manage(q,"move",request,false,revision,5))
    assert(q.seq==revision+1 and q.safe[2]==keep and keep.locked and keep.rotated and keep.x==2)
    assert(q.bag[3]==incoming and incoming.rotated and incoming.x==5 and incoming.y==5)
    assert(q.cells==1 and box.owner==81 and #box.items==2)
    assert(not loot.manage(q,"move",request,false,revision,6))
    assert(not loot.manage(q,"move",request,false,q.seq,300))
    assert(#q.safe==2 and #q.bag==3 and #box.items==2 and q.cells==1)
    print("PASS: atomic safe pickup, both rotations, lock, stale order, revision, expiry and failed fits")
end

do
    local run=server(false)
    local saved=item(2,2,5,4,9)
    saved.locked=true
    run.data["p.7"]={version=1,bag={item(6,3,1,1,7),item(4,2,1,4,8),saved}}
    local u=run:join(7)
    run:open(u,"Outer_02") -- 1x2 disinfectant fits the 2x2 area freed below
    run:step(20)
    local failed=take(run,u,1)
    assert(failed.bagBlocked and failed.blockedThrough==1 and #failed.safe==0 and failed.cells==0)
    local request={src="loot",dst="bag",key=failed.key,slot=failed.slot,i=1,order=1,quick=true,protect=3}
    run:step(21)
    local result=run:request(u,"move",request)
    assert(result.event=="moved" and result.cells==1 and #result.safe==1 and not result.bagBlocked)
    assert(result.safe[1].locked and result.safe[1].name==saved.name and #result.loot==2)
    run:step(22)
    assert(run:request(u,"move",request,failed.seq).event=="notice")
    run:leave(u)
    local again=run:join(7).state
    assert(#again.safe==1 and again.safe[1].locked and #again.bag==3 and again.bag[3].name==result.bag[3].name)
    print("PASS: blocked batch respects visible limit, explicit safe pickup persists on simulated rejoin")
end

local race=server(true)
local a,c=race:join(7),race:join(8)
for i=1,2 do
    for _,q in {a,c} do race:open(q,"Outer_0"..i) end
    race:step(i*20)
    for _,q in {a,c} do
        assert(take(race,q,1).cells==i)
        race:request(q,"close")
    end
end
race:step(1800)
for _,q in {a,c} do assert(race:open(q,"Core_01").event=="search") end
race:step(1820)
local seq=a.state.seq
assert(take(race,a).core and #a.state.bag==5)
assert(not take(race,c,3).core and #c.state.bag==2)
race:step(1821)
assert(take(race,a,3,seq).event=="notice" and #a.state.bag==5)
print("PASS: two simultaneous core contenders, single owner and duplicate batch rejection")

-- Both directions across a safe line, then one normal jostle outside it.
local ring=server(false)
ring.data["p.2"]={version=1,bag={item(1,1,1,1,1)}}
local hitter,target=ring:join(1),ring:join(2)
local function act(z1,z2,t)
    ring:step(t)
    hitter.root.Position=rb.Vector3.new(0,4,z1)
    target.root.Position=rb.Vector3.new(0,4,z2)
    hitter.root.CFrame=rb.CFrame.lookAt(hitter.root.Position,target.root.Position)
    ring:request(hitter,"act")
end
act(-288,-287,1)
act(-287,-288,2)
act(-326,-327,3)
assert(#ring.drops==0 and #target.state.bag==1)
act(-287,-286,4)
assert(#ring.drops==1 and #target.state.bag==0)
print("PASS: safe boundary, attacker inside, victim inside, at counter, and outside jostle")
