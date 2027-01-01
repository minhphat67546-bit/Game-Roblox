-- Server-only cross-place adapter. A trusted ledger owns transfer records.
-- No reservation, credit, reward, squad or inventory is accepted from TeleportData.
local Transport={}
Transport.__index=Transport

local function validId(n)
    return type(n)=="number" and n>0 and n%1==0
end
local function key(s)
    return type(s)=="string" and #s>0 and #s<=128
end

function Transport.new(config,ledger,host,makeOptions)
    host=host or game
    local run=host:GetService("RunService")
    if not run:IsServer() or run:IsStudio() or config.approved~=true then return nil,"staging_disabled" end
    local lobby,raid=config.lobbyPlaceId,config.raidPlaceId
    if not validId(lobby) or not validId(raid) or lobby==raid or not validId(config.gameId)
        or host.GameId~=config.gameId or (host.PlaceId~=lobby and host.PlaceId~=raid)
        or not validId(config.maxAttempts) then return nil,"invalid_config" end
    if not ledger or type(ledger.get)~="function" or type(ledger.claim)~="function" then
        return nil,"missing_ledger"
    end
    local self=setmetatable({
        ledger=ledger, host=host, players=host:GetService("Players"), clock=host:GetService("Workspace"),
        service=host:GetService("TeleportService"), makeOptions=makeOptions or function()
            return Instance.new("TeleportOptions")
        end,
        lobby=lobby, raid=raid, other=if host.PlaceId==lobby then raid else lobby,
        cap=config.maxAttempts, pending={}, used={},
    },Transport)
    self.connection=self.service.TeleportInitFailed:Connect(function(player,_,_,target,options)
        local job=self.pending[player]
        if not job or target~=self.other or not options then return end
        local hint=options:GetTeleportData()
        if type(hint)=="table" and hint.transferId==job.id and hint.attempt==job.attempt
            and (job.state=="sending" or job.state=="submitted") then
            self:_failed(job)
        end
    end)
    return self
end

function Transport:_failed(job)
    job.state=if job.attempt>=self.cap then "exhausted" else "failed"
end

-- get is a server-side read. A ticket is unique per user and leg. Its immutable
-- reserved server binding is shared by the whole squad across all retries.
function Transport:_record(player,id,source,target)
    if self.closed or player.Parent~=self.players or not key(id) then return nil end
    local ok,t=pcall(self.ledger.get,self.ledger,id)
    if not ok or type(t)~="table" or t.id~=id or not key(t.raidId) or t.claimed
        or t.userId~=player.UserId or t.source~=source or t.target~=target
        or type(t.expiresAt)~="number" or not (self.clock:GetServerTimeNow()<t.expiresAt and t.expiresAt<math.huge)
        or self.closed or player.Parent~=self.players then return nil end
    if not key(t.privateServerId) then return nil end
    if self.host.PlaceId==self.raid and t.privateServerId~=self.host.PrivateServerId then return nil end
    if target==self.raid then
        if #t.privateServerId>64 then return nil end
    end
    return t
end

function Transport:_attempt(player,job)
    job.state="checking"
    local t=self:_record(player,job.id,self.host.PlaceId,self.other)
    if self.pending[player]~=job then return false,"detached" end
    if not t then
        if job.attempt==0 then self.pending[player]=nil else job.state="blocked" end
        return false,"invalid_ticket"
    end
    if job.attempt==0 then
        if self.used[job.id] then self.pending[player]=nil return false,"replay" end
        self.used[job.id]=t.expiresAt
        job.raidId,job.server=t.raidId,t.privateServerId
        job.expiresAt=t.expiresAt
    elseif job.raidId~=t.raidId or job.server~=t.privateServerId
        or job.expiresAt~=t.expiresAt then
        job.state="blocked"
        return false,"ticket_changed"
    end
    job.attempt+=1
    job.state="sending"
    local ok=pcall(function()
        local opts=self.makeOptions()
        if self.other==self.raid then opts.ReservedServerId=t.privateServerId end
        opts:SetTeleportData({transferId=job.id,attempt=job.attempt})
        self.service:TeleportAsync(self.other,{player},opts)
    end)
    if self.pending[player]~=job then return false,"detached" end
    if job.state=="sending" then
        if ok then job.state="submitted" else self:_failed(job) end
    end
    return job.state=="submitted",job.state
end

function Transport:send(player,id)
    if self.closed or not key(id) or self.pending[player] or self.used[id] then return false,"unavailable" end
    local at=self.clock:GetServerTimeNow()
    for key,expiry in self.used do if expiry<=at then self.used[key]=nil end end
    local job={id=id,attempt=0}
    self.pending[player]=job
    return self:_attempt(player,job)
end

-- The host schedules retries. A submitted request is never retried on silence.
function Transport:retry(player,id)
    local job=self.pending[player]
    if not job or job.id~=id or job.state~="failed" then return false,"not_retryable" end
    return self:_attempt(player,job)
end

function Transport:receive(player)
    if self.closed or player.Parent~=self.players then return nil,"absent" end
    local ok,data=pcall(player.GetJoinData,player)
    if not ok or type(data)~="table" or data.SourceGameId~=self.host.GameId
        or data.SourcePlaceId~=self.other or type(data.TeleportData)~="table" then
        return nil,"wrong_source"
    end
    local id=data.TeleportData.transferId
    local t=self:_record(player,id,self.other,self.host.PlaceId)
    if not t then return nil,"invalid_ticket" end
    -- claim must atomically compare owner, raid, route, destination and expiry,
    -- consuming the ticket once. A hint alone never authorizes a seat.
    local success,claimed=pcall(self.ledger.claim,self.ledger,id,player.UserId,t,self.clock:GetServerTimeNow())
    if not success or claimed~=true or self.closed or player.Parent~=self.players then
        return nil,"claim_rejected"
    end
    return t.raidId
end

function Transport:status(player)
    local job=self.pending[player]
    return job and job.state
end

function Transport:forget(player)
    local job=self.pending[player]
    self.pending[player]=nil
    return job~=nil
end

function Transport:close()
    if self.closed then return false end
    self.closed=true
    self.connection:Disconnect()
    table.clear(self.pending)
    table.clear(self.used)
    return true
end
return Transport
