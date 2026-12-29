-- Read-only place integration. No grants, settlement, teleports or persistence.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Raid=require(script.Parent.FinalEvacuationRaid)
local Admission=require(script.Parent.FinalEvacuationAdmission)
local Markers=require(script.Parent.FinalEvacuationMarkers)
local place=script.Parent:FindFirstChild("LobbyHost") and "Lobby" or "Raid"
local registry,reason=Markers.bind(workspace,place,game:GetService("CollectionService"))
assert(registry,reason)
local raid=Raid.new(game:GetService("HttpService"):GenerateGUID(false))
local remote=RS.EvacuationV2
local session={raid=raid,place=place,count=registry.count}
local roster,connections,lastRequest,spawnHooks={},{},{},{}
local running=false
local lastRevision=-1
local controller,receive,heartbeat
local checking={}
local function now() return workspace:GetServerTimeNow() end

local function position(player)
    local spawn=Markers.spawn(registry,raid,roster[player])
    if not spawn then return end
    player.RespawnLocation=spawn
    local char=player.Character
    if char then char:PivotTo(spawn.CFrame*CFrame.new(0,4,0)) end
end

local function send(player,live)
    local id=roster[player]
    if not id then return end
    local state=raid:snapshot(id,now())
    if state.phase=="raid" then
        if raid.supplyFired then state.supply.markerIds={"Supply_01"} end
        if raid.radiationFired then state.radiation.zoneIds={"Radiation_Core","Radiation_North","Radiation_South"} end
    end
    remote:FireClient(player,state,live)
end

function session.step()
    if not running or place=="Lobby" then return end
    if session.status=="prestart_expired" then return end
    session.status=controller:step()
    if session.status=="prestart_expired" then
        if heartbeat then heartbeat:Disconnect() heartbeat=nil end
        return
    end
    if session.status=="started" then
        for player in roster do position(player) end
    end
    if lastRevision~=raid.revision then
        lastRevision=raid.revision
        for player in roster do send(player,true) end
    end
end

-- Proximity and eligibility are never permission to execute a transaction.
function session.inspect(player,id)
    if not running or not roster[player] or player.Parent~=Players then return false,"absent" end
    if type(id)~="string" or #id>64 then return false,"invalid" end
    local marker=registry.byId[id]
    if not marker or marker.kind~="Interact" then return false,"unknown" end
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health<=0 then return false,"not_alive" end
    local part=marker.instance
    local d=part.CFrame:PointToObjectSpace(root.Position)
    local h=part.Size*.5
    if not (math.abs(d.X)<=h.X and math.abs(d.Z)<=h.Z and math.abs(d.Y)<=h.Y+2) then
        return false,"out_of_range"
    end
    if place=="Lobby" then return Markers.checkLobbyInteract(registry,raid,id) end
    session.step()
    return Markers.checkExtractionInteract(registry,raid,roster[player],id,now())
end

local function request(player,msg)
    if not roster[player] or type(msg)~="table" then return end
    local t=now()
    if t<(lastRequest[player] or 0) then return end
    lastRequest[player]=t+.15
    if msg.op=="sync" then
        send(player,false)
    elseif msg.op=="inspectStation" then
        local ok,route=session.inspect(player,msg.station)
        if ok then send(player,false) end
        if Run:IsStudio() then print("Evacuation inspect",ok,route) end
    end
    -- No authoritative business, inventory or boarding adapter has been approved.
end

local function join(player)
    if not running or roster[player] or checking[player] or player.Parent~=Players then return end
    if place=="Raid" then
        if session.status=="prestart_expired" or not raid.players[player.UserId] then return end
        -- Only server-side verification may consume a ticket. It can yield.
        local token={}
        checking[player]=token
        local ok,verified=pcall(receive,player)
        if checking[player]~=token then return end
        checking[player]=nil
        if not ok or not running or player.Parent~=Players or not controller:join(player,verified) then return end
    end
    roster[player]=player.UserId
    if place=="Raid" then
        spawnHooks[player]=player.CharacterAdded:Connect(function()
            if running and roster[player] then position(player) end
        end)
        position(player)
    end
    send(player,false)
end

local function leave(player)
    checking[player]=nil
    if spawnHooks[player] then spawnHooks[player]:Disconnect() spawnHooks[player]=nil end
    if place=="Raid" and roster[player] then controller:leave(player) end
    roster[player],lastRequest[player]=nil,nil
end

-- A trusted server bootstrap supplies the reserved manifest and a verified
-- receive(player) callback. Local places have neither. Never infer seats.
function session.start(admission)
    if running or raid.cleanedUp then return false,"inactive" end
    if place=="Raid" then
        if type(admission)~="table" or type(admission.receive)~="function" then
            session.status="missing_admission"
            return false,session.status
        end
        local opened,reason=Admission.open(Raid,admission.manifest,now)
        if not opened then session.status=reason return false,reason end
        controller,receive=opened,admission.receive
        raid=controller.raid
        session.raid=raid
        session.status="waiting"
    end
    running=true
    table.insert(connections,remote.OnServerEvent:Connect(request))
    table.insert(connections,Players.PlayerAdded:Connect(join))
    table.insert(connections,Players.PlayerRemoving:Connect(leave))
    if place=="Raid" then
        local nextTick=0
        heartbeat=Run.Heartbeat:Connect(function()
            if now()>=nextTick then nextTick=now()+.1 session.step() end
        end)
    end
    for _,player in Players:GetPlayers() do join(player) end
    return true
end

function session.stop()
    if not running then return end
    running=false
    if heartbeat then heartbeat:Disconnect() heartbeat=nil end
    table.clear(checking)
    for _,conn in connections do conn:Disconnect() end
    for _,conn in spawnHooks do conn:Disconnect() end
    table.clear(roster)
    table.clear(lastRequest)
    table.clear(connections)
    table.clear(spawnHooks)
    if controller then controller:close() end
    receive=nil
end
return session
