-- Bake the same course used by Rojo playtests into a place visible in Studio edit mode.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

if not fs.isDir("build") then
	fs.writeDir("build")
end
local result = process.exec("rojo", { "build", "-o", "build/source.rbxlx" })
assert(result.ok, result.stderr)
local game = roblox.deserializePlace(fs.readFile("build/source.rbxlx"))
local buildCourse = luau.load(game.ServerScriptService.Course.Source, {
	debugName = "Course",
	environment = roblox,
})()
local course = buildCourse()
course.Parent = game.Workspace
local camera = roblox.Instance.new("Camera")
camera.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(0, 12, 16), roblox.Vector3.new(0, 1, -14))
camera.Focus = roblox.CFrame.new(0, 1, -14)
camera.Parent = game.Workspace
game.Workspace.CurrentCamera = camera

local output = "build/DaoMay.rbxlx"
local data = roblox.serializePlace(game, true)
local place = roblox.deserializePlace(data)
local map = place.Workspace.DaoMay
assert(map.Start:IsA("SpawnLocation"))
assert(place.ReplicatedStorage.Replay:IsA("RemoteEvent"))
assert(place.ServerScriptService.Main:IsA("Script"))
assert(place.StarterPlayer.StarterPlayerScripts.Hud:IsA("LocalScript"))
local gates = map.Gates:GetChildren()
assert(#gates > 0)
for i = 1, #gates do
	assert(map.Gates[tostring(i)]:IsA("BasePart"))
end
fs.writeFile(output, data)
print("Built", output, "with", #gates, "gates")
