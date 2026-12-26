-- 03-G3. From the unpacked 03b root:
-- lune run tests/economy03g3.luau 8311 250 economy03g3.csv
-- Each replicate is one group race. Each row averages individual player trips.
-- Like economy.luau: nearest lids, straight-line walk, scan, one modeled incident,
-- fresh profiles, immediate home sale, one race per reward window. No live services.
-- Amounts and seconds are means per player trip. Net = sales + contracts + pin payout
-- after modeled loot loss; gear is supplied, with no purchase or repair costs.
-- Empty = no carried bag item or core pin after loss, before sales; zero_net = no coins.
-- Active = walk + scan. Total wait = departure delay + time left until next window.
-- Rates are total net / total minutes, not the mean of personal rates. Core starts
-- at an open window; no initial unlock cost. Contracts start fresh on each trip.
local args = require("@lune/process").args
-- Optional fourth argument "r2" models shared Outer chests and progression kits.
local progression=args[4]=="r2"
local fs = require("@lune/fs")
local seed = tonumber(args[1] or "8311")
local runs = tonumber(args[2] or "250")
assert(seed and seed%1 == 0 and runs and runs>=1 and runs%1 == 0)
local output = args[3] or "economy03g3.csv"
assert(output:match("%.csv$"), "output must be a CSV file")
local sim=require("./server")(false)
local Loot,gear=sim.loot,sim.gear
local units={"A","E","C","G","B","F","D","H","I","K","J","L"}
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
    r.time+=distance(r.pos,dest)/speed
    r.pos=dest
    r.key=key
end


-- Contract draws have their own stream so a reward cannot change later loot.
local function advance(r, kind, amount)
    local before = r.p.cash
    local _, reward = Loot.contractProgress(r.p, kind, amount, r.contractRandom)
    assert(r.p.cash-before == (reward or 0))
    r.reward += reward or 0
end

-- Each next action is either arriving at a lid or finishing one reveal.
-- Loot.current rejects waiters as soon as someone else claims the first item.
local function action(r,world,kind)
    local p,key=r.p,r.key
    if not p.search then
        -- Each physical chest (shared across runners) has a paired loot roll.
        math.randomseed(r.chestSeed + tonumber(key:sub(-2)))
        if not Loot.open(p,world,key,kind,r.time,math.random) then travel(r) return end
        -- Routes visit each key once in this window, like the server's key/slot gate.
        advance(r, "open", 1)
        r.opened=r.time
    else
        local box=Loot.current(p,r.time)
        if not box or #box.items==0 then
            Loot.close(p)
            travel(r)
            return
        end
        if p.searchRevision~=(box.revision or 0) then Loot.view(p,world,r.time) end
        if Loot.progress(p,r.time)<box.items[1].order then
            -- Another runner took the previously targeted rectangle mid-scan.
            r.time=r.opened+box.ends[box.items[1].order]+0.001
            return
        end
        local cmd={src="loot",dst="bag",key=key,slot=box.slot,i=1,quick=true}
        local grade=box.items[1].grade
        local ok,reason=Loot.manage(p,"move",cmd,false,p.seq,r.time)
        if ok and grade>=2 then advance(r, "grade2", 1) end
        if not ok then
            assert(reason:find("Balo chưa đủ chỗ"),reason)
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


local function race(kind, n, kit, start, raceSeed, totals)
    local group,world={},{}
    math.randomseed(raceSeed)
    local offset=math.random(0,#units-1)
    local sharedSeed=math.random(1,1000000000)
    for uid=1,n do
        local unit=units[(uid-1+offset)%#units+1]
        local pos=sim.stores[unit].Position
        local p=Loot.new()
        p.uid=uid
        p.autoPack=true -- matches the baseline benchmark for all four kits
        if kind~="Outer" then p.cells=2 end
        if kit.bag then p.packLv=4 end
        if kit.bow or kit.id then
            p.weapon=kit.id or 3
            local id=tostring(p.weapon)
            p.owned[id]=true
            p.durability[id]=gear.weapons[p.weapon][4]
        end
        local personalSeed=math.random(1,1000000000)
        local contractSeed=math.random(1,1000000000)
        local function contractRandom(lo, hi)
            math.randomseed(contractSeed)
            contractSeed=math.random(1,1000000000)
            return math.random(lo,hi)
        end
        local departure=start+4*math.random()
        local r={p=p,route=routes[unit][kind],index=0,home=pos,pos=pos,time=departure,
            departure=departure,hit=math.random()<1-0.9^(n-1), reward=0,
            contractRandom=contractRandom,chestSeed=if not progression and kind=="Outer" then personalSeed else sharedSeed}
        travel(r)
        table.insert(group,r)
    end
    for _,r in group do Loot.contractEnsure(r.p,r.contractRandom) end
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
        if p.core then cores+=1 end
        local value,lost,count=0,0,#p.bag
        for _,item in p.bag do value+=item.value end
        if r.hit then
            local drop=if kind=="Outer" then Loot.jostle(p,r.time) else Loot.loss(p,true)
            if drop then
                for _,item in drop.items do lost+=item.value end
                assert(count==#p.bag+#drop.items)
            end
        end
        totals.lost+=lost
        if r.full then totals.full+=1 end
        if #p.bag==0 and not p.core then totals.empty+=1 end
        local sales=0
        while #p.bag>0 do
            local before=p.cash
            assert(Loot.manage(p,"sell",{src="bag",i=1},true,p.seq,r.time))
            local proceeds=p.cash-before
            sales+=proceeds
            advance(r,"sell",proceeds)
        end
        local before=p.cash
        if p.core then assert(Loot.manage(p,"all",0,true,p.seq,r.time)) end
        local delivery=p.cash-before
        assert(value==sales+lost and p.cash>=0)
        assert(p.cash==sales+r.reward+delivery)
        if p.cash==0 then totals.zero+=1 end
        totals.sales+=sales
        totals.contract+=r.reward
        totals.delivery+=delivery
        totals.net+=p.cash
        totals.active+=r.time-r.departure -- walk and scan; home operations instantaneous
        totals.lag+=r.departure-start
        totals.count+=1
    end
    assert(cores==(if kind=="Core" then 1 else 0))
end

local rows={"seed,group_runs,route,players,kit,player_trips,sales_coins,contract_coins,core_delivery_coins,net_coins,empty_bag_and_no_pin_pct,zero_net_pct,active_s,start_delay_s,wait_to_next_window_s,total_wait_s,cycle_s,net_per_active_min,net_per_cycle_min"}
local kits={{name="default"},{name="bow_only",bow=true},{name="bag4_only",bag=true},{name="bow_bag4",bow=true,bag=true}}
if progression then
    kits={{name="starter"},{name="bag4",bag=true},{name="sword",id=1},
        {name="staff",id=2},{name="bow",id=3},{name="bow_bag4",id=3,bag=true}}
    rows[1]..=",full_pct,lost_value"
end
local groups=if progression then {2,4,8,12} else {8,12}
local routesToRun=if progression then {"Outer","Inner"} else {"Outer","Inner","Core"}
for index,kind in routesToRun do
    local start=if kind=="Core" then Loot.interval else 0
    local cycle=if kind=="Core" then Loot.interval else Loot.period
    for _,n in groups do
        for _,kit in kits do
            local t={full=0,lost=0,count=0,empty=0,zero=0,sales=0,contract=0,delivery=0,net=0,active=0,lag=0}
            for run=1,runs do
                race(kind,n,kit,start,seed+1000000*index+(if progression then 0 else 100000*n)+run,t)
            end
            local count=t.count
            assert(count==n*runs and t.active>0 and t.zero<=t.empty)
            local active,lag=t.active/count,t.lag/count
            local idle=cycle-active-lag
            assert(idle>=0 and t.net==t.sales+t.contract+t.delivery)
            table.insert(rows,string.format("%d,%d,%s,%d,%s,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%d,%.4f,%.4f",
                seed,runs,kind,n,kit.name,count,t.sales/count,t.contract/count,t.delivery/count,t.net/count,
                100*t.empty/count,100*t.zero/count,active,lag,idle,idle+lag,cycle,60*t.net/t.active,60*t.net/count/cycle))
            if progression then rows[#rows]..=string.format(",%.4f,%.4f",100*t.full/count,t.lost/count) end
        end
        print(kind,n,"complete")
    end
end
assert(#rows==1+#groups*#kits*#routesToRun)
fs.writeFile(output,table.concat(rows,"\n").."\n")
print("Wrote "..output)
