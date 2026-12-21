-- Regression checks for persistent item locks, sorting, placement and undo.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local place=roblox.deserializePlace(fs.readFile("LastCore.rbxlx"))
local function service(o)
    return {WaitForChild=function(_,name) return o[name] end}
end
local db={}
function db:UpdateAsync(key,update)
    local data=update(self[key])
    if data then self[key]=data end
    return data
end
local services={
    ReplicatedStorage=service(place.ReplicatedStorage),
    DataStoreService={GetDataStore=function()return db end},
    RunService={IsStudio=function()return false end},
}
local game={PlaceId=1,JobId="test",GetService=function(_,k)return services[k] end}
local loaded={}
local function run(module)
    if not loaded[module] then
        loaded[module]=luau.load(module.Source,{debugName=module.Name,environment={
            script={Parent=service(module.Parent)},game=game,require=run,
        }})()
    end
    return loaded[module]
end
local Loot=run(place.ServerScriptService.Loot)
local Career=run(place.ServerScriptService.Career)
local Gear=run(place.ReplicatedStorage.Gear)
local function item(w,h,x,y,value)
    return {name="Test",icon=1,grade=1,value=value or 200,w=w,h=h,x=x,y=y}
end
local function command(p,op,cmd)
    return Loot.manage(p,op,cmd,true,p.seq,50)
end
local function profile()
    local p=Loot.new()
    p.uid=8526
    return p
end
local p=profile()
local small,large,tall=item(1,1,1,1),item(3,2,4,4),item(1,3,3,2)
p.bag={small,large,tall}
p.safe={item(1,2,2,1)} p.vault={item(2,2,1,8)}
local ref={src="bag",i=1}
assert(command(p,"lock",ref) and small.locked)
assert(not command(p,"sell",ref))
assert(not command(p,"discard",1) and p.cash==0 and #p.bag==3)
assert(not command(p,"lock",{src="loot",i=1}))
assert(not command(p,"lock",{src="bag",i=-1}))
assert(not Loot.manage(p,"lock",{src="vault",i=1},false,p.seq,0))
assert(command(p,"sort",0))
assert(large.x==1 and large.y==1 and small.locked)
assert(p.safe[1].x==2 and p.vault[1].y==8)
assert(Loot.view(p,{},0).canUndo)
assert(not command(p,"sort",0))
assert(command(p,"undo",0))
assert(not command(p,"undo",0))
assert(large.x==4 and large.y==4 and tall.w==1 and tall.h==3 and tall.x==3 and tall.y==2)
assert(command(p,"sort",0))
assert(command(p,"lock",ref) and not small.locked)
assert(not command(p,"undo",0))
assert(command(p,"sell",ref) and p.cash==200)
print("PASS: locked sale/discard, sort by size, unchanged safe/vault, exact undo and stale undo guard")

local function checkerboard()
    local player=profile()
    for y=1,5 do
        for x=1,6 do
            if (x+y)%2==0 then table.insert(player.bag,item(1,1,x,y)) end
        end
    end
    return player
end
local q=checkerboard()
local loot={items={item(3,3,1,1)},core=false}
assert(not Loot.pickup(q,loot) and #loot.items==1 and q.bag[1].x==1)
assert(command(q,"auto",0) and q.autoPack)
assert(Loot.pickup(q,loot) and #loot.items==0)
local big=q.bag[#q.bag]
assert(big.x==1 and big.y==1)
assert(command(q,"move",{src="bag",dst="bag",i=1,x=6,y=5}))
assert(q.bag[#q.bag].x==6 and q.bag[#q.bag].y==5)
local more={items={item(3,3,1,1)},core=false}
assert(not Loot.pickup(q,more) and #more.items==1)
assert(q.bag[#q.bag].x==6 and q.bag[#q.bag].y==5)
print("PASS: fragmented bag, opt-in auto packing, exact manual placement, no partial writes")

local saved=profile()
assert(Career.enter(saved))
saved.bag={item(2,1,2,4)}
assert(command(saved,"lock",ref))
assert(command(saved,"auto",0))
assert(command(saved,"move",{src="bag",i=1,dst="safe",x=1,y=1}))
assert(saved.safe[1].locked)
assert(Career.save(saved,true))
local restored=profile()
assert(Career.enter(restored))
assert(restored.autoPack and restored.safe[1].locked)
assert(not command(restored,"sell",{src="safe",i=1}))
assert(command(restored,"move",{src="safe",i=1,dst="bag",x=1,y=1}))
assert(command(restored,"all",0))
assert(restored.vault[1].locked and not command(restored,"sell",{src="vault",i=1}))
assert(command(restored,"lock",{src="vault",i=1}))
assert(command(restored,"sell",{src="vault",i=1}) and restored.cash==200)
assert(Career.save(restored,true))
local risk=profile()
risk.bag={item(1,1,1,1)}
assert(command(risk,"lock",ref))
assert(Loot.jostle(risk,0) and #risk.bag==0)
for grade=1,4 do assert(not Gear.displayId({grade=grade,icon=76,value=9999999})) end
print("PASS: mock profile save/reload, lock follows item across bags, no PvP insurance, 3D grade limit")

local Journal=run(place.StarterPlayer.StarterPlayerScripts.Journal)
local known={LC999=true,LC79="invalid"}
assert(Gear.collectorLevel(nil)==0 and Gear.collectorLevel(known)==0)
for n=1,32 do
    known["LC"..(47+n)]=true
    local expected=if n>=32 then 4 elseif n>=16 then 3 elseif n>=8 then 2 else 1
    assert(Gear.collectorLevel(known)==expected)
    assert(Journal.award(Journal.progress(Gear,known))==expected)
end
local visitor=profile()
visitor.uid=437
local function entry(id)
    local row=Gear.byIcon[id]
    return {name=row.row[1],icon=id,value=row.row[2],w=row.row[3],h=row.row[4],grade=row.grade,x=1,y=1}
end
assert(Gear.showcaseMin==50000)
for _,id in {76,79} do
    local owner=profile()
    local relic=entry(id)
    owner.bag={relic}
    assert(Gear.displayId(relic)==id) -- pre-condition save
    relic.baseValue=49999
    assert(not Gear.displayId(relic) and not command(owner,"hold",ref))
    relic.baseValue,relic.value=50000,25000
    assert(Gear.displayId(relic)==id and command(owner,"hold",ref) and Loot.heldId(owner)==id)
    assert(not command(owner,"hold",{src="loot",i=1}))
end
assert(Gear.displayId({grade=5,name="Hạt sao băng",icon=10,value=51200})==2)
assert(not Gear.displayId({grade=5,icon=75,value=50000}))
assert(not Gear.displayId({grade=5,icon=76.5,value=50000}))
assert(not Gear.displayId({grade=6,value=50000}))
assert(not Gear.displayId({grade=6,icon=79}))
print("PASS: gold/red 3D and hold require a model and 50,000 base price regardless of wear")
-- Simulate a pre-journal profile. The current inventory is the only historical evidence.
db["p.437"]={version=1,bag={entry(78)},safe={entry(49)},vault={entry(57)}}
assert(Career.enter(visitor))
Loot.restoreJournal(visitor)
Loot.restoreJournal(visitor)
local total,counts=Journal.progress(Gear,visitor.discovered)
assert(total==3 and counts[1]==1 and counts[2]==1 and counts[5]==1)
assert(command(visitor,"sell",{src="bag",i=1}) and visitor.discovered.LC78)
assert(Career.save(visitor,true))
local returned=profile()
returned.uid=437
assert(Career.enter(returned))
assert(returned.discovered.LC78)
local ground={items={entry(48),entry(48)}}
assert(Loot.pickup(returned,ground))
assert(Journal.progress(Gear,returned.discovered)==4)
local blocked=checkerboard()
assert(not Loot.pickup(blocked,{items={entry(79)}}))
assert(Journal.progress(Gear,blocked.discovered)==0)
assert(Loot.sample(blocked)==nil)
local studio=profile()
assert(Loot.sample(studio))
assert(Journal.progress(Gear,studio.discovered)==0)
local box={}
local district=Loot.redDrop(box,6,function() return 3 end)
local winner=profile()
assert(Loot.open(winner,box,"Outer_03","Outer",1800,math.random))
local move={src="loot",dst="bag",quick=true,slot=6,key="Outer_03",i=1}
assert(not Loot.manage(winner,"move",move,false,winner.seq,1801))
local state=Loot.view(winner,box,1810)
assert(state.redArea==district and state.found==1 and not state.discovered.LC79)
assert(Loot.manage(winner,"move",move,false,winner.seq,1811))
assert(winner.discovered.LC79 and not Loot.view(returned,box,1811).redArea)
assert(not returned.discovered.LC79)
for id=48,79 do
    assert(Gear.byIcon[id].code=="LC"..id)
    assert(Loot.pickup(returned,{items={entry(id)}}))
    assert(command(returned,"sell",{src="bag",i=#returned.bag}))
end
local complete,chapters=Journal.progress(Gear,returned.discovered)
assert(#chapters==6 and complete==32)
for i,n in chapters do assert(n==#Gear.chapters[i].items and n<=7) end
assert(Career.save(returned,true))
-- Rank is derived from each player's saved, authoritative discoveries only.
local collector=profile()
collector.uid=returned.uid
assert(Career.enter(collector))
local restored=Loot.view(collector,{},1811)
assert(Journal.award(Journal.progress(Gear,restored.discovered))==4)
assert(Journal.award(Journal.progress(Gear,Loot.view(winner,box,1811).discovered))==1)
assert(Journal.award(Journal.progress(Gear,Loot.view(studio,{},1811).discovered))==0)
assert(Career.save(collector,true))
print("PASS: all 32 entries, migration, duplicates, full bags, personal progress, red signal and sale/reload")

local runner=profile()
local keep=entry(49)
keep.locked=true
runner.bag={keep}
local secure={src="bag",dst="safe",i=1,quick=true}
local withdraw={src="safe",dst="bag",i=1,quick=true}
assert(command(runner,"move",secure))
assert(runner.safe[1]==keep and keep.locked and #runner.bag==0)
assert(not Loot.manage(runner,"move",secure,true,0,123))
assert(command(runner,"move",withdraw))
assert(runner.bag[1]==keep and keep.locked)
runner.safe={item(2,2,1,1)}
assert(not command(runner,"move",secure))
assert(keep==runner.bag[1] and #runner.safe==1)
runner.safe={}
runner.bag={entry(79)}
assert(not command(runner,"move",secure) and #runner.bag==1 and #runner.safe==0)
runner.safe={item(1,1,1,1),item(1,1,2,1)}
runner.bag={entry(50)}
assert(command(runner,"move",secure))
assert(runner.safe[3].w==2 and runner.safe[3].h==1 and runner.safe[3].y==2)
runner.bag={item(6,5,1,1)}
assert(not command(runner,"move",withdraw) and #runner.bag==1 and #runner.safe==3)
assert(not command(runner,"move",{src="safe",dst="vault",i=1,quick=true}))
print("PASS: quick safe transfer, rotation, locked item, duplicate command, oversize and full destinations")

local Grid=run(place.ReplicatedStorage.SlotGrid)
assert(Grid.unitValue(entry(79))==54167 and Grid.unitValue(entry(78))==21618)
local packed=profile()
for y=1,5 do
    for x=1,6 do
        table.insert(packed.bag,item(1,1,x,y,100*(y*6+x)))
    end
end
local incoming=entry(49)
local suggested=Grid.suggest(packed.bag,5,packed.safe,incoming)
assert(suggested==30 and #packed.bag==30 and #packed.safe==0)
assert(not Grid.suggest(packed.bag,5,{item(2,2,1,1)},incoming))
assert(not Grid.suggest(packed.bag,5,packed.safe,entry(79)))
assert(command(packed,"move",{src="bag",dst="safe",i=suggested,quick=true}))
assert(not Grid.suggest(packed.bag,5,packed.safe,incoming))
assert(Loot.pickup(packed,{items={incoming}}) and #packed.bag==30 and incoming.x==6 and incoming.y==5)
local sideways={item(4,5,1,1),item(2,4,5,2)}
assert(not Grid.suggest(sideways,5,{},entry(50))) -- fits after rotation
local turn={item(4,5,1,1),item(2,4,5,2),item(2,1,5,1)}
assert(Grid.suggest(turn,5,{item(1,2,1,1)},entry(50))==3)
assert(not Grid.suggest(turn,5,{item(1,1,1,1),item(1,1,2,2)},entry(50)))
local survivor=profile()
survivor.weapon=1
local first,second=entry(49),entry(50)
first.risk=true
second.x=2
survivor.bag={first,second}
assert(not Loot.loss(survivor,true) and survivor.bag[1]==first and survivor.seq==0)
print("PASS: value per cell, safe advice for full bags, both rotations, gaps and stable item indices")

-- Sell below an exclusive tier across the whole selected compartment only.
for _,src in {"bag","safe","vault"} do
    for limit=2,6 do
        local user=profile()
        user.cash=400
        for _,k in {"bag","safe","vault"} do user[k]={item(1,1,1,1)} end
        local records={}
        local sum=0
        for grade=1,6 do
            local it=item(1,1,grade,1,grade*100)
            it.grade=grade
            if grade<limit then sum+=it.value end
            table.insert(records,it)
        end
        local locked=item(1,1,1,2)
        locked.locked=true
        table.insert(records,2,locked)
        user[src]=records
        local cmd={src=src,below=limit,total=999999}
        assert(not Loot.manage(user,"sellAll",cmd,false,user.seq,0))
        assert(command(user,"sellAll",cmd))
        assert(user.seq==1 and user.cash==400+sum and #user[src]==8-limit)
        assert(user[src][1]==locked and user[src][2].grade==limit and user[src][#user[src]].grade==6)
        for _,k in {"bag","safe","vault"} do
            if k~=src then assert(#user[k]==1 and user[k][1].value==200) end
        end
        assert(not command(user,"sellAll",cmd) and user.seq==1 and user.cash==400+sum)
        assert(not Loot.manage(user,"sellAll",{src=src,below=6},true,0,0))
    end
end
local user=profile()
user.bag={item(1,1,1,1)}
for _,limit in {1,7,4.5,"6",math.huge,0/0,false,{}} do
    assert(not command(user,"sellAll",{src="bag",below=limit}))
end
assert(not command(user,"sellAll",{src="loot",below=4}))
assert(not command(user,"sellAll",{src="bag"}))
assert(#user.bag==1 and user.cash==0 and user.seq==0)
print("PASS: exclusive sale thresholds, lock protection, compartment isolation, invalid filters and server pricing")

-- GP-01: a ground pickup can change eligibility while the chest stays open.
for _,quick in {false,true} do
    local carrier,rival=profile(),profile()
    rival.uid=carrier.uid+1
    carrier.cells,rival.cells=2,2
    local world={}
    local function low(lo) return lo end
    for _,player in {carrier,rival} do
        assert(Loot.open(player,world,"Core_01","Core",1801,low))
    end
    local chest=world.Core_01
    local first=chest.items[1]
    assert(#chest.items==3 and Loot.pickup(carrier,{core=true,items={}}))
    local state=Loot.view(carrier,world,1830)
    assert(state.core and state.found==3)
    local take={src="loot",dst="bag",key=state.key,slot=state.slot,i=1,quick=quick,x=1,y=1}
    local ok,msg,event=Loot.manage(carrier,"move",take,false,state.seq,1830)
    assert(not ok and msg:find("giao pin") and not event,"carrier claimed a second core")
    assert(not chest.owner and #chest.items==3 and chest.items[1]==first)
    assert(carrier.core and carrier.seq==state.seq and #carrier.bag==0 and not next(carrier.discovered))
    local won,_,award=Loot.manage(rival,"move",take,false,rival.seq,1830)
    assert(won and award=="Core" and rival.core and chest.owner==rival.uid and rival.bag[1]==first)
    assert(not Loot.manage(carrier,"move",take,false,carrier.seq,1831))
    Loot.close(rival)
    assert(Loot.open(rival,world,"Core_01","Core",1832,low))
    take.quick=true
    while #chest.items>0 do
        local moved,_,extra=Loot.manage(rival,"move",take,false,rival.seq,1833)
        assert(moved and not extra and rival.core)
    end
    assert(#rival.bag==3)
    for _,player in {carrier,rival} do
        Loot.close(player)
        local sent,_,delivery=Loot.manage(player,"all",0,true,player.seq,1850)
        assert(sent and delivery=="delivered")
        local again,_,duplicate=Loot.manage(player,"all",0,true,player.seq,1851)
        assert(again and not duplicate and not player.core and player.delivered==1)
    end
end
print("PASS: GP-01 ground core during scan, drag and quick pickup, rival claim, owner access and delivery")
