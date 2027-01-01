-- MemoryStoreHashMap, scoped to the experience. No purchases or inventory.
local Ledger={}
Ledger.__index=Ledger

function Ledger.new(store,clock,guid)
    return setmetatable({store=store,clock=clock,guid=guid},Ledger)
end

function Ledger:reserve(serverId,manifest)
    local ttl=math.ceil(manifest.deadline-self.clock())
    assert(ttl>0)
    self.store:SetAsync("round:"..serverId,manifest,ttl)
end

function Ledger:manifest(serverId)
    return self.store:GetAsync("round:"..serverId)
end

function Ledger:issue(uid,raidId,source,target,serverId,deadline,reason)
    local ttl=math.ceil(deadline-self.clock())
    assert(ttl>0)
    local id=self.guid()
    self.store:SetAsync("leg:"..id,{id=id,userId=uid,raidId=raidId,source=source,
        target=target,privateServerId=serverId,expiresAt=deadline,reason=reason},ttl)
    return id
end

function Ledger:get(id)
    if type(id)~="string" or #id>64 then return nil end
    return self.store:GetAsync("leg:"..id)
end

function Ledger:claim(id,uid,expected,at)
    if expected.id~=id or expected.userId~=uid or at>=expected.expiresAt then return false end
    local nonce=self.guid()
    local row=self.store:UpdateAsync("leg:"..id,function(current)
        if not current or current.claimed or self.clock()>=expected.expiresAt then return nil end
        for _,key in {"id","userId","raidId","source","target","privateServerId","expiresAt","reason"} do
            if current[key]~=expected[key] then return nil end
        end
        current.claimed=nonce
        return current
    end,math.max(1,math.ceil(expected.expiresAt-at)))
    return row~=nil and row.claimed==nonce
end
return Ledger
