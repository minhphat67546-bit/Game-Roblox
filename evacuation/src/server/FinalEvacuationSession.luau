-- Read-only place integration. No grants, settlement, teleports or persistence.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Raid=require(script.Parent.FinalEvacuationRaid)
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
    if raid.phase=="preparing" then
        local ready=0
        for _,p in raid.players do if p.connected then ready+=1 end end
        if ready==16 and raid:start(now()) then
            for player in roster do position(player) end
        end
    end
    raid:tick(now())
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
    if roster[player] then return end
    local id=player.UserId
    if Run:IsStudio() and id<=0 then id=2^40-id end
    roster[player]=id
    if place=="Raid" then
        if raid.players[id] then raid:reconnect(id) else raid:addPlayer(id) end
        spawnHooks[player]=player.CharacterAdded:Connect(function()
            if running and roster[player] then position(player) end
        end)
        position(player)
    end
    send(player,false)
end

local function leave(player)
    if spawnHooks[player] then spawnHooks[player]:Disconnect() spawnHooks[player]=nil end
    if place=="Raid" and roster[player] then raid:disconnect(roster[player]) end
    roster[player],lastRequest[player]=nil,nil
end

function session.start()
    if running or raid.cleanedUp then return end
    running=true
    if place=="Raid" then assert(raid:prepare()) end
    table.insert(connections,remote.OnServerEvent:Connect(request))
    table.insert(connections,Players.PlayerAdded:Connect(join))
    table.insert(connections,Players.PlayerRemoving:Connect(leave))
    for _,player in Players:GetPlayers() do join(player) end
    if place=="Raid" then
        local nextTick=0
        table.insert(connections,Run.Heartbeat:Connect(function()
            if now()>=nextTick then nextTick=now()+.1 session.step() end
        end))
    end
end

function session.stop()
    if not running then return end
    running=false
    for _,conn in connections do conn:Disconnect() end
    for _,conn in spawnHooks do conn:Disconnect() end
    table.clear(roster)
    table.clear(lastRequest)
    table.clear(connections)
    table.clear(spawnHooks)
    if place=="Raid" then
        if raid.phase=="results" then raid:toLobby() else raid:cancel(now()) end
        raid:cleanup()
    end
end
return session
