-- Compare two private chests per trip with identical pickup policy.
-- Full reveals, no PvP, no travel model. The relay bonus is separate.
local sim=require("./server")(false)
local Loot=sim.loot
local n=250*8
for _,plan in {"same","different","offshore"} do
    local sum,pair,blocked,rich=0,0,0,0
    for i=1,n do
        math.randomseed(8311+i)
        local home=(i-1)%8
        local nextArea=(home+1)%8
        local ids=if plan=="same" then {home*2+1,home*2+2}
            elseif plan=="different" then {home*2+1,nextArea*2+2}
            else {17+home,17+nextArea}
        local p=Loot.new()
        p.uid=i
        p.autoPack=true
        local partial=false
        for j,id in ids do
            local key=string.format("Outer_%02d",id)
            assert(Loot.open(p,{},key,"Outer",j*60,math.random))
            local b=p.search
            local ok,_,_,_,left=Loot.manage(p,"takeAll",{key=key,slot=b.slot,found=b.total},false,p.seq,j*60+40)
            assert(ok or left)
            if left then partial=true end
            Loot.close(p)
        end
        if partial then blocked+=1 end
        if p.cells==2 then pair+=1 end
        if plan=="same" then assert(p.cells==1) end
        while #p.bag>0 do assert(Loot.manage(p,"sell",{src="bag",i=1},true,p.seq,200)) end
        sum+=p.cash
        if p.cash>=sim.gear.packFee[1]+sim.gear.weapons[1][2] then rich+=1 end
    end
    print(string.format("plan=%s n=%d loot=%.1f twoCells=%d partial=%d both=%d",plan,n,sum/n,pair,blocked,rich))
end
