-- Isolated Lune fixture for Final Evacuation v2. This does not run Studio.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local c=luau.load(fs.readFile("evacuation/src/shared/FinalEvacuationContract.luau"))()
local raid=luau.load(fs.readFile("evacuation/src/server/FinalEvacuationRaid.luau"), {
    environment={game={GetService=function(_,n) assert(n=="ReplicatedStorage"); return {FinalEvacuationContract="Contract",WaitForChild=function(_,k) assert(k=="FinalEvacuationContract"); return "Contract" end} end},
    require=function(key) assert(key=="Contract"); return c end}
})()
local mapping={A="Extraction_C",B="Extraction_D",C="Extraction_A",D="Extraction_B"}
for squad,marker in pairs(mapping) do
    assert(c.exitForSquad(squad)==marker)
    assert(c.isExitForSquad(squad,marker))
    for _,other in ipairs(c.EXTRACTIONS) do
        if other~=marker then assert(not c.isExitForSquad(squad,other)) end
    end
end
assert(#c.EXTRACTIONS==4 and c.VERSION==2)
local r=raid.new("fixture-v2")
assert(r:prepare())
for uid=1,12 do assert(r:addPlayer(uid)) end
assert(r:addPlayer(13)==nil)
for _,members in pairs(r.squads) do assert(#members==3) end
assert(r:start(1000))
assert(r:addPlayer(13)==nil)
assert(r:snapshot(1,1089).remainingSeconds==271)
assert(not r:snapshot(1,1089).extraction.announced)
r:tick(1089)
assert(#r.events==14)
r:tick(1090)
assert(r:snapshot(1,1090).supply.status=="triggered")
r:tick(1150)
assert(r:snapshot(1,1150).radiation.status=="started")
for uid=1,12 do assert(not r:canUseExtraction(uid,mapping[r.players[uid].squadId],1179)) end
r:tick(1180)
assert(r.extractionAnnounced)
local seen={}
for uid=1,12 do
    local squad=r.players[uid].squadId
    local snapshot=r:snapshot(uid,1180)
    assert(snapshot.schemaVersion==2 and snapshot.squad.id==squad)
    assert(snapshot.extraction.activeMarkerId==mapping[squad])
    assert(snapshot.extraction.assignedMarkerId==mapping[squad])
    assert(r:canUseExtraction(uid,mapping[squad],1180))
    seen[mapping[squad]]=true
    for _,exitId in ipairs(c.EXTRACTIONS) do
        if exitId~=mapping[squad] then
            local valid,why=r:canUseExtraction(uid,exitId,1180)
            assert(not valid and why=="wrong_squad_extraction")
        end
    end
end
local unique=0
for _ in pairs(seen) do unique+=1 end
assert(unique==4)
local count=#r.events
r:tick(1180);r:tick(1359)
assert(#r.events==count)
assert(r:canPerformRaidAction("loot"))
for _,action in ipairs({"shop","upgrade","trade","persistentStorage"}) do
    assert(not r:canPerformRaidAction(action))
end
r:disconnect(1)
assert(not r:canUseExtraction(1,"Extraction_C",1359),"disconnected member authorized")
assert(not r:snapshot(1,1359).extraction.activeMarkerId)
assert(not r:canUseExtraction(2,"Extraction_C",1360),"late request before tick")
assert(not r:snapshot(2,1360).extraction.activeMarkerId)
assert(not r:snapshot(200,1359).extraction.activeMarkerId)
assert(r:reconnect(1) and r.players[1].squadId=="A")
r:tick(1360)
assert(not r:snapshot(2,1360).extraction.announced)
assert(r.phase=="results" and r.players[1].result.status=="pending_resolution")
assert(not r:canUseExtraction(1,"Extraction_C",1360))
local total=#r.events
r:tick(1400)
assert(#r.events==total)
local receipt1=r:getReceipt(1)
assert(receipt1 and receipt1.receiptId=="fixture-v2:1")
assert(r:toLobby())
assert(r.phase=="lobby")
assert(r:getReceipt(1)==receipt1)
assert(not r:prepare() and not r:reconnect(1) and not r:addPlayer(101))
assert(r:cleanup()) -- cleanup after return-to-lobby is required
assert(r.cleanedUp and r:getReceipt(1)==receipt1)
assert(r:cleanup()==false)
assert(r:toLobby()==false)
assert(r:prepare()==false)
assert(r:reconnect(1)==nil)
assert(r:addPlayer(1)==nil)
local finalCount=#r.events
r:tick(9999)
assert(#r.events==finalCount and r:getReceipt(1)==receipt1)
assert(r:getReceipt(1).status=="pending_resolution")
local cancelled=raid.new("cancel-v2")
assert(cancelled:prepare())
assert(cancelled:cancel(0))
assert(not cancelled:start(0))
assert(cancelled:cleanup())
assert(cancelled:cleanup()==false)
assert(cancelled:toLobby()==false)
assert(cancelled:reconnect(1)==nil)
local cancelledCount=#cancelled.events
cancelled:tick(5000)
assert(#cancelled.events==cancelledCount)
-- A new raid is a different object/raidId; no previous receipt is replayed.
local nextRaid=raid.new("fixture-next")
assert(nextRaid:getReceipt(1)==nil and nextRaid.raidId~=r.raidId)
-- Cleanup cannot run on an unfinished lobby or active raid.
local premature=raid.new("fixture-premature")
assert(premature:cleanup()==false)
assert(premature:prepare())
assert(premature:cleanup()==false)
assert(premature:cancel(0))
assert(premature:toLobby())
assert(premature:cleanup())
print("PASS: v2 4x3 squads, all 4 opposite exits, wrong-exit denied, 90/150/180/360, scope, reconnect, exactly-once cleanup, preserved receipts, cancel, late ticks")
