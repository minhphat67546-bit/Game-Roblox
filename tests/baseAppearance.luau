-- Real server callbacks and persisted profiles, with the packaged shelter frames.
local sim=require("./server")(false)
local vector=require("@lune/roblox").Vector3.new
local users={}
local function verify(unit,level)
    local roof=sim.roofs[unit]
    if level==1 then
        assert(not roof or not roof.Parent,unit)
        return
    end
    assert(roof.Level==level and roof.Parent.Name=="Base_"..unit,unit)
    local trim=roof.Parent.Shelter.Trim
    local found,lights={},0
    for _,p in roof.panels do
        assert(p.Parent==roof and p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
        local at=trim.CFrame:PointToObjectSpace(p.CFrame.Position)
        local bottom=at.Y+16.8-p.Size.Y/2
        assert(bottom>12 and math.abs(at.X)+p.Size.X/2<25)
        assert(at.Z-p.Size.Z/2>=-6.5 and at.Z+p.Size.Z/2<15)
        assert(math.abs(at.X)-p.Size.X/2>8.25 or bottom>30.65,"obscured ID")
        if p.lamp then
            assert(p.lamp.Brightness>0 and p.lamp.Range>0)
            lights+=1
        end
        found[p.Name]=true
    end
    assert(found.Eave and found.Cladding and found.RoofWing)
    assert((found.Gallery==true)==(level>=3) and (found.WindowBay==true)==(level>=3))
    assert((found.Skybridge==true)==(level==4) and (found.Beacon==true)==(level==4))
    assert(lights==({0,2,4,5})[level])
end
for id=1,12 do
    local level=(id-1)%4+1
    sim.data["p."..id]={version=1,baseLv=level,cash=if id==5 then 0 else 40000}
    users[id]=sim:join(id)
    verify(users[id].state.unit,level)
end
local function buy(p)
    local desk=sim.markets[p.state.unit].CounterUpgrade
    p.root.Position=desk.CFrame:PointToWorldSpace(vector(0,0,3))
    desk.TradeUpgrade.Triggered.dispatch(p)
    assert(p.state.stall=="upgrade")
    sim:step(sim.time+.1)
    return sim:request(p,"base",0)
end
local p=users[1]
local other=sim.roofs.E
assert(buy(users[5]).baseLv==1)
verify(users[5].state.unit,1)
for i,fee in {1800,7000,23000} do
    local old,cash=sim.roofs.A,p.state.cash
    local state=buy(p)
    assert(state.baseLv==i+1 and state.cash==cash-fee)
    assert(not old or not old.Parent)
    assert(sim.roofs.E==other and other.Parent)
    verify("A",i+1)
end
local top=sim.roofs.A
assert(buy(p).baseLv==4 and sim.roofs.A==top)
sim:leave(p)
assert(not top.Parent)
local replacement=sim:join(13)
assert(replacement.state.unit=="A")
verify("A",1)
sim:leave(users[2])
assert(not other.Parent)
local rejoin=sim:join(1)
assert(rejoin.state.unit=="E" and rejoin.state.baseLv==4)
verify("E",4)
-- An old save may finish after the next occupant has moved in.
sim.beforeUpdate=function(key)
    if key=="p.1" then coroutine.yield(.25) end
end
sim:leave(rejoin)
verify("E",1)
sim.data["p.14"]={version=1,baseLv=2}
assert(sim:join(14).state.unit=="E")
sim:step(sim.time+.5)
verify("E",2)
print("PASS: 12 homes, public roof geometry and lights, fees, refused upgrades, rejoin and delayed release")
