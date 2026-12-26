-- GP-06. Run from the project root: lune run tests/economy.luau 8311 250
-- Each group races for one route per window. Prices, grids, scans, chest
-- ownership, loss and sales all come from the place. No live profiles.
local args=require("@lune/process").args
local seed=tonumber(args[1]) or 8311
local runs=tonumber(args[2]) or 250
assert(runs>=1 and runs%1==0)
local sim=require("./server")(false)
local Loot,gear=sim.loot,sim.gear
local units={"A","E","C","G","B","F","D","H","I","K","J","L"}
-- Append "paired" (auto-pack) or "manual" (fixed layout) for TODO 25.
-- Hold the starting seats common
-- across 8- and 12-base maps and draw chest contents independently of arrival.
local paired=args[3]=="paired" or args[3]=="manual"
local motion=if paired then require("./economyMotion") else nil
if paired then units={"A","E","C","G","B","F","D","H"} end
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
    local dist=distance(r.pos,dest)
    r.time+=if paired then motion.travel(r.state,dist,r.time-(r.arrival or r.time)) else dist/16
    r.arrival=r.time
    r.pos=dest
    r.key=key
end

-- Each next action is either arriving at a lid or finishing one reveal.
-- Loot.current rejects waiters as soon as someone else claims the first item.
local function action(r,world,kind)
    local p,key=r.p,r.key
    if not p.search then
        if paired then math.randomseed(r.chestSeed+assert(tonumber(key:match("_(%d+)$")))) end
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
        local ok,reason=Loot.manage(p,"move",cmd,false,p.seq,r.time)
        if not ok and reason=="Rương vừa thay đổi, hãy chọn lại." then
            Loot.view(p,world,r.time)
            if #box.items==0 then
                Loot.close(p)
                travel(r)
                return
            end
            ok,reason=Loot.manage(p,"move",cmd,false,p.seq,r.time)
        end
        if not ok then
            if reason=="Đang tìm món này." then
                r.time=r.opened+box.ends[box.items[1].order]+0.001
                return
            end
            assert(reason:find("Balo chưa đủ chỗ"),reason)
            r.required=box.items[1].w*box.items[1].h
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
    r.time=r.opened+box.ends[box.items[1].order]+0.001
end

local function race(kind,n,equipped,start,stats)
    local group,world={},{}
    local offset=math.random(0,#units-1)
    for uid=1,n do
        local unit=units[(uid-1+offset)%#units+1]
        local pos=sim.stores[unit].Position
        local p=Loot.new()
        p.uid=uid
        p.autoPack=args[3]~="manual"
        if kind~="Outer" then p.cells=2 end
        if equipped then
            p.packLv=4
            p.weapon=3
            if p.owned and p.durability then
                p.owned["3"]=true
                p.durability["3"]=gear.weapons[3][4]
            end
        end
        local r={p=p,route=routes[unit][kind],index=0,home=pos,pos=pos,
            time=start+4*math.random(),hit=math.random()<1-0.9^(n-1)}
        r.departure=r.time
        r.chestSeed=stats.chestSeed
        if stats.sprint then r.state=motion.runner() end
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
        assert(used<=capacity)
        stats.fill+=used/capacity
        if used==capacity then stats.packed+=1 end
        if r.full then
            stats.full+=1
            if paired then
                if capacity-used<r.required then stats.capacity+=1 else stats.shape+=1 end
            end
        end
        if p.core then cores+=1 end
        -- Sensitivity scenario: at most one jostle or one defeat before return.
        if r.hit then
            if kind=="Outer" then Loot.jostle(p,r.time) else Loot.loss(p,true) end
        end
        while #p.bag>0 do
            assert(Loot.manage(p,"sell",{src="bag",i=1},true,p.seq,r.time))
        end
        if p.core then
            local before=p.cash
            assert(Loot.manage(p,"all",0,true,p.seq,r.time))
            stats.pin=(stats.pin or 0)+p.cash-before
        end
        stats.cash+=p.cash
        stats.time+=r.time-(if paired then r.departure else start)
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

if paired then
    print("seed,runs,route,players,mode,trips,net,median,p10,p90,active_s,coins_active_min,blocked,shape,capacity,packed,sword_price,bag_price,both_pct,pin_avg,auto_pack")
    for index,kind in {"Outer","Inner","Core"} do
        for _,n in {2,4,8} do
            for _,sprint in {false,true} do
                local t={gross=0,cash=0,time=0,fill=0,packed=0,full=0,shape=0,capacity=0,trips={},pin=0,sprint=sprint}
                for run=1,runs do
                    local raceSeed=seed+1000000*index+run
                    math.randomseed(raceSeed+50000000)
                    t.chestSeed=math.random(1,1000000000)
                    math.randomseed(raceSeed)
                    race(kind,n,false,if kind=="Core" then Loot.interval else 0,t)
                end
                local count=#t.trips
                assert(count==runs*n and t.full==t.shape+t.capacity and t.full<=count)
                assert(t.time>0 and t.cash-t.pin<=t.gross)
                table.sort(t.trips,function(a,b) return a.cash<b.cash end)
                local function quantile(q) return t.trips[math.ceil(q*count)].cash end
                local sword,bag=gear.weapons[1][2],gear.packFee[1]
                print(string.format("%d,%d,%s,%d,%s,%d,%.3f,%d,%d,%d,%.3f,%.3f,%d,%d,%d,%d,%d,%d,%.3f,%.3f",
                    seed,runs,kind,n,if sprint then "sprint" else "walk",count,t.cash/count,
                    quantile(.5),quantile(.1),quantile(.9),t.time/count,60*t.cash/t.time,
                    t.full,t.shape,t.capacity,t.packed,sword,bag,afford(t,sword+bag),t.pin/count)
                    ..","..tostring(args[3]=="paired"))
            end
        end
    end
    return
end
print(string.format("seed=%d runs=%d sword=%d bag=%d",seed,runs,gear.weapons[1][2],gear.packFee[1]))
print("route,players,kit,gross,net,seconds,net_per_active_min,net_per_calendar_min,used_pct,packed_pct,blocked_pct,sword_min,bag_min,both_pct,both_if_4200_6000_pct,sword_if_4200_pct,bag_if_6000_pct")
for index,kind in {"Outer","Inner","Core"} do
    local start=if kind=="Core" then Loot.interval else 0
    local period=if kind=="Core" then Loot.interval else Loot.period
    for _,n in {2,4,8,12} do
        for _,equipped in {false,true} do
            local stats={gross=0,cash=0,time=0,fill=0,packed=0,full=0,trips={}}
            for run=1,runs do
                math.randomseed(seed+1000000*index+100000*n+run)
                race(kind,n,equipped,start,stats)
            end
            local count=#stats.trips
            assert(count==n*runs and stats.gross>=stats.cash-(stats.pin or 0) and stats.time>0)
            local sword=minutes(stats,gear.weapons[1][2],start,period)
            local bag=minutes(stats,gear.packFee[1],start,period)
            print(string.format("%s,%d,%s,%.0f,%.0f,%.1f,%.0f,%.0f,%.1f,%.1f,%.1f,%s,%s,%.1f,%.1f,%.1f,%.1f",
                kind,n,if equipped then "bow" else "new",stats.gross/count,stats.cash/count,
                stats.time/count,60*stats.cash/stats.time,60*stats.cash/count/period,100*stats.fill/count,
                100*stats.packed/count,100*stats.full/count,sword,bag,
                afford(stats,gear.weapons[1][2]+gear.packFee[1]),afford(stats,4200+6000),
                afford(stats,4200),afford(stats,6000)))
        end
    end
end
