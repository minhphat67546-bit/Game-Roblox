-- Step 2 verification: 35s pre-drop warning (DropBeacon + HUD incomingDrops),
-- 1.5s server-verified hold duration on contested drops, and symmetric Core-ring landing.
local r = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local server = require("./server")
local sim = server(false)
local Field = sim.field
local v = r.Vector3.new

-- 1. Constants & symmetric Core-ring drop plazas.
assert(Field.dropLead >= 30 and Field.dropLead <= 45, "drop lead must be 30-45s")
assert(Field.dropHold > 0.15 and Field.dropHold >= 1.0, "contested drop hold must exceed 0.15s")
assert(#Field.dropRing == 4)
for i, site in ipairs(Field.dropRing) do
    local rad = math.sqrt(site.x ^ 2 + site.z ^ 2)
    assert(math.abs(rad - Field.dropRadius) < 0.01)
    assert(not Field.inCore(v(site.x, 3, site.z)), "drop plazas sit just outside PvP core")
    local nextSite = Field.dropRing[i % #Field.dropRing + 1]
    local dot = (site.x * nextSite.x + site.z * nextSite.z) / (rad * rad)
    assert(math.abs(dot) < 0.01, "plazas must be 90 degrees apart")
end

-- 2. Join players and verify 35s pre-drop warning -> DropBeacon -> landing lifecycle.
local p1 = sim:join(1)
local p2 = sim:join(2)
sim:step(600)
assert(#sim.beacons == 1 and sim.beacons[1].Parent, "orbital warning beacon must spawn at t=600")
assert(#sim.drops == 0, "crate must not land before 35s lead expires")
assert(p1.state.incomingDrops and #p1.state.incomingDrops == 1)
local inc = p1.state.incomingDrops[1]
assert(math.abs(inc.landAt - (600 + Field.dropLead)) < 0.01 and inc.orbital)
local sawEffect = false
for _, e in ipairs(sim.effects) do
    if e.effect == "dropIncoming" and e.lead == Field.dropLead then sawEffect = true end
end
assert(sawEffect, "dropIncoming broadcast missing")

-- Late joiner during the warning window also receives incomingDrops.
sim:step(620)
local late = sim:join(3)
assert(late.state.incomingDrops and #late.state.incomingDrops == 1)
assert(#sim.drops == 0 and sim.beacons[1].Parent)

sim:step(600 + Field.dropLead - 0.1)
assert(#sim.drops == 0 and sim.beacons[1].Parent)

sim:step(600 + Field.dropLead)
assert(#sim.drops == 1 and sim.drops[1].Orbital and sim.drops[1].Parent)
assert(not sim.beacons[1].Parent, "warning beacon must clean up upon landing")
assert(not p1.state.incomingDrops, "incomingDrops must clear after landing")
local pack = sim.drops[1]
assert(pack.prompt.HoldDuration == Field.dropHold)
assert(math.abs(math.sqrt(pack.Position.X ^ 2 + pack.Position.Z ^ 2) - Field.dropRadius) < 0.01)

-- 3. Server-side hold duration verification against spoofed / short / stale / far triggers.
p1.root.Position = pack.Position
pack.prompt.Triggered.dispatch(p1)
assert(p1.state.event == "notice" and p1.state.msg and p1.state.msg:find("giữ nút mở") and not p1.state.key,
    "instant trigger without hold must be rejected")

-- Too-short hold (0.4s < 1.3s minimum)
sim:beginHold(p1, pack)
sim:step(sim.time + 0.4)
sim:finishHold(p1, pack)
assert(p1.state.event == "notice" and not p1.state.key, "short hold must be rejected")

-- Abandoned stale hold (released 0.5s before spoofed Triggered)
sim:beginHold(p1, pack)
sim:step(sim.time + Field.dropHold)
pack.prompt.PromptButtonHoldEnded.dispatch(p1)
sim:step(sim.time + 0.5)
pack.prompt.Triggered.dispatch(p1)
assert(p1.state.event == "notice" and not p1.state.key, "stale abandoned hold must be rejected")

-- Out of range trigger
sim:beginHold(p1, pack)
sim:step(sim.time + Field.dropHold)
p1.root.Position = pack.Position + v(25, 0, 0)
pack.prompt.PromptButtonHoldEnded.dispatch(p1)
pack.prompt.Triggered.dispatch(p1)
assert(not p1.state.key, "out-of-range trigger must be rejected")

-- Legitimate 1.5s hold succeeds and exposes pristine 100% loot
local opened = sim:pickup(p2, pack)
assert(opened.event == "search" and opened.key and #opened.shapes == 3)
sim:step(sim.time + 20)
local taken = sim:take(p2)
assert(#taken.bag == 1 and taken.bag[1].cond == 100)

-- 4. Verify FieldView.dropBeacon spawns a tall non-colliding light pillar + ground ring.
local place = r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local spawned = {}
local env = table.clone(r)
env.Instance = {new = function(cls)
    local props = {ClassName = cls, children = {}, GetAttribute = function(s, k) return props[k] end}
    function props:Destroy() self.Parent = nil end
    return setmetatable({}, {
        __index = props,
        __newindex = function(s, k, val)
            if k == "Parent" then
                if props.Parent and props.Parent.children then
                    local idx = table.find(props.Parent.children, s)
                    if idx then table.remove(props.Parent.children, idx) end
                end
                if val and val.children then table.insert(val.children, s) end
                if val then table.insert(spawned, s) end
            end
            props[k] = val
        end,
    })
end}
env.TweenService = {Create = function() return {Play = function() end} end}
env.Debris = {AddItem = function() end}
env.workspace = {WaitForChild = function() return {} end}
env.game = {GetService = function(_, k)
    if k == "ReplicatedStorage" then return {WaitForChild = function() return Field end} end
    if k == "TweenService" then return env.TweenService end
    if k == "Debris" then return env.Debris end
    return {}
end}
env.script = {Parent = {WaitForChild = function(_, n) return n end}}
env.require = function(m)
    if m == Field then return Field end
    return {start = function() end, titles = {}}
end
env.task = {defer = function() end, spawn = function() end, delay = function() end, wait = function() end}
local fv = luau.load(place.StarterPlayer.StarterPlayerScripts.FieldView.Source, {environment = env, debugName = "FieldView"})()
local fakeBeacon = {CFrame = r.CFrame.new(0, 1, -145), Parent = env.workspace, children = {}, GetAttribute = function(_, k)
    return if k == "Orbital" then true else nil
end}
fv.dropBeacon(fakeBeacon)
local hasPillar, hasCore, hasRing = false, false, false
for _, c in ipairs(fakeBeacon.children) do
    assert(c.Anchored and not c.CanCollide and not c.CanTouch and not c.CanQuery)
    if c.Name == "DropPillar" and c.Size.Y >= 100 then hasPillar = true end
    if c.Name == "DropPillarCore" and c.Size.Y >= 100 then hasCore = true end
    if c.Name == "DropRing" then hasRing = true end
end
assert(hasPillar and hasCore and hasRing, "dropBeacon must create tall light pillar, core beam and ground ring")
print("PASS: Step 2 fair drops (35s lead, DropBeacon pillar, 1.5s server hold check, symmetric Core-ring landing)")
