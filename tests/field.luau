-- Exercise the encounter code. Only the engine raycast, health, time and
-- network sinks are simulated. Positions and directions use Roblox value types.
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local place=require("./gameplayPlace")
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
    return {
        WaitForChild=function(_,key) return container[key] end,
        FindFirstChild=function(_,key) return container:FindFirstChild(key) end,
    }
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
    FireClient=function(_,who,event) assert(actors[who] and (event.effect=="miss" or event.effect=="whiff")) end,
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
for weapon=0,4 do
    a.weapon=weapon
    a.durability=nil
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
local starter=Loot.new()
assert(starter.weapon==4 and starter.owned["4"] and Loot.weaponDurability(starter,4)==20)
starter.durability["4"]=1
a.weapon=4
a.durability=starter.durability
now+=5
try(80,72)
assert(health.Health==100-Field.combat[4].damage and a.durability["4"]==0 and Loot.activeWeapon(a)==0)
health.Health=100
now+=5
try(80,74)
assert(health.Health==100-Field.combat[0].damage and events[#events].weapon==0 and a.durability["4"]==0)
health.Health=100
starter.bag={{name="Ốc titan",value=200,w=1,h=1,x=1,y=1,icon=2,grade=1,locked=true},{name="Dây đồng",value=200,w=1,h=1,x=2,y=1,icon=1,grade=1}}
starter.cash=100
assert(Loot.manage(starter,"repair",4,true,starter.seq,now))
assert(starter.durability["4"]==20 and starter.cash==0 and #starter.bag==1 and starter.bag[1].locked)
local daggerDead=Loot.new()
daggerDead.bag=values({4200,500})
daggerDead.bag[1].risk=true daggerDead.bag[2].risk=true
local daggerLoss=Loot.loss(daggerDead,true)
assert(daggerLoss and #daggerLoss.items==2)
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
visuals.script={Parent=service(place.StarterPlayer.StarterPlayerScripts)}
visuals.require=function(obj) return luau.load(obj.Source,{environment=visuals})() end
local art=luau.load(place.StarterPlayer.StarterPlayerScripts.ItemModels.Source,
    {environment=visuals,debugName="ItemModels"})()
for _,weapon in ipairs(loadModule(rs.Gear).weapons) do
    local id=weapon[3]
    local model=art.model(id)
    local children=model:GetChildren()
    assert(model~=art.model(id) and (if id==14 then #children>1 else #children>=1))
    if id~=14 then assert(rs:FindFirstChild("WeaponModels"):FindFirstChild("Weapon_"..id)) end
    for _,piece in ipairs(children) do
        assert(piece.Massless and not piece.CanCollide and not piece.CanTouch and not piece.CanQuery)
    end
end
print("PASS: four noncolliding weapon models, independent clones")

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

-- An active temporary shield takes damage first. At the exact deadline it expires.
health.Health=100
b.shield,b.shieldUntil=30,now+20
now+=2 try(120,119)
assert(health.Health==100 and b.shield==18)
now+=2 try(120,119)
assert(health.Health==100 and b.shield==6)
now+=2 try(120,119)
assert(health.Health==94 and b.shield==0)
b.shield,b.shieldUntil=30,now+20
now+=20 try(120,119)
assert(health.Health==82)
print("PASS: shield absorbs 30 damage, remainder hits HP, expires at 20s")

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

-- 03-G1 (PR #21): dispatch the same wire request as the client through LootServer.
-- Adapted for Hoangle whiff broadcast while preserving HP, shield, cooldown and durability checks.
do
    local sim = require("./server")(false)
    local shield = sim.gear.consumables["Lõi giáp tạm"]
    sim.data["p.2"] = {version=1, bag={{
        name=shield.name, icon=shield.icon, x=1, y=1, w=1, h=2, grade=2, cond=100, value=50,
    }}}
    local attacker, defender = sim:join(1), sim:join(2)
    local hum = defender.Character.Humanoid
    local damage = {}
    function hum:TakeDamage(amount)
        table.insert(damage, amount)
        self.Health = math.max(0, self.Health - amount)
    end
    attacker.root.Position = v(0, 3, 80)
    defender.root.Position = v(0, 3, 71.99)
    assert(sim:request(defender, "use", {slot=3}).shield == 30)
    local function swing(t)
        sim:step(t)
        sim:request(attacker, "act")
    end
    local function check(hp, armor, durability, calls)
        assert(hum.Health == hp, "victim HP")
        assert(defender.state.shield == armor, "victim shield")
        assert(attacker.state.durability["4"] == durability, "dagger durability")
        assert(#damage == calls, "TakeDamage call count")
    end
    local priorEffect = defender.effect
    swing(1)
    local miss = attacker.effect
    assert(miss.effect == "miss" and miss.ready == 1.45 and type(miss.msg) == "string")
    assert(not sim.effect and defender.effect and defender.effect.effect == "whiff"
        and defender.effect.actor == attacker.UserId and defender.effect.swingWeapon == 4)
    check(100, 30, 20, 0)
    local whiff = defender.effect
    defender.root.Position = v(0, 3, 72)
    swing(1.39)
    assert(attacker.effect == miss and not sim.effect and defender.effect == whiff)
    check(100, 30, 20, 0)
    swing(miss.ready)
    local hit = sim.effect
    assert(hit.effect == "strike" and hit.weapon == 4 and hit.ready == miss.ready + 0.75)
    assert(hit.actor == attacker.UserId and hit.target == defender.UserId)
    assert(hit.from == attacker.root.Position and hit.to == defender.root.Position and type(hit.msg) == "string")
    check(100, 13, 19, 0)
    for _, t in {miss.ready, miss.ready + 0.1, hit.ready - 0.06} do
        swing(t)
        assert(sim.effect == hit and attacker.effect == miss, "repeat produced feedback")
        check(100, 13, 19, 0)
    end
    swing(hit.ready)
    check(96, 0, 18, 1)
    assert(damage[1] == 4)
    local partialHit = sim.effect
    swing(hit.ready + 0.1)
    assert(sim.effect == partialHit and attacker.effect == miss)
    check(96, 0, 18, 1)
    swing(partialHit.ready)
    check(79, 0, 17, 2)
    assert(damage[2] == 17)
    hum.Health = 1
    swing(sim.effect.ready)
    check(0, 0, 16, 3)
    assert(damage[3] == 17 and sim.effect.msg:find("−1 HP", 1, true))
    print("PASS: 03-G1 act range, whiff + private miss, cooldown replay, shield spill, HP and wear per hit")
end

-- A held relic is cleared before an attack. If the resulting state callback
-- re-enters the encounter, the accepted action must already hold cooldown.
do
    local attacker,ap=actor(901)
    local target,tp,hum=actor(902)
    local profiles={[attacker]=ap,[target]=tp}
    ap.weapon=1
    ap.durability={["1"]=10}
    ap.held=item(200)
    ap.root.Position=v(0,3,80)
    tp.root.Position=v(0,3,75)
    local strikes,calls,reentries=0,0,0
    function hum:TakeDamage(amount) calls+=1 self.Health-=amount end
    local accepted
    accepted=Encounter(profiles,function(plr) return profiles[plr].root end,
        {FireAllClients=function(_,event) assert(event.effect=="strike") strikes+=1 end,
         FireClient=function() error("expected hit") end},
        function(plr)
            if plr==attacker then
                reentries+=1
                assert(ap.nextAction==now+Field.combat[1].cooldown,"cooldown not held at outbound state")
                accepted(attacker)
            end
        end,
        function() error("unexpected drop") end)
    now+=10
    accepted(attacker)
    assert(reentries==2,"both held-relic and wear updates must exercise reentry")
    assert(calls==1 and strikes==1 and hum.Health==100-Field.combat[1].damage and ap.durability["1"]==9,
        string.format("damage calls=%d strikes=%d HP=%d durability=%d",calls,strikes,hum.Health,ap.durability["1"]))
    print("PASS: reentrant state callback cannot duplicate an accepted hit")
end
