-- Connect before requesting the first full snapshot. UI mounting may finish later.
local bridge=require(script.Parent:WaitForChild("EvacuationBridge"))
local remote=game:GetService("ReplicatedStorage"):WaitForChild("EvacuationV2")
local synced=false
remote.OnClientEvent:Connect(function(snapshot,live)
    bridge.push(snapshot,nil,synced and live)
    synced=true
end)
bridge.StationOpened:Connect(function(id)
    remote:FireServer({op="inspectStation",station=id})
end)
-- V2 is read-only. Do not forward inventory or station transaction intents.
remote:FireServer({op="sync"})
