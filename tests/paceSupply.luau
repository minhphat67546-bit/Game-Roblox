-- #66. First live R3 pod only. Swap strategies in identical rooms.
local args=require("@lune/process").args
local seed,runs=tonumber(args[1]),tonumber(args[2])
assert(seed and runs and runs>0 and runs%1==0)
local sim=require("./server")(false)
local L=sim.loot
local vec=require("@lune/roblox").Vector3.new
local start=2*L.period
local units={"A","E","C","G","B","F","D","H","I","K","J","L"}
local function race(n,load,run,swap)
    math.randomseed(seed+run)
    local pod=L.supplyDrop(2,math.random)
    local dest=vec(pod.x,3,pod.z)
    local offset=math.random(0,11)
    local queue={}
    for uid=1,n do
        local unit=units[(offset+uid-1)%12+1]
        local p=L.new()
        p.uid=uid
        for j=1,load do
            p.bag[j]={name="Dây đồng",grade=1,cond=100,value=200,icon=1,
                x=(j-1)%6+1,y=math.ceil(j/6),w=1,h=1}
        end
        local home=sim.stores[unit].Position
        local pos=sim.lids[string.format("Outer_%02d",math.random(1,16))].Position
        local t=start+math.random()*4
        local store=uid%2==swap
        if store then
            t+=(pos-home).Magnitude/16+4
            assert(L.manage(p,"all",0,true,p.seq,t) and #p.vault==load and p.cash==0)
            pos=home
        end
        table.insert(queue,{p=p,t=t+(pos-dest).Magnitude/16+.15,store=store,unit=unit})
    end
    local direct,stored,arrived=0,0,0
    while #queue>0 do
        table.sort(queue,function(a,b) return a.t>b.t end)
        local r=table.remove(queue)
        local p,t=r.p,r.t
        if t>=start+L.lifetime or #pod.drop.items==0 then break end
        if not p.search then
            assert(L.openDrop(p,pod.drop,"Drop_1",t))
            arrived+=1
            r.t+=p.search.ends[p.search.total]+.001
            table.insert(queue,r)
        else
            L.view(p,{},t)
            local cmd={key=p.search.key,slot=p.search.slot}
            local seq=p.seq
            local ok,_,_,_,items=L.manage(p,"lootAll",cmd,false,seq,t)
            assert(items)
            if ok then
                assert(not L.manage(p,"lootAll",cmd,false,seq,t))
                if r.store then stored+=#items else direct+=#items end
            end
            assert(#p.bag+#p.vault==load+#items)
        end
    end
    assert(direct+stored+#pod.drop.items==3)
    print(table.concat({"race",n,load,direct,stored,#pod.drop.items,arrived,n},","))
end
for _,n in {4,8,12} do
    for _,load in {1,29} do
        for run=1,runs do
            race(n,load,run,0)
            race(n,load,run,1)
        end
    end
end
