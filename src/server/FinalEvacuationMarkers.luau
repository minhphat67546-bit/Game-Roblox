-- Final Evacuation map binding (map handoff 45d7be4). No map edits, coordinates or teleport.
-- Accepts Workspace.Map.GameplayMarkers, or that GameplayMarkers folder directly.
local Contract = require(game:GetService("ReplicatedStorage").FinalEvacuationContract)
local Markers = {}

local SUPPLY = {"Supply_01"}
local RADIATION = {"Radiation_Core","Radiation_North","Radiation_South"}
local LOOT = {"Loot_Apartments_01","Loot_Depot_01","Loot_GasStation_01","Loot_Hospital_01",
    "Loot_Junkyard_01","Loot_Rail_01","Loot_Residential_01","Loot_School_01",
    "Loot_Supermarket_01","Loot_Vault_01"}
local LOBBY = {"Interact_Deploy","Interact_Gallery","Interact_Leaderboard","Interact_Market",
    "Interact_Return","Interact_Storage","Interact_Workshop"}

local function specification(place)
    local expected = {}
    local function add(folder,id,kind,allowedSquad)
        assert(not expected[id], "duplicate specification " .. id)
        expected[id] = {folder=folder,kind=kind,allowedSquad=allowedSquad}
    end
    if place=="Lobby" then
        add("SquadSpawns","LobbySpawn","Spawn")
        for _,id in ipairs(LOBBY) do add("InteractPoints",id,"Interact") end
    elseif place=="Raid" then
        for _,squad in ipairs(Contract.SQUADS) do
            for slot=1,4 do
                add("SquadSpawns",string.format("Squad%s_%02d",squad,slot),"SquadSpawn",squad)
            end
        end
        for _,squad in ipairs(Contract.SQUADS) do
            local assigned
            for group,exit in pairs(Contract.EXIT_BY_SQUAD) do
                if exit=="Extraction_"..squad then assigned=group end
            end
            add("ExtractionPoints","Extraction_"..squad,"ExtractionZone",assigned)
            add("ExtractionPoints","Extraction_"..squad.."_Ship","ShipAnchor",assigned)
            add("InteractPoints","Extraction_"..squad.."_Interact","Interact",assigned)
        end
        for _,id in ipairs(LOOT) do add("LootSpawns",id,"LootSpawn") end
        for _,id in ipairs(RADIATION) do
            add("RadiationZones",id,"RadiationZone")
        end
        add("SupplyPoints",SUPPLY[1],"SupplyPoint")
        add("VaultPoints","Vault_Alarm","Siren")
        add("VaultPoints","Vault_Door","VaultDoor")
        add("VaultPoints","Vault_WarningLight","WarningLight")
        add("InteractPoints","Vault_Console","Interact")
    else
        error("unknown place kind")
    end
    return expected
end

local function rootFolder(input)
    if not input then return nil end
    if input.Name=="GameplayMarkers" then return input end
    local map=if input.Name=="Map" then input else input:FindFirstChild("Map")
    return map and map:FindFirstChild("GameplayMarkers") or nil
end

function Markers.bind(input, place, collectionService)
    local root=rootFolder(input)
    if not root then return nil,"missing_GameplayMarkers" end
    local expected=specification(place)
    local byId={}
    local count=0
    for _,folder in ipairs(root:GetChildren()) do
        if not folder:IsA("Folder") then return nil,"unexpected_marker_folder_class" end
        for _,marker in ipairs(folder:GetChildren()) do
            local markerId=marker:GetAttribute("MarkerId") or marker.Name
            local spec=expected[markerId]
            if not spec then return nil,"unknown_marker:"..tostring(markerId) end
            if folder.Name~=spec.folder or byId[markerId] then
                return nil,"marker_folder_or_duplicate:"..markerId
            end
            -- Both MarkerId attribute and tag are optional in early greybox;
            -- name is a stable ID. Never identify a marker by its position.
            if marker:GetAttribute("MarkerId") and marker:GetAttribute("MarkerId")~=marker.Name then
                return nil,"marker_name_attribute_mismatch:"..markerId
            end
            -- Real places must carry the full handoff metadata. Name-only fixtures
            -- are supported exclusively when CollectionService is omitted.
            if collectionService then
                if not marker:IsA("BasePart") or not collectionService:HasTag(marker,"FinalEvacuationMarker") then
                    return nil,"invalid_marker_instance:"..markerId
                end
                if marker:GetAttribute("MarkerId")~=markerId or marker:GetAttribute("MarkerType")~=spec.kind then
                    return nil,"invalid_marker_metadata:"..markerId
                end
                if spec.kind=="SquadSpawn" then
                    if not marker:IsA("SpawnLocation") or marker:GetAttribute("Squad")~=spec.allowedSquad
                        or marker:GetAttribute("RequiredExtraction")~=Contract.exitForSquad(spec.allowedSquad) then
                        return nil,"wrong_spawn_assignment:"..markerId
                    end
                elseif spec.allowedSquad then
                    if marker:GetAttribute("AllowedSquad")~=spec.allowedSquad
                        or marker:GetAttribute("StationId")~=markerId:match("^Extraction_([ABCD])") then
                        return nil,"wrong_station_assignment:"..markerId
                    end
                end
            end
            local markerType=marker:GetAttribute("MarkerType")
            if markerType and markerType~=spec.kind then return nil,"wrong_marker_type:"..markerId end
            local allowed=marker:GetAttribute("AllowedSquad")
            if allowed and spec.allowedSquad and allowed~=spec.allowedSquad then
                return nil,"wrong_marker_squad:"..markerId
            end
            byId[markerId]={instance=marker,kind=spec.kind,folder=spec.folder,allowedSquad=spec.allowedSquad}
            count+=1
        end
    end
    local expectedCount=if place=="Lobby" then 8 else 46
    if count~=expectedCount then return nil,"marker_count:"..count.."/"..expectedCount end
    for id in pairs(expected) do if not byId[id] then return nil,"missing_marker:"..id end end
    return {place=place,mapCommit="45d7be4661bf1fddae5ea76a6066eb055f2deb85",count=count,byId=byId}
end

function Markers.spawn(registry,raid,userId)
    if registry.place~="Raid" or raid.phase~="raid" then return nil,"not_in_raid" end
    local player=raid.players[userId]
    if not player or not player.connected then return nil,"not_connected_participant" end
    local id=string.format("Squad%s_%02d",player.squadId,player.slot)
    local marker=registry.byId[id]
    if not marker or marker.kind~="SquadSpawn" then return nil,"spawn_marker_missing" end
    return marker.instance,id
end

-- A click on an Interact marker may request eligibility; this DOES NOT board.
function Markers.checkExtractionInteract(registry,raid,userId,interactId,now)
    if registry.place~="Raid" then return false,"wrong_place" end
    local marker=registry.byId[interactId]
    if not marker or marker.kind~="Interact" or not interactId:match("^Extraction_[ABCD]_Interact$") then
        return false,"not_extraction_interact"
    end
    if not raid.players[userId] or not raid.players[userId].connected then
        return false,"not_connected_participant"
    end
    local zoneId=interactId:sub(1,#interactId-#"_Interact")
    if not registry.byId[zoneId] or registry.byId[zoneId].kind~="ExtractionZone" then
        return false,"extraction_zone_missing"
    end
    local ok,reason=raid:canUseExtraction(userId,zoneId,now)
    if not ok then return false,reason end
    return true,"boarding_policy_pending"
end

local STATION_ACTION = {
    Interact_Deploy="deploy",Interact_Gallery="gallery",Interact_Leaderboard="leaderboard",
    Interact_Market="shop",Interact_Return="return",Interact_Storage="persistentStorage",
    Interact_Workshop="upgrade",
}
function Markers.checkLobbyInteract(registry,raid,stationId)
    if registry.place~="Lobby" then return false,"wrong_place" end
    local marker=registry.byId[stationId]
    if not marker or marker.kind~="Interact" then return false,"unknown_lobby_station" end
    if raid.phase~="lobby" or raid.cleanedUp==false and raid.startedAt~=nil then
        return false,"not_lobby"
    end
    return true,STATION_ACTION[stationId]
end

function Markers.eventMarkers(registry,kind)
    if registry.place~="Raid" then return nil,"wrong_place" end
    local ids
    if kind=="supply" then ids=SUPPLY
    elseif kind=="radiation" then ids=RADIATION
    elseif kind=="vault" then ids={"Vault_Alarm","Vault_Door","Vault_WarningLight","Vault_Console"}
    elseif kind=="loot" then ids=LOOT
    else return nil,"unknown_event_kind" end
    local result={}
    for _,id in ipairs(ids) do
        if not registry.byId[id] then return nil,"missing_event_marker:"..id end
        table.insert(result,registry.byId[id].instance)
    end
    return result
end

-- Server-only adapter. The host supplies the place kind and Raid object,
-- never a client clock, squad, or claimed destination. No connections to dispose.
function Markers.forSession(workspace,place,collectionService,raid)
    if not collectionService then return nil,"missing_collection_service" end
    local registry,reason=Markers.bind(workspace,place,collectionService)
    if not registry then return nil,reason end
    local session={}

    function session:start()
        if place~="Raid" then return false,"wrong_place" end
        return raid:start(workspace:GetServerTimeNow())
    end

    function session:step()
        local now=workspace:GetServerTimeNow()
        if place=="Raid" then raid:tick(now) end
        return now
    end

    function session:snapshot(userId)
        if place=="Lobby" and raid.phase=="raid" then return nil,"wrong_place" end
        local now=self:step()
        local state=raid:snapshot(userId,now)
        if place=="Raid" and state.phase=="raid" then
            if raid.supplyFired then state.supply.markerIds=table.clone(SUPPLY) end
            if raid.radiationFired then state.radiation.zoneIds=table.clone(RADIATION) end
        end
        return state
    end

    function session:spawn(userId)
        self:step()
        return Markers.spawn(registry,raid,userId)
    end

    -- Eligibility only. The host must still validate physical presence and
    -- any approved policy before performing a transaction or boarding.
    function session:checkInteract(userId,id)
        if place=="Lobby" then return Markers.checkLobbyInteract(registry,raid,id) end
        return Markers.checkExtractionInteract(registry,raid,userId,id,self:step())
    end

    function session:eventMarkers(kind)
        self:step()
        if place~="Raid" or raid.phase~="raid" then return nil,"not_in_raid" end
        if (kind=="supply" and not raid.supplyFired) or (kind=="radiation" and not raid.radiationFired) then
            return nil,"not_triggered"
        end
        return Markers.eventMarkers(registry,kind)
    end

    return session
end
return Markers
