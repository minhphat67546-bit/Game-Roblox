-- GP-01 (#41). Exercise the shipped guidance selector on real server snapshots.
local server=require("./server")
local place=require("./gameplayPlace")
local rb=require("@lune/roblox")
local hud=require("@lune/luau").load(place.StarterPlayer.StarterPlayerScripts.FlightHUD.Source,
    {environment=table.clone(rb)})()
local sim=server(false)
local chests,players={},{}
local bases={}
for _,model in place.Workspace.LastCore:GetDescendants() do
    if not model:IsA("Model") then continue end
    local key=model.Name
    if key:match("^Base_[A-L]$") then bases[key]=model end
    local lid=model:FindFirstChild("Lid")
    if not lid or not sim.lids[key] then continue end
    table.insert(chests,{kind=key:match("^%a+"),key=key,lid=lid,baseCF=lid.CFrame})
end
local function target(p,visited)
    return assert(hud.nearest(p.state,visited,chests,p.root.Position),"no guidance for "..p.state.unit)
end
for i=1,12 do
    local p=sim:join(i)
    local unit=p.state.unit
    assert(not players[unit] and p.state.cells==0)
    local spawn=bases["Base_"..unit].Landing["Spawn_"..unit]
    assert((p.root.Position-spawn.CFrame.Position-rb.Vector3.new(0,4,0)).Magnitude<.01)
    players[unit]=p
end
for i=1,12 do
    local unit=string.char(64+i)
    local p=assert(players[unit])
    local first=target(p,{})
    assert(first.kind=="Outer")
    assert(sim:open(p,"Inner_01").event=="notice")
    assert(sim:open(p,first.key).event=="search",first.key)
    p.startKey=first.key
end
sim:step(25)
for _,p in players do
    local before=p.state
    local after=sim:take(p)
    assert(after.cells==1 and #after.bag==1,p.startKey)
    p.visited={}
    hud.record(p.visited,before,after)
    local nextChest=target(p,p.visited)
    assert(nextChest.kind=="Outer" and nextChest.key~=p.startKey)
    sim:request(p,"close")
    assert(sim:open(p,"Inner_01").event=="notice")
    p.previous=p.state
end
sim:step(300)
for _,p in players do
    p.root.Position=sim.lids[p.startKey].Position
    local now=sim:request(p,"sync")
    hud.record(p.visited,p.previous,now)
    assert(not p.visited[p.startKey] and target(p,p.visited).key==p.startKey)
    assert(sim:open(p,p.startKey).event=="search")
end
sim:step(325)
for _,p in players do
    assert(sim:take(p).cells==2)
    sim:request(p,"close")
    assert(not p.state.active and target(p,{}).kind=="Inner")
    assert(sim:open(p,"Core_01").event=="notice")
    assert(sim:open(p,"Inner_01").event=="search")
    sim:request(p,"close")
end
-- One winner per Core window. Check every locker with a different owner present.
for i=1,12 do
    local unit=string.char(64+i)
    local p=players[unit]
    local t=1800*i
    sim:step(t)
    assert(sim:request(p,"sync").active and target(p,{}).kind=="Core")
    assert(sim:open(p,"Core_01").event=="search")
    sim:step(t+25)
    assert(sim:take(p).core)
    sim:request(p,"close")
    p.root.Position=sim.stores[if unit=="A" then "B" else "A"].Position
    sim:step(t+26)
    assert(sim:request(p,"all",0).core and p.state.delivered==0)
    local desk=sim.stores[unit]
    p.root.Position=desk.Position
    desk.Locker.Triggered.dispatch(p)
    assert(p.state.home and p.state.unit==unit and p.state.event=="locker")
    local seq=p.state.seq
    sim:step(t+27)
    assert(sim:request(p,"all",0,seq).delivered==1 and not p.state.core)
    sim:step(t+28)
    assert(sim:request(p,"all",0,seq).event=="notice" and p.state.delivered==1)
    print("PASS",unit,p.startKey,"0/2 -> 1/2 -> renewal -> 2/2 -> Inner -> Core -> own locker once")
end
