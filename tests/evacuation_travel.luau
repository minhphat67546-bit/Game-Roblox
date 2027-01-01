-- Integration: both real hosts' modules, simulated Roblox services and network.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local base="evacuation/src/"
local contract=luau.load(fs.readFile(base.."shared/FinalEvacuationContract.luau"))()
local now,seq=1000,0
local function guid() seq+=1 return "guid-"..seq end
local store,records={},{}
function store:SetAsync(k,v,ttl) assert(ttl>0) records[k]=v end
function store:GetAsync(k) return records[k] end
function store:UpdateAsync(k,fn,ttl)
    local value=fn(records[k] and table.clone(records[k]))
    if value then self:SetAsync(k,value,ttl) end
    return value
end
local function signal()
    return {Connect=function(self,fn)
        self.fire=fn
        return {Disconnect=function() self.fire=nil end}
    end}
end
local function world(kind,id)
    local lobby=kind=="Lobby"
    local file=if lobby then "Lobby-Orbit-L1" else "Raid-560-07-Orbit-L1"
    local map=roblox.deserializePlace(fs.readFile("maps/final-evacuation/raid07/"..file..".rbxlx")).Workspace.Map
    local markers=map.GameplayMarkers
    local packets,calls,online={},{},{}
    local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
    local event={OnServerEvent=signal()}
    function event:FireClient(p,s,_,ui) packets[p.UserId]={s,ui} end
    local rs={EvacuationV2=event,WaitForChild=function()return contract end}
    local worldClock={Name="Workspace",GetServerTimeNow=function()return now end,
        FindFirstChild=function(_,k)assert(k=="Map")return map end}
    local ts={TeleportInitFailed=signal()}
    function ts:TeleportAsync(to,group,opts)
        assert(#group==1)
        local uid=group[1].UserId
        assert(not calls[uid],"duplicate transport")
        calls[uid]={to=to,key=opts.ReservedServerId,hint=opts:GetTeleportData()}
    end
    local services={Players=players,Workspace=worldClock,ReplicatedStorage=rs,
        HttpService={GenerateGUID=guid},TeleportService=ts,MemoryStoreService={GetHashMap=function() return store end},
        RunService={Heartbeat=signal(),IsServer=function()return true end,IsStudio=function()return false end}}
    local game={PlaceId=if lobby then 10 else 20,GameId=99,PrivateServerId=id or "",PrivateServerOwnerId=0,
        GetService=function(_,n) return services[n] end}
    local parent={FindFirstChild=function(_,n) return lobby and n=="LobbyHost" end,
        FinalEvacuationConfig={approved=true,gameId=99,lobbyPlaceId=10,raidPlaceId=20,maxAttempts=3,admissionSeconds=120,returnSeconds=120}}
    local function spawn(fn,...)
        local ok,err=coroutine.resume(coroutine.create(fn),...)
        assert(ok,err)
    end
    local env={CFrame=roblox.CFrame,script={Parent=parent},game=game,workspace=worldClock,require=function(m)return assert(m) end,
        Enum={PlayerPresence={Connected=true}},task={spawn=spawn,defer=spawn,wait=coroutine.yield},
        Instance={new=function(k)
            assert(k=="TeleportOptions")
            return {SetTeleportData=function(self,data) self.data=data end,GetTeleportData=function(self)return self.data end}
        end}}
    for _,name in {"Raid","Markers","Admission","Ledger","Queue","Transport","Session","Travel"} do
        local key="FinalEvacuation"..name
        parent[key]=luau.load(fs.readFile(base.."server/"..key..".luau"),{environment=env,debugName=key})()
    end
    local session=parent.FinalEvacuationSession
    local close=assert(parent.FinalEvacuationTravel.run(session))
    local function join(uid,trip)
        local p={UserId=uid,Parent=players,CharacterAdded=signal(),Presence=true}
        local root={Position=roblox.Vector3.zero}
        local hum={Health=100}
        p.Character={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return hum end,
            PivotTo=function(_,cf)root.Position=cf.Position end}
        p.root,p.hum=root,hum
        function p:GetJoinData()
            return trip and {SourceGameId=99,SourcePlaceId=if lobby then 20 else 10,TeleportData=trip.hint} or {}
        end
        function p:Kick() self.denied=true end
        online[uid]=p
        players.PlayerAdded.fire(p)
        return p
    end
    local function leave(uid)
        local p=online[uid]
        players.PlayerRemoving.fire(p)
        online[uid]=nil
        p.Parent=nil
    end
    local function press(uid,station,at,stale)
        local p=online[uid]
        if at then p.root.Position=markers.InteractPoints[at].CFrame.Position end
        local state=packets[uid][1]
        now+=.5
        event.OnServerEvent.fire(p,{op=if lobby then "deploy" else "board",station=station,raidId=state.raidId,
            revision=state.revision-(stale and 1 or 0)})
    end
    return {join=join,leave=leave,press=press,session=session,packets=packets,online=online,calls=calls,close=close}
end

local l=world("Lobby")
local gate="Interact_Deploy"
for i=1,12 do l.join(i) end
l.press(1,gate,gate,true)
assert(not l.packets[1][2].stations[gate].queued)
l.press(1,gate,"Interact_Market")
assert(not l.packets[1][2].stations[gate].queued)
l.press(1,gate,gate)
assert(l.packets[1][2].stations[gate].queued)
l.press(1,gate,gate)
assert(not l.packets[1][2].stations[gate].queued)
for i=1,11 do l.press(i,gate,gate) end
assert(not next(l.calls))
l.leave(11)
l.join(11)
l.press(11,gate,gate)
assert(not next(l.calls))
l.press(12,gate,gate)
local reserved=assert(l.calls[1].key)
for i=1,12 do
    assert(l.calls[i].key==reserved and l.calls[i].to==20)
    l.leave(i)
end
local r=world("Raid",reserved)
assert(r.join(13,l.calls[1]).denied)
assert(r.join(2,l.calls[1]).denied)
for i=12,2,-1 do assert(not r.join(i,l.calls[i]).denied) end
r.session.step()
assert(r.session.status=="waiting")
r.join(1,l.calls[1])
r.session.step()
assert(r.session.status=="started")
local first=now
local expected={"C","D","A","B"}
local function gateAt(name)return "Extraction_"..name.."_Interact" end
r.press(1,gateAt("C"),gateAt("C"))
assert(not r.calls[1])
now=first+180
r.session.step()
for i=1,12 do
    local team=math.ceil(i/3)
    local exit=expected[team]
    local state=r.packets[i][1]
    local p=r.online[i]
    assert(state.squad.id==string.char(64+team) and state.squad.slot==(i-1)%3+1)
    assert(state.raidCapacity.total==12 and #state.squad.members==3)
    assert(p.RespawnLocation.Name==string.format("Squad%s_%02d",state.squad.id,state.squad.slot))
    for _,letter in {"A","B","C","D"} do
        if exit~=letter then
            r.press(i,gateAt(letter),gateAt(letter))
            assert(not r.calls[i])
            r.press(i,gateAt(exit),gateAt(letter))
            assert(not r.calls[i])
        end
    end
    p.hum.Health=0
    r.press(i,gateAt(exit),gateAt(exit))
    assert(not r.calls[i])
    p.hum.Health=100
    if i<12 then
        r.press(i,gateAt(exit),gateAt(exit))
        r.press(i,gateAt(exit),gateAt(exit))
        assert(r.calls[i].to==10)
    else
        now=first+360
        r.session.step()
        assert(r.calls[12].to==10)
    end
    local transfer=r.calls[i]
    local ticket=records["leg:"..transfer.hint.transferId]
    assert(ticket.reason==(if i==12 then "expired" else "extracted") and not ticket.claimed)
    l.join(i,transfer)
    assert(ticket~=records["leg:"..transfer.hint.transferId] and records["leg:"..transfer.hint.transferId].claimed)
    assert(l.online[i].RespawnLocation.Name=="LobbySpawn")
    l.leave(i)
end
r.close()
for i=1,12 do l.calls[i]=nil l.join(i) l.press(i,gate,gate) end
local missing=world("Raid",l.calls[1].key)
for i=1,11 do missing.join(i,l.calls[i]) end
now+=121
missing.session.step()
assert(missing.session.status=="prestart_expired")
for i=1,11 do assert(records["leg:"..missing.calls[i].hint.transferId].reason=="cancelled") end
missing.close()
l.close()
print("PASS full session+travel mock: 12 FIFO, cancellation, no 11-player start, 12 reversed arrivals, 36 wrong exits, 36 remote distances, 12 dead, 11 extractions, 1 timeout, 11 cancelled returns")
