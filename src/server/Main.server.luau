local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Race = require(script.Parent.Race)
local buildCourse = require(script.Parent.Course)

local course = workspace:FindFirstChild("DaoMay")
if not course then
	course = buildCourse()
	course.Parent = workspace
end
local gates = course.Gates
local total = #gates:GetChildren()
local races = {}

local function publish(player, race)
	player:SetAttribute("Checkpoint", race.checkpoint)
	player:SetAttribute("StartTime", race.started)
	player:SetAttribute("BestTime", race.best)
	player:SetAttribute("FinishTime", race.finished)
end

local function respawnAtGate(root, race)
	local target = if race.checkpoint == 0 then course.Start else gates[tostring(race.checkpoint)]
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.new(target.CFrame.Position + Vector3.new(0, 4, 0))
end

local function join(player)
	if races[player] then
		return
	end
	local race = Race.new(total)
	races[player] = race
	player:SetAttribute("GateCount", total)
	publish(player, race)

	local function onSpawn(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and character == player.Character then
			respawnAtGate(root, race)
		end
	end
	player.CharacterAdded:Connect(onSpawn)
	if player.Character then
		task.spawn(onSpawn, player.Character)
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	races[player] = nil
end)
for _, player in Players:GetPlayers() do
	join(player)
end

ReplicatedStorage.Replay.OnServerEvent:Connect(function(player)
	local race = races[player]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if race and root and Race.replay(race) then
		respawnAtGate(root, race)
		publish(player, race)
	end
end)

-- Sample the next gate only. A fall costs time but never resets the clock.
local function update(player, race, root, now)
	local pos = root.Position
	if pos.Y < -16 then
		respawnAtGate(root, race)
		return
	end
	if race.finished then
		return
	end
	if not race.started and pos.Z <= course.StartLine.CFrame.Position.Z then
		Race.start(race, now)
		publish(player, race)
	end
	local nextGate = race.checkpoint + 1
	local pad = gates[tostring(nextGate)]
	local delta = pos - pad.CFrame.Position
	if math.abs(delta.X) <= pad.Size.X / 2 and math.abs(delta.Z) <= pad.Size.Z / 2
		and delta.Y >= 0 and delta.Y <= 10 and Race.reach(race, nextGate, now) then
		publish(player, race)
	end
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.05 then
		return
	end
	elapsed = 0
	local now = workspace:GetServerTimeNow()
	for player, race in races do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			update(player, race, root, now)
		end
	end
end)
