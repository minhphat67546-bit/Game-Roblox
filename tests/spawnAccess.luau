-- Horizontal straight-line distances, not navigable paths. Enumerate every
-- symmetric Core-ring orbital drop plaza and the 4-plaza disaster wave.
local sim=require("./server")(false)
local fs=require("@lune/fs")
local sites={}
local wave=sim.loot.disaster(12,function(lo) return lo end)
assert(#wave.sites==#sim.field.dropRing)
for d=1,#sim.field.dropRing do
    local first=true
    local pod=sim.loot.supplyDrop(2,function(lo)
        if first then first=false return d end
        return lo
    end)
    assert(wave.sites[d].siteId==pod.siteId and wave.sites[d].x==pod.x and wave.sites[d].z==pod.z)
    sites[d]=pod
end
print("spawn,nearest_site,nearest_stud,orbital_mean_stud,farthest_stud,event_nearest_stud")
local rows={"spawn,site,horizontal_stud"}
local means={}
for id=1,12 do
    local pl=sim:join(id)
    local p=pl.RespawnLocation.CFrame.Position
    local nearest,minimum,total,maximum="",math.huge,0,0
    for d,s in ipairs(sites) do
        local dist=math.sqrt((p.X-s.x)^2+(p.Z-s.z)^2)
        table.insert(rows,string.format("%s,%s,%.3f",pl.state.unit,s.siteId,dist))
        if dist<minimum then nearest,minimum=s.siteId,dist end
        maximum=math.max(maximum,dist)
        total+=dist
    end
    local mean=total/#sites
    table.insert(means,mean)
    print(string.format("%s,%s,%.2f,%.2f,%.2f,%.2f",pl.state.unit,nearest,minimum,mean,maximum,minimum))
end
local minMean,maxMean=math.huge,0
for _,m in ipairs(means) do minMean=math.min(minMean,m) maxMean=math.max(maxMean,m) end
assert(maxMean-minMean<5,"symmetric Core-ring drop plazas must keep mean distance fair across all 12 bases")
local path=require("@lune/process").args[1]
if path then fs.writeFile(path,table.concat(rows,"\n").."\n") end
