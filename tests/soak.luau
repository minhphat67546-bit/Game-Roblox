-- Repeatable randomized inventory sessions against the shipped place.
-- lune run tests/soak.luau [seed] [number of runs]
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local process=require("@lune/process")
local r=require("@lune/roblox")
local place=r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local seed=tonumber(process.args[1]) or 700
local runs=tonumber(process.args[2]) or 24
math.randomseed(seed)
local function wrap(container)
    return {WaitForChild=function(_,name) return container[name] end}
end
local loaded={}
local function load(obj)
    if not loaded[obj.Name] then
        loaded[obj.Name]=luau.load(obj.Source,{debugName=obj.Name,environment={
            script={Parent=wrap(obj.Parent)},game={GetService=function(_,name) return wrap(place[name]) end},
            require=load,
        }})()
    end
    return loaded[obj.Name]
end
local Loot=load(place.ServerScriptService.Loot)
local Grid=load(place.ReplicatedStorage.SlotGrid)
local useSafe=process.args[3]=="protect"
local protected=0
local ops=0
local function valid(p,stock)
    local seen={}
    local function unique(it)
        assert(not seen[it] and stock[it]==it.value,"duplicated, altered or unexpected item")
        seen[it]=true
    end
    for _,k in {"bag","safe","vault"} do
        local cells={}
        for _,it in p[k] do
            unique(it)
            assert(it.x>=1 and it.y>=1)
            assert(it.x+it.w-1<=(k=="safe" and 2 or 6) and it.y+it.h-1<=Loot.rows(p,k))
            if k=="vault" then assert((it.y-1)//5==(it.y+it.h-2)//5) end
            for y=it.y,it.y+it.h-1 do
                for x=it.x,it.x+it.w-1 do
                    local cell=y*6+x
                    assert(not cells[cell],"overlap")
                    cells[cell]=true
                end
            end
        end
    end
    if p.held then assert(table.find(p.bag,p.held) or table.find(p.safe,p.held)) end
    for it in stock do assert(seen[it],"missing owned item") end
end
for run=1,runs do
    local p,world,stock=Loot.new(),{},{}
    p.uid=run p.packLv=(run-1)%4+1
    local function request(op,cmd,t)
        local seq=p.seq
        local ok=Loot.manage(p,op,cmd,true,seq,t)
        if not ok then assert(seq==p.seq,"revision changed on rejection") end
        Loot.heldId(p)
        ops+=1
        return ok
    end
    for box=1,16 do
        local t=(box-1)*16
        local key=string.format("Outer_%02d",box)
        assert(Loot.open(p,world,key,"Outer",t,math.random))
        local attempt=math.random(1,3)
        if Loot.sortBag and attempt==1 then request("sort",0,t) end
        if Loot.sortBag and box==1 and run%2==0 then request("auto",0,t) end
        if box%3==0 then
            local before=table.clone(p.search.items)
            local found=math.random(1,p.search.total)
            local revision=p.seq
            local cmd={key=key,slot=p.search.slot,found=found}
            local ok=request("takeAll",cmd,t+15)
            local moved=0
            for _,it in before do
                if not table.find(p.search.items,it) then
                    assert(it.order<=found and table.find(p.bag,it))
                    stock[it]=it.value
                    moved+=1
                end
            end
            assert(ok==(moved>0) and p.seq==revision+moved)
            if ok then assert(not Loot.manage(p,"takeAll",cmd,true,revision,t+15)) end
            valid(p,stock)
        end
        for _=1,#p.search.items do
            local it=p.search.items[1]
            local cmd={src="loot",dst="bag",i=1,quick=true,key=key,slot=p.search.slot}
            if not request("move",cmd,t+15) then
                assert(p.search.items[1]==it,"failed pickup removed chest item")
                local index=useSafe and Grid.suggest(p.bag,Loot.rows(p,"bag"),p.safe,it)
                if not index then break end
                local saved=p.bag[index]
                local revision=p.seq
                cmd.protect,cmd.order=index,it.order
                assert(request("move",cmd,t+15))
                assert(p.safe[#p.safe]==saved and p.bag[#p.bag]==it)
                assert(not Loot.manage(p,"move",cmd,true,revision,t+15))
                protected+=1
            end
            stock[it]=it.value
            valid(p,stock)
        end
        Loot.close(p)
        for _=1,6 do
            local src=if #p.safe>0 and math.random(3)==1 then "safe" else "bag"
            if #p[src]==0 then break end
            local i=math.random(#p[src])
            local it=p[src][i]
            local action=math.random(1,10)
            if action==1 and Loot.sortBag then
                request("sort",0,t+15)
            elseif action==2 and Loot.sortBag then
                local previous=it.locked
                assert(request("lock",{src=src,i=i},t+15))
                assert((not previous)==(it.locked==true))
            elseif action==4 then
                local dst=if src=="bag" then "safe" else "bag"
                local locked=it.locked
                local moved=request("move",{src=src,i=i,dst=dst,quick=true},t+15)
                assert(it.locked==locked and table.find(p[if moved then dst else src],it))
            elseif action==3 then
                local sold=request("sell",{src=src,i=i},t+15)
                assert(sold==not it.locked)
                if sold then stock[it]=nil end
            else
                local dst=if src=="bag" and action<7 then "safe" else "bag"
                local cmd={src=src,i=i,dst=dst,x=math.random(1,6),y=math.random(1,Loot.rows(p,dst)),turn=math.random(2)==1}
                local old={it.x,it.y,it.w,it.h}
                if request("move",cmd,t+15) then
                    assert(it.x==cmd.x and it.y==cmd.y,"manual placement shifted")
                else
                    assert(it.x==old[1] and it.y==old[2] and it.w==old[3] and it.h==old[4])
                end
            end
            valid(p,stock)
        end
        if box%5==0 then
            request("all",0,t+15)
            valid(p,stock)
        end
    end
end
print(string.format("PASS seed=%d profiles=%d requests=%d",seed,runs,ops))
if useSafe then print("Confirmed safe pickups",protected) end
