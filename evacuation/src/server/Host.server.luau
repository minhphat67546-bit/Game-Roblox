local root=script.Parent
local players=game:GetService("Players")
local run=game:GetService("RunService")
local localOnly=run:IsStudio() and game.PlaceId==0 and game.GameId==0
local raid=not root:FindFirstChild("LobbyHost")
if raid and not localOnly then players.CharacterAutoLoads=false end
local session=require(root.FinalEvacuationSession)
local travel=require(root.FinalEvacuationTravel)
local loop=root:FindFirstChild("StudioLoop")
local ok,stop,reason=pcall(function()
    if loop then
        assert(localOnly,"Studio demo is offline only")
        return require(loop)(session,travel)
    end
    return travel.run(session)
end)
if ok and stop then
    game:BindToClose(stop)
else
    warn("Final Evacuation held",if ok then reason else "host_setup_failed")
    if not localOnly then
        local function unavailable(p) p:Kick("Phiên chưa sẵn sàng. Hãy vào lại sảnh.") end
        players.PlayerAdded:Connect(unavailable)
        for _,p in players:GetPlayers() do unavailable(p) end
    end
end
