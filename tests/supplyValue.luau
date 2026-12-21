-- Generated contents at their stored sale values, before any player claims.
-- Per case and per replicate, reset the seed, independent of prior site draws.
local loot=require("./server")(false).loot
print("kind,packs,mean_sale_value_if_all_sold,low_grade_items,items")
for _,kind in {"orbital","event"} do
    local value,low,packs,items=0,0,0,0
    for run=1,10000 do
        math.randomseed(8311+run)
        local sites=if kind=="orbital" then {loot.supplyDrop(2,math.random)} else loot.disaster(12,math.random).sites
        for _,site in sites do
            packs+=1
            for _,it in site.drop.items do
                value+=it.value
                items+=1
                if it.grade<3 then low+=1 end
            end
        end
    end
    print(string.format("%s,%d,%.2f,%d,%d",kind,packs,value/packs,low,items))
end
