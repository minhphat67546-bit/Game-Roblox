-- Check the baked place, using a margin inside the edges for takeoff and landing.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local world = roblox.deserializePlace(fs.readFile("build/DaoMay.rbxlx")).Workspace
local map = world.DaoMay
local route = {}
local gates = map.Gates:GetChildren()
local function onRoute(p)
	return p.Name == "Step" or (p.Name == "Meadow" and math.abs(p.CFrame.X) < 20)
end
for _, p in map:GetChildren() do
	if onRoute(p) then
		assert(p.Anchored and p.CanCollide)
		table.insert(route, p)
	end
end
table.sort(route, function(a, b)
	return a.CFrame.Z > b.CFrame.Z
end)

local walkSpeed, jumpSpeed = 16, 50
local g = world.Gravity
local margin = 0.65
local checkpoint = 0
for i, p in route do
	local top = p.CFrame.Position + roblox.Vector3.new(0, p.Size.Y / 2, 0)
	if p.Name == "Meadow" then
		local target = if checkpoint == 0 then map.Start else map.Gates[tostring(checkpoint)]
		assert((target.CFrame.Position - top).Magnitude < 1, "Missing spawn or gate on meadow")
		checkpoint += 1
	end
	if i == 1 then
		continue
	end
	local prev = route[i - 1]
	local offset = p.CFrame.Position - prev.CFrame.Position
	local rise = offset.Y + (p.Size.Y - prev.Size.Y) / 2
	local clearance = (prev.Size + p.Size) / 2
	local dx = math.max(0, math.abs(offset.X) - clearance.X + 2 * margin)
	local dz = math.max(0, -offset.Z - clearance.Z + 2 * margin)
	local airTime = (jumpSpeed + math.sqrt(jumpSpeed^2 - 2 * g * rise)) / g
	assert(math.sqrt(dx^2 + dz^2) < walkSpeed * airTime, "Jump out of reach at platform " .. i)
end
assert(checkpoint == #gates + 1 and #route > checkpoint)
print("PASS:", #gates, "gates on islands and", #route - 1, "jumps within estimated range")
