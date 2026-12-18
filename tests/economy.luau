-- GP-06. Run from the project root: lune run tests/economy.luau 8311 250
-- Each group races for one route per window. Prices, grids, scans, chest
-- ownership, loss and sales all come from the place. No live profiles.
local args=require("@lune/process").args
local batch=args[3]=="batch"
local auto=args[3]=="auto"
local seed=tonumber(args[1]) or 8311
local runs=tonumber(args[2]) or 250
assert(runs>=1 and runs%1==0)
local sim=require("./server")(false)
local Loot,gear=sim.loot,sim.gear
local Grid=require("../src/shared/SlotGrid")
local units={"A","E","C","G","B","F","D","H"}
local speed=16
local function distance(a,b) return (a-b).Magnitude end
local routes={}
for unit,store in sim.stores do
    routes[unit]={}
    for _,kind in {"Outer","Inner","Core"} do
        local left={}
        for key in sim.lids do
            if key:match("^(%a+)_")==kind then table.insert(left,key) end
        end
        table.sort(left)
        local pos=store.Position
        local route={}
        while #route<4 and #left>0 do
            local best,minimum=nil,math.huge
            for i,key in left do
                local d=distance(pos,sim.lids[key].Position)
                if d<minimum then best,minimum=i,d end
            end
            local key=table.remove(left,best)
            table.insert(route,key)
            pos=sim.lids[key].Position
        end
        assert(#route==(if kind=="Core" then 1 else 4))
        routes[unit][kind]=route
    end
end

local function travel(r)
    r.index+=1
    local key=r.route[r.index]
    local dest=if key then sim.lids[key].Position else r.home
    local duration=distance(r.pos,dest)/speed
    r.walk=(r.walk or 0)+duration
    r.time+=duration
    r.pos=dest
    r.key=key
end

-- Replay only the first rejection on a separate copy. The baseline trip
-- still stops there, so the same players see exactly the same random draws.
local function retry(p,cmd,t)
    local it=p.search.items[1]
    local index=Grid.suggest(p.bag,Loot.rows(p,"bag"),p.safe,it)
    if not index then return false end
    local copy=table.clone(p)
    copy.search=table.clone(p.search)
    copy.search.items=table.clone(p.search.items)
    copy.search.items[1]=table.clone(it)
    copy.discovered=table.clone(p.discovered)
    copy.bag=table.clone(p.bag)
    copy.bag[index]=table.clone(p.bag[index])
    copy.safe=table.clone(p.safe)
    copy.scans=table.clone(p.scans)
    copy.scans[cmd.key]=table.clone(p.scans[cmd.key])
    cmd.protect,cmd.order=index,it.order
    local saved=copy.bag[index]
    local incoming=copy.search.items[1]
    assert(Loot.manage(copy,"move",cmd,false,p.seq,t))
    assert(copy.safe[#copy.safe]==saved and copy.bag[#copy.bag]==incoming)
    assert(#copy.bag==#p.bag and #copy.search.items==#p.search.items-1)
    return true
end

-- Each next action is either arriving at a lid or finishing one reveal.
-- Loot.current rejects waiters as soon as someone else claims the first item.
local function action(r,world,kind)
    local p,key=r.p,r.key
    if not p.search then
        if not Loot.open(p,world,key,kind,r.time,math.random) then travel(r) return end
        r.opened=r.time
    else
        local box=Loot.current(p,r.time)
        if not box then
            Loot.close(p)
            travel(r)
            return
        end
        local cmd={src="loot",dst="bag",key=key,slot=box.slot,i=1,quick=true}
        cmd.found=box.total
        local ok,reason,_,_,blocked=Loot.manage(p,batch and "takeAll" or "move",cmd,false,p.seq,r.time)
        assert(ok or blocked,reason)
        if blocked then
            if auto then r.recovered=retry(p,cmd,r.time) end
            r.full=true
            r.index=#r.route
        end
        if r.full or #box.items==0 then
            Loot.close(p)
            travel(r)
            return
        end
    end
    local box=p.search
    r.time=r.opened+box.ends[batch and box.total or box.items[1].order]+0.001
end

local function race(kind,n,equipped,start,stats)
    local group,world={},{}
    local offset=math.random(0,7)
    for uid=1,n do
        local unit=units[(uid-1+offset)%8+1]
        local pos=sim.stores[unit].Position
        local p=Loot.new()
        p.uid=uid
        p.autoPack=batch or auto
        if kind~="Outer" then p.cells=2 end
        if equipped then p.packLv=4 p.weapon=3 end
        local r={p=p,route=routes[unit][kind],index=0,home=pos,pos=pos,
            time=start+4*math.random(),hit=math.random()<1-0.9^(n-1)}
        travel(r)
        table.insert(group,r)
    end
    while true do
        local nextRunner=nil
        for _,r in group do
            if r.key and (not nextRunner or r.time<nextRunner.time) then nextRunner=r end
        end
        if not nextRunner then break end
        action(nextRunner,world,kind)
    end
    local cores=0
    for _,r in group do
        local p=r.p
        assert(r.time-start<Loot.period)
        local used=0
        for _,it in p.bag do
            stats.gross+=it.value
            used+=it.w*it.h
        end
        local capacity=6*Loot.rows(p,"bag")
        stats.fill+=used/capacity
        if used==capacity then stats.packed+=1 end
        if r.full then
            stats.full+=1
            if r.recovered then stats.recovered+=1 end
            if used<capacity then stats.gap+=1 else stats.noSpace+=1 end
        end
        stats.walk+=r.walk
        if p.core then cores+=1 end
        -- Sensitivity scenario: at most one jostle or one defeat before return.
        if r.hit then
            if kind=="Outer" then Loot.jostle(p,r.time) else Loot.loss(p,true) end
        end
        while #p.bag>0 do
            assert(Loot.manage(p,"sell",{src="bag",i=1},true,p.seq,r.time))
        end
        if p.core then assert(Loot.manage(p,"all",0,true,p.seq,r.time)) end
        if p.cash==0 then stats.empty+=1 end
        stats.delivered+=p.delivered
        stats.cash+=p.cash
        stats.time+=r.time-start
        table.insert(stats.trips,{cash=p.cash,seconds=r.time-start})
    end
    assert(cores==(if kind=="Core" then 1 else 0))
end

-- Expected time to afford a target from zero by repeating the observed
-- distribution of whole trips. A zero-income trip returns to the same state,
-- so move that term to the left instead of simulating arbitrarily long streaks.
local function minutes(stats,fee,start,period)
    if stats.cash==0 then return "-" end
    local memo={}
    local function waitFor(remaining)
        if memo[remaining] then return memo[remaining] end
        local sum,positive=0,0
        for _,trip in stats.trips do
            if trip.cash>0 then positive+=1 end
            if trip.cash>=remaining then
                sum+=trip.seconds
            else
                sum+=period
                if trip.cash>0 then sum+=waitFor(remaining-trip.cash) end
            end
        end
        memo[remaining]=sum/positive
        return memo[remaining]
    end
    return string.format("%.2f",(start+waitFor(fee))/60)
end

local function afford(stats,fee)
    local count=0
    for _,trip in stats.trips do
        if trip.cash>=fee then count+=1 end
    end
    return 100*count/#stats.trips
end

print(string.format("seed=%d runs=%d sword=%d bag=%d",seed,runs,gear.weapons[1][2],gear.packFee[1]))
local extra=if auto then ",blocked_count,recoverable_count" else ""
print("route,players,kit,gross,net,seconds,net_per_active_min,net_per_calendar_min,used_pct,packed_pct,blocked_pct,sword_min,bag_min,both_pct,both_if_4200_6000_pct,sword_if_4200_pct,bag_if_6000_pct,mode,walk_s,wait_s,blocked_full_pct,blocked_free_pct,zero_income_pct,pins_per_window"..extra)
for index,kind in {"Outer","Inner","Core"} do
    local start=if kind=="Core" then Loot.interval else 0
    local period=if kind=="Core" then Loot.interval else Loot.period
    for _,n in {2,4,8} do
        for _,equipped in {false,true} do
            local stats={recovered=0,gap=0,noSpace=0,empty=0,walk=0,delivered=0,gross=0,cash=0,time=0,fill=0,packed=0,full=0,trips={}}
            for run=1,runs do
                math.randomseed(seed+1000000*index+100000*n+run)
                race(kind,n,equipped,start,stats)
            end
            local count=#stats.trips
            assert(count==n*runs and stats.gross>=stats.cash and stats.time>0)
            assert(stats.full==stats.noSpace+stats.gap and stats.walk<=stats.time)
            assert(stats.delivered<=runs)
            local sword=minutes(stats,gear.weapons[1][2],start,period)
            local bag=minutes(stats,gear.packFee[1],start,period)
            print(string.format("%s,%d,%s,%.0f,%.0f,%.1f,%.0f,%.0f,%.1f,%.1f,%.1f,%s,%s,%.1f,%.1f,%.1f,%.1f",
                kind,n,if equipped then "bow" else "new",stats.gross/count,stats.cash/count,
                stats.time/count,60*stats.cash/stats.time,60*stats.cash/count/period,100*stats.fill/count,
                100*stats.packed/count,100*stats.full/count,sword,bag,
                afford(stats,gear.weapons[1][2]+gear.packFee[1]),afford(stats,4200+6000),
                afford(stats,4200),afford(stats,6000))..string.format(",%s,%.1f,%.1f,%.1f,%.1f,%.1f,%.3f",
                if batch then "batch" elseif auto then "auto" else "legacy",stats.walk/count,period-stats.time/count,
                100*stats.noSpace/count,100*stats.gap/count,100*stats.empty/count,stats.delivered/runs)
                ..(if auto then string.format(",%d,%d",stats.full,stats.recovered) else ""))
        end
    end
end
