-- #66. Isolated 60-minute Outer sessions. No production configuration writes.
-- lune run tests/pace.luau 8311 100 /tmp/sessions.csv --packaged
local args=require("@lune/process").args
local fs=require("@lune/fs")
local seed,runs=tonumber(args[1]),tonumber(args[2])
assert(seed and seed%1==0 and runs and runs>=1 and runs%1==0 and args[3]:match("%.csv$"))
local sim=require("./server")(false)
local L,G=sim.loot,sim.gear
local units={"A","E","C","G","B","F","D","H","I","K","J","L"}
local horizon=3600
local jitter=table.find(args,"--jitter")~=nil
local rows={"run,players,cohort,unit,arm,sword,bag,net30,net60,cash,trips,settled,wait,full,packed,deaths,losses,lost,choices,firstOpen,firstReturn,readySword,readyBag,zero"}
-- Same physical chest generation, profile contract draw and trip incident across arms.
local function stream(key)
    return function(low,high)
        math.randomseed(key)
        key=math.random(1,1000000000)
        return math.random(low,high)
    end
end
local routes={}
for _,unit in units do
    local route,pos={},sim.stores[unit].Position
    for _=1,4 do
        local best,dist=nil,math.huge
        for i=1,#G.labels do
            local k=string.format("Outer_%02d",i)
            local d=(sim.lids[k].Position-pos).Magnitude
            if not table.find(route,k) and d<dist then best,dist=k,d end
        end
        table.insert(route,best)
        pos=sim.lids[best].Position
    end
    routes[unit]=route
end

local function advance(r,kind,n)
    local before=r.p.cash
    local _,reward=L.contractProgress(r.p,kind,n,r.roll)
    assert(r.p.cash-before==(reward or 0))
    r.net+=reward or 0
    -- Bag budget reserves the sword price until the counter actually debits it.
    if not r.readySword and r.p.cash>=G.weapons[1][2] then r.readySword=r.t end
    local reserve=r.sword and 0 or G.weapons[1][2]
    if not r.readyBag and r.p.cash>=reserve+G.packFee[1] then r.readyBag=r.t end
end

local function counter(r,n)
    local p,t=r.p,r.t
    local before,lost,used=0,0,0
    for _,it in p.bag do
        before+=it.value
        used+=it.w*it.h
    end
    if used==6*L.rows(p,"bag") then r.packed+=1 end
    if stream(r.key+20000+r.trips)(1,100000)<=100000*(1-.9^(n-1)) then
        local drop=L.jostle(p,t)
        if drop then lost=drop.items[1].value r.losses+=1 end
    end
    r.lost+=lost
    local sold=0
    while #p.bag>0 do
        local seq,cash=p.seq,p.cash
        local cmd={src="bag",i=1}
        assert(L.manage(p,"sell",cmd,true,seq,t))
        local price=p.cash-cash
        assert(not L.manage(p,"sell",cmd,true,seq,t))
        sold+=price
        advance(r,"sell",price)
    end
    assert(sold+lost==before)
    r.net+=sold
    local function buy(op,id,price)
        if p.cash<price then return end
        local seq,cash=p.seq,p.cash
        assert(L.manage(p,op,id,true,seq,t))
        assert(not L.manage(p,op,id,true,seq,t) and p.cash==cash-price and p.cash>=0)
        return t
    end
    if not r.sword then r.sword=buy("weapon",1,G.weapons[1][2]) end
    if r.sword and not r.bag then r.bag=buy("pack",0,G.packFee[1]) end
    assert(p.cash==r.net-(r.sword and G.weapons[1][2] or 0)-(r.bag and G.packFee[1] or 0))
    r.trips+=1
    if r.settled==r.net then r.zero+=1 end
    r.settled=r.net
    r.firstReturn=r.firstReturn or t
    if r.blocked then r.full+=1 end
    r.blocked=false
end

local function travel(r)
    L.close(r.p)
    r.index+=1
    local key=not r.blocked and r.route[r.index]
    local dest=key and sim.lids[key].Position or r.home
    r.t+=(r.pos-dest).Magnitude/16+r.dwell
    r.pos=dest
    r.action=key and "open" or "return"
end

local function step(r,world,n,arm,base,gens)
    local p,t=r.p,r.t
    if r.action=="return" then
        counter(r,n)
        r.action="depart"
        return
    end
    if r.action=="depart" then
        -- Only wait if fewer than two of the four planned stops are available.
        local ready={}
        for i,key in r.route do ready[i]=L.chestState(world,key,t).resetAt or t end
        table.sort(ready)
        if ready[2]>t then
            r.wait+=math.min(horizon,ready[2])-t
            r.t=ready[2]
            return
        end
        local c=p.contract
        if arm=="B" and t<900 and not r.bag and r.choices<2 and c.progress==0
            and (c.kind=="use" or c.kind=="supply") then
            assert(L.chooseContract(p,{kind="grade2",generation=c.generation},p.seq))
            r.choices+=1
        end
        -- Sensitivity only. Departure jitter is handling time, not chest wait.
        if jitter and r.trips>0 then r.t+=stream(r.key+30000+r.trips)(0,4000)/1000 end
        r.index=0
        travel(r)
        return
    end
    local k=r.route[r.index]
    if r.action=="open" then
        local prior=world[k]
        local gen=(gens[k] or 0)+1
        local roll=stream(base+100000*tonumber(k:sub(-2))+gen)
        if not L.open(p,world,k,"Outer",t,roll) then travel(r) return end
        if world[k]~=prior then gens[k]=gen end
        r.firstOpen=r.firstOpen or t
        local slot=L.clock(t)
        if r.opened[k]~=slot then
            r.opened[k]=slot
            advance(r,"open",1)
        end
        r.action="claim"
        r.t+=p.search.ends[p.search.total]+.001
        return
    end
    local box=L.current(p,t)
    if box and #box.items>0 then
        if p.searchRevision~=(box.revision or 0) then L.view(p,world,t) end
        local count,seq=#box.items,p.seq
        local cmd={key=k,slot=box.slot}
        local ok,_,_,_,got=L.manage(p,"lootAll",cmd,false,seq,t)
        assert(got and #got+#box.items==count)
        r.blocked=#box.items>0
        if ok then
            assert(not L.manage(p,"lootAll",cmd,false,seq,t))
            assert(#got+#box.items==count)
            local high=0
            for _,it in got do if it.grade>=2 then high+=1 end end
            if high>0 then advance(r,"grade2",high) end
            -- A changes only the depleted mock chest, never the shared Loot module.
            if arm=="A" and n>=8 and t<900 and not box.red and #box.items==0 then
                assert(box.resetAt==t+L.outerRespawn)
                box.resetAt=t+105
            end
        end
    end
    travel(r)
end

local function session(run,n,cohort,arm)
    local base=seed+run*3000000
    local offset=stream(base)(0,11)
    local world,group,gens={},{},{}
    for uid=1,n do
        local unit=units[(uid-1+offset)%12+1]
        local p=L.new()
        p.uid,p.autoPack=uid,cohort=="old"
        local key=base+uid*50000+1700000
        local home=sim.stores[unit].Position
        local r={p=p,unit=unit,home=home,pos=home,route=routes[unit],roll=stream(key),
            t=stream(key+1)(0,4000)/1000,dwell=p.autoPack and 2 or 6,action="depart",
            key=key,opened={},net=0,settled=0,zero=0,trips=0,wait=0,packed=0,full=0,losses=0,lost=0,choices=0}
        L.contractEnsure(p,r.roll)
        table.insert(group,r)
    end
    local half=false
    while true do
        local nextRunner=group[1]
        for _,r in group do if r.t<nextRunner.t then nextRunner=r end end
        if not half and nextRunner.t>=1800 then
            for _,r in group do r.net30=r.net end
            L.redDrop(world,6,stream(base+2))
            half=true
        end
        if nextRunner.t>=horizon then break end
        step(nextRunner,world,n,arm,base,gens)
    end
    for _,r in group do
        table.insert(rows,table.concat({run,n,cohort,r.unit,arm,r.sword or "",r.bag or "",
            r.net30,r.net,r.p.cash,r.trips,r.settled,r.wait,r.full,r.packed,0,r.losses,r.lost,r.choices,
            r.firstOpen or "",r.firstReturn or "",r.readySword or "",r.readyBag or "",r.zero},","))
    end
end
for _,n in {4,8,12} do
    for _,cohort in {"new","old"} do
        for run=1,runs do
            for _,arm in {"base","A","B"} do session(run,n,cohort,arm) end
        end
        print("PASS",n,cohort,runs)
    end
end
fs.writeFile(args[3],table.concat(rows,"\n").."\n")
