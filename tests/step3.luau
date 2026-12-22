-- Step 3 verification: 4 mid-ring shared contested clusters (N/E/S/W) for 12 bases A-L,
-- rotating 2 opposite offshore workshops per cycle, Red Drop override and HUD/Minimap state.
local r = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local server = require("./server")
local sim = server(false)
local Field, cfg, Loot = sim.field, sim.gear, sim.loot

-- 1. Verify 4 mid-ring clusters cover all 16 Outer_01..16 chests and all 12 bases A-L cleanly.
assert(#Field.clusters == 4)
local seenChests, seenBases = {}, {}
for _, cl in ipairs(Field.clusters) do
    assert(#cl.chests == 4 and #cl.bases == 3)
    for _, key in ipairs(cl.chests) do
        assert(not seenChests[key] and Field.clusterForChest(key) == cl)
        seenChests[key] = true
    end
    for _, unit in ipairs(cl.bases) do
        assert(not seenBases[unit] and Field.clusterForBase(unit) == cl)
        seenBases[unit] = true
    end
end
for i = 1, 16 do assert(seenChests[string.format("Outer_%02d", i)]) end
for i = 17, 32 do assert(not Field.clusterForChest(string.format("Outer_%02d", i))) end
for i = 65, 76 do assert(seenBases[string.char(i)]) end

-- 2. Verify live cluster readiness & depletion tracking across two contending players.
local p1 = sim:join(1)
local p2 = sim:join(2)
sim:step(1)
local function clusterById(state, id)
    for _, cl in ipairs(state.clusters) do
        if cl.id == id then return cl end
    end
end
assert(clusterById(p1.state, "N").ready == 4 and clusterById(p1.state, "N").depleted == 0)
sim:open(p1, "Outer_01")
sim:open(p2, "Outer_01")
sim:step(25)
assert(#sim:take(p1).bag == 1)
for i = 1, 5 do
    if not p2.state.key then break end
    sim:step(25 + i * 0.2)
    sim:take(p2)
end
local northAfter = clusterById(sim:request(p1, "sync"), "N")
assert(northAfter.ready == 3 and northAfter.depleted == 1 and northAfter.nextResetAt ~= nil)

-- 3. Verify 2 opposite offshore workshops rotate across 4 consecutive cycles covering all 8 workshops.
local seenWorkshops = {}
for slot = 0, 3 do
    local pair = Field.activeWorkshops(slot)
    assert(#pair == 2 and pair[2] - pair[1] == 4, "active workshops must be opposite pairs")
    for _, w in ipairs(pair) do
        assert(not seenWorkshops[w])
        seenWorkshops[w] = true
    end
end
for w = 1, 8 do assert(seenWorkshops[w], "every workshop must activate once per 4 cycles") end

-- At slot=0 (t=26), active workshops are 1 (Outer_17/18) and 5 (Outer_25/26).
assert(p1.state.activeWorkshops[1] == 1 and p1.state.activeWorkshops[2] == 5)
assert(not p1.state.closedWorkshops.Outer_17 and not p1.state.closedWorkshops.Outer_25)
assert(p1.state.closedWorkshops.Outer_19 and p1.state.closedWorkshops.Outer_21 and p1.state.closedWorkshops.Outer_31)
assert(sim:open(p1, "Outer_17").event == "search")
local denied = sim:open(p2, "Outer_19")
assert(denied.event == "notice" and denied.msg and denied.msg:find("tạm đóng") and not denied.key)

-- Cycle rotates to slot=1 (t=300): active workshops become 2 (Outer_19/20) and 6 (Outer_27/28).
-- p1's open search in Outer_17 must close cleanly, while Outer_19 and Outer_27 now open!
sim:step(300.1)
assert(not p1.state.key, "search in newly-closed workshop must end on cycle rotation")
assert(p1.state.activeWorkshops[1] == 2 and p1.state.activeWorkshops[2] == 6)
assert(p1.state.closedWorkshops.Outer_17 and not p1.state.closedWorkshops.Outer_19 and not p1.state.closedWorkshops.Outer_27)
assert(sim:open(p1, "Outer_17").event == "notice")
assert(sim:open(p1, "Outer_19").event == "search")
assert(sim:open(p2, "Outer_27").event == "search")
sim:request(p1, "close")
sim:request(p2, "close")

-- 4. Red Drop override: even if LC79 rolls in a rotated-closed workshop, it must stay openable.
local redWorld = {}
-- slot = 6 -> slot % 4 == 2 -> active workshops are {3, 7}; roll index = 17 (Workshop 1, closed!).
Loot.redDrop(redWorld, 6, function(lo, hi)
    if hi == 100 then return 50 end
    return 17
end)
assert(redWorld.Outer_17 and redWorld.Outer_17.red)
local hunter = Loot.new()
hunter.uid = 99
assert(Loot.open(hunter, redWorld, "Outer_17", "Outer", 1800, function(lo) return lo end),
    "Red Drop inside a closed workshop must still be claimable")
local redView = Loot.view(hunter, redWorld, 1800)
assert(not redView.closedWorkshops.Outer_17 and redView.redArea == cfg.areas[9])

-- 5. FlightHUD.nearest skips closed workshops and guides to open mid-ring/active chests.
local place = r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local hudEnv = table.clone(r)
hudEnv.Instance = {new = function(cls, parent) return {ClassName = cls, Parent = parent} end}
local FlightHUD = luau.load(place.StarterPlayer.StarterPlayerScripts.FlightHUD.Source, {environment = hudEnv, debugName = "FlightHUD"})()
local mockChests = {
    {key = "Outer_19", kind = "Outer", lid = {Parent = true, Position = r.Vector3.new(10, 4, 0)}},
    {key = "Outer_01", kind = "Outer", lid = {Parent = true, Position = r.Vector3.new(100, 4, 0)}},
}
local chosen = FlightHUD.nearest({cells = 0, active = false, claimed = {}, closedWorkshops = {Outer_19 = true}}, {}, mockChests, r.Vector3.zero)
assert(chosen and chosen.key == "Outer_01", "nearest guide must ignore closed workshops")
print("PASS: Step 3 four mid-ring clusters (N/E/S/W), rotating 2 opposite workshops, cycle close, Red Drop override and HUD nearest filter")
