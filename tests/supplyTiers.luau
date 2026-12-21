local sim=require("./server")(false)
local gear,loot=sim.gear,sim.loot
local lastGold=0
for i,name in {"small","standard","premium","inner","core"} do
    local kind=if i<=3 then "Outer" elseif i==4 then "Inner" else "Core"
    local key=({"Outer_01","Outer_02","Outer_04","Inner_01","Core_01"})[i]
    local weights=gear.tierWeights[name]
    assert(weights[5]>lastGold)
    lastGold=weights[5]
    local cumulative=0
    for grade,weight in weights do
        if weight>0 then
            for _,edge in {cumulative+1,cumulative+weight} do
                local it=loot.draw(kind,function(lo,hi) return if hi==10000 then edge else lo end,key)
                assert(it.grade==grade and it.icon~=79)
            end
        end
        cumulative+=weight
    end
    assert(cumulative==10000 and #weights==5)
end
for i=1,32 do
    assert(gear.chestTier(string.format("Outer_%02d",i))==({"small","standard","standard","premium"})[(i-1)%4+1])
end
for i=1,4 do assert(gear.chestTier(string.format("Inner_%02d",i))=="inner") end
assert(gear.chestTier("Core_01")=="core" and not gear.chestTier("Drop_1"))
for grade=4,6 do
    for _,value in {49999,50000} do
        local id=gear.displayId({name="Hạt sao băng",grade=grade,baseValue=value,value=1})
        assert((id~=nil)==(grade>=5 and value>=50000))
    end
end
math.randomseed(8311)
for i=1,500 do
    local wave=loot.disaster(12,math.random)
    table.insert(wave.sites,loot.supplyDrop(2,math.random))
    for _,site in wave.sites do
        for _,it in site.drop.items do assert(it.grade>=3 and it.grade<=5 and it.icon~=79 and it.cond==100) end
    end
end
print("PASS: five tier boundaries, 37 chest keys, pristine blue+ supplies, showcase threshold")
