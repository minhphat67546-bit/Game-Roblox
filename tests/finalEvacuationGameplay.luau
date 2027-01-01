-- Server gameplay regression suite for Raid 07 (#91):
-- Chest contention, anti-duplication loot, reveal gating, bag grid,
-- Lobby stations (trade/upgrade/persistentStorage), idempotent requestId,
-- Settlement (success on extract, failure on timeout, anti-double-settle),
-- and expired/replayed ticket rejection. Simulated in-memory only (NO DataStore).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local base = "evacuation/src/"
local contract = luau.load(fs.readFile(base .. "shared/FinalEvacuationContract.luau"))()
local settlement = luau.load(fs.readFile(base .. "server/FinalEvacuationSettlement.luau"))()

local rs = {
    FinalEvacuationContract = contract,
    WaitForChild = function(self, k) return assert(self[k], "missing RS:" .. tostring(k)) end,
    FindFirstChild = function(self, k) return self[k] end,
}
local parent = {
    FinalEvacuationSettlement = settlement,
    WaitForChild = function(self, k) return assert(self[k], "missing server:" .. tostring(k)) end,
    FindFirstChild = function(self, k) return self[k] end,
}
local env = {
    game = { GetService = function(_, n) assert(n == "ReplicatedStorage"); return rs end },
    script = { Parent = parent },
    require = function(m) return assert(m) end,
}

local Raid = luau.load(fs.readFile(base .. "server/FinalEvacuationRaid.luau"), {environment = env, debugName = "Raid"})()
local Markers = luau.load(fs.readFile(base .. "server/FinalEvacuationMarkers.luau"), {environment = env, debugName = "Markers"})()
local Gameplay = luau.load(fs.readFile(base .. "server/FinalEvacuationGameplay.luau"), {environment = env, debugName = "Gameplay"})()
local Admission = luau.load(fs.readFile(base .. "server/FinalEvacuationAdmission.luau"), {environment = env, debugName = "Admission"})()
local Ledger = luau.load(fs.readFile(base .. "server/FinalEvacuationLedger.luau"), {environment = env, debugName = "Ledger"})()
local Transport = luau.load(fs.readFile(base .. "server/FinalEvacuationTransport.luau"), {environment = env, debugName = "Transport"})()

local function makePlayer(uid, pos)
    local root = { Position = pos or roblox.Vector3.new(0, 0, 0) }
    local hum = { Health = 100 }
    local char = {
        FindFirstChild = function(_, k) if k == "HumanoidRootPart" then return root end end,
        FindFirstChildOfClass = function(_, k) if k == "Humanoid" then return hum end end,
    }
    return { UserId = uid, Character = char, root = root, hum = hum }
end

local function makePart(name, cf, sz, attrs)
    local t = { Name = name, CFrame = cf or roblox.CFrame.new(), Size = sz or roblox.Vector3.new(8, 8, 8), attrs = attrs or {}, children = {} }
    function t:GetAttribute(k) return self.attrs[k] end
    function t:GetChildren() return self.children end
    function t:FindFirstChild(k) for _, v in ipairs(self.children) do if v.Name == k then return v end end end
    function t:IsA(k) return k == "Part" or k == "BasePart" end
    return t
end

local function makeFolder(name)
    local t = { Name = name, children = {} }
    function t:GetChildren() return self.children end
    function t:FindFirstChild(k) for _, v in ipairs(self.children) do if v.Name == k then return v end end end
    function t:IsA(k) return k == "Folder" end
    function t:add(v) table.insert(self.children, v); return v end
    return t
end

local function buildRegistry(place)
    local root = makeFolder("GameplayMarkers")
    local folders = {}
    local function add(folder, id, kind, pos)
        if not folders[folder] then folders[folder] = root:add(makeFolder(folder)) end
        return folders[folder]:add(makePart(id, roblox.CFrame.new(pos or roblox.Vector3.zero), roblox.Vector3.new(8, 8, 8), {MarkerType = kind}))
    end
    if place == "Lobby" then
        add("SquadSpawns", "LobbySpawn", "Spawn")
        for _, s in ipairs({"Deploy", "Gallery", "Leaderboard", "Market", "Return", "Storage", "Workshop"}) do
            add("InteractPoints", "Interact_" .. s, "Interact")
        end
    else
        for _, s in ipairs(contract.SQUADS) do
            for i = 1, 4 do add("SquadSpawns", string.format("Squad%s_%02d", s, i), "SquadSpawn") end
            add("ExtractionPoints", "Extraction_" .. s, "ExtractionZone")
            add("ExtractionPoints", "Extraction_" .. s .. "_Ship", "ShipAnchor")
            add("InteractPoints", "Extraction_" .. s .. "_Interact", "Interact")
        end
        for idx, s in ipairs({"Apartments", "Depot", "GasStation", "Hospital", "Junkyard", "Rail", "Residential", "School", "Supermarket", "Vault"}) do
            add("LootSpawns", "Loot_" .. s .. "_01", "LootSpawn", roblox.Vector3.new(idx * 20, 0, 0))
        end
        for _, s in ipairs({"Core", "North", "South"}) do add("RadiationZones", "Radiation_" .. s, "RadiationZone") end
        add("SupplyPoints", "Supply_01", "SupplyPoint")
        add("VaultPoints", "Vault_Alarm", "Siren")
        add("VaultPoints", "Vault_Door", "VaultDoor")
        add("VaultPoints", "Vault_WarningLight", "WarningLight")
        add("InteractPoints", "Vault_Console", "Interact")
    end
    return assert(Markers.bind(root, place))
end

Gameplay.resetProfiles()

-- 1. Start a 4x3 Raid (Squad A = 1..3, Squad B = 4..6, C = 7..9, D = 10..12)
local raidReg = buildRegistry("Raid")
local raid = Raid.new("raid-gp-01")
assert(raid:prepare())
for uid = 1, 12 do assert(raid:addPlayer(uid)) end
assert(raid:start(1000))
assert(raid.players[1].squadId == "A" and raid.players[4].squadId == "B")

local gp = Gameplay.new("Raid", raid, raidReg)
local schoolPos = raidReg.byId["Loot_School_01"].instance.CFrame.Position
local pA = makePlayer(1, schoolPos) -- Squad A
local pB = makePlayer(4, schoolPos) -- Squad B

-- 2. Chest contention & hidden unrevealed metadata
local okOpenA, ackOpenA = gp:handle(pA, {op = "openChest", chestId = "Loot_School_01", requestId = "o1"}, 1001)
assert(okOpenA and ackOpenA.ok)

-- Player B from another squad cannot open the same chest while Player A holds it
local okOpenB, ackOpenB = gp:handle(pB, {op = "openChest", chestId = "Loot_School_01", requestId = "o2"}, 1001.1)
assert(not okOpenB and ackOpenB.errorCode == "chest_busy")

-- Unrevealed item metadata is masked and taking before scan finishes is rejected
local snapA = raid:snapshot(1, 1001)
local descA = gp:describe(pA, snapA)
assert(descA.chest and #descA.chest.items >= 3)
local firstItemId = descA.chest.items[1].id
assert(descA.chest.items[1].revealed == false and descA.chest.items[1].name == nil)

local okEarlyTake, ackEarlyTake = gp:handle(pA, {op = "take", chestId = "Loot_School_01", itemId = firstItemId, requestId = "t0"}, 1001.1)
assert(not okEarlyTake and ackEarlyTake.errorCode == "item_not_revealed")

-- Lobby-only actions blocked during Raid (including vault move)
local okTradeRaid, ackTradeRaid = gp:handle(pA, {op = "trade", station = "Interact_Market", itemId = firstItemId, requestId = "tr0"}, 1001.2)
assert(not okTradeRaid and ackTradeRaid.errorCode == "lobby_only_or_unapproved")
local okVaultRaid, ackVaultRaid = gp:handle(pA, {op = "move", selection = {src = "bag", dst = "vault", i = 1, x = 1, y = 1}, requestId = "mv0"}, 1001.2)
assert(not okVaultRaid and ackVaultRaid.errorCode == "lobby_only_or_unapproved")

-- 3. Advance scan until all items in chest reveal, take first item, verify idempotency & no duplication
assert(gp:step(1015, {[pA] = 1, [pB] = 4}))
local descRevealed = gp:describe(pA, raid:snapshot(1, 1015))
assert(descRevealed.chest.items[1].revealed == true and descRevealed.chest.items[1].name ~= nil)

local okTake1, ackTake1 = gp:handle(pA, {op = "take", chestId = "Loot_School_01", itemId = firstItemId, requestId = "take-1"}, 1015.2)
assert(okTake1 and ackTake1.ok)
assert(#Gameplay.getProfile(1).bag == 1)

-- Replaying the exact requestId returns cached ack and does NOT duplicate item
local okTake1Replay, ackTake1Replay = gp:handle(pA, {op = "take", chestId = "Loot_School_01", itemId = firstItemId, requestId = "take-1"}, 1015.3)
assert(okTake1Replay and ackTake1Replay.requestId == "take-1" and #Gameplay.getProfile(1).bag == 1)

-- Taking the same item again with a new requestId fails with item_already_taken
local okTakeDup, ackTakeDup = gp:handle(pA, {op = "take", chestId = "Loot_School_01", itemId = firstItemId, requestId = "take-2"}, 1015.4)
assert(not okTakeDup and ackTakeDup.errorCode == "item_already_taken")

-- Player A closes chest; Player B opens it and cannot steal Player A's already-taken item
assert(gp:handle(pA, {op = "closeChest", chestId = "Loot_School_01", requestId = "c1"}, 1016))
assert(gp:handle(pB, {op = "openChest", chestId = "Loot_School_01", requestId = "o3"}, 1016.2))
local okStealB, ackStealB = gp:handle(pB, {op = "take", chestId = "Loot_School_01", itemId = firstItemId, requestId = "tb1"}, 1016.3)
assert(not okStealB and ackStealB.errorCode == "item_already_taken")

-- Player B takes all remaining revealed items; chest becomes empty; sort & lock work
local okTakeAllB = gp:handle(pB, {op = "takeAll", chestId = "Loot_School_01", requestId = "tb2"}, 1016.5)
assert(okTakeAllB and #Gameplay.getProfile(4).bag >= 2)
assert(gp:handle(pB, {op = "sort", requestId = "sb1"}, 1017))
assert(gp:handle(pB, {op = "lock", selection = {i = 1}, requestId = "lb1"}, 1017.2))
assert(Gameplay.getProfile(4).bag[1].locked == true)

-- 4. Bag full check (no corruption or item loss)
local profA = Gameplay.getProfile(1)
-- Fill remaining slots in pA's 6x5 bag with temporary 1x1 items so bag is completely full
local fillerSeq = 0
for y = 1, 5 do
    for x = 1, 6 do
        local occ = false
        for _, it in ipairs(profA.bag) do
            if x >= it.x and x < it.x + it.w and y >= it.y and y < it.y + it.h then occ = true break end
        end
        if not occ then
            fillerSeq += 1
            table.insert(profA.bag, {id = "fill:" .. fillerSeq, instanceId = "fill:" .. fillerSeq, ownerId = 1,
                name = "Dây đồng", grade = 1, w = 1, h = 1, x = x, y = y, value = 200, icon = 1, revealed = true, quantity = 1})
        end
    end
end
local vaultPos = raidReg.byId["Loot_Vault_01"].instance.CFrame.Position
pA.root.Position = vaultPos
assert(gp:handle(pA, {op = "openChest", chestId = "Loot_Vault_01", requestId = "ov1"}, 1020))
gp:step(1040, {[pA] = 1})
local vaultDesc = gp:describe(pA, raid:snapshot(1, 1040))
local vaultCountBefore = #vaultDesc.chest.items
local okFull, ackFull = gp:handle(pA, {op = "take", chestId = "Loot_Vault_01", itemId = vaultDesc.chest.items[1].id, requestId = "tf1"}, 1040.2)
assert(not okFull and ackFull.errorCode == "bag_full")
assert(#gp:describe(pA, raid:snapshot(1, 1040.3)).chest.items == vaultCountBefore)
-- Remove temporary fillers so pA keeps only the real looted item before extraction
local realLoot = profA.bag[1]
profA.bag = {realLoot}

-- 5. Extraction & Idempotent Settlement
raid:tick(1180)
-- Wrong exit rejected for Squad A (exit is C, not B)
local okWrong, wrongErr = Markers.checkExtractionInteract(raidReg, raid, 1, "Extraction_B_Interact", 1185)
assert(not okWrong and wrongErr == "wrong_squad_extraction")
-- Valid exit authorized for Squad A (Extraction_C_Interact)
assert(Markers.checkExtractionInteract(raidReg, raid, 1, "Extraction_C_Interact", 1185))

local recA, errA = gp:settle(1, "success")
assert(recA and not errA and recA.outcome == "success")
assert(#recA.kept == 1 and #recA.lost == 0 and #recA.insured == 0)
assert(#Gameplay.getProfile(1).storage == 1 and #Gameplay.getProfile(1).bag == 0)

-- Double settlement: identical (tx, outcome) is idempotent without duplicating storage; conflicting outcome rejected
local recAReplay, errAReplay = gp:settle(1, "success")
assert(recAReplay == recA and not errAReplay and #Gameplay.getProfile(1).storage == 1)
local recAConflict, errAConflict = gp:settle(1, "failure")
assert(not recAConflict and errAConflict == "receipt_conflict")

-- Player B has pre-existing safe storage + raid bag, then times out at 360s -> failure preserves storage, loses carried loot
table.insert(Gameplay.getProfile(4).storage, {
    id = "safe-old-1", instanceId = "safe-old-1", ownerId = 4,
    name = "Mạch nguồn", grade = 2, w = 1, h = 1, x = 1, y = 1, value = 800, icon = 5, revealed = true, quantity = 1
})
local carriedCountB = #Gameplay.getProfile(4).bag
raid:tick(1360)
assert(raid.phase == "results")
local recB, errB = gp:settle(4, "failure")
assert(recB and not errB and recB.outcome == "failure")
assert(#recB.lost == carriedCountB and #Gameplay.getProfile(4).storage == 1 and Gameplay.getProfile(4).storage[1].instanceId == "safe-old-1")
assert(#Gameplay.getProfile(4).bag == 0)

-- 6. Lobby Stations: Market (op="trade"), Storage (op="persistentStorage"), Workshop (op="upgrade")
local lobbyReg = buildRegistry("Lobby")
local lobbyRaid = Raid.new("lobby-gp-01")
local gpLobby = Gameplay.new("Lobby", lobbyRaid, lobbyReg)
local pALobby = makePlayer(1, roblox.Vector3.zero)
local alwaysInStation = function() return true end

-- Storage: move looted item storage -> bag -> storage atomically
local lootId = Gameplay.getProfile(1).storage[1].instanceId
local okToBag, ackToBag = gpLobby:handle(pALobby, {op = "persistentStorage", station = "Interact_Storage", itemId = "to_bag:" .. lootId, requestId = "st-1"}, 2000, alwaysInStation)
assert(okToBag and ackToBag.ok and #Gameplay.getProfile(1).storage == 0 and #Gameplay.getProfile(1).bag == 1)
-- Replay same requestId is idempotent
assert(gpLobby:handle(pALobby, {op = "persistentStorage", station = "Interact_Storage", itemId = "to_bag:" .. lootId, requestId = "st-1"}, 2000.1, alwaysInStation))
assert(#Gameplay.getProfile(1).bag == 1)

local okToStore = gpLobby:handle(pALobby, {op = "persistentStorage", station = "Interact_Storage", itemId = "to_storage:" .. lootId, requestId = "st-2"}, 2001, alwaysInStation)
assert(okToStore and #Gameplay.getProfile(1).storage == 1 and #Gameplay.getProfile(1).bag == 0)

-- Market: op="trade" sells item once; replay same requestId or resell same itemId never pays twice
local expectedVal = Gameplay.getProfile(1).storage[1].value
local okSell, ackSell = gpLobby:handle(pALobby, {op = "trade", station = "Interact_Market", itemId = lootId, requestId = "sell-1"}, 2002, alwaysInStation)
assert(okSell and ackSell.ok and Gameplay.getProfile(1).balance == expectedVal and #Gameplay.getProfile(1).storage == 0)
-- Replay same requestId -> no double payout
local okSellReplay = gpLobby:handle(pALobby, {op = "trade", station = "Interact_Market", itemId = lootId, requestId = "sell-1"}, 2002.1, alwaysInStation)
assert(okSellReplay and Gameplay.getProfile(1).balance == expectedVal)
-- Resell same itemId with new requestId -> rejected
local okSellTwice, ackSellTwice = gpLobby:handle(pALobby, {op = "trade", station = "Interact_Market", itemId = lootId, requestId = "sell-2"}, 2002.2, alwaysInStation)
assert(not okSellTwice and ackSellTwice.errorCode == "item_not_found" and Gameplay.getProfile(1).balance == expectedVal)

-- Workshop: op="upgrade" checks balance and upgrades packLevel once
Gameplay.getProfile(1).balance = 100
local okPoor, ackPoor = gpLobby:handle(pALobby, {op = "upgrade", station = "Interact_Workshop", itemId = "pack_lv_2", requestId = "up-0"}, 2003, alwaysInStation)
assert(not okPoor and ackPoor.errorCode == "insufficient_funds" and Gameplay.getProfile(1).packLevel == 1)

Gameplay.getProfile(1).balance = 10000
local okUp, ackUp = gpLobby:handle(pALobby, {op = "upgrade", station = "Interact_Workshop", itemId = "pack_lv_2", requestId = "up-1"}, 2004, alwaysInStation)
assert(okUp and ackUp.ok and Gameplay.getProfile(1).packLevel == 2 and Gameplay.getProfile(1).balance == 3500)
-- Replay same requestId does NOT double charge or upgrade to level 3
assert(gpLobby:handle(pALobby, {op = "upgrade", station = "Interact_Workshop", itemId = "pack_lv_2", requestId = "up-1"}, 2004.1, alwaysInStation))
assert(Gameplay.getProfile(1).packLevel == 2 and Gameplay.getProfile(1).balance == 3500)

-- 7. Expired & replayed ticket rejoin rejected via Transport + Ledger
local nowT, seqT = 3000, 0
local records = {}
local mockStore = {
    SetAsync = function(_, k, v, ttl) assert(ttl > 0) records[k] = v end,
    GetAsync = function(_, k) return records[k] end,
    UpdateAsync = function(self, k, fn, ttl)
        local v = fn(records[k] and table.clone(records[k]))
        if v then self:SetAsync(k, v, ttl) end
        return v
    end,
}
local ledger = Ledger.new(mockStore, function() return nowT end, function() seqT += 1 return "tk-" .. seqT end)
local playersSvc = {}
local raidHost = {
    GameId = 99, PlaceId = 20, PrivateServerId = "srv-1",
    GetService = function(_, name)
        if name == "RunService" then return { IsServer = function() return true end, IsStudio = function() return false end } end
        if name == "Workspace" then return { GetServerTimeNow = function() return nowT end } end
        if name == "Players" then return playersSvc end
        if name == "TeleportService" then return { TeleportInitFailed = { Connect = function() return { Disconnect = function() end } end } } end
    end,
}
local wire = assert(Transport.new({approved = true, gameId = 99, lobbyPlaceId = 10, raidPlaceId = 20, maxAttempts = 3}, ledger, raidHost))
local ticketId = ledger:issue(1, "raid-exp", 10, 20, "srv-1", 3120, "deploy")
local joiner = {
    UserId = 1, Parent = playersSvc,
    GetJoinData = function() return { SourceGameId = 99, SourcePlaceId = 10, TeleportData = { transferId = ticketId, attempt = 1 } } end,
}
-- First join succeeds and consumes ticket
assert(wire:receive(joiner) == "raid-exp")
-- Replaying claimed ticket is rejected
local ridReplay, errReplay = wire:receive(joiner)
assert(not ridReplay and errReplay == "invalid_ticket")
-- Expired ticket is rejected
local expiredTicket = ledger:issue(2, "raid-exp", 10, 20, "srv-1", 3010, "deploy")
nowT = 3015
local lateJoiner = {
    UserId = 2, Parent = playersSvc,
    GetJoinData = function() return { SourceGameId = 99, SourcePlaceId = 10, TeleportData = { transferId = expiredTicket, attempt = 1 } } end,
}
local ridExp, errExp = wire:receive(lateJoiner)
assert(not ridExp and errExp == "invalid_ticket")
wire:close()

print("PASS gameplay server: chest contention, anti-dup loot, reveal gate, bag full, lobby-only guard, extract/timeout settlement idempotency, market/storage/workshop idempotency, expired/replayed ticket rejection")
