-- Connect before requesting the first full snapshot. UI mounting may finish later.
local bridge=require(script.Parent:WaitForChild("EvacuationBridge"))
local remote=game:GetService("ReplicatedStorage"):WaitForChild("EvacuationV2")
local synced=false
remote.OnClientEvent:Connect(function(snapshot,live,extension)
    bridge.push(snapshot,extension,synced and live)
    synced=true
end)
bridge.StationOpened:Connect(function(id)
    remote:FireServer({op="inspectStation",station=id})
end)
-- Forward narrow, validated intents only. Server still enforces living player,
-- station/chest proximity, phase, squad exit, revision, and idempotency.
local function validChest(id)
    return type(id)=="string" and #id<=64 and id:match("^Loot_[A-Za-z0-9_]+$")~=nil
end
local function validItem(id)
    return type(id)=="string" and #id>0 and #id<=128
end
local function attachReq(payload,msg)
    if type(msg.requestId)=="string" and #msg.requestId>0 and #msg.requestId<=96 then
        payload.requestId=msg.requestId
    end
    return payload
end
bridge.Requested:Connect(function(msg)
    if type(msg)~="table" or type(msg.revision)~="number" or type(msg.raidId)~="string" then return end
    local op=msg.op
    if type(msg.station)=="string" then
        if (op=="deploy" and msg.station=="Interact_Deploy")
            or (op=="board" and msg.station:match("^Extraction_[ABCD]_Interact$")) then
            remote:FireServer(attachReq({op=op,station=msg.station,raidId=msg.raidId,revision=msg.revision},msg))
            return
        elseif ((op=="trade" and msg.station=="Interact_Market")
            or (op=="upgrade" and msg.station=="Interact_Workshop")
            or (op=="persistentStorage" and msg.station=="Interact_Storage")) and validItem(msg.itemId) then
            remote:FireServer(attachReq({op=op,station=msg.station,itemId=msg.itemId,raidId=msg.raidId,revision=msg.revision},msg))
            return
        end
    end
    if (op=="openChest" or op=="closeChest") and validChest(msg.chestId) then
        remote:FireServer(attachReq({op=op,chestId=msg.chestId,raidId=msg.raidId,revision=msg.revision},msg))
    elseif op=="take" and validChest(msg.chestId) and validItem(msg.itemId) then
        remote:FireServer(attachReq({op=op,chestId=msg.chestId,itemId=msg.itemId,raidId=msg.raidId,revision=msg.revision},msg))
    elseif op=="takeAll" and validChest(msg.chestId) then
        remote:FireServer(attachReq({op=op,chestId=msg.chestId,raidId=msg.raidId,revision=msg.revision},msg))
    elseif op=="move" then
        if validChest(msg.chestId) and validItem(msg.itemId) and type(msg.x)=="number" and type(msg.y)=="number" then
            remote:FireServer(attachReq({op=op,chestId=msg.chestId,itemId=msg.itemId,x=msg.x,y=msg.y,raidId=msg.raidId,revision=msg.revision},msg))
        elseif type(msg.selection)=="table" and msg.selection.src~="vault" and msg.selection.dst~="vault" then
            remote:FireServer(attachReq({op=op,selection={i=msg.selection.i,x=msg.selection.x,y=msg.selection.y,rot=msg.selection.rot==true,src=msg.selection.src,dst=msg.selection.dst},raidId=msg.raidId,revision=msg.revision},msg))
        end
    elseif op=="sort" then
        remote:FireServer(attachReq({op=op,raidId=msg.raidId,revision=msg.revision},msg))
    elseif op=="lock" and type(msg.selection)=="table" and type(msg.selection.i)=="number" then
        remote:FireServer(attachReq({op=op,selection={i=msg.selection.i},raidId=msg.raidId,revision=msg.revision},msg))
    end
end)
remote:FireServer({op="sync"})
