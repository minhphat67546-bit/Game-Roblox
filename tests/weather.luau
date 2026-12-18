-- TODO 22. Inject a different cadence into a private copy of the packaged
-- server. Keep red chests, core windows, item identity, pickup and sale intact.
local server=require("./server")
local hours=100
local function measure(minutes,scaled)
    local sim=server(true)
    local live=sim.loot.disaster
    local waves=60/minutes
    local roll=0
    sim.loot.disaster=function(slot)
        if slot<=0 or slot%(minutes/5)~=0 then return nil end
        roll+=1
        math.randomseed(9700+roll)
        local wave=live(12,math.random)
        wave.slot=slot
        for _,site in wave.sites do
            site.drop.slot=slot
            for _,it in site.drop.items do
                if scaled then it.value=math.round(it.value/waves) end
            end
        end
        return wave
    end
    local crew={sim:join(1),sim:join(2),sim:join(3)}
    local opened,expired,reds=0,0,0
    for slot=1,hours*12 do
        local t=slot*300
        sim:step(t)
        if crew[1].state.redArea then reds+=1 end
        local storm=slot%(minutes/5)==0
        assert((crew[1].state.disaster~=nil)==storm)
        if not storm then continue end
        -- Collect all three packs on odd waves, two on even ones. Each
        -- simulated collector sells the contents at their own counter.
        local first=#sim.drops-2
        local count=if roll%2==0 then 2 else 3
        for i=1,count do
            local p=crew[i]
            local pack=sim.drops[first+i-1]
            assert(pack.Parent and #sim:pickup(p,pack).bag==2 and not pack.Parent)
            assert(#sim:pickup(p,pack).bag==2)
            p.root.Position=sim.stores[p.state.unit].Position
            opened+=1
        end
        for j=1,2 do
            sim:step(t+30+j)
            for i=1,count do
                local p=crew[i]
                assert(#sim:request(p,"sell",{src="bag",i=1}).bag==2-j)
            end
        end
        if count<3 then
            sim:step(t+299)
            assert(sim.drops[first+2].Parent)
            sim.time=t+300
            assert(#sim:pickup(crew[3],sim.drops[first+2]).bag==0)
            expired+=1
        end
    end
    sim:step(hours*3600+301)
    for _,pack in sim.drops do assert(not pack.Parent) end
    assert(reds==hours*2 and opened+expired==hours*waves*3)
    local cash=0
    for _,p in crew do cash+=p.state.cash end
    print("Weather",minutes,scaled and "scaled" or "full",opened,expired,math.round(cash/hours),"coins/hour")
    return cash
end
local base=measure(60,false)
for _,minutes in {20,15} do
    local full=measure(minutes,false)
    local reduced=measure(minutes,true)
    assert(full>base*2 and math.abs(reduced/base-1)<.12)
end
print("PASS: 100h per simulated weather schedule, expiry, no duplication, two red windows/hour")
