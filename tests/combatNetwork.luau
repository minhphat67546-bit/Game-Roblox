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
