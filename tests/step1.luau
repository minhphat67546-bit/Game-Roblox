-- Step 1 verification: shared Outer loot (contested item, stale revision, depletion & 150s regen)
-- and server-wide robbery alerts (jostle, stolen, loss).
local roblox = require("@lune/roblox")
local sim = require("./server")(false)
local v = roblox.Vector3.new

local p1 = sim:join(1)
local p2 = sim:join(2)

-- 1. Both players open Outer_01 at t=1 and scan all items.
sim:step(1)
local s1 = sim:open(p1, "Outer_01")
local s2 = sim:open(p2, "Outer_01")
assert(s1.event == "search" and s2.event == "search" and s1.slot == s2.slot and s1.slot < 0)

sim:step(25)
s1 = sim:request(p1, "sync")
s2 = sim:request(p2, "sync")
local initialCount = #s1.loot
assert(initialCount >= 3 and #s2.loot == initialCount)
local contestedName = s1.loot[1].name
local staleSeq = s2.seq

-- 2. p1 takes item 1; p2's stale seq is rejected and p2 receives updated revision with item 1 gone.
local after1 = sim:request(p1, "move", {src="loot", dst="bag", i=1, quick=true, key=s1.key, slot=s1.slot})
assert(#after1.bag == 1 and after1.bag[1].name == contestedName and after1.cells == 1)
assert(p2.state.seq > staleSeq and #p2.state.loot == initialCount - 1)
local beforeStaleBag = #p2.state.bag
sim:request(p2, "move", {src="loot", dst="bag", i=1, quick=true, key=s2.key, slot=s2.slot}, staleSeq)
assert(#p2.state.bag == beforeStaleBag)

-- 3. p2 takes remaining items until Outer_01 depletes around t=292 (crossing the 300s cycle boundary).
local depleteAt = 292
sim:step(depleteAt)
sim:request(p2, "sync")
for step=1,10 do
    if p2.state.key ~= "Outer_01" or not p2.state.loot or #p2.state.loot == 0 then break end
    depleteAt = 292 + (step - 1) * 0.2
    sim:step(depleteAt)
    local before = #p2.state.loot
    sim:request(p2, "move", {src="loot", dst="bag", i=1, quick=true, key="Outer_01", slot=p2.state.slot})
    if not p2.state.loot or #p2.state.loot == before then break end
end
local stAfter = sim:request(p2, "sync")
assert(stAfter.chests.Outer_01.depleted and math.abs(stAfter.chests.Outer_01.resetAt - (depleteAt + 150)) < 0.001)

-- 4. Across 300s cycle tick and right before resetAt it stays depleted; at resetAt it regenerates.
local resetAt = stAfter.chests.Outer_01.resetAt
sim:step(305)
assert(sim:request(p1, "sync").chests.Outer_01.depleted)
sim:step(resetAt - 0.01)
assert(sim:request(p1, "sync").chests.Outer_01.depleted)
sim:step(resetAt)
local regen = sim:open(p1, "Outer_01")
assert(regen.event == "search" and regen.slot < s1.slot and not regen.chests.Outer_01.depleted)
sim:request(p1, "close")
print("PASS: shared outer contested item, stale seq rejection, depletion across 300s tick and 150s regen")

-- 5. Robbery alert: jostle outside core drops item and broadcasts effect="robbery" (kind="jostle").
local function countAlerts(kind)
    local n = 0
    for _, e in ipairs(sim.effects) do
        if e.effect == "robbery" and e.kind == kind then n += 1 end
    end
    return n
end
p1.root.Position = v(0, 3, 175)
p2.root.Position = v(0, 3, 171)
p1.root.CFrame = roblox.CFrame.new(p1.root.Position, p2.root.Position)
sim:step(450)
local beforeJostle = countAlerts("jostle")
sim:request(p1, "act")
assert(countAlerts("jostle") == beforeJostle + 1)

-- 6. Robbery alert: p1 steals p2's dropped item -> kind="stolen".
local dropPart = sim.drops[#sim.drops]
assert(dropPart and dropPart.prompt)
p1.root.Position = dropPart.Position
local beforeStolen = countAlerts("stolen")
dropPart.prompt.Triggered.dispatch(p1)
assert(countAlerts("stolen") == beforeStolen + 1)
print("PASS: robbery alerts for jostle and stolen pickup")

-- 7. Two-player Outer contention with staggered arrival and mid-scan pickup:
-- removing order 1 or 2 must skip the missing slot for the second viewer instead
-- of leaving s.scan=nil and stalling the HUD on a blank chest.
sim:step(500)
local p3 = sim:join(3)
local o1 = sim:open(p1, "Outer_02")
assert(o1.event == "search" and o1.key == "Outer_02" and o1.total == 3)
sim:step(525)
local o1Ready = sim:request(p1, "sync")
assert(#o1Ready.loot == 3)
local p1CellsBefore = o1Ready.cells
local take1 = sim:take(p1)
assert(take1.cells == p1CellsBefore + 1 and #take1.loot == 2 and take1.loot[1].order == 2)

sim:step(526)
local o2 = sim:open(p2, "Outer_02")
assert(o2.event == "search" and o2.key == "Outer_02" and o2.total == 3)
assert(o2.found == 1, "late viewer must skip already-taken order 1")
assert(#o2.loot == 0 and #o2.shapes == 2 and o2.shapes[1].order == 2)
assert(o2.scan ~= nil and o2.scan.glass == false, "late viewer must keep active scan for order 2")

sim:step(526 + sim.gear.lead + 0.05)
assert(p2.state.found == 1 and p2.state.scan ~= nil and p2.state.scan.glass == true)

sim:step(526.7)
local p2SeqBeforeTake2 = p2.state.seq
local take2 = sim:take(p1)
assert(take2.cells == p1CellsBefore + 1, "second pickup from same outer chest must not award another cell")
assert(#take2.loot == 1 and take2.loot[1].order == 3)
assert(p2.state.event == "search" and p2.state.msg == "Rương vừa thay đổi.")
assert(p2.state.seq > p2SeqBeforeTake2)
assert(p2.state.found == 2, "mid-scan viewer must skip newly-taken order 2")
assert(#p2.state.loot == 0 and #p2.state.shapes == 1 and p2.state.shapes[1].order == 3)
assert(p2.state.scan ~= nil and p2.state.scan.glass == false)

-- 8. Last-item contention: p2 finishes scanning order 3 and empties Outer_02 while p1 watches.
-- Both viewers and non-viewer p3 receive consistent depletion state; p1 gets clean "end" without duplicate clobber.
sim:step(540)
assert(p2.state.found == 3 and #p2.state.loot == 1 and p2.state.loot[1].order == 3 and p2.state.scan == nil)
local p2CellsBefore = p2.state.cells
local p1PreEmptySeq = p1.state.seq
local p1BagBefore = #p1.state.bag
local outer2Slot = p1.state.slot
local takeLast = sim:take(p2)
assert(takeLast.cells == p2CellsBefore + 1, "second player must also earn 1 cell from shared outer chest")
assert(takeLast.key == nil and takeLast.chests.Outer_02.depleted)
assert(p1.state.event == "end" and p1.state.msg == "Rương đã hết.")
assert(p1.state.key == nil and p1.state.chests.Outer_02.depleted and p1.state.claimed.Outer_02)
assert(p3.state.chests.Outer_02.depleted and p3.state.claimed.Outer_02)

sim:step(540.1)
sim:request(p1, "move", {src="loot", dst="bag", i=1, quick=true, key="Outer_02", slot=outer2Slot}, p1PreEmptySeq)
assert(#p1.state.bag == p1BagBefore, "stale seq move after depletion must not duplicate item")
sim:step(540.2)
sim:request(p1, "move", {src="loot", dst="bag", i=1, quick=true, key="Outer_02", slot=outer2Slot})
assert(#p1.state.bag == p1BagBefore, "post-depletion move must not duplicate item")
local reopenEmpty = sim:open(p1, "Outer_02")
assert(reopenEmpty.event == "notice" and reopenEmpty.msg and reopenEmpty.msg:find("Rương trống") and reopenEmpty.key == nil)

-- 9. Direct Loot.manage searchRevision guard when seq still matches before view refresh.
local directWorld = {}
local a, b = sim.loot.new(), sim.loot.new()
a.uid, b.uid = 101, 102
assert(sim.loot.open(a, directWorld, "Outer_03", "Outer", 10, function(lo) return lo end))
assert(sim.loot.open(b, directWorld, "Outer_03", "Outer", 10, function(lo) return lo end))
local slot3 = a.search.slot
local okA = sim.loot.manage(a, "move", {src="loot", dst="bag", i=1, quick=true, key="Outer_03", slot=slot3}, false, a.seq, 35)
assert(okA and #a.bag == 1)
local okB, errB = sim.loot.manage(b, "move", {src="loot", dst="bag", i=1, quick=true, key="Outer_03", slot=slot3}, false, b.seq, 35)
assert(not okB and errB == "Rương vừa thay đổi, hãy chọn lại." and #b.bag == 0 and #directWorld.Outer_03.items == 2)
local viewB = sim.loot.view(b, directWorld, 35)
assert(#viewB.loot == 2 and viewB.loot[1].order == 2)
local okB2 = sim.loot.manage(b, "move", {src="loot", dst="bag", i=1, quick=true, key="Outer_03", slot=slot3}, false, b.seq, 35)
assert(okB2 and #b.bag == 1 and b.bag[1].order == 2)
print("PASS: staggered outer contention, mid-scan skip, clean viewer close, per-player cell award and searchRevision guard")
