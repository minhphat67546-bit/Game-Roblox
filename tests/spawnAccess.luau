-- Horizontal straight-line distances, not navigable paths. Enumerate every
-- equally likely orbital site and all 560 unordered three-district events.
local sim=require("./server")(false)
local fs=require("@lune/fs")
local sites={}
for d=1,16 do
    local first=true
    local pod=sim.loot.supplyDrop(2,function(lo)
        if first then first=false return d end
        return lo
    end)
    local wave=sim.loot.disaster(12,function(lo,hi)
        if hi==16 then return d end
        return lo
    end)
    assert(wave.sites[1].district==d and wave.sites[1].x==pod.x and wave.sites[1].z==pod.z)
    sites[d]=pod
end
print("spawn,nearest_district,nearest_stud,orbital_mean_stud,farthest_stud,event_nearest_mean_stud")
local rows={"spawn,district,horizontal_stud"}
for id=1,12 do
    local pl=sim:join(id)
    local p=pl.RespawnLocation.CFrame.Position
    local distances={}
    local nearest,minimum,total,maximum=0,math.huge,0,0
    for d,s in sites do
        local dist=math.sqrt((p.X-s.x)^2+(p.Z-s.z)^2)
        distances[d]=dist
        table.insert(rows,string.format("%s,%d,%.3f",pl.state.unit,d,dist))
        if dist<minimum then nearest,minimum=d,dist end
        maximum=math.max(maximum,dist)
        total+=dist
    end
    local event,count=0,0
    for a=1,14 do for b=a+1,15 do for c=b+1,16 do
        event+=math.min(distances[a],distances[b],distances[c])
        count+=1
    end end end
    assert(count==560)
    print(string.format("%s,%d,%.2f,%.2f,%.2f,%.2f",pl.state.unit,nearest,minimum,total/16,maximum,event/count))
end
local path=require("@lune/process").args[1]
if path then fs.writeFile(path,table.concat(rows,"\n").."\n") end
