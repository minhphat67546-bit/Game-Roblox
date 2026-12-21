-- Run from the project root: lune run tests/base12.luau
-- Offline, with the packaged server and the existing tests/server.luau harness.
local server = require("./server")
local vector = require("@lune/roblox").Vector3.new

local function item(id)
    return {name="G2-"..id, value=100+id, x=1, y=1, w=1, h=1, icon=1, grade=1, risk=true}
end

local function train(sim, player, unit)
    local belt = sim.ports["Treadmill_"..unit]
    player.root.Position = belt.Position
    belt.Train.Triggered.dispatch(player)
end

local function counter(sim, player, unit, side)
    local desk = sim.markets[unit]["Counter"..side]
    player.root.Position = desk.CFrame:PointToWorldSpace(vector(0, 0, 3))
    desk["Trade"..side].Triggered.dispatch(player)
end

local function reassignment()
    local sim = server(false)
    local users, oldUnits = {}, {}
    for id = 1, 12 do
        sim.data["p."..id] = {version=1, fitness=id, cash=10000+id, bag={item(id)}}
        users[id] = sim:join(id)
        oldUnits[id] = users[id].state.unit
        train(sim, users[id], oldUnits[id])
        assert(users[id].OnTreadmill)
    end
    sim:step(5.25)
    for id, user in users do
        sim:leave(user) -- leave during an active session after five credited seconds
        assert(not user.OnTreadmill and not user.root.Anchored, oldUnits[id])
    end
    local seen = {}
    for slot = 1, 12 do
        local id = slot % 12 + 1
        local user = sim:join(id)
        local unit, old = user.state.unit, oldUnits[id]
        assert(unit == oldUnits[slot] and unit ~= old and not seen[unit], unit)
        seen[unit] = true
        assert(user.state.fitness.xp == id+5 and not user.state.fitness.started, unit)
        assert(#user.state.bag == 1 and user.state.bag[1].name == item(id).name, unit)
        assert(user.state.cash == 10000+id and user.RespawnLocation.Name == "Spawn_"..unit, unit)
        users[id] = user
    end
    for id, user in users do
        local unit, old = user.state.unit, oldUnits[id]
        train(sim, user, old)
        assert(not user.OnTreadmill and not user.root.Anchored, old)
        for _, side in {"Sell", "Upgrade"} do
            counter(sim, user, old, side)
            assert(not user.state.stall, old..side)
        end
        train(sim, user, unit)
        assert(user.OnTreadmill and user.root.Anchored, unit)
        train(sim, user, unit)
        counter(sim, user, unit, "Sell")
        assert(user.state.stall == "sell", unit)
        local sale = sim:request(user, "sell", {src="bag", i=1})
        local balance = 10000+id+item(id).value
        assert(#sale.bag == 0 and sale.cash == balance, unit.." sale")
        counter(sim, user, unit, "Upgrade")
        assert(user.state.stall == "upgrade", unit)
        sim:step(sim.time + 0.1)
        local upgrade = sim:request(user, "pack", 0)
        assert(upgrade.packLv == 2 and upgrade.cash == balance-sim.gear.packFee[1], unit.." upgrade")
    end
end

-- A delayed release save and competing callbacks in the same simulated instant.
local function claim(winner)
    local sim = server(false)
    sim.data["p.1"] = {version=1, bag={item(1)}, cash=750, fitness=19}
    local donor = sim:join(1)
    local others = {}
    for id = 2, 12 do others[id] = sim:join(id) end
    donor.root.Position = sim.lids.Core_01.Position
    local delayed = false
    sim.beforeUpdate = function(key)
        if key == "p.1" and not delayed then
            delayed = true
            coroutine.yield(1)
        end
    end
    sim:leave(donor)
    local drop = assert(sim.drops[1])
    assert(delayed and #sim.data["p.1"].bag == 1)
    others[13] = sim:join(13)
    assert(others[13].state.unit == donor.state.unit)
    for id = 2, 13 do assert(#sim:pickup(others[id], drop).bag == 0 and drop.Parent) end
    sim:step(1)
    assert(#sim.data["p.1"].bag == 0 and not sim.data["p.1"].lock)
    for offset = 0, 11 do
        local id = 2+(winner-2+offset)%12
        local bag = sim:pickup(others[id], drop).bag
        if id == winner then
            assert(#bag == 1 and bag[1].name == item(1).name and not drop.Parent)
        else
            assert(#bag == 0)
        end
    end
    local holder = others[winner]
    assert(#sim:pickup(holder, drop).bag == 1)
    holder.root.Position = sim.stores[holder.state.unit].Position
    sim:leave(holder)
    local reloaded = sim:join(winner)
    assert(#reloaded.state.bag == 1 and reloaded.state.bag[1].name == item(1).name)
    sim:leave(reloaded)
    local original = sim:join(1).state
    assert(#original.bag == 0 and original.cash == 750 and original.fitness.xp == 19)
end

-- Both paths have the same start, last tick and elapsed time.
-- PlayerRemoving may run before the next 80 ms training tick.
local function exitBoundary()
    local sim = server(false)
    local stopped, exiting = sim:join(1), sim:join(2)
    for _, user in {stopped, exiting} do train(sim, user, user.state.unit) end
    assert(stopped.OnTreadmill and exiting.OnTreadmill)
    sim:step(0.96)
    sim:step(1.01) -- next periodic tick is due at 1.04
    train(sim, stopped, stopped.state.unit)
    sim:leave(stopped)
    sim:leave(exiting)
    local control = sim:join(1).state.fitness.xp
    local actual = sim:join(2).state.fitness.xp
    assert(control == 1, "manual stop control must earn 1 XP")
    assert(actual == control, string.format("at 1.01s: stop then exit = %d XP, direct exit = %d XP", control, actual))
end

local failures = {}
local function test(name, run)
    local ok, err = pcall(run)
    if ok then print("PASS "..name) else
        local result = name..": "..tostring(err)
        warn("FAIL "..result)
        table.insert(failures, result)
    end
end
test("A-L ownership rotation, XP, bag, balance and both transactions", reassignment)
test("contested exit drop, existing resident first", function() claim(2) end)
test("contested exit drop, replacement resident first", function() claim(13) end)
test("XP at disconnect between ticks", exitBoundary)
assert(#failures == 0, table.concat(failures, "\n"))
