-- Exercise the shipped encounter code. Only the engine raycast, health, time and
-- network sinks are simulated. Positions and directions use Roblox value types.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local place=roblox.deserializePlace(fs.readFile("LastCore.rbxlx"))
local rs=place.ReplicatedStorage
local server=place.ServerScriptService
local v=roblox.Vector3.new
local now,wall=0,false
local world={}
function world:GetServerTimeNow() return now end
function world:Raycast(_,_,params)
    assert(params.RespectCanCollide and #params.FilterDescendantsInstances==1)
    if wall then return {Instance={IsDescendantOf=function() return false end}} end
    return nil
end

local function service(container)
    return {WaitForChild=function(_,key) return container[key] end}
end
local modules={}
local function loadModule(obj)
    if not modules[obj] then
        local env={
            game={GetService=function(_,name) assert(name=="ReplicatedStorage") return service(rs) end},
            script={Parent=service(obj.Parent)}, require=loadModule, workspace=world,
            RaycastParams={new=function() return {} end}, Enum=roblox.Enum,
        }
        modules[obj]=luau.load(obj.Source,{environment=env,debugName=obj.Name})()
    end
    return modules[obj]
end
local Loot=loadModule(server.Loot)
local Field=loadModule(rs.Field)
local Encounter=loadModule(server.Encounter)
local function item(price,x)
    return {value=price,w=1,h=1,name="A"..price,x=x or 1,y=1,icon=1,grade=1}
end
local function values(prices)
    local list={}
    for i,price in ipairs(prices) do list[i]=item(price,i) end
    return list
end
for _,case in ipairs({
    {{107},107},{{400,200},200},{{300,300,300},300},
    {{100,200,400,900},400},{{200,100,500,700},500},{{101,105,111},105},
    {{600,200,100,700},200},
}) do
    local p=Loot.new()
    p.bag=values(case[1])
    local d=Loot.jostle(p,10)
    assert(#d.items==1 and d.items[1].value==case[2])
    assert(#p.bag==#case[1]-1 and p.seq==1)
end
assert(not Loot.jostle(Loot.new(),1))
print("PASS: mean price, ties, non-integral mean, single and empty bags")

local actors={}
local function actor(uid)
    local plr={DisplayName="Player "..uid,UserId=uid}
    local p=Loot.new()
    local hum={Health=100}
    function hum:TakeDamage(amount) self.Health=math.max(0,self.Health-amount) end
    local character={FindFirstChildOfClass=function(self,cls)
        if cls=="Humanoid" then return hum end
        if cls=="ForceField" then return self.shield end
    end}
    p.character=character
    p.root={Parent=character,CFrame=roblox.CFrame.identity}
    actors[plr]=p
    return plr,p,hum
end
local user,a=actor(1)
local victim,b,health=actor(2)
local drops,events,updates={},{},{}
local remote={
    FireAllClients=function(_,event) table.insert(events,event) end,
    FireClient=function(_,who,event) assert(actors[who] and event.effect=="miss") end,
}
local act=Encounter(actors,function(plr) return actors[plr].root end,remote,
    function(plr,_,reason) table.insert(updates,{plr,reason}) end,
    function(drop,pos) table.insert(drops,{drop,pos}) end)

local function try(z1,z2)
    a.root.Position=v(0,3,z1)
    b.root.Position=v(0,3,z2)
    act(user)
end
b.bag=values({200,1000,2000,800})
b.safe=values({99999})
b.vault=values({70000})
b.core=true
b.weapon=3
b.held=b.bag[2]
local kept=b.bag[3]
try(175,171)
assert(health.Health==100 and #events==1 and #drops==1 and #updates==1)
assert(drops[1][1].items[1].value==1000 and updates[1][1]==victim and updates[1][2]=="jostle")
assert(not b.held and b.core and b.safe[1].value==99999 and b.vault[1].value==70000)
assert(kept==b.bag[2] and kept.x==3 and #b.bag==3)
assert(not Loot.manage(b,"discard",1,false,0,1))
local dropped=drops[1][1]
a.bag={{x=1,y=1,w=6,h=5}}
assert(not Loot.pickup(a,dropped) and #dropped.items==1)
a.bag={}
assert(Loot.pickup(a,dropped) and a.bag[1].value==1000)
assert(not Loot.pickup(b,dropped) and #b.bag==3)
now=1 try(175,171)
now=4 try(175,171)
assert(#drops==1 and health.Health==100)
now=10 try(175,171)
assert(#drops==2 and health.Health==100)
print("PASS: no outer damage, safe/vault/core retained, immunity, stale request, one pickup")

for _,pair in {{122,120},{-120,-122},{174,175},{175,165},{120,121}} do
    now+=12 try(pair[1],pair[2])
end
wall=true
now+=12 try(175,171)
now+=12 try(50,48)
wall=false
b.character.shield=true
now+=12 try(50,48)
b.character.shield=false
b.dead=true
now+=12 try(50,48)
b.dead=false
a.search={}
now+=12 try(50,48)
a.search=nil
assert(#events==2 and #drops==2 and health.Health==100)
assert(Field.inCore(v(120,0,0)) and not Field.inCore(v(121,0,0)))
print("PASS: both directions across boundary, wall, facing, range, force field, death and search")

a.held=a.bag[1]
for weapon=0,3 do
    a.weapon=weapon
    local stats=Field.combat[weapon]
    now+=5
    try(80,80-stats.range-1)
    assert(health.Health==100)
    now+=1
    try(80,80-stats.range)
    assert(health.Health==100-stats.damage and events[#events].weapon==weapon and not a.held)
    now+=stats.cooldown*.9
    try(80,78)
    assert(health.Health==100-stats.damage)
    health.Health=100
end
local third,c=actor(3)
c.root.Position=v(0,3,79)
now+=3 try(80,75)
assert(events[#events].target==third.UserId and #drops==2)
local dead=Loot.new()
dead.bag=values({4200,500,700,900})
dead.bag[1].risk=true dead.bag[2].risk=true
dead.weapon=1 dead.core=true
local loss=Loot.loss(dead,true)
assert(loss.core and #loss.items==1 and loss.items[1].value==500)
assert(#dead.bag==3 and not dead.core and table.find(dead.bag,loss.items[1])==nil)
print("PASS: core melee, sword, staff, bow, nearest target, cooldowns and death protection")

local function low(lo) return lo end
local function high(_,hi) return hi end
for i=0,36 do
    local wave=Loot.disaster(i,low)
    assert((wave~=nil)==(i==12 or i==24 or i==36))
end
for i,roll in {low,high} do
    local wave=Loot.disaster(12,roll)
    assert(wave.kind==i and #wave.sites==3)
    local seen={}
    for _,site in wave.sites do
        assert(not seen[site.district] and site.drop.slot==12)
        seen[site.district]=true
        assert(not Field.inCore(v(site.x,2,site.z)) and #site.drop.items==2)
        local p=Loot.new()
        assert(Loot.pickup(p,site.drop) and #p.bag==2)
        assert(not Loot.pickup(p,site.drop))
    end
end
print("PASS: hourly slots, both events, distinct sites outside core, single-use supplies")

-- Build the shop weapons through the same local model cache as the client.
local visuals=table.clone(roblox)
local services={
    ReplicatedStorage=service(rs),
    Players={PlayerAdded={Connect=function() end},GetPlayers=function() return {} end},
}
visuals.game={GetService=function(_,key) return services[key] end}
local art=luau.load(place.StarterPlayer.StarterPlayerScripts.ItemModels.Source,
    {environment=visuals,debugName="ItemModels"})()
for _,weapon in ipairs(loadModule(rs.Gear).weapons) do
    local id=weapon[3]
    local model=art.model(id)
    assert(model~=art.model(id) and #model:GetChildren()>1)
    for _,piece in ipairs(model:GetChildren()) do
        assert(piece.Massless and not piece.CanCollide and not piece.CanTouch and not piece.CanQuery)
    end
end
print("PASS: three noncolliding weapon models, independent clones")

-- GP-04: test the two timers independently, including both exact boundaries.
actors[third]=nil
a.weapon=0
b.bag=values({400,200})
b.bag[2].locked=true
b.protectedUntil=nil
now=200
try(125,121)
assert(#drops==3 and drops[3][1].items[1].locked and b.protectedUntil==210 and a.nextAction==203)
b.protectedUntil=nil -- isolate the attacker's timer
now=202.999 try(125,121)
assert(#drops==3 and health.Health==100)
now=203 try(125,121)
assert(#drops==4 and #b.bag==0 and health.Health==100)
b.bag=values({300})
now=212.999 try(125,121)
assert(#drops==4 and b.protectedUntil==213)
a.nextAction=nil -- ignore the short miss cooldown
now=213 try(125,121)
assert(#drops==5 and health.Health==100)
assert(Field.inCore(v(119,3,0)) and Field.inCore(v(120,3,0)) and not Field.inCore(v(121,3,0)))
now+=4 try(121,119)
assert(health.Health==100)
now+=1 try(120,119)
assert(health.Health==88)
print("PASS: GP-04 locked tie, 3s attack, 10s shield, 119/120/121 stud boundary")

-- 100 HP, no regeneration. First hit at t=0, all later hits exactly on cooldown.
for weapon=0,3 do
    a.weapon=weapon
    local stats=Field.combat[weapon]
    for _,range in {2,stats.range} do
        health.Health=100
        now+=5
        local start,hits=now,0
        repeat
            local before=health.Health
            try(80,80-range)
            assert(health.Health==math.max(0,before-stats.damage))
            hits+=1
            if health.Health>0 then now=a.nextAction end
        until health.Health==0
        assert(hits==math.ceil(100/stats.damage))
        assert(math.abs(now-start-(hits-1)*stats.cooldown)<0.0001)
        local defeated=Loot.new()
        defeated.bag=values({100,400,200,300})
        defeated.weapon=weapon
        for _,it in defeated.bag do it.risk=true end
        local pack=Loot.loss(defeated,true)
        assert(#defeated.bag==weapon and #pack.items==4-weapon)
        for i,it in defeated.bag do assert(it.value==500-i*100) end
        print(string.format("GP-04 %s range=%d hits=%d time=%.2fs kept=%d",stats.label,range,hits,now-start,#defeated.bag))
    end
end

-- TODO 24. Both characters move in the core. Mirror roles and weapon tier.
-- Fixed 0.20 s aim lag, a lateral weave and deterministic starting phases.
-- Each actor fires as soon as the server permits. No regen, healing or walls.
do
    local trials=120
    local function run(weapon,distance,reverse)
        local source,attacker,attackerHP=actor(9)
        local dest,defender,defenderHP=actor(10)
        if reverse then
            source,dest=dest,source
            attacker,defender=defender,attacker
            attackerHP,defenderHP=defenderHP,attackerHP
        end
        local duel={[source]=attacker,[dest]=defender}
        local strike=Encounter(duel,function(plr)return duel[plr].root end,
            {FireAllClients=function()end,FireClient=function()end},
            function()end,function() error("unexpected jostle in core") end)
        local tries,hits,downs,seconds=0,0,0,0
        attacker.weapon=weapon
        defender.weapon=if reverse then 3 else 0
        for k=1,trials do
            local phase=2*math.pi*k/trials
            local function path(t)
                return v(7*math.sin(1.9*t+phase),3,45-distance+3*math.sin(1.31*t+phase))
            end
            attackerHP.Health,defenderHP.Health=100,100
            local start=now+5
            now=start
            while now-start<=20 do
                local t=now-start
                local pos=v(6*math.sin(t*1.4),3,45)
                attacker.root.Position=pos
                attacker.root.CFrame=roblox.CFrame.lookAt(pos,path(t-.2))
                defender.root.Position=path(t)
                local before=defenderHP.Health
                strike(source)
                tries+=1
                if defenderHP.Health<before then hits+=1 end
                if defenderHP.Health<=0 then downs+=1 seconds+=t break end
                assert(attacker.nextAction>now)
                now=attacker.nextAction
            end
        end
        return tries,hits,downs,seconds
    end
    for weapon=0,3 do
        for _,distance in {5,25} do
            local tries,hits,downs,seconds=run(weapon,distance,false)
            local t,h,d,s=run(weapon,distance,true)
            assert(tries==t and hits==h and downs==d and math.abs(seconds-s)<.01)
            assert(hits<=tries and downs<=trials)
            if distance==25 and weapon<3 then assert(hits==0) end
            print(string.format("Moving %s %d stud | %d/%d hits | %d/%d down | %s",
                Field.combat[weapon].label,distance,hits,tries,downs,trials,
                downs>0 and string.format("%.2fs",seconds/downs) or "n/a"))
        end
    end
    print("PASS: moving targets, near/far, 120 start phases, swapped starter and equipped defender")
end
