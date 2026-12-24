-- Issue #35. Execute the shipped catalog and acquisition path. No Roblox services.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local rs,ss=place.ReplicatedStorage,place.ServerScriptService
local function children(o) return {WaitForChild=function(_,n) return o[n] end} end
local profiles={}
local db={}
function db:UpdateAsync(key,update)
    local nextValue=assert(update(profiles[key]))
    -- A round trip prevents live tables from masquerading as persisted data.
    profiles[key]=serde.decode("json",serde.encode("json",nextValue))
    return nextValue
end
local services={ReplicatedStorage=children(rs),RunService={IsStudio=function() return false end},
    DataStoreService={GetDataStore=function() return db end}}
local game={PlaceId=1,JobId="offline-art-test",GetService=function(_,k) return assert(services[k],k) end}
local loaded={}
local function run(m)
    if not loaded[m] then
        loaded[m]=luau.load(m.Source,{debugName=m.Name,environment={
            script={Parent=children(m.Parent)},game=game,require=run}})()
    end
    return loaded[m]
end
local gear,loot,career=run(rs.Gear),run(ss.Loot),run(ss.Career)
local journal=run(place.StarterPlayer.StarterPlayerScripts.Journal)
local rows,known,rolls={},{},{}
local function add(group,key,row,grade,entry)
    local name,id=row[1],row[5]
    assert(gear.pix[id] and gear.pix[id]:find("%a"),name)
    assert(not known[name],"duplicate item name: "..name)
    known[name]=true
    local code=entry and entry.code
    if code then
        assert(code=="LC"..id and gear.byIcon[id]==entry,code)
    else
        assert(not gear.byIcon[id] and not rs.ItemArt:FindFirstChild("LC"..id),name)
    end
    table.insert(rows,{group=group,key=key,name=name,icon=id,code=code,grade=gear.grades[grade],
        chest=entry and entry.chest,w=row[3],h=row[4],value=row[2],pix=entry and entry.pix})
end
local function enter(uid)
    local p=loot.new()
    p.uid=uid
    assert(career.enter(p) and p.persist)
    return p
end
local function acquire(item,code)
    local uid=1000+#rows
    local p=enter(uid)
    local pack={items={item}}
    assert(loot.pickup(p,pack) and #pack.items==0 and not loot.pickup(p,pack))
    assert(career.save(p,true))
    p.bag={};p.discovered={}
    local saved=enter(uid)
    local state=loot.view(saved,{},1811)
    assert(#state.bag==1 and state.bag[1].icon==item.icon and state.bag[1].name==item.name,item.name)
    assert(journal.progress(gear,state.discovered)==(if code then 1 else 0),item.name)
    if code then
        assert(state.discovered[code] and gear.byIcon[state.bag[1].icon].code==code,code)
    end
    assert(career.save(saved,true))
end
for _,entry in ipairs(gear.collection) do
    add("Index","Gear.byIcon["..entry.row[5].."]",entry.row,entry.grade,entry)
    local key=entry.chest
    local it
    if key=="RedDrop" then
        local world={}
        assert(loot.redDrop(world,6,function(lo) return lo end))
        it=world.Outer_01.items[1]
    else
        local first=(rolls[key] or 0)+1
        rolls[key]=first-1+entry.weight
        it=loot.collection(key,key:match("^%a+"),function(lo,hi)
            return if hi==10000 then first else lo
        end)
    end
    assert(it and it.name==entry.row[1] and it.icon==entry.row[5] and it.grade==entry.grade,entry.code)
    acquire(it,entry.code)
end
local function ordinary(group,key,row,grade)
    add(group,key,row,grade)
    acquire({name=row[1],value=row[2],w=row[3],h=row[4],icon=row[5],grade=grade})
end
for grade,pool in ipairs(gear.items) do
    for i,row in ipairs(pool) do ordinary("items","Gear.items["..grade.."]["..i.."]",row,grade) end
end
for i,row in ipairs(gear.spec) do
    ordinary("spec","Gear.spec["..i.."]",row,if i==gear.coreArea then 4 elseif i==gear.innerArea then 3 else 2)
end
-- Weapon inventory uses a different schema and has no LC discovery code.
for i,row in ipairs(gear.weapons) do
    add("weapons","Gear.weapons["..i.."]",{row[1],nil,nil,nil,row[3]})
end
for name,slot in pairs(gear.consumables) do
    local found=false
    for _,row in ipairs(rows) do
        if row.name==name then assert(row.icon==slot.icon,name);found=true end
    end
    assert(found,name)
end
if table.find(require("@lune/process").args,"--json") then
    print(serde.encode("json",rows))
else
    print("PASS",#gear.collection,"LC codes,",#rows-#gear.weapons,"loot pickups, saves, reloads and Index checks,",#gear.weapons,"weapon icons")
end
