-- Included only in the generated Studio sandbox, never in the two real places.
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Storage=game:GetService("ServerStorage")
local Lighting=game:GetService("Lighting")
local Admission=require(script.Parent.FinalEvacuationAdmission)
local Queue=require(script.Parent.FinalEvacuationQueue)
local function guid() return game:GetService("HttpService"):GenerateGUID(false) end
return function(session,travel)
    assert(Run:IsStudio() and game.PlaceId==0 and game.GameId==0)
    local lobby=workspace.Map
    local raid=Storage.RaidScene.Map
    local lobbyLight=Instance.new("Folder")
    lobbyLight.Parent=Storage
    local function switchLights(toRaid)
        local from=if toRaid then Storage.RaidLight else lobbyLight
        local save=if toRaid then lobbyLight else Storage.RaidLight
        for _,obj in Lighting:GetChildren() do
            if obj:IsA("PostEffect") or obj:IsA("Sky") or obj:IsA("Atmosphere") then obj.Parent=save end
        end
        for _,obj in from:GetChildren() do obj.Parent=Lighting end
        Lighting.TimeOfDay=if toRaid then "17:23:23" else "00:00:00"
        Lighting.Brightness=if toRaid then 2.1 else 1.7
        Lighting.ExposureCompensation=if toRaid then -.17 else .07
        Lighting.Ambient=if toRaid then Color3.fromRGB(85,91,107) else Color3.fromRGB(153,171,208)
        Lighting.OutdoorAmbient=if toRaid then Color3.fromRGB(132,140,159) else Color3.fromRGB(160,182,211)
        Lighting.EnvironmentDiffuseScale=if toRaid then .32 else .28
        Lighting.EnvironmentSpecularScale=if toRaid then .36 else .4
    end
    local preview={}
    local stop,actor
    local turn=0
    function preview.admission(ui)
        local id=guid()
        local line={}
        assert(actor.UserId>0,"Use a signed-in solo Play test")
        for n=1,12 do
            line[n]={UserId=if actor.UserId==n then 100+n else n}
        end
        line[turn*3+1]=actor
        turn=(turn+1)%4
        local record=assert(Admission.issue(id,Queue.seats(line),workspace:GetServerTimeNow()+120))
        function ui.ready(control)
            for _,p in line do
                if p~=actor then assert(control:join(p,id)) end
            end
        end
        function ui.started(round)
            round.startedAt-=175
            round:tick(workspace:GetServerTimeNow())
        end
        return {manifest=record,receive=function(p) return if p==actor then id else nil end}
    end
    function preview.swap(kind,p)
        assert(p.Parent==Players and #Players:GetPlayers()==1,"Studio Loop is solo only")
        actor=p
        stop()
        local toRaid=kind=="Raid"
        local departing=if toRaid then lobby else raid
        local arriving=if toRaid then raid else lobby
        departing.Parent=Storage
        arriving.Parent=workspace
        switchLights(toRaid)
        session.rebind(kind)
        stop=assert(travel.run(session,preview))
        workspace:SetAttribute("LoopScene",kind)
    end
    workspace:SetAttribute("LoopScene","Lobby")
    stop=assert(travel.run(session,preview))
    return function() stop() end
end
