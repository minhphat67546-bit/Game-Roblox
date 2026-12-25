-- #24/#26: exercise the prompt and transfer separately, before the next tick.
-- #35: the four weapon rows use ownership, not loot slots or Index records.
-- All server calls use tests/server's in-memory services and simulated clock.
local server=require("./server")
local v=require("@lune/roblox").Vector3.new

for _,start in {600,3600} do
    local s=server(false)
    local a,b=s:join(1),s:join(2)
    s:step(start-.2)
    assert(#s.drops==0)
    s:step(start)
    local orbital=start==600
    assert(#s.drops==(if orbital then 1 else 3))
    local seen={}
    for _,box in s.drops do
        assert(box.District and not seen[box.District])
        seen[box.District]=true
        assert(if orbital then box.Orbital and not box.Weather else box.Weather and not box.Orbital)
        local prompt=box.prompt
        assert(prompt.MaxActivationDistance==11 and prompt.HoldDuration==.15 and not prompt.RequiresLineOfSight)
    end
    local box=s.drops[1]
    local function approach(offset)
        a.root.Position=box.Position+offset
        box.prompt.Triggered.dispatch(a)
    end
    approach(v(12.1,0,0))
    assert(not a.state.key,"prompt accepted outside radius")
    approach(v(0,12.1,0))
    assert(not a.state.key,"vertical distance ignored")
    -- Synthetic dispatch checks the server tolerance, not prompt visibility.
    approach(v(0,12,0))
    local key=a.state.key
    assert(key and key:match("^Drop_%d+$"),"server rejected 12 studs")
    assert(s:pickup(b,box).key==key)
    s:step(start+20)
    local count=if orbital then 3 else 2
    assert(#a.state.loot==count and #b.state.loot==count)
    a.root.Position=box.Position+v(0,12.1,0)
    local denied=s:take(a)
    assert(not denied.key and #denied.bag==0,"remote ignored movement since open")
    assert(#s:take(b).bag==1 and b.state.bag[1].cond==100)
    assert(#b.state.loot==count-1 and box.Parent)
    local deadline=start+(if orbital then 120 else 300)
    s:step(deadline-.2)
    assert(box.Parent and b.state.key==key)
    s.time=deadline
    approach(v(0,0,0))
    assert(not a.state.key,"expired prompt reopened")
    assert(#s:take(b).bag==1 and not b.state.key,"expired remote granted loot")
    s:step(deadline+1)
    for _,drop in s.drops do assert(not drop.Parent) end
    print("PASS supply radius, movement, partial claim and expiry",start,deadline)
end

do
    local s=server(false)
    local weapons=s.gear.weapons
    local budget=0
    for _,row in weapons do budget+=row[2] end
    -- A worn starter catches reloads that silently restore full durability.
    local worn=weapons[4][4]-3
    s.data["p.3"]={version=1,cash=budget,discovered={LC48=true},durability={["4"]=worn}}
    local p=s:join(3)
    local other=s:join(4)
    local function equip(id)
        s:step(s.time+1)
        local desk=s.markets[p.state.unit].CounterUpgrade
        p.root.Position=desk.CFrame:PointToWorldSpace(v(0,1,4))
        desk.TradeUpgrade.Triggered.dispatch(p)
        return s:request(p,"weapon",id)
    end
    assert(#weapons==4 and p.state.weapon==4)
    for id,row in ipairs(weapons) do
        local key=tostring(id)
        local acquired=equip(id)
        budget-=row[2]
        assert(acquired.weapon==id and acquired.cash==budget and acquired.owned[key])
        s:leave(p)
        p=s:join(3)
        local state=p.state
        assert(state.weapon==id and state.owned[key],"weapon lost on rejoin")
        assert(state.durability["4"]==worn,"starter wear lost on rejoin")
        for bought=1,math.min(id,3) do
            local k=tostring(bought)
            assert(state.owned[k] and state.durability[k]==weapons[bought][4],"prior purchase missing")
        end
        assert(state.cash==budget and #state.bag==0 and state.discovered.LC48)
        for code in state.discovered do assert(code=="LC48","weapon added to Index") end
        assert(weapons[state.weapon][3]==13+id,"wrong weapon icon")
        assert(not other.state.discovered.LC48 and other.state.weapon==4)
    end
    assert(budget==0)
    for id=1,4 do
        local again=equip(id)
        assert(again.weapon==id and again.cash==0,"owned weapon charged again")
    end
    print("PASS four weapon icons, ownership, durability, rejoin, free re-equip and isolated Index")
end
