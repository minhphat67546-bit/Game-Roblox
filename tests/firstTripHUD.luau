-- GP-01. In-memory server, actual place anchors, no pathfinding or device claims.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local place=require("./gameplayPlace")
local source=fs.readFile("src/client/FlightHUD.luau")
if table.find(require("@lune/process").args,"--packaged") then
    assert(place.StarterPlayer.StarterPlayerScripts.FlightHUD.Source==source,"stale FlightHUD")
end
local hud=require("@lune/luau").load(source,{environment=table.clone(rb)})()
local sim=require("./server")(false)
local chests={}
for _,model in place.Workspace.LastCore:GetDescendants() do
    if not model:IsA("Model") or not sim.lids[model.Name] then continue end
    table.insert(chests,{key=model.Name,kind=model.Name:match("^%a+"),lid=model.Lid,baseCF=model.Lid.CFrame})
end
local a,b=sim:join(1),sim:join(2)
local visited={[a]={},[b]={}}
for n,key in {"Outer_01","Outer_02"} do
    sim:step(30*n)
    for _,p in {a,b} do assert(sim:open(p,key).event=="search") end
    sim:step(30*n+20)
    for _,p in {a,b} do
        local old=p.state
        local s=sim:take(p)
        assert(s.cells==n)
        hud.record(visited[p],old,s)
        local goal=assert(hud.nearest(s,visited[p],chests,p.root.Position))
        assert(visited[p][key] and goal.key~=key and goal.kind==(if n==1 then "Outer" else "Inner"))
        sim:request(p,"close")
    end
end
print("PASS: 0/2 to 1/2 switches chest, 2/2 targets machine room before Core")
local old=a.state
sim:step(301)
local renewed=sim:open(a,"Outer_01")
hud.record(visited[a],old,renewed)
assert(not visited[a].Outer_01 and visited[b].Outer_01)
sim:request(a,"close")
sim:step(1800)
for _,p in {a,b} do
    local s=sim:open(p,"Core_01")
    assert(s.active and hud.nearest(s,visited[p],chests,p.root.Position).kind=="Core")
end
sim:step(1830)
assert(sim:take(a).core)
local lost=sim:take(b)
assert(not lost.core and lost.claimed.Core_01 and lost.active)
local nextGoal=assert(hud.nearest(lost,visited[b],chests,b.root.Position),"no guidance for second player after Core claimed")
assert(nextGoal.kind=="Inner" and not lost.claimed[nextGoal.key])
print("PASS: 300s renewal, active Core, second client gets an available machine room")
