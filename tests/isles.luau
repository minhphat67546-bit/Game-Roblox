-- Use the packaged server, real spawn/market transforms and twelve distinct profiles.
local server=require("./server")
local sim=server(false)
local vector=require("@lune/roblox").Vector3.new
local cfg=sim.gear
local users,occupied={},{}
assert(#cfg.isles==8 and #cfg.labels==32 and cfg.areas[cfg.innerArea]=="Phòng máy")
assert(cfg.areas[cfg.coreArea]=="Lõi năng lượng" and #cfg.collection==32)
for i=1,12 do
    local p=sim:join(i)
    local unit=p.state.unit
    assert(unit:match("^[A-L]$") and not occupied[unit] and p.RespawnLocation.Name=="Spawn_"..unit)
    assert((p.root.Position-p.RespawnLocation.CFrame.Position).Magnitude==4)
    local original=p.root.Position
    p.Character.Humanoid.Died.dispatch()
    sim:spawn(p)
    assert(p.state.unit==unit and (p.root.Position-original).Magnitude<.01)
    occupied[unit]=p
    users[i]=p
end
assert(sim:join(13).kicked:find("12 căn cứ"))
for i,p in users do
    local unit=p.state.unit
    local other=users[i%12+1].state.unit
    for _,u in {other,unit} do
        for _,side in {"Sell","Upgrade"} do
            local desk=sim.markets[u]["Counter"..side]
            p.root.Position=desk.CFrame:PointToWorldSpace(vector(0,0,3))
            desk["Trade"..side].Triggered.dispatch(p)
            assert(p.state.stall==(if u==unit then string.lower(side) else nil))
            sim:request(p,"close")
        end
        p.root.Position=sim.stores[u].Position
        sim.stores[u].Locker.Triggered.dispatch(p)
        assert((p.state.event=="locker")==(u==unit))
    end
    assert(sim:open(p,"Outer_17").event=="search")
end
sim:step(26)
local taken,sawLens=0,false
for _,p in users do
    local s=sim:take(p)
    if #s.bag==1 then
        taken+=1
        assert(s.cells==1)
        if s.bag[1].name=="Thấu kính sao" then sawLens=true end
    end
    sim:request(p,"close")
end
assert(sawLens and taken>=3 and taken<=5)
assert(users[1].state.chests.Outer_17.depleted)
print("PASS: twelve simultaneous A-L homes and respawns, owner-only shops and lockers, shared outer pickups and full-server limit")
-- Inactive workshop in cycle 0 (e.g. workshop 2 = Outer_19) must be rejected cleanly.
local closedTry=sim:open(users[1],"Outer_19")
assert(closedTry.event=="notice" and closedTry.msg and closedTry.msg:find("tạm đóng") and closedTry.closedWorkshops.Outer_19)
for slotIdx=0,3 do
    if slotIdx>0 then sim:step(slotIdx*300+1) end
    local pair=sim.field.activeWorkshops(slotIdx)
    for _,isleIdx in ipairs(pair) do
        local isle=cfg.isles[isleIdx]
        for _,key in {isle.first,isle.second} do
            local lid=sim.lids[key]
            local pos=lid.Position
            local index=tonumber(key:sub(-2))
            local front=lid.CFrame:PointToWorldSpace(vector(0,0,6))
            assert(cfg.atWorkshop(index,front,vector(0,0,6)))
            assert(not cfg.atWorkshop(index,pos,vector(0,0,-2)))
            assert(not cfg.atWorkshop(index,vector(isle.x*448,4,isle.z*448),vector(0,0,5)))
            if slotIdx==0 and key=="Outer_17" then
                assert(users[1].state.chests.Outer_17.depleted)
                continue
            end
            local s=sim:open(users[1],key)
            assert(s.event=="search" and s.label==cfg.areas[isle.area].."  /  "..cfg.labels[tonumber(key:sub(-2))],key.." got "..tostring(s.label))
            sim:step(sim.time+12)
            local items=users[1].state.loot
            local it=items[1]
            assert(it.name==cfg.spec[isle.area][1] and it.grade==2 and it.baseValue==math.round(cfg.spec[isle.area][2]*.55) and it.value==cfg.valuedPrice(it.baseValue,it.cond))
            local n=0
            for row in cfg.pix[it.icon]:gmatch("[^/]+") do
                assert(#row==8)
                for symbol in row:gmatch("%a") do assert(cfg.palette[symbol]) end
                n+=1
            end
            assert(n==8)
            sim:request(users[1],"close")
        end
    end
end
local p=occupied.L
-- Workshop 8 (Outer_31, Outer_32) is active in slotIdx=3 (current cycle).
local startBag=#p.state.bag
for _,key in {"Outer_31","Outer_32"} do
    assert(sim:open(p,key).event=="search")
    sim:step(sim.time+17)
    sim:take(p)
    sim:request(p,"close")
end
local expectedBag=startBag+2
assert(#p.state.bag==expectedBag)
p.root.Position=sim.stores.L.Position
sim:step(sim.time+.1)
local saved=sim:request(p,"all",0)
assert(#saved.vault==expectedBag and #saved.bag==0,tostring(saved.msg))
sim:leave(p)
assert(sim.gallery.Gallery_L==nil)
local replacement=sim:join(14)
assert(replacement.state.unit=="L" and #replacement.state.vault==0)
sim:leave(replacement)
local returned=sim:join(p.UserId)
assert(returned.state.unit=="L" and #returned.state.vault==expectedBag)
local wave=sim.loot.disaster(12,function(_,hi) return hi end)
assert(#wave.sites==#sim.field.dropRing)
for _,site in wave.sites do
    assert(math.abs(math.sqrt(site.x^2+site.z^2)-sim.field.dropRadius)<.01)
end
print("PASS: all 16 indoor chests across 4 rotating cycles, 8 themed items, refill ownership, profile rejoin, symmetric Core-ring supplies")
