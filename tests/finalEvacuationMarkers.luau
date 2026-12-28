-- Isolated map registry fixture: NOT real Studio or file-byte verification.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local c=luau.load(fs.readFile("evacuation/src/shared/FinalEvacuationContract.luau"))()
local env={game={GetService=function(_,n) assert(n=="ReplicatedStorage"); return {FinalEvacuationContract="C",WaitForChild=function(_,k) assert(k=="FinalEvacuationContract"); return "C" end} end},require=function(id) assert(id=="C"); return c end}
local M=luau.load(fs.readFile("evacuation/src/server/FinalEvacuationMarkers.luau"),{environment=env})()
local Raid=luau.load(fs.readFile("evacuation/src/server/FinalEvacuationRaid.luau"),{environment=env})()
local function node(name,kind,attrs)
 local t={Name=name,children={},kind=kind or "Part",attrs=attrs or {}}
 function t:GetAttribute(key) return self.attrs[key] end
 function t:GetChildren() return self.children end
 function t:FindFirstChild(key) for _,v in ipairs(self.children) do if v.Name==key then return v end end end
 function t:IsA(key) return self.kind==key end
 function t:add(v) table.insert(self.children,v); return v end
 return t
end
local function fixture(place)
 local root=node("GameplayMarkers","Folder");local folders={}
 local function add(folder,id,kind)
  if not folders[folder] then folders[folder]=root:add(node(folder,"Folder")) end
  return folders[folder]:add(node(id,"Part",{MarkerType=kind}))
 end
 if place=="Lobby" then
  add("SquadSpawns","LobbySpawn","Spawn")
  for _,s in ipairs({"Deploy","Gallery","Leaderboard","Market","Return","Storage","Workshop"}) do
   add("InteractPoints","Interact_"..s,"Interact")
  end
 else
  for _,s in ipairs(c.SQUADS) do
   for i=1,4 do add("SquadSpawns",string.format("Squad%s_%02d",s,i),"SquadSpawn") end
   add("ExtractionPoints","Extraction_"..s,"ExtractionZone")
   add("ExtractionPoints","Extraction_"..s.."_Ship","ShipAnchor")
   add("InteractPoints","Extraction_"..s.."_Interact","Interact")
  end
  for _,s in ipairs({"Apartments","Depot","GasStation","Hospital","Junkyard","Rail","Residential","School","Supermarket","Vault"}) do
   add("LootSpawns","Loot_"..s.."_01","LootSpawn")
  end
  for _,s in ipairs({"Core","North","South"}) do add("RadiationZones","Radiation_"..s,"RadiationZone") end
  add("SupplyPoints","Supply_01","SupplyPoint")
  add("VaultPoints","Vault_Alarm","Siren")
  add("VaultPoints","Vault_Door","VaultDoor")
  add("VaultPoints","Vault_WarningLight","WarningLight")
  add("InteractPoints","Vault_Console","Interact")
 end
 return root
end
local lobby=assert(M.bind(fixture("Lobby"),"Lobby"))
local raid=assert(M.bind(fixture("Raid"),"Raid"))
assert(lobby.count==8 and raid.count==46)
local bad=fixture("Raid")
bad:FindFirstChild("ExtractionPoints"):FindFirstChild("Extraction_A").attrs.MarkerType="ShipAnchor"
local _,reason=M.bind(bad,"Raid");assert(reason=="wrong_marker_type:Extraction_A")
local r=Raid.new("fixture-map")
assert(r:prepare())
for uid=1,16 do assert(r:addPlayer(uid)) end
assert(r:start(1000))
for uid=1,16 do
 local spawn,id=M.spawn(raid,r,uid)
 assert(spawn and id)
 local target=c.exitForSquad(r.players[uid].squadId)
 assert(not M.checkExtractionInteract(raid,r,uid,target.."_Interact",1179))
end
r:tick(1180)
for uid=1,16 do
 local target=c.exitForSquad(r.players[uid].squadId)
 assert(M.checkExtractionInteract(raid,r,uid,target.."_Interact",1180))
 assert(not M.checkExtractionInteract(raid,r,uid,target.."_Ship",1180))
 assert(not M.checkExtractionInteract(raid,r,uid,target,1180))
 for _,id in ipairs(c.EXTRACTIONS) do
  if id~=target then
   local ok,reason=M.checkExtractionInteract(raid,r,uid,id.."_Interact",1180)
   assert(not ok and reason=="wrong_squad_extraction")
  end
 end
end
assert(#assert(M.eventMarkers(raid,"loot"))==10)
assert(#assert(M.eventMarkers(raid,"supply"))==1)
assert(#assert(M.eventMarkers(raid,"radiation"))==3)
assert(#assert(M.eventMarkers(raid,"vault"))==4)
assert(not M.checkLobbyInteract(raid,r,"Interact_Market"))
assert(not M.checkLobbyInteract(lobby,r,"Interact_Market"))
r:disconnect(1)
assert(not M.checkExtractionInteract(raid,r,1,"Extraction_C_Interact",1181))
assert(r:reconnect(1))
assert(M.checkExtractionInteract(raid,r,1,"Extraction_C_Interact",1181))
r:tick(1360)
assert(not M.checkExtractionInteract(raid,r,1,"Extraction_C_Interact",1360))
assert(r:toLobby() and r:cleanup())
assert(not M.checkExtractionInteract(raid,r,1,"Extraction_C_Interact",1400))
assert(M.checkLobbyInteract(lobby,r,"Interact_Storage"))
assert(M.checkLobbyInteract(lobby,r,"Interact_Workshop"))
assert(M.checkLobbyInteract(lobby,r,"Interact_Market"))
local cancelled=Raid.new("cancel-map")
assert(cancelled:prepare() and cancelled:cancel(0) and cancelled:cleanup())
assert(not M.checkExtractionInteract(raid,cancelled,1,"Extraction_C_Interact",5000))
print("PASS mock map fixture: 8/46 IDs; 16 spawns; opposite exits; before/wrong/end/rejoin/cancel; lobby-only")
