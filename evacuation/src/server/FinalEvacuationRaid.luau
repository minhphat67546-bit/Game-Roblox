-- Deterministic isolated raid state machine. Roblox services are injected by adapter later.
local Contract = require(game:GetService("ReplicatedStorage"):WaitForChild("FinalEvacuationContract"))
local Raid = {}
Raid.__index = Raid

function Raid.new(raidId)
    assert(type(raidId)=="string" and #raidId>0)
    local self = setmetatable({}, Raid)
    self.raidId=raidId
    self.phase="lobby"
    self.startedAt=nil
    self.players={}
    self.squads={A={},B={},C={},D={}}
    self.revision=0
    self.eventId=raidId..":0"
    self.events={}
    self.extractionAnnounced=false
    self.cleanedUp=false
    self.resultReceipts={} -- per-raid immutable pending receipts, retained after session cleanup
    return self
end

function Raid:emit(kind, at)
    self.revision+=1
    self.eventId=self.raidId..":"..self.revision
    table.insert(self.events,{kind=kind, at=at, eventId=self.eventId, revision=self.revision})
end

function Raid:addPlayer(userId)
    assert(type(userId)=="number" and userId%1==0 and userId>0)
    if self.cleanedUp or self.returnedToLobby or self.phase=="cancelled" then return nil, "session_cleaned" end
    if self.players[userId] then return self.players[userId] end
    if self.phase~="lobby" and self.phase~="preparing" then return nil, "late_join_spectator_pending" end
    for _,squadId in ipairs(Contract.SQUADS) do
        local members=self.squads[squadId]
        if #members<Contract.PER_SQUAD then
            local player={userId=userId,squadId=squadId,slot=#members+1,connected=true,result=nil}
            table.insert(members,userId)
            self.players[userId]=player
            self:emit("player_joined",0)
            return player
        end
    end
    return nil, "raid_full"
end

function Raid:disconnect(userId)
    local p=self.players[userId]
    if not p or self.cleanedUp or self.returnedToLobby or self.phase=="cancelled" then return false end
    p.connected=false
    self:emit("disconnected",0)
    return true
end

function Raid:reconnect(userId)
    local p=self.players[userId]
    if not p or self.cleanedUp or self.returnedToLobby or self.phase=="cancelled" then return nil, "not_a_participant" end
    p.connected=true
    self:emit("reconnected",0)
    return p
end

function Raid:prepare()
    if self.phase~="lobby" or self.cleanedUp or self.returnedToLobby then return false end
    self.phase="preparing"
    self:emit("preparing",0)
    return true
end

function Raid:start(now)
    assert(type(now)=="number")
    if self.phase~="preparing" or self.cleanedUp then return false, "invalid_phase" end
    local total=0
    for squadId,members in pairs(self.squads) do
        if #members~=Contract.PER_SQUAD then return false, "requires_12_players" end
        for slot,id in ipairs(members) do
            local p=self.players[id]
            if not p or not p.connected or p.squadId~=squadId or p.slot~=slot then
                return false,"requires_12_players"
            end
            total+=1
        end
    end
    if total~=Contract.CAPACITY then return false, "requires_12_players" end
    self.phase="raid"
    self.startedAt=now
    self:emit("raid_started",now)
    return true
end

function Raid:tick(now)
    assert(type(now)=="number")
    if self.phase~="raid" then return end
    local elapsed=math.max(0,now-self.startedAt)
    local thresholds={{90,"supply"},{150,"radiation"},{180,"extraction"},{360,"ended"}}
    for _,item in ipairs(thresholds) do
        local mark,kind=item[1],item[2]
        if elapsed>=mark and not self[kind.."Fired"] then
            self[kind.."Fired"]=true
            if kind=="extraction" then
                self.extractionAnnounced=true
            elseif kind=="ended" then
                self.phase="results"
                for _,p in pairs(self.players) do
                    local receipt=self.resultReceipts[p.userId]
                    if not receipt then
                        receipt={raidId=self.raidId,userId=p.userId,status="pending_resolution",receiptId=self.raidId..":"..p.userId}
                        self.resultReceipts[p.userId]=receipt
                    end
                    p.result=receipt
                end
            end
            self:emit(kind,self.startedAt+mark)
        end
    end
end

-- The session also checks the living character and exact interaction volume.
function Raid:canUseExtraction(userId, markerId, now)
    local player=self.players[userId]
    if not player then return false,"not_a_participant" end
    if not player.connected or not Contract.visible(self,now) then
        return false,"extraction_not_available"
    end
    if not Contract.isExitForSquad(player.squadId,markerId) then
        return false,"wrong_squad_extraction"
    end
    return true,"marker_authorized"
end

function Raid:canPerformRaidAction(action)
    if self.phase~="raid" then return false,"not_in_raid" end
    if not Contract.isRaidActionAllowed(action) then return false,"lobby_only_or_unapproved" end
    return true
end

function Raid:cancel(at)
    if self.cleanedUp or (self.phase~="preparing" and self.phase~="raid") then return false end
    self.phase="cancelled"
    self:emit("cancelled",at)
    return true
end

-- Finish the session before releasing transient membership; never erase receipts
-- or an external profile/storage/wallet (not owned by this module).
-- Single-use lifecycle: results/cancelled -> lobby -> cleanup. Cancel can also
-- be cleaned directly when no lobby transition is needed.
function Raid:cleanup()
    if self.cleanedUp then return false,"already_cleaned" end
    if self.phase~="lobby" and self.phase~="cancelled" then return false,"invalid_phase" end
    if self.phase=="lobby" and not self.returnedToLobby then return false,"not_finished" end
    self.cleanedUp=true
    self.players={}
    self.squads={A={},B={},C={},D={}}
    self:emit("cleaned_up",self.startedAt and self.startedAt+360 or 0)
    return true
end

function Raid:toLobby()
    if self.cleanedUp or (self.phase~="results" and self.phase~="cancelled") then return false end
    self.phase="lobby"
    self.returnedToLobby=true
    self:emit("returned_to_lobby",self.startedAt and self.startedAt+360 or 0)
    return true
end

-- Read-only access for a results UI/settlement adapter after temporary squad
-- state is discarded. This module never grants loot or writes economy data.
function Raid:getReceipt(userId)
    return self.resultReceipts[userId]
end

function Raid:snapshot(userId,now)
    return Contract.snapshot(self,userId,now)
end

return Raid
