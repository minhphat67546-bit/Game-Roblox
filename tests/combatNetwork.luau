-- One server, twelve profile/remote endpoints. No physics or real network.
local sim=require("./server")(false)
local V=require("@lune/roblox").Vector3.new
local players={}
for id=1,12 do
    local p=sim:join(id)
    p.root.Position=V(200+id*20,4,0)
    players[id]=p
end
local actor=players[1]
local function miss(t)
    sim:step(t)
    sim:request(actor,"act")
    local first=actor.effect
    assert(first.effect=="miss" and first.ready==t+.45 and first.swingWeapon==4)
    for id,p in players do
        local e=p.effect
        assert(e.actor==actor.UserId and e.character==actor.Character and e.ready==first.ready)
        if id~=1 then assert(e.effect=="whiff" and e.swingWeapon==4 and not e.msg) end
    end
end
miss(1)
local before={}
for id,p in players do before[id]=p.effect end
sim:step(1.12);sim:request(actor,"act")
for id,p in players do assert(p.effect==before[id]) end
local target=players[2]
actor.root.Position=V(0,4,80);target.root.Position=V(0,4,73)
local hum=target.Character.Humanoid
local calls=0
function hum:TakeDamage(n) calls+=1;self.Health-=n end
sim:step(1.45);sim:request(actor,"act")
local hit=sim.effect
assert(hit.effect=="strike" and hit.swingWeapon==4 and hit.weapon==4 and hit.character==actor.Character)
assert(hit.target==2 and calls==1 and hum.Health==83)
for id,p in players do assert(p.effect==before[id],"unexpected second cue on hit") end
sim:step(1.55);sim:request(actor,"act")
assert(calls==1 and sim.effect==hit)
print("PASS: 12-player miss distribution, no extra hit echo, one damage call, cooldown unchanged")

-- Every equipped weapon: same authoritative hit/miss payload to the actor
-- and observers, one damage call and one durability decrement per hit.
for weapon=1,4 do
    local s=require("./server")(false)
    local key=tostring(weapon)
    s.data["p.101"]={version=1,weapon=weapon,owned={[key]=true},durability={[key]=10}}
    local a,b,c=s:join(101),s:join(102),s:join(103)
    a.root.Position=V(0,4,80)
    b.root.Position=V(0,4,85) -- behind attacker, same zone
    c.root.Position=V(0,4,150) -- observer outside core
    local hum=b.Character.Humanoid
    local damageCalls=0
    function hum:TakeDamage(n) damageCalls+=1 self.Health-=n end
    s:step(1)
    s:request(a,"act")
    assert(a.effect.effect=="miss" and a.effect.swingWeapon==weapon)
    assert(b.effect.effect=="whiff" and c.effect.effect=="whiff")
    assert(b.effect.ready==a.effect.ready and c.effect.ready==a.effect.ready)
    assert(b.effect.character==a.Character and c.effect.character==a.Character)
    assert(damageCalls==0 and a.state.durability[key]==10)
    local whiff=a.effect
    s:step(1.2);s:request(a,"act")
    assert(a.effect==whiff and damageCalls==0)
    b.root.Position=V(0,4,75)
    s:step(1.5);s:request(a,"act")
    local hit=s.effect
    assert(hit.effect=="strike" and hit.weapon==weapon and hit.swingWeapon==weapon)
    assert(hit.character==a.Character and hit.actor==101 and hit.target==102)
    assert(damageCalls==1 and hum.Health==100-s.field.combat[weapon].damage)
    assert(a.state.durability[key]==9)
    s:step(1.6);s:request(a,"act")
    assert(s.effect==hit and damageCalls==1 and a.state.durability[key]==9)
    local strikes=0
    for _,effect in s.effects do if effect.effect=="strike" then strikes+=1 end end
    assert(strikes==1)
    print("PASS R15 mock:",s.field.combat[weapon].label,"miss/observer/hit/duplicate/cooldown/durability")
end
