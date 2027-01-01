-- Authoritative lifecycle. Travel is injected by Host, never by a remote.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Raid=require(script.Parent.FinalEvacuationRaid)
local Admission=require(script.Parent.FinalEvacuationAdmission)
local Markers=require(script.Parent.FinalEvacuationMarkers)
local GameplayMod=script.Parent:FindFirstChild("FinalEvacuationGameplay")
local Gameplay=if GameplayMod then require(GameplayMod) else nil
local place=script.Parent:FindFirstChild("LobbyHost") and "Lobby" or "Raid"
if Run:IsStudio() and game.PlaceId==0 and workspace:GetAttribute("LoopScene")=="Raid" then place="Raid" end
local registry,reason=Markers.bind(workspace,place,game:GetService("CollectionService"))
assert(registry,reason)
local raid=Raid.new(game:GetService("HttpService"):GenerateGUID(false))
local remote=RS.EvacuationV2
local session={raid=raid,place=place,count=registry.count}
local roster,connections,lastRequest,spawnHooks={},{},{},{}
local hooks,gameplay
local running=false
local lastRevision=-1
local controller,receive,heartbeat
local checking={}
local GAMEPLAY_OPS={openChest=true,closeChest=true,take=true,takeAll=true,move=true,sort=true,lock=true,
    trade=true,upgrade=true,persistentStorage=true}
local function now() return workspace:GetServerTimeNow() end

local function position(player)
    local spawn=if place=="Lobby" then registry.byId.LobbySpawn.instance else Markers.spawn(registry,raid,roster[player])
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
    local extension=hooks and hooks.describe(player,state)
    if gameplay then extension=gameplay:describe(player,state,extension) end
    remote:FireClient(player,state,live,extension)
end

function session.settle(player,outcome)
    if not gameplay or not roster[player] then return nil end
    local res,err=gameplay:settle(roster[player],outcome)
    if res then raid:emit("settled",now()) end
    return res,err
end

function session.refresh()
    if not running then return end
    raid:emit("travel",now())
    for player in roster do send(player,false) end
end

function session.step()
    if not running or place=="Lobby" then return end
    if session.status=="prestart_expired" then return end
    session.status=controller:step()
    if session.status=="prestart_expired" then
        if heartbeat then heartbeat:Disconnect() heartbeat=nil end
        if hooks then hooks.finish("cancelled",roster) end
        return
    end
    if session.status=="started" then
        if hooks and hooks.started then hooks.started(raid) end
        for player in roster do
            position(player)
            if hooks and hooks.loadCharacter then hooks.loadCharacter(player) end
        end
    end
    if gameplay and raid.phase=="raid" and gameplay:step(now(),roster) then
        raid:emit("gameplay",now())
    end
    if lastRevision~=raid.revision then
        lastRevision=raid.revision
        for player in roster do send(player,true) end
        if hooks and raid.phase=="results" then hooks.finish("expired",roster) end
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
    local limits=lastRequest[player] or {}
    lastRequest[player]=limits
    local action=msg.op=="deploy" or msg.op=="board"
    local isGameplay=GAMEPLAY_OPS[msg.op]==true
    local channel=if action then "travel" elseif isGameplay then "gameplay" else "inspect"
    if t<(limits[channel] or 0) then return end
    limits[channel]=t+(if action then .4 elseif isGameplay then .18 else .12)
    if msg.op=="sync" then
        send(player,false)
    elseif msg.op=="inspectStation" then
        local ok,route=session.inspect(player,msg.station)
        if ok then
            if gameplay and place=="Lobby" then raid:emit("inspect",t) end
            send(player,false)
        end
        if Run:IsStudio() then print("Evacuation inspect",ok,route) end
    elseif isGameplay and gameplay then
        if msg.raidId~=raid.raidId then return end
        local allowDrift=msg.op=="openChest" or msg.op=="closeChest"
        if not allowDrift and msg.revision~=raid.revision then send(player,false) return end
        gameplay:handle(player,msg,t,function(p,st) return session.inspect(p,st) end)
        raid:emit("gameplay",t)
        send(player,false)
        return
    end
    if not hooks or not action or msg.raidId~=raid.raidId then return end
    if msg.revision~=raid.revision then send(player,false) return end
    if msg.op=="deploy" and (place~="Lobby" or msg.station~="Interact_Deploy") then return end
    if msg.op=="board" and place~="Raid" then return end
    local ok=session.inspect(player,msg.station)
    if ok and msg.revision==raid.revision then hooks.action(player,msg.op) end
end

local function join(player)
    if not running or roster[player] or checking[player] or player.Parent~=Players then return end
    if hooks and hooks.awaitPresence then
        local token={}
        checking[player]=token
        hooks.awaitPresence(player)
        if not running or checking[player]~=token or player.Parent~=Players then return end
        checking[player]=nil
    end
    if place=="Raid" then
        if session.status=="prestart_expired" or not raid.players[player.UserId] then
            if hooks and hooks.reject then hooks.reject(player) end
            return
        end
        -- Only server-side verification may consume a ticket. It can yield.
        local token={}
        checking[player]=token
        local ok,verified=pcall(receive,player)
        if checking[player]~=token then return end
        checking[player]=nil
        if not ok or not running or player.Parent~=Players or not controller:join(player,verified) then
            if hooks and hooks.reject then hooks.reject(player) end
            return
        end
    end
    roster[player]=player.UserId
    if hooks or place=="Raid" then
        spawnHooks[player]=player.CharacterAdded:Connect(function()
            if running and roster[player] then position(player) end
        end)
        position(player)
    end
    if hooks and hooks.arrived then hooks.arrived(player) end
    send(player,false)
end

local function leave(player)
    checking[player]=nil
    if spawnHooks[player] then spawnHooks[player]:Disconnect() spawnHooks[player]=nil end
    if place=="Raid" and roster[player] then controller:leave(player) end
    if gameplay and roster[player] then gameplay:onDepart(roster[player]) end
    roster[player],lastRequest[player]=nil,nil
    if hooks and hooks.depart then hooks.depart(player) end
end

-- The bootstrap supplies the manifest and a verified receive(player) callback.
function session.start(admission,adapter)
    if adapter and not running then hooks=adapter end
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
        if hooks and hooks.ready then hooks.ready(controller) end
    end
    running=true
    gameplay=if Gameplay then Gameplay.new(place,raid,registry) else nil
    session.gameplay=gameplay
    table.insert(connections,remote.OnServerEvent:Connect(request))
    table.insert(connections,Players.PlayerAdded:Connect(join))
    table.insert(connections,Players.PlayerRemoving:Connect(leave))
    if place=="Raid" then
        local nextTick=0
        heartbeat=Run.Heartbeat:Connect(function()
            if now()>=nextTick then nextTick=now()+.1 session.step() end
        end)
    end
    for _,player in Players:GetPlayers() do task.spawn(join,player) end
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
    controller,receive,hooks,gameplay=nil,nil,nil,nil
    session.gameplay=nil
end
-- Only the offline Studio runner can switch the active map in one DataModel.
function session.rebind(kind)
    assert(Run:IsStudio() and game.PlaceId==0 and not running)
    place=kind
    registry=assert(Markers.bind(workspace,place,game:GetService("CollectionService")))
    raid=Raid.new(game:GetService("HttpService"):GenerateGUID(false))
    lastRevision=-1
    session.raid,session.place,session.count,session.status=raid,place,registry.count,nil
end
return session
