-- Final Evacuation read-only snapshot v2. No currency, prices or boarding policy here.
local Contract = {}
Contract.VERSION = 2
Contract.MARKERS = {"SquadSpawns", "LootSpawns", "ExtractionPoints", "SupplyPoints", "RadiationZones", "VaultPoints", "InteractPoints"}
Contract.PHASES = {"lobby", "preparing", "raid", "results"}
Contract.TIMINGS = {raidSeconds=360, supplySeconds=90, radiationSeconds=150, revealSeconds=180}
Contract.SQUADS = {"A", "B", "C", "D"}
Contract.EXTRACTIONS = {"Extraction_A", "Extraction_B", "Extraction_C", "Extraction_D"}
Contract.EXIT_BY_SQUAD = {A="Extraction_C", B="Extraction_D", C="Extraction_A", D="Extraction_B"}
Contract.RAID_ALLOWED_ACTIONS = {inspect=true, loot=true, inventory=true}
Contract.LOBBY_ONLY_ACTIONS = {shop=true, upgrade=true, trade=true, persistentStorage=true}
function Contract.exitForSquad(squadId)
    return Contract.EXIT_BY_SQUAD[squadId]
end
function Contract.isExitForSquad(squadId, markerId)
    return markerId ~= nil and Contract.EXIT_BY_SQUAD[squadId] == markerId
end
function Contract.isRaidActionAllowed(action)
    return Contract.RAID_ALLOWED_ACTIONS[action] == true
end

-- A request can arrive before the final heartbeat. Always check the clock as well as the phase.
function Contract.extractionOpen(raid, now)
    return raid.phase == "raid" and raid.extractionAnnounced
        and now >= raid.startedAt + Contract.TIMINGS.revealSeconds
        and now < raid.startedAt + Contract.TIMINGS.raidSeconds
end

function Contract.snapshot(raid, userId, now)
    assert(type(userId) == "number" and type(now) == "number")
    local elapsed = if raid.startedAt then math.clamp(now - raid.startedAt, 0, 360) else 0
    local player = raid.players[userId]
    local announced = Contract.extractionOpen(raid, now)
    return {
        schemaVersion = Contract.VERSION,
        revision = raid.revision,
        eventId = raid.eventId,
        raidId = raid.raidId,
        serverNow = now,
        startedAt = raid.startedAt,
        elapsedSeconds = elapsed,
        remainingSeconds = if raid.startedAt then math.max(0, 360 - elapsed) else 360,
        phase = raid.phase,
        squad = player and {id=player.squadId, slot=player.slot, members=table.clone(raid.squads[player.squadId])} or nil,
        raidCapacity = {total=16, squads=4, perSquad=4},
        profile = {status="not_connected", data=nil},
        storage = {status="not_connected", items={}},
        wallet = {status="not_connected", balance=nil},
        equipment = {status="not_connected", loadout={}},
        temporaryLoot = {status="not_connected", items={}},
        insurance = {status="policy_pending", slots=nil, items={}},
        supply = {status=if elapsed>=90 and raid.startedAt then "triggered" else "pending", markerIds={}, triggeredAt=raid.startedAt and raid.startedAt+90 or nil},
        radiation = {status=if elapsed>=150 and raid.startedAt then "started" else "pending", zoneIds={}, intensity=nil, startedAt=raid.startedAt and raid.startedAt+150 or nil},
        extraction = {candidates=table.clone(Contract.EXTRACTIONS), mapping=table.clone(Contract.EXIT_BY_SQUAD),
            announced=announced,
            assignedMarkerId=player and Contract.exitForSquad(player.squadId) or nil,
            activeMarkerId=if player and player.connected and announced then Contract.exitForSquad(player.squadId) else nil,
            boardingPolicy="pending_approval"},
        alerts = {redItem={status="inactive", areaId=nil}, vault={status="inactive", markerId=nil}},
        result = if player and player.result then table.clone(player.result) else nil,
        markerManifestVersion = 2,
        gameplayScope = {raid={"hud", "inventory", "index", "inspect", "loot"}, lobbyOnly={"shop", "upgrade", "trade", "persistentStorage"}},
    }
end

return Contract
