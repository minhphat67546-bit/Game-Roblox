-- Final Evacuation read-only snapshot v2. No currency, prices or boarding policy here.
local Contract = {}
Contract.VERSION = 2
Contract.PER_SQUAD = 3
Contract.CAPACITY = 12
Contract.MARKERS = {"SquadSpawns", "LootSpawns", "ExtractionPoints", "SupplyPoints", "RadiationZones", "VaultPoints"}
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
    return Contract.EXIT_BY_SQUAD[squadId] == markerId
end
function Contract.isRaidActionAllowed(action)
    return Contract.RAID_ALLOWED_ACTIONS[action] == true
end

function Contract.visible(raid,now)
    local start=raid.startedAt
    return raid.phase=="raid" and raid.extractionAnnounced and start~=nil
        and now>=start+Contract.TIMINGS.revealSeconds and now<start+Contract.TIMINGS.raidSeconds
end

function Contract.snapshot(raid, userId, now)
    assert(type(userId) == "number" and type(now) == "number")
    local elapsed = if raid.startedAt then math.clamp(now - raid.startedAt, 0, 360) else 0
    local player = raid.players[userId]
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
        squad = player and {id=player.squadId, slot=player.slot, members=raid.squads[player.squadId]} or nil,
        raidCapacity = {total=Contract.CAPACITY, squads=#Contract.SQUADS, perSquad=Contract.PER_SQUAD},
        profile = {status="not_connected", data=nil},
        storage = {status="not_connected", items={}},
        wallet = {status="not_connected", balance=nil},
        equipment = {status="not_connected", loadout={}},
        temporaryLoot = {status="not_connected", items={}},
        insurance = {status="policy_pending", slots=nil, items={}},
        supply = {status=if elapsed>=90 and raid.startedAt then "triggered" else "pending", markerIds={}, triggeredAt=raid.startedAt and raid.startedAt+90 or nil},
        radiation = {status=if elapsed>=150 and raid.startedAt then "started" else "pending", zoneIds={}, intensity=nil, startedAt=raid.startedAt and raid.startedAt+150 or nil},
        extraction = {candidates=Contract.EXTRACTIONS, mapping=Contract.EXIT_BY_SQUAD,
            announced=Contract.visible(raid,now),
            assignedMarkerId=player and Contract.exitForSquad(player.squadId) or nil,
            activeMarkerId=if player and player.connected and Contract.visible(raid,now) then Contract.exitForSquad(player.squadId) else nil,
            boardingPolicy="interact_at_assigned_exit"},
        alerts = {redItem={status="inactive", areaId=nil}, vault={status="inactive", markerId=nil}},
        result = player and player.result or nil,
        markerManifestVersion = 2,
        gameplayScope = {raid={"hud", "inventory", "index", "inspect", "loot"}, lobbyOnly={"shop", "upgrade", "trade", "persistentStorage"}},
    }
end

return Contract
