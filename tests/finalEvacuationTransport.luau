local Transport=require("../evacuation/src/server/FinalEvacuationTransport")
local now=100
local config={approved=true,gameId=999,lobbyPlaceId=101,raidPlaceId=202,maxAttempts=2}
local records={}
local ledger={}
function ledger:get(id) return records[id] end
function ledger:claim(id,userId,expected,at)
    local r=records[id]
    if r~=expected or r.userId~=userId or r.claimed or at>=r.expiresAt then return false end
    r.claimed=true
    return true
end

local function options()
    local o={}
    function o:SetTeleportData(data) self.data=data end
    function o:GetTeleportData() return self.data end
    return o
end
local function world(place)
    local host={PlaceId=place,GameId=999,PrivateServerId=place==202 and "reserved" or ""}
    local service={TeleportInitFailed={},calls={}}
    function service.TeleportInitFailed:Connect(fn)
        self.fire=fn
        return {Disconnect=function() self.fire=nil end}
    end
    function service:TeleportAsync(target,party,opt)
        assert(#party==1)
        table.insert(self.calls,{target=target,player=party[1],opts=opt})
        if self.fail then error("injected") end
    end
    host.Players={}
    host.RunService={IsServer=function() return not host.client end, IsStudio=function() return host.studio end}
    host.TeleportService=service
    host.Workspace={GetServerTimeNow=function() return now end}
    function host:GetService(key) return self[key] end
    return host,service
end
local lobby,service=world(101)
local raid,home=world(202)
local function adapter(host,cfg)
    return Transport.new(cfg or config,ledger,host,options)
end
local function ticket(id,uid,source,target)
    records[id]={id=id,userId=uid,raidId="round",expiresAt=120,source=source,target=target,
        accessCode="server-only",privateServerId="reserved"}
end
assert(not adapter(world(0),config))
assert(not adapter(lobby,{}))
local invalid=table.clone(config)
invalid.gameId=1000
assert(not adapter(lobby,invalid))
lobby.client=true
assert(not adapter(lobby))
lobby.client=false
lobby.studio=true
assert(not adapter(lobby))
lobby.studio=false
assert(#service.calls==0)
local out,back=assert(adapter(lobby)),assert(adapter(raid))
local p={UserId=7,Parent=lobby.Players}
function p:GetJoinData() return self.data end
ticket("out",7,101,202)
ticket("wrong",8,101,202)
assert(not out:send(p,"wrong") and not out:send(p,"unknown"))
service.fail=true
assert(not out:send(p,"out"))
assert(#service.calls==1 and not out:send(p,"out"))
service.fail=false
assert(out:retry(p,"out"))
local call=service.calls[2]
assert(call.target==202 and call.opts.ReservedServerAccessCode=="server-only")
local hint=call.opts:GetTeleportData()
for key in hint do assert(key=="transferId" or key=="attempt") end
assert(hint.attempt==2 and not out:retry(p,"out"))
service.TeleportInitFailed.fire(p,nil,"late",202,service.calls[1].opts)
assert(out:status(p)=="submitted")
p.Parent=raid.Players
p.data={SourceGameId=999,SourcePlaceId=101,TeleportData=hint}
p.data.SourceGameId=1
assert(not back:receive(p))
p.data.SourceGameId=999
raid.PrivateServerId="other"
assert(not back:receive(p))
raid.PrivateServerId="reserved"
assert(back:receive(p)=="round" and not back:receive(p))
assert(out:forget(p))
ticket("back",7,202,101)
raid.PrivateServerId="other"
assert(not back:send(p,"back"))
raid.PrivateServerId="reserved"
assert(back:send(p,"back"))
local first=home.calls[1]
assert(first.target==101 and first.opts.ReservedServerAccessCode==nil)
local clone=options()
clone:SetTeleportData(first.opts.data)
home.TeleportInitFailed.fire(p,nil,"async",101,clone)
assert(back:status(p)=="failed" and back:retry(p,"back"))
p.Parent=lobby.Players
p.data={SourceGameId=999,SourcePlaceId=202,TeleportData=home.calls[2].opts.data}
assert(out:receive(p)=="round" and not out:receive(p))
assert(back:forget(p))
ticket("fail",7,101,202)
service.fail=true
assert(not out:send(p,"fail") and not out:retry(p,"fail"))
assert(out:status(p)=="exhausted" and not out:retry(p,"fail") and #service.calls==4)
ticket("detached",8,101,202)
local pending={UserId=8,Parent=lobby.Players}
assert(not out:send(pending,"detached"))
assert(out:forget(pending))
assert(not out:send(pending,"detached"))
now=120
assert(not out:retry(p,"fail"))
ticket("expired",8,101,202)
assert(not out:send({UserId=8,Parent=lobby.Players},"expired"))
assert(out:close() and back:close() and not out:close() and not service.TeleportInitFailed.fire)
assert(not out:send(p,"out"))
print("PASS transport mock both directions, place gates, server-only hints, async/sync failure, stale callback, replay, cap, expiry, cleanup")

-- Optional cross-PR probe. Arguments are separate roots for Admission,
-- Settlement and the existing Raid core (Cloud or QA #80 evacuation/).
-- Retries must retain the exact server-issued ticket, not just its raid ID.
local testHost,testService=world(101)
local sender=assert(adapter(testHost))
testService.fail=true
now=100
for index,field in {"accessCode","expiresAt"} do
    local passenger={UserId=100+index,Parent=testHost.Players}
    local key="changed"..index
    ticket(key,passenger.UserId,101,202)
    assert(not sender:send(passenger,key) and sender:status(passenger)=="failed")
    records[key][field]=if field=="accessCode" then "changed" else 130
    local before=#testService.calls
    assert(not sender:retry(passenger,key) and sender:status(passenger)=="blocked"
        and #testService.calls==before, "mutated "..field.." accepted on retry")
end
sender:close()
print("PASS changed destination access and expiry blocked on retry")
local args=require("@lune/process").args
if not args[1] then return end
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local function load(root,file,env)
    return luau.load(fs.readFile(root.."/src/"..file..".luau"),{environment=env or {}})()
end
local Admission=load(args[1],"server/FinalEvacuationAdmission")
local Settlement=load(args[2],"server/FinalEvacuationSettlement")
local contract=load(args[3],"shared/FinalEvacuationContract")
local rs={FinalEvacuationContract=contract, WaitForChild=function() return contract end}
local Raid=load(args[3],"server/FinalEvacuationRaid",{
    game={GetService=function() return rs end},require=function(mod) return mod end,
})
now=100
local seats={A={1,2,3,4},B={5,6,7,8},C={9,10,11,12},D={13,14,15,16}}
local manifest=assert(Admission.issue("round",seats,120))
local session=assert(Admission.open(Raid,manifest,function() return now end))
local escrow=Settlement.new()
local l,ls=world(101)
local r,rsrv=world(202)
local fromLobby,fromRaid=assert(adapter(l)),assert(adapter(r))
local function move(uid,source,target,sender,receiver,svc)
    local id=tostring(source.PlaceId).."-"..uid
    ticket(id,uid,source.PlaceId,target.PlaceId)
    records[id].expiresAt=now+20
    local player={UserId=uid,Parent=source.Players}
    assert(sender:send(player,id))
    local data=svc.calls[#svc.calls].opts.data
    assert(sender:forget(player))
    local arrival={UserId=uid,Parent=target.Players}
    function arrival:GetJoinData()
        return {SourceGameId=source.GameId,SourcePlaceId=source.PlaceId,TeleportData=data}
    end
    local verified=assert(receiver:receive(arrival))
    assert(not receiver:receive(arrival))
    return arrival,verified
end
for uid=16,1,-1 do
    assert(session:join(move(uid,l,r,fromLobby,fromRaid,ls)))
end
assert(session:step()=="started")
now+=180
session:step()
assert(session.raid:snapshot(16,now).extraction.activeMarkerId=="Extraction_B")
now+=180
assert(session:step()=="results" and session:close())
for uid=1,16 do
    local receipt=session.raid:getReceipt(uid)
    local id="item-"..uid
    assert(escrow:stage(receipt,{},{{instanceId=id,ownerId=uid}},{[id]=true}))
    local result=assert(escrow:resolve(receipt,"tx-"..uid,"failure",1))
    local player,round=move(uid,r,l,fromRaid,fromLobby,rsrv)
    assert(round==receipt.raidId and player.UserId==receipt.userId)
    assert(escrow:resolve(receipt,"tx-"..uid,"failure",1)==result)
    assert(#result.storage==1 and result.storage[1].instanceId==id)
end
assert(fromLobby:close() and fromRaid:close())
print("PASS",args[3],"16 mock round trips, claimed tickets, reverse admission, retained receipts, single insured return")
