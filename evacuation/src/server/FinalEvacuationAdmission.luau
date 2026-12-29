-- Server-only. Issue from the Lobby roster. Resolve it on Raid from trusted
-- server state, never from the client, a join hint or arrival order.
local Admission = {}
Admission.__index = Admission

local function positive(n)
    return type(n)=="number" and n>0 and n<math.huge
end

function Admission.issue(raidId, squads, deadline)
    if type(raidId)~="string" or raidId=="" or type(squads)~="table" or not positive(deadline) then
        return nil,"invalid_manifest"
    end
    local copy,seen={},{}
    for _,squad in {"A","B","C","D"} do
        local slots=squads[squad]
        if type(slots)~="table" then return nil,"missing_squad" end
        local row={}
        for slot=1,4 do
            local id=slots[slot]
            if not positive(id) or id%1~=0 or seen[id] then return nil,"invalid_member" end
            seen[id]=true
            row[slot]=id
        end
        for key in slots do if not row[key] then return nil,"extra_slot" end end
        copy[squad]=table.freeze(row)
    end
    for key in squads do if not copy[key] then return nil,"extra_squad" end end
    return table.freeze({raidId=raidId,squads=table.freeze(copy),deadline=deadline})
end

function Admission.open(Raid, record, clock)
    if type(record)~="table" or type(clock)~="function" then return nil,"missing_manifest_or_clock" end
    local manifest,reason=Admission.issue(record.raidId,record.squads,record.deadline)
    if not manifest then return nil,reason end
    local now=clock()
    if not positive(now) or now>=manifest.deadline then return nil,"prestart_expired" end
    local raid=Raid.new(manifest.raidId)
    assert(raid:prepare())
    -- Both existing cores allocate A1..D4. Reserve every seat before exposing
    -- this fresh raid to the host. Only actual arrivals are connected.
    for _,squad in {"A","B","C","D"} do
        for slot=1,4 do
            local p=raid:addPlayer(manifest.squads[squad][slot])
            if not p or p.squadId~=squad or p.slot~=slot then return nil,"seat_layout_mismatch" end
            p.connected=false
        end
    end
    return setmetatable({raid=raid,clock=clock,deadline=manifest.deadline,present={},count=0},Admission)
end

function Admission:_advance()
    if self.closed then return nil,"closed" end
    local now=self.clock()
    if not positive(now) then return nil,"invalid_clock" end
    if self.raid.phase=="preparing" and (self.expired or now>=self.deadline) then
        -- End the wait, without awarding, forfeiting, backfilling or choosing
        -- a return policy. The host explicitly closes the held session.
        self.expired=true
        return nil,"prestart_expired"
    end
    self.raid:tick(now)
    return now
end

-- Host passes the actual Player after verifying the server-issued transfer.
function Admission:join(player,verifiedRaidId)
    if verifiedRaidId~=self.raid.raidId then return false,"wrong_raid" end
    local now,reason=self:_advance()
    if not now then return false,reason end
    local uid=player.UserId
    if self.raid.phase~="preparing" and self.raid.phase~="raid" then return false,"ended" end
    if not self.raid.players[uid] then return false,"not_on_roster" end
    if self.present[uid] then return false,"already_present" end
    if not self.raid:reconnect(uid) then return false,"reconnect_denied" end
    self.present[uid]=player
    self.count+=1
    return true
end

function Admission:leave(player)
    local uid=player.UserId
    if self.present[uid]~=player then return false end
    self.present[uid]=nil
    self.count-=1
    return self.raid:disconnect(uid)
end

function Admission:step()
    local now,reason=self:_advance()
    if not now then return reason end
    if self.raid.phase~="preparing" then return self.raid.phase end
    if self.count~=16 then return "waiting" end
    if not self.raid:start(now) then return "start_rejected" end
    return "started"
end

function Admission:close()
    if self.closed then return false end
    self.closed=true
    table.clear(self.present)
    self.count=0
    local raid=self.raid
    local now=self.clock()
    raid:tick(now)
    if raid.phase=="results" then raid:toLobby() else raid:cancel(now) end
    return raid:cleanup()
end

return Admission
