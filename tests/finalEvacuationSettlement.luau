local Settlement=require("../evacuation/src/server/FinalEvacuationSettlement")
local function receipt(uid,raid)
    raid=raid or "raid"
    return {raidId=raid,userId=uid,receiptId=raid..":"..uid,status="pending_resolution"}
end
local function item(id,uid)
    return {instanceId=id,ownerId=uid or 1,catalogId="same-kind",quantity=2,meta={durability=17}}
end
local ledger=Settlement.new()
local a,b=receipt(1),receipt(2)
local bag={item("A"),item("B"),item("C")}
local home={item("D")}
assert(not ledger:stage(a,home,bag,nil))
assert(not ledger:stage(a,home,bag,{X=true}))
assert(not ledger:stage(a,home,{item("D")},{}))
assert(not ledger:stage(a,home,{item("E",2)},{}))
assert(not ledger:stage(a,home,{[2]=item("E")},{}))
assert(ledger:stage(a,home,bag,{B=true}))
bag[2].meta.durability=0
assert(not ledger:stage(a,home,{},{}))
assert(not ledger:stage(b,{}, {item("B",2)},{}))
assert(not ledger:resolve(a,"tx",nil,10))
assert(not ledger:resolve(a,"tx","failure",1))
assert(ledger:pending(a) and a.status=="pending_resolution")
local r=assert(ledger:resolve(a,"tx","failure",2))
assert(r.storage[1].instanceId=="D" and r.storage[2].instanceId=="B" and #r.lost==2)
assert(r.storage[2].meta.durability==17 and r.storage[2].quantity==2)
assert(not pcall(function() r.storage[2].meta.durability=0 end))
assert(not ledger:pending(a) and ledger:resolve(receipt(1),"tx","failure",0)==r)
assert(not ledger:resolve(a,"new","failure",10))
assert(not ledger:resolve(a,"tx","success",10))
assert(ledger:stage(b,{}, {item("Z",2)},{}))
assert(not ledger:resolve(b,"tx","success",5))
assert(ledger:resolve(b,"tx2","success",1).storage[1].instanceId=="Z")
local forged=receipt(2)
forged.receiptId=a.receiptId
assert(not ledger:resolve(forged,"tx","failure",10))
-- Exhaust all 16 insurance subsets for both approved fixture outcomes.
for _,outcome in {"success","failure"} do
    for mask=0,15 do
        local trial=Settlement.new()
        local items,insured={},{}
        for i=1,4 do
            local id="slot"..i
            table.insert(items,item(id))
            if bit32.btest(mask,2^(i-1)) then insured[id]=true end
        end
        assert(trial:stage(a,home,items,insured))
        local result=assert(trial:resolve(a,"once",outcome,5))
        local seen={}
        for _,bucket in {"storage","lost"} do
            for _,it in result[bucket] do
                local id=it.instanceId
                assert(not seen[id] and it.ownerId==1 and it.quantity==2)
                seen[id]=true
                assert((bucket=="storage")== (id=="D" or outcome=="success" or insured[id]==true))
            end
        end
        assert(#result.storage+#result.lost==5)
        for _,it in items do assert(seen[it.instanceId]) end
        assert(trial:resolve(a,"once",outcome,5)==result)
    end
end
print("PASS settlement 32 outcome/coverage cases, owner/UID, pending, full storage retry, immutable replay and conflicting transactions")
