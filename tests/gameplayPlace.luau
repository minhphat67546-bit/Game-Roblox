-- Source-only gameplay branches can intentionally leave the shared place
-- untouched. Run the current scripts on the real place geometry in memory.
-- Pass --packaged to require an exact build and never substitute a script.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local strict=table.find(require("@lune/process").args,"--packaged")~=nil
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local server=place.ServerScriptService
local client=place.StarterPlayer.StarterPlayerScripts
local changed={}
local function check(obj,path)
    local source=fs.readFile(path):gsub("\r\n","\n")
    if obj.Source:gsub("\r\n","\n")==source then return end
    assert(not strict,"Stale packaged Source: "..path.." (sync the test copy first)")
    obj.Source=source
    assert(obj.Source==source,path)
    table.insert(changed,obj.Name)
end
check(server.Loot,"src/server/Loot.luau")
check(server.LootServer,"src/server/LootServer.server.luau")
check(server.Encounter,"src/server/Encounter.luau")
check(client.ItemModels,"src/client/ItemModels.luau")
check(client.Movement,"src/client/Movement.luau")
check(client.WeaponMotion,"src/client/WeaponMotion.luau")
check(client.WeaponFrames,"src/client/WeaponFrames.luau")
if #changed>0 then
    print("SOURCE TEST ONLY | stale in place, loaded in memory: "..table.concat(changed,", "))
else
    print("PACKAGED | gameplay sources match")
end
return place
