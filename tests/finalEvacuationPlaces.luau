-- Read-only integration against the exact #74 handoff. No embedded scripts are run.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local dir = assert(process.args[1], "Pass the directory containing both places and markers.csv")
local function verified(name, digest)
    local bytes = fs.readFile(dir .. "/" .. name)
    assert(serde.hash("sha256", bytes) == digest, "Unexpected SHA256: " .. name)
    return bytes
end
local csv = verified("markers.csv", "ae7722e9ae0a78e751154c14044f8a47844db14ce90173987eac972ee2fb4a95")
local lobby = roblox.deserializePlace(verified("Lobby-Orbit-UIverse.rbxlx",
    "46ad3c534dcc9570bb9c6b411571943fff7b7bf499651a8f8031c41e1f8bf662"))
local raid = roblox.deserializePlace(verified("Raid-AC-BD-Mini.rbxlx",
    "3968f7da74efe8f3fa3d916a17bf2a0e7728aa9c4f1ddd1b837860a9eabc91ea"))
print("PASS SHA256 Lobby, Raid, markers.csv")

-- In-memory ModuleScript layout from scripts/build.py. Only load reviewed repo code.
local function loadModules(model)
    local function module(service, name)
        local instance = roblox.Instance.new("ModuleScript")
        instance.Name = "FinalEvacuation" .. name
        instance.Parent = model:GetService(service)
        return instance
    end
    local contract = module("ReplicatedStorage", "Contract")
    local c = luau.load(fs.readFile("src/shared/FinalEvacuationContract.luau"))()
    local function server(name)
        local script = module("ServerScriptService", name)
        return luau.load(fs.readFile("src/server/" .. script.Name .. ".luau"), {
            environment = {game=model, script=script, require=function(m)
                assert(m == contract, "wrong contract instance")
                return c
            end},
        })()
    end
    return server("Raid"), server("Markers")
end
local Raid, M = loadModules(raid)
local _, LM = loadModules(lobby)
local tags = {HasTag=function(_, m, tag) return m:HasTag(tag) end}
local ws, lw = raid:GetService("Workspace"), lobby:GetService("Workspace")
local registries = {Raid=assert(M.bind(ws, "Raid", tags)), Lobby=assert(LM.bind(lw, "Lobby", tags))}
local rows, seen = 0, {}
-- This pinned CSV uses plain unquoted columns, with no embedded commas.
local columns = string.split(csv:match("^[^\r\n]+"), ",")
for line in csv:gmatch("[^\r\n]+") do
    local cells = string.split(line, ",")
    if cells[1] == "place" then continue end
    local id = cells[3]
    assert(#cells == 24 and not seen[id], id)
    seen[id] = true
    local m = assert(registries[cells[1]].byId[id], id).instance
    assert(m.Parent.Name == cells[2] and m.Name == id and m:IsA("BasePart"), id)
    for i=3,9 do
        assert((m:GetAttribute(columns[i]) or "") == cells[i], id .. "/" .. columns[i])
    end
    local x,y,z = m.CFrame:GetComponents()
    local values = {x,y,z,m.Size.X,m.Size.Y,m.Size.Z,select(4,m.CFrame:GetComponents())}
    for i=1,15 do
        assert(math.abs(values[i] - tonumber(cells[i+9])) < 1e-5, id .. "/" .. columns[i+9])
    end
    rows += 1
end
assert(rows == 54 and registries.Lobby.count == 8 and registries.Raid.count == 46)
print("PASS 54/54 manifest rows, tags, attributes, sizes and transforms")

local now = 1000
roblox.implementMethod("Workspace", "GetServerTimeNow", function() return now end)
local r = Raid.new("places")
local l = assert(LM.forSession(lw, "Lobby", tags, r))
local a = assert(M.forSession(ws, "Raid", tags, r))
local stations = {Deploy="deploy", Gallery="gallery", Leaderboard="leaderboard", Market="shop",
    Return="return", Storage="persistentStorage", Workshop="upgrade"}
for station, action in stations do
    local ok, result = l:checkInteract(1, "Interact_" .. station)
    assert(ok and result == action)
end
assert(not l:checkInteract(1, "LobbySpawn"))
assert(r:prepare())
for uid=1,16 do assert(r:addPlayer(uid)) end
assert(not l:start() and a:start() and r.startedAt == now)
assert(not l:snapshot(1))
for station in stations do
    assert(not l:checkInteract(1, "Interact_" .. station))
    assert(not a:checkInteract(1, "Interact_" .. station))
end
local used = {}
for uid=1,16 do
    local m, id = a:spawn(uid)
    assert(m:IsA("SpawnLocation") and not used[id] and m:GetAttribute("Squad") == r.players[uid].squadId)
    used[id] = true
end
assert(not a:spawn(17))
assert(#a:eventMarkers("loot") == 10 and #a:eventMarkers("vault") == 4)
assert(not a:eventMarkers("supply") and not a:eventMarkers("radiation"))
now = 1090
assert(#a:eventMarkers("supply") == 1 and a:snapshot(1).supply.markerIds[1] == "Supply_01")
now = 1150
assert(#a:eventMarkers("radiation") == 3 and #a:snapshot(1).radiation.zoneIds == 3)
now = 1179.999
assert(not a:checkInteract(1, "Extraction_C_Interact") and not a:snapshot(1).extraction.announced)
now = 1180
local targets = {A="C", B="D", C="A", D="B"}
for uid=1,16 do
    local snap = a:snapshot(uid)
    local zone = "Extraction_" .. targets[snap.squad.id]
    assert(snap.extraction.activeMarkerId == zone and snap.extraction.assignedMarkerId == zone)
    assert(not a:checkInteract(uid, zone) and not a:checkInteract(uid, zone .. "_Ship"))
    for s in targets do
        local ok, reason = a:checkInteract(uid, "Extraction_" .. s .. "_Interact")
        assert(ok == (s == targets[snap.squad.id]))
        if ok then assert(reason == "boarding_policy_pending") end
    end
end
assert(not a:snapshot(17).extraction.activeMarkerId and not a:checkInteract(17, "Extraction_C_Interact"))
local copy = a:snapshot(1)
copy.extraction.mapping.A = "Extraction_D"
copy.squad.members[1] = 999
copy.supply.markerIds[1] = "fake"
local current = a:snapshot(1)
assert(current.extraction.mapping.A == "Extraction_C" and current.squad.members[1] == 1)
assert(current.supply.markerIds[1] == "Supply_01")
assert(r:disconnect(1))
assert(not r:canUseExtraction(1, "Extraction_C", now))
assert(not a:snapshot(1).extraction.activeMarkerId and not a:spawn(1))
assert(r:reconnect(1) and a:checkInteract(1, "Extraction_C_Interact"))
now = 1360 -- no heartbeat between reveal and a request at the deadline
assert(not r:canUseExtraction(1, "Extraction_C", now))
assert(not a:checkInteract(1, "Extraction_C_Interact"))
local result = a:snapshot(1)
assert(result.phase == "results" and not result.extraction.activeMarkerId and not result.extraction.announced)
result.result.status = "fake"
assert(r:getReceipt(1).status == "pending_resolution")
assert(not a:eventMarkers("loot") and not a:spawn(1))
assert(r:toLobby() and not r:prepare() and not r:reconnect(1) and not r:addPlayer(17))
assert(r:cleanup() and not r:cleanup() and l:checkInteract(1,"Interact_Return"))
print("PASS 16 spawns, 64 squad/exit checks, 7 stations, timed events, rejoin, expiry and cleanup")

local cancelled = Raid.new("abort")
local abortSession = assert(M.forSession(ws, "Raid", tags, cancelled))
assert(cancelled:prepare())
for uid=1,16 do assert(cancelled:addPlayer(uid)) end
assert(abortSession:start())
now += 180
assert(abortSession:snapshot(1).extraction.activeMarkerId == "Extraction_C")
assert(cancelled:cancel(now) and not cancelled:reconnect(1) and not cancelled:addPlayer(1))
assert(not abortSession:snapshot(1).extraction.activeMarkerId)
assert(not abortSession:checkInteract(1, "Extraction_C_Interact"))
assert(cancelled:cleanup() and not cancelled:getReceipt(1))
print("PASS cancellation after reveal, snapshot isolation")

-- Corrupt clones only. Never serialize changes back to either source file.
for _, case in {
    {"SquadA_01","RequiredExtraction","Extraction_B"}, {"SquadB_04","Squad","C"},
    {"Extraction_D_Ship","StationId","C"}, {"Extraction_B_Interact","AllowedSquad","A"},
    {"Extraction_A","MarkerId",nil}, {"Supply_01","MarkerType",nil},
} do
    local root = ws.Map.GameplayMarkers:Clone()
    local m = root:FindFirstChild(case[1], true)
    m:SetAttribute(case[2], case[3])
    assert(not M.bind(root, "Raid", tags), case[1] .. "/" .. case[2])
end
print("PASS malformed marker metadata rejected")
