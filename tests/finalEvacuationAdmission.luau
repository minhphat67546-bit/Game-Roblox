-- Optional root of the other server tree (QA #80 uses evacuation/).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local root = require("@lune/process").args[1] or "evacuation"
local contract = luau.load(fs.readFile(root.."/src/shared/FinalEvacuationContract.luau"))()
local rs = {FinalEvacuationContract=contract, WaitForChild=function(_,name)
    assert(name=="FinalEvacuationContract")
    return contract
end}
local Raid = luau.load(fs.readFile(root.."/src/server/FinalEvacuationRaid.luau"), {
    environment={game={GetService=function(_,service) assert(service=="ReplicatedStorage") return rs end},
        require=function(mod) assert(mod==contract) return mod end}
})()
local seats = {A={8,3,11,2}, B={7,9,12,15}, C={10,5,14,1}, D={13,16,6,4}}
local admission = require("../evacuation/src/server/FinalEvacuationAdmission")
local now = 100
local function clock() return now end
local function open()
    local manifest = assert(admission.issue("m1",seats,120))
    return assert(admission.open(Raid,manifest,clock))
end
local bad = table.clone(seats)
for _,row in {{1,2,3,4},{8,3,11},{8,3,11,2,19},{8,3,11,1.5},{8,3,11,0}} do
    bad.A=row
    assert(not admission.issue("bad",bad,120))
end
assert(not admission.issue("bad",seats,math.huge))
assert(not admission.issue("bad",seats,nil))
local s = open()
seats.A[1]=99
assert(not s:join({UserId=99},"m1"))
seats.A[1]=8
assert(not s:join({UserId=1},"another-raid") and not s:join({UserId=1}))
local players={}
for uid=16,1,-1 do
    players[uid]={UserId=uid}
    assert(s:join(players[uid],"m1"))
end
local revision = s.raid.revision
assert(not s:join(players[1],"m1") and s.raid.revision==revision)
assert(s:leave(players[8]) and not s:leave(players[8]))
assert(s:step()=="waiting" and s.raid.phase=="preparing")
local replacement={UserId=8}
assert(s:join(replacement,"m1") and not s:leave(players[8]))
assert(s:step()=="started" and s:step()=="raid")
now=280
s:step()
local exits={A="C",B="D",C="A",D="B"}
for team,ids in seats do
    for slot,uid in ids do
        local state=s.raid:snapshot(uid,now)
        assert(state.squad.id==team and state.squad.slot==slot and state.squad.members[slot]==uid)
        assert(state.extraction.activeMarkerId=="Extraction_"..exits[team])
    end
end
assert(s:leave(replacement) and not s.raid:canUseExtraction(8,"Extraction_C",now))
assert(s:join(players[8],"m1") and s.raid:canUseExtraction(8,"Extraction_C",now))
now=460
assert(not s:join({UserId=1},"m1") and s:step()=="results")
assert(s.raid:getReceipt(8).status=="pending_resolution")
assert(s:close() and not s:close() and s.raid.cleanedUp and s.raid:getReceipt(8))
now=100
local waiting=open()
for id=1,15 do assert(waiting:join(players[id],"m1")) end
assert(waiting:step()=="waiting")
now=120
assert(not waiting:join(players[16],"m1"))
assert(waiting:step()=="prestart_expired")
local rev=waiting.raid.revision
now=1e6
assert(waiting:step()=="prestart_expired" and waiting.raid.revision==rev)
assert(not waiting.raid.startedAt and not waiting.raid:getReceipt(3))
assert(waiting:close() and not waiting:join(players[2],"m1"))
print("PASS",root,"server seats x16, reverse arrival, stale leave, rejoin, no-show deadline, receipts, cleanup")
