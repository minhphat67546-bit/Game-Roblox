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
-- Forward a narrow travel intent. The server still checks the living player,
-- station, phase, own assigned exit and current revision.
bridge.Requested:Connect(function(msg)
    if type(msg)~="table" or type(msg.station)~="string"
        or type(msg.revision)~="number" or type(msg.raidId)~="string" then return end
    if (msg.op=="deploy" and msg.station=="Interact_Deploy")
        or (msg.op=="board" and msg.station:match("^Extraction_[ABCD]_Interact$")) then
        remote:FireServer({op=msg.op,station=msg.station,raidId=msg.raidId,revision=msg.revision})
    end
end)
remote:FireServer({op="sync"})
