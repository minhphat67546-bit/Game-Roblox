local Map=require("../evacuation/src/client/EvacuationMap")
local UI=require("../evacuation/src/client/EvacuationUI")
local fs=require("@lune/fs")
local roblox=require("@lune/roblox")
local dir=assert(require("@lune/process").args[1],"pass maps/final-evacuation folder")
local function markers(filename)
    return roblox.deserializePlace(fs.readFile(dir.."/"..filename..".rbxlx")).Workspace.Map.GameplayMarkers
end
local v7=fs.isFile(dir.."/Raid-560-07-Orbit-L1.rbxlx")
local lobby=markers(if v7 then "Lobby-Orbit-L1" else "Lobby-Orbit-UIverse")
local raid=markers(if v7 then "Raid-560-07-Orbit-L1" else "Raid-AC-BD-Mini")
if v7 then
    local map=raid.Parent
    local seen={}
    for _,zone in {"HOME","GAS","JUNK","MARKET","HOSP","RAIL","BANK","APT","BASE","SCHOOL"} do
        if zone~="SCHOOL" then
            assert(map.Geometry[zone]["FE-06-"..zone]:IsA("Model"))
        end
        local cache=map.Aftermath[zone]:FindFirstChild("Sealed case",true)
        local art=cache.Parent["Loot_"..zone]
        local outline=assert(art:FindFirstChildWhichIsA("Highlight",true))
        assert(outline.Enabled and outline.DepthMode==roblox.Enum.HighlightDepthMode.Occluded,zone)
        local match
        for _,marker in raid.LootSpawns:GetChildren() do
            if (marker.CFrame.Position-cache.CFrame.Position).Magnitude<.05 then
                assert(not match and not seen[marker.Name],zone)
                match=marker.Name
            end
        end
        seen[assert(match,zone)]=true
    end
    assert(#raid.LootSpawns:GetChildren()==10)
    print("PASS Raid 07: nine districts, ten distinct cases, occluded outlines and loot marker alignment")
end
local count=0
for _,station in lobby.InteractPoints:GetChildren() do
    assert(Map.stations[station.Name])
    assert(Map.nearest(lobby,station.CFrame.Position)==station.Name)
    assert(not Map.nearest(lobby,station.CFrame.Position+roblox.Vector3.new(0,90,0)))
    count+=1
end
assert(count==7 and not Map.nearest(raid,raid.InteractPoints.Vault_Console.CFrame.Position))
local total=0
for team,exit in {A="C",B="D",C="A",D="B"} do
    local marker="Extraction_"..exit
    local packet={schemaVersion=2,markerManifestVersion=2,raidId="x",revision=1,phase="raid",
        squad={id=team,members={1}},startedAt=1000,serverNow=1180,
        extraction={activeMarkerId=marker,assignedMarkerId=marker,announced=true}}
    local function visible(now) return Map.target(raid,UI.fromV2(packet),now) end
    local dest=assert(visible(1180))
    assert(dest.Name==marker.."_Interact")
    assert(not visible(1179) and not visible(1360))
    for _,spawn in raid.SquadSpawns:GetChildren() do
        local u,v=Map.project(raid,spawn.CFrame.Position)
        assert(u>=0 and u<=1 and v>=0 and v<=1)
        total+=1
    end
    for _,id in {"A","B","C","D"} do
        packet.extraction.activeMarkerId="Extraction_"..id
        assert((visible(1180)~=nil)==(exit==id))
    end
    packet.extraction.activeMarkerId=marker
    packet.extraction.announced=false
    assert(not visible(1180))
    packet.extraction.announced=true
    packet.squad=nil
    assert(not visible(1180))
end
assert(total==64)
print("PASS 7 real stations, 4 squad pins, 64 map projections, denied early/expired/mismatch/no team")

-- Match the exact CSV position, size and rotation for every marker.
local rows=0
for line in fs.readFile(dir.."/markers.csv"):gmatch("[^\r\n]+") do
    local values=string.split(line,",")
    if values[1]=="Lobby" or values[1]=="Raid" then
        local folder=if values[1]=="Lobby" then lobby else raid
        local marker=folder[values[2]][values[3]]
        assert(marker:GetAttribute("MarkerType")==values[4])
        local cf={marker.CFrame:GetComponents()}
        local actual={cf[1],cf[2],cf[3],marker.Size.X,marker.Size.Y,marker.Size.Z,table.unpack(cf,4)}
        for i=1,15 do assert(math.abs(actual[i]-tonumber(values[9+i]))<.0001,marker.Name.."/"..i) end
        rows+=1
    end
end
assert(rows==54)
print("PASS 54/54 markers vs CSV: type, position, dimensions and rotation")
local pm=require("@lune/process").args[2]
if pm then
    local luau=require("@lune/luau")
    local contract=luau.load(fs.readFile(pm.."/src/shared/FinalEvacuationContract.luau"))()
    local function server(name)
        return luau.load(fs.readFile(pm.."/src/server/FinalEvacuation"..name..".luau"),{
            environment={game={GetService=function(_,n) assert(n=="ReplicatedStorage"); return {FinalEvacuationContract=contract,WaitForChild=function(_,k) assert(k=="FinalEvacuationContract"); return contract end} end},require=function(k)return k end}
        })()
    end
    local m=server("Markers")
    local registry=assert(m.bind(raid,"Raid"))
    local hub=assert(m.bind(lobby,"Lobby"))
    assert(registry.count==46 and hub.count==8)
    local round=server("Raid").new("fixture-map")
    for id in Map.stations do
        local ok,action=m.checkLobbyInteract(hub,round,id)
        assert(ok and Map.action[id]==action,id)
    end
    assert(round:prepare())
    for uid=1,12 do assert(round:addPlayer(uid)) end
    assert(round:start(1000))
    round:tick(1180)
    for uid=1,12 do
        local pin=assert(Map.target(raid,UI.fromV2(round:snapshot(uid,1180)),1180))
        assert(m.checkExtractionInteract(registry,round,uid,pin.Name,1180))
        for _,id in {"A","B","C","D"} do
            local other="Extraction_"..id.."_Interact"
            if other~=pin.Name then
                assert(not m.checkExtractionInteract(registry,round,uid,other,1180))
            end
        end
    end
    print("PASS #76 real marker binding: 8+46, seven actions, 12 assigned exits, 36 rejected mismatches")
end
