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
