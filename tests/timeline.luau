-- Twelve inventories share one server timeline through two red windows and
-- one disaster. Use --realtime to run on a live clock instead of fast steps.
local fs=require("@lune/fs")
local task=require("@lune/task")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local realtime=require("@lune/process").args[1]=="--realtime"
local place=r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local function wrap(parent)
    return {WaitForChild=function(_,key) return parent[key] end}
end
local loaded={}
local function load(obj)
    if not loaded[obj.Name] then
        loaded[obj.Name]=luau.load(obj.Source,{debugName=obj.Name,environment={
            script={Parent=wrap(obj.Parent)},game={GetService=function(_,key)return wrap(place[key])end},
            require=load,
        }})()
    end
    return loaded[obj.Name]
end
local Loot=load(place.ServerScriptService.Loot)
local gear=load(place.ReplicatedStorage.Gear)
local shared,players={},{}
math.randomseed(8311)
for i=1,12 do
    local p=Loot.new()
    p.uid=i
    p.packLv=(i-1)%4+1
    p.autoPack=i%2==0
    players[i]=p
end
local lastSlot,phase,at,redKey,coreOwner,redOwner
local redCount,coreCount,waves,reveals,awards=0,0,0,0,0
local function visit(t)
    local slot,on=Loot.clock(t)
    if slot~=lastSlot then
        for _,p in ipairs(players) do
            assert(not Loot.current(p,t))
            Loot.close(p)
            while #p.bag>0 do
                assert(Loot.manage(p,"sell",{src="bag",i=1},true,p.seq,t))
            end
            if p.core then assert(Loot.manage(p,"all",0,true,p.seq,t)) end
        end
        assert(lastSlot==nil or slot==lastSlot+1)
        lastSlot=slot
        at,phase=t,0
        redKey,coreOwner,redOwner=nil,nil,nil
        local area=Loot.redDrop(shared,slot,math.random)
        if area then
            for key,box in pairs(shared) do
                if box.red and box.slot==slot then redKey=key end
            end
            assert(redKey and on)
        end
        local event=Loot.disaster(slot,math.random)
        if event then
            waves+=1
            for i,site in ipairs(event.sites) do
                assert(Loot.pickup(players[i],site.drop))
                assert(not Loot.pickup(players[i+1],site.drop))
            end
        end
        print(string.format("slot=%02d red=%s disaster=%s awards=%d reveals=%d",slot,tostring(on),tostring(event~=nil),awards,reveals))
    end
    local target=math.floor((t-at)/32)+1
    if target~=phase then
        phase=target
        for _,p in ipairs(players) do
            Loot.close(p)
            p.seen=0
            if phase==1 and on then
                assert(Loot.open(p,shared,redKey,"Outer",t,math.random))
            elseif phase==2 and on then
                assert(p.cells>=2)
                assert(Loot.open(p,shared,"Core_01","Core",t,math.random))
            elseif phase<=2 then
                local active=gear.field.activeWorkshops(slot)
                local pool={}
                for idx=1,16 do table.insert(pool,string.format("Outer_%02d",idx)) end
                for _,w in ipairs(active) do
                    table.insert(pool,string.format("Outer_%02d",16+(w-1)*2+1))
                    table.insert(pool,string.format("Outer_%02d",16+(w-1)*2+2))
                end
                local pick=if phase==1 then p.uid else 13+(p.uid-1)%8
                assert(Loot.open(p,shared,pool[pick],"Outer",t,math.random))
            elseif phase==3 then
                if on then
                    assert(redOwner and coreOwner and not Loot.view(p,shared,t).redArea)
                else
                    assert(not Loot.open(p,shared,"Core_01","Core",t,math.random))
                end
            end
        end
    end
    if phase>2 then return end
    for k=1,#players do
        local p=players[(k+slot+phase+math.floor(t*10))%#players+1]
        local b=Loot.current(p,t)
        if not b then continue end
        local n,glass=Loot.progress(p,t)
        if n==p.seen then continue end
        assert(n>p.seen and t-(at+32*(phase-1))>=b.ends[n]-.0001)
        local s=Loot.view(p,shared,t)
        assert(s.found==n)
        for _,item in ipairs(s.loot) do assert(item.order<=n) end
        assert(#s.shapes==s.total-n)
        for _,rect in s.shapes do
            assert(rect.order>n and not rect.mask and not rect.icon and not rect.grade and not rect.name)
        end
        reveals+=n-p.seen
        p.seen=n
        local it=s.loot[1]
        if not it or (phase==2 and not on and p.cells>=2) then continue end
        local ok=Loot.manage(p,"move",{src="loot",dst="bag",i=1,quick=true,key=b.key,slot=b.slot},false,p.seq,t)
        if not ok then continue end
        awards+=1
        if gear.byIcon[it.icon] then assert(p.discovered["LC"..it.icon]) end
        if b.red then
            assert(not redOwner and it.grade==6 and p.discovered.LC79)
            redOwner=p.uid
            redCount+=1
        elseif b.kind=="Core" then
            assert(p.core)
            if not coreOwner then coreOwner=p.uid coreCount+=1 end
            assert(p.uid==coreOwner)
        end
    end
end
local start,finish=1640,3910
if realtime then
    local now=os.clock()
    repeat
        visit(start+os.clock()-now)
        task.wait(.1)
    until os.clock()-now>=finish-start
else
    for tick=start*10,finish*10 do visit(tick/10) end
end
assert(redCount==2 and coreCount==2 and waves==1)
local delivered=0
for _,p in pairs(players) do delivered+=p.delivered end
assert(delivered==2)
print("PASS: 12 players, 2 exclusive red drops, 2 core deliveries and 1 disaster over 9 cycles")
