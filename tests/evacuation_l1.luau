-- QA only. Run from repo root. No production scripts, remotes or persistence changed.
-- Default: contract checks. Add --handoff to exercise the still-missing roster gates.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local handoff = table.find(require("@lune/process").args, "--handoff")
local base = "evacuation/src/"
local map = roblox.deserializePlace(fs.readFile("maps/final-evacuation/Raid-AC-BD-Mini.rbxlx")).Workspace.Map
local contract = luau.load(fs.readFile(base .. "shared/FinalEvacuationContract.luau"))()
local function signal()
    local event = {}
    function event:Connect(fn)
        assert(not self.fn)
        self.fn = fn
        return {Disconnect = function() self.fn = nil end}
    end
    return event
end

-- Exercise the actual Session callbacks. Player, clock and network are local fixtures.
local function fixture(mode)
    local t, packets = 1000, {}
    local players = {PlayerAdded=signal(), PlayerRemoving=signal(), GetPlayers=function() return {} end}
    local remote = {OnServerEvent=signal()}
    function remote:FireClient(player, state)
        packets[player.UserId] = state
    end
    local services = {
        Players = players,
        RunService = {Heartbeat=signal(), IsStudio=function() return false end},
        ReplicatedStorage = {EvacuationV2=remote, WaitForChild=function(_, key)
            assert(key=="FinalEvacuationContract")
            return contract
        end},
        HttpService = {GenerateGUID=function() return "test-only" end},
    }
    local parent = {FindFirstChild=function(_, name) assert(name=="LobbyHost") return nil end}
    local env = {
        require = function(module) return module end,
        script = {Parent=parent},
        game = {GetService=function(_, name)
            assert(services[name] or name=="CollectionService", name)
            return services[name]
        end},
        workspace = {Name="Workspace", GetServerTimeNow=function() return t end,
            FindFirstChild=function(_, key) assert(key=="Map") return map end},
    }
    for _, name in {"Raid","Markers","Admission","Session"} do
        local key = "FinalEvacuation"..name
        parent[key] = luau.load(fs.readFile(base.."server/"..key..".luau"), {environment=env})()
    end
    local session = parent.FinalEvacuationSession
    local seats={A={1,2,3,4},B={5,6,7,8},C={9,10,11,12},D={13,14,15,16}}
    local manifest=assert(parent.FinalEvacuationAdmission.issue("fixed",seats,1020))
    local function receive(player)
        if mode=="wrong" then return "other" end
        if mode=="error" then error("ledger offline") end
        return "fixed"
    end
    if mode=="missing" then
        assert(not session.start() and not players.PlayerAdded.fn)
        return
    end
    session.start({manifest=manifest,receive=receive})
    assert(session.place=="Raid" and session.count==46)
    local users = {}
    local function add(id)
        local p = {UserId=id, Parent=players, CharacterAdded=signal()}
        users[id] = p
        players.PlayerAdded.fn(p)
    end
    local function leave(id)
        players.PlayerRemoving.fn(users[id])
        users[id] = nil
    end
    local function step(delta)
        t = 1000 + delta
        session.step()
    end
    return session, session.raid, add, leave, step, packets, users, parent.FinalEvacuationRaid
end

local session, raid, add, leave, step, packets, users, Raid = fixture()
for id=1,16 do add(id) end
step(0)
assert(raid.phase=="raid")
local occupied, first = {}, {}
for id=1,16 do
    local p = packets[id].squad
    first[id] = p.id
    assert(#p.members==4 and p.members[p.slot]==id)
    local name = string.format("Squad%s_%02d",p.id,p.slot)
    assert(users[id].RespawnLocation.Name==name and not occupied[name])
    occupied[name] = true
end
local opposite = {A="C",B="D",C="A",D="B"}
local checks = 0
for _, elapsed in {179.999,180,359.999,360} do
    step(elapsed)
    local active = elapsed>=180 and elapsed<360
    for id=1,16 do
        local expected = "Extraction_"..opposite[first[id]]
        for _, exit in {"A","B","C","D"} do
            local marker = "Extraction_"..exit
            assert(raid:canUseExtraction(id,marker,1000+elapsed)==(active and marker==expected))
            checks+=1
        end
        assert(packets[id].extraction.activeMarkerId==(active and expected or nil))
    end
    if elapsed==180 then
        leave(3)
        assert(not raid:canUseExtraction(3,"Extraction_C",1180))
        add(17)
        assert(not packets[17] and not raid.players[17] and not users[17].RespawnLocation)
        add(3)
        assert(packets[3].squad.id==first[3] and users[3].RespawnLocation.Name=="SquadA_03")
        for _, op in {"trade","shop","upgrade","persistentStorage"} do
            assert(not raid:canPerformRaidAction(op))
        end
    end
end
step(400)
session.stop()
session.stop()
local receipts = {}
for id=1,16 do
    local r = assert(raid:getReceipt(id))
    assert(r.status=="pending_resolution" and not receipts[r.receiptId])
    receipts[r.receiptId]=true
end
assert(not raid:getReceipt(17))
print("PASS 16 simulated, 16 distinct spawns, "..checks.." exit decisions, disconnect, rejoin, late, lobby guards, 16 pending receipts")
if not handoff then return end

local failures = 0
local function gate(ok, label)
    if not ok then failures+=1 end
    print(if ok then "PASS" else "FAIL", label)
end
-- A fixed reference roster, identical people. Interleave arrivals across squads.
local second, _, join, _, tick, out = fixture()
for slot=1,4 do for group=0,3 do join(4*group+slot) end end
tick(0)
local changed = 0
for id=1,16 do if out[id].squad.id~=first[id] then changed+=1 end end
gate(changed==0,"same roster, permuted arrivals: "..changed.."/16 changed squad, id=2 "..first[2].." -> "..out[2].squad.id)
second.stop()

local third, r, arrive, depart, advance, views = fixture()
for id=1,15 do arrive(id) end
advance(0)
assert(r.phase=="preparing")
depart(2)
arrive(16)
advance(1)
arrive(17)
advance(19.999)
assert(r.phase=="preparing" and not r.startedAt)
advance(20)
local deadlineRevision=r.revision
advance(601)
local connected = 0
for _, member in r.players do if member.connected then connected+=1 end end
print("OBS pre-start leave, replacement: phase="..r.phase.." connected="..connected.." replacementAssigned="..tostring(views[17]~=nil))
arrive(2)
advance(602)
gate(third.status=="prestart_expired" and not r.startedAt and r.revision==deadlineRevision
    and not views[17] and not r:getReceipt(2),"deadline holds, no late start, replacement or payout")
third.stop()
assert(r.cleanedUp)
fixture("missing")
for _,mode in {"wrong","error"} do
    local host,round,enter,_,_,states=fixture(mode)
    enter(1)
    assert(not states[1] and not round.players[1].connected)
    host.stop()
end
local h,round,enter,quit,at,states = fixture()
for uid=16,1,-1 do enter(uid) end
quit(6)
at(18)
assert(not round.startedAt)
enter(6)
at(19)
assert(round.startedAt==1019 and states[6].squad.id=="B" and states[6].squad.slot==2)
h.stop()
print("PASS missing manifest, failed verification, verified rejoin before deadline")

local core = Raid.new("isolated-core")
assert(core:prepare())
for id=1,16 do assert(core:addPlayer(id)) end
assert(core:disconnect(2))
gate(not core:start(1000),"core.start rejects 15 connected / 16 occupied (host has a separate guard)")
assert(failures==0, tostring(failures).." unresolved handoff gates")
