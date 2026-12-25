-- GP-02. Drive the server endpoint and separately check object identity in Loot.
local server=require("./server")
local s=server(false)
local L=s.loot
local function command(state)
    return {key=state.key,slot=state.slot}
end
local function batch(p,t,cmd,seq)
    return L.manage(p,"lootAll",cmd or command(p.search),false,seq or p.seq,t)
end
local function pair(kind)
    local world,a,b={},L.new(),L.new()
    local key=kind.."_01"
    for uid,p in {a,b} do
        p.uid=uid
        p.cells=if kind=="Outer" then 0 else 2
        assert(L.open(p,world,key,kind,1800,function(lo) return lo end))
    end
    return a,b,a.search
end
local function conserve(before,...)
    local seen={}
    for _,arr in {...} do
        for _,it in arr do
            assert(not seen[it] and table.find(before,it),"duplicate or foreign item")
            seen[it]=true
        end
    end
    for _,it in before do assert(seen[it],"lost item") end
end

do
    local a,b,box=pair("Outer")
    local before=table.clone(box.items)
    local first=before[1]
    local price,cond=first.value,first.cond
    local cmd=command(box)
    cmd.count,cmd.i,cmd.value,cmd.dst,cmd.found=999,3,0,"safe",999
    assert(not batch(a,1800,cmd) and a.seq==1 and #a.bag==0)
    local t=1800+box.ends[1]+.01
    local seq=a.seq
    assert(batch(a,t,cmd),"expected the first revealed item")
    assert(#a.bag==1 and a.bag[1]==first and first.value==price and first.cond==cond)
    assert(#a.safe==0 and a.cells==1 and #box.items==#before-1)
    assert(not batch(a,1825,cmd,seq) and not batch(b,1825),"stale seq or revision")
    assert(not batch(a,1825,{key=box.key,slot=box.slot-1}))
    assert(not batch(a,1825,{key="Outer_02",slot=box.slot}))
    assert(batch(a,1825) and a.cells==1 and #box.items==0)
    assert(not batch(a,1825) and box.resetAt==1975)
    conserve(before,a.bag,b.bag,box.items)
    print("PASS partial scan, forged fields, revision, generation, replay, one cell")
end

for _,kind in {"Inner","Core"} do
    local a,b,box=pair(kind)
    local before=table.clone(box.items)
    if kind=="Core" then
        a.core=true
        assert(not batch(a,1825) and not box.owner and #a.bag==0)
        a.core=false
    end
    assert(batch(a,1825) and box.owner==a.uid and a.core==(kind=="Core"))
    assert(not batch(b,1825) and not b.core and #b.bag==0)
    assert(#box.items==0 and not batch(a,1825))
    conserve(before,a.bag,b.bag,box.items)
    print("PASS private owner and pin",kind)
end

for _,auto in {false,true} do
    local a,b,box=pair("Outer")
    local before=table.clone(box.items)
    local safe={x=1,y=1,w=1,h=1,locked=true}
    a.safe={safe}
    a.autoPack=auto
    -- Fill all 30 cells with legal footprints. Free one and skip the larger item.
    for n=0,29 do
        table.insert(a.bag,{x=n%6+1,y=math.floor(n/6)+1,w=1,h=1,locked=true})
    end
    local locked=table.clone(a.bag)
    local seq=a.seq
    local ok,msg=batch(a,1825)
    assert(not ok and msg:find("0") and a.seq==seq and not box.revision and a.cells==0)
    table.remove(a.bag)
    table.remove(locked)
    box.items[1].w,box.items[1].h=2,2
    box.items[2].w,box.items[2].h=1,1
    local moved,summary=batch(a,1825)
    assert(moved and summary:find("1") and summary:find("2"))
    assert(a.bag[30]==before[2] and box.items[1]==before[1] and box.items[2]==before[3])
    assert(#a.safe==1 and a.safe[1]==safe and #a.vault==0)
    for _,it in locked do assert(it.locked and table.find(a.bag,it)) end
    conserve(before,{a.bag[30]},box.items,b.bag)
    print("PASS full and partial fit, locked bag and safe, autoPack",auto)
end

do
    local a,b=s:join(1),s:join(2)
    s:open(a,"Outer_01")
    s:open(b,"Outer_01")
    s:step(25)
    local cmd=command(a.state)
    local old=b.state.seq
    assert(#s:take(a).bag==1)
    assert(#s:request(b,"lootAll",cmd,old).bag==0)
    s:step(26)
    assert(#s:take(a).bag==2)
    s:step(27)
    local seq=b.state.seq
    local drag={src="loot",dst="bag",i=1,x=5,y=4,key=cmd.key,slot=cmd.slot}
    local stale=a.state.seq
    local got=s:request(b,"lootAll",cmd,seq)
    assert(#got.bag==1 and got.cells==1 and not got.key and not a.state.key)
    assert(got.event=="moved" and a.state.event=="end" and got.chests.Outer_01.depleted)
    s:request(a,"move",drag,stale)
    s:request(b,"lootAll",cmd,seq)
    s:step(28)
    s:request(b,"lootAll",cmd,seq)
    assert(#a.state.bag==2 and #b.state.bag==1)
    local seen={}
    for _,p in {a,b} do
        for _,it in p.state.bag do assert(not seen[it.order]) seen[it.order]=true end
    end
    assert(seen[1] and seen[2] and seen[3])
    print("PASS contested last order, quick/drag race and spam")
end

for _,mode in {"range","reopen","death","renew"} do
    local sim=server(false)
    local p=sim:join(3)
    sim:open(p,"Outer_02")
    sim:step(25)
    local cmd,seq=command(p.state),p.state.seq
    if mode=="range" then p.root.Position=sim.stores.A.Position
    elseif mode=="death" then
        p.Character.Humanoid.Health=0
        p.Character.Humanoid.Died.dispatch()
    elseif mode=="renew" then
        sim:step(300)
        sim:open(p,cmd.key)
        sim:step(325)
        seq=p.state.seq
    else
        sim:request(p,"close")
        sim:open(p,cmd.key)
    end
    local result=sim:request(p,"lootAll",cmd,seq)
    assert(#result.bag==0 and result.cells==0,mode)
end
print("PASS range, close/reopen, death and actual 300s renewal")

do
    local sim=server(false)
    local a,b=sim:join(1),sim:join(2)
    sim:step(3600)
    local pack=sim.drops[1]
    sim:pickup(a,pack)
    sim:pickup(b,pack)
    sim:step(3625)
    local cmd=command(a.state)
    local result=sim:request(a,"lootAll",cmd)
    assert(#result.bag==2 and not pack.Parent and not b.state.key and result.cells==0)
    assert(#sim:request(b,"lootAll",cmd).bag==0)
    print("PASS shared supply cleanup")
end

-- A malformed request cannot select another compartment or expose a hidden item.
do
    local sim=server(false)
    local a,b=sim:join(1),sim:join(2)
    sim:step(1800)
    sim:open(a,"Outer_01")
    sim:open(b,"Outer_01")
    local cmd=command(a.state)
    local seq=a.state.seq
    for _,bad in {false,99,{}, {key=cmd.key,slot="6"}} do
        local state=sim:request(a,"lootAll",bad)
        assert(state.seq==seq and #state.bag==0 and state.event=="notice")
        sim:step(sim.time+.1)
    end
    local hidden=sim:request(a,"lootAll",cmd)
    assert(hidden.seq==seq and #hidden.loot==0 and #hidden.shapes==1)
    assert(not hidden.shapes[1].name and not hidden.shapes[1].value and not hidden.shapes[1].icon)
    assert(not hidden.msg:find(sim.gear.red[1],1,true))
    sim:step(1810)
    local winner=sim:request(a,"lootAll",cmd)
    assert(winner.bag[1].icon==79 and winner.discovered.LC79 and winner.cells==1)
    assert(not b.state.key and not b.state.redArea and not b.state.discovered.LC79)
    assert(#sim:request(b,"lootAll",cmd).bag==0)
    print("PASS malformed requests, hidden red item and exclusive LC79 discovery")
end
