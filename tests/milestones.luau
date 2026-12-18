local server=require("./server")
local function count(sim,name)
    local n=0
    for _,entry in sim.events do
        if entry.name=="LC_"..name then n+=1 end
    end
    return n
end

local sim=server(false)
local p=sim:join(11)
sim:request(p,"sync","Touch")
sim:request(p,"sync","Keyboard")
assert(count(sim,"Join")==1 and sim.events[1].fields.CustomField01=="Touch")
assert(sim.events[1].fields.CustomField03=="New")
sim:open(p,"Outer_01")
sim:open(p,"Outer_01")
sim:take(p)
assert(count(sim,"Open")==1 and count(sim,"Take")==0)
sim:step(30)
sim:take(p)
sim:step(31)
sim:take(p)
assert(count(sim,"Take")==1 and count(sim,"Return")==0)
p.root.Position=sim.stores.E.Position
sim:step(32)
assert(count(sim,"Return")==0)
p.root.Position=sim.stores.A.Position
sim:step(33)
sim:step(299.99)
assert(count(sim,"Return")==1 and count(sim,"FiveMinutes")==0)
sim:step(300)
sim:step(301)
sim:leave(p)
assert(count(sim,"FiveMinutes")==1)
sim:step(86400)
for _=1,2 do
    local q=sim:join(11)
    sim:request(q,"sync","Keyboard")
    sim:leave(q)
end
assert(count(sim,"D1")==1 and count(sim,"Join")==3)
assert(sim.events[#sim.events].fields.CustomField03=="Returning")
sim:step(7*86400)
for _=1,2 do
    local q=sim:join(11)
    sim:request(q,"sync","Touch")
    sim:leave(q)
end
assert(count(sim,"D7")==1 and count(sim,"D1")==1)
local fake=server(true)
local trial=fake:join(31)
fake:request(trial,"sync","Touch")
fake:request(trial,"hour")
fake:step(360)
assert(#fake.events==0)
local broken=server(false)
broken.logError=true
local warnings=0
broken.onWarn=function() warnings+=1 end
local old=broken:join(5)
broken:step(12)
assert(broken:open(old,"Outer_01").key and warnings==1)
print("PASS: six journey milestones, first-day cohort, no duplicates, Studio silence, analytics outage")

assert(#sim.logs==0 and table.concat(fake.logs," "):find("excluded"))
for _,t in {60,60.01} do
    local run=server(true)
    local u=run:join(912345)
    run:request(u,"sync","Touch")
    run:step(t)
    run:open(u,"Outer_01")
    run:open(u,"Outer_01")
    run:step(90)
    run:take(u)
    run:request(u,"close")
    run:step(91)
    run:request(u,"discard",1)
    u.root.Position=run.stores.A.Position
    run:step(95)
    assert(not table.concat(run.logs):find("Cargo"))
    run:open(u,"Outer_02")
    run:step(120)
    run:take(u)
    run:request(u,"close")
    u.root.Position=run.stores.E.Position
    run:step(150)
    assert(not table.concat(run.logs):find("Cargo"))
    u.root.Position=run.stores.A.Position
    run:step(300)
    run:step(301)
    run:request(u,"all",0)
    run:leave(u)
    local logs=table.concat(run.logs," ")
    assert(not logs:find("912345") and #run.events==0 and not next(run.data))
    for _,event in {"Spawn","Open","Take","TwoCells","Cargo","Deposit","Exit"} do
        local _,n=logs:gsub(" "..event.." ","")
        assert(n==1,event..logs)
    end
    assert(logs:find("Touch Cargo 300.000s "..(t==60 and "pass" or "late"),1,true))
end
print("PASS: Studio LC18 timing, empty and wrong counter, 60/300s boundaries, assisted run excluded")
