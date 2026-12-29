-- One in-memory sandbox ledger per raid. Inputs are trusted server records.
-- No price, boarding, insurance eligibility, persistence or reward decisions.
local Settlement={}
Settlement.__index=Settlement

local function id(x)
    return type(x)=="string" and x~=""
end

local function valid(receipt)
    return type(receipt)=="table" and id(receipt.raidId) and type(receipt.userId)=="number"
        and receipt.userId>0 and receipt.userId%1==0 and receipt.status=="pending_resolution"
        and receipt.receiptId==receipt.raidId..":"..receipt.userId
end

local function snapshot(value,stack)
    if type(value)~="table" then
        assert(type(value)=="string" or type(value)=="number" or type(value)=="boolean")
        return value
    end
    assert(not stack[value] and getmetatable(value)==nil)
    stack[value]=true
    local copy={}
    for k,v in value do
        assert(type(k)=="string" or type(k)=="number")
        copy[k]=snapshot(v,stack)
    end
    stack[value]=nil
    return table.freeze(copy)
end

function Settlement.new()
    return setmetatable({entries={},owners={},transactions={}},Settlement)
end

-- Storage is already safe. Carried items include temporary loot. Coverage is
-- an explicit server set of eligible instance IDs. An empty set is intentional.
function Settlement:stage(receipt,storage,carried,coverage)
    if not valid(receipt) or self.entries[receipt.receiptId] or (self.raidId and self.raidId~=receipt.raidId) then
        return false,"invalid_or_duplicate_receipt"
    end
    if type(coverage)~="table" then return false,"policy_pending" end
    local ok,copy=pcall(snapshot,{storage=storage,carried=carried,coverage=coverage},{})
    if not ok then return false,"invalid_item_data" end
    local seen={}
    for _,bucket in {"storage","carried"} do
        local list=copy[bucket]
        if type(list)~="table" then return false,"invalid_inventory" end
        local count=0
        for index,item in list do
            if type(index)~="number" or index<1 or index%1~=0 or index>#list then return false,"invalid_slot" end
            if type(item)~="table" or item.ownerId~=receipt.userId or not id(item.instanceId)
                or seen[item.instanceId] or self.owners[item.instanceId] then return false,"invalid_owner_or_item" end
            if item.quantity~=nil and (type(item.quantity)~="number" or item.quantity<=0 or item.quantity%1~=0) then
                return false,"invalid_quantity"
            end
            seen[item.instanceId]=bucket
            count+=1
        end
        if count~=#list then return false,"invalid_inventory" end
    end
    for uid,covered in copy.coverage do
        if covered~=true or seen[uid]~="carried" then return false,"invalid_coverage" end
    end
    self.raidId=receipt.raidId
    for uid in seen do self.owners[uid]=receipt.userId end
    self.entries[receipt.receiptId]={input=copy}
    return true
end

function Settlement:pending(receipt)
    local entry=valid(receipt) and self.entries[receipt.receiptId]
    return entry~=nil and entry~=false and entry.result==nil
end

-- maxItems is a fixture constraint only. Grid placement and persistence are
-- outside this ledger. No partial writes or deletion on a failed fit.
function Settlement:resolve(receipt,tx,outcome,maxItems)
    if not valid(receipt) or not id(tx) then return nil,"invalid_request" end
    local entry=self.entries[receipt.receiptId]
    if not entry then return nil,"unknown_receipt" end
    if entry.result then
        local prior=entry.result
        if prior.transactionId==tx and prior.outcome==outcome then return prior end
        return nil,"receipt_conflict"
    end
    if self.transactions[tx] then return nil,"transaction_conflict" end
    if outcome~="success" and outcome~="failure" then return nil,"decision_pending" end
    if type(maxItems)~="number" or maxItems<0 or maxItems%1~=0 then return nil,"invalid_capacity" end
    local input=entry.input
    local storage,lost=table.clone(input.storage),{}
    for _,item in input.carried do
        local keep=outcome=="success" or input.coverage[item.instanceId]
        table.insert(if keep then storage else lost,item)
    end
    if #storage>maxItems then return nil,"storage_full" end
    -- Commit once, without yielding. Lost is an audit list, never spendable.
    local result=table.freeze({
        raidId=receipt.raidId,userId=receipt.userId,receiptId=receipt.receiptId,
        transactionId=tx,outcome=outcome,storage=table.freeze(storage),lost=table.freeze(lost),
    })
    self.transactions[tx]=receipt.receiptId
    entry.input=nil
    entry.result=result
    return result
end

return Settlement
