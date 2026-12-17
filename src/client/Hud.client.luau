local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local replay = ReplicatedStorage:WaitForChild("Replay")

local navy = Color3.fromRGB(24, 36, 67)
local mint = Color3.fromRGB(108, 245, 190)
local yellow = Color3.fromRGB(255, 212, 95)
local white = Color3.new(1, 1, 1)
local gui = Instance.new("ScreenGui")
gui.Name = "DaoMayHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function round(frame, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
end

local function panel(width, height, y, offset)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, y)
	frame.Position = UDim2.new(0.5, 0, y, offset)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = navy
	frame.BackgroundTransparency = 0.06
	round(frame, 18)
	frame.Parent = gui
	return frame
end

local function text(parent, y, size, color, content)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, size + 8)
	label.Position = UDim2.fromOffset(0, y)
	label.Font = Enum.Font.GothamBold
	label.TextSize = size
	label.TextColor3 = color
	label.Text = content
	label.Parent = parent
	return label
end

local bar = panel(296, 76, 0, 8)
local status = text(bar, 8, 16, mint, "ĐẢO MÂY")
status.Size = UDim2.fromOffset(172, 24)
local timer = text(bar, 7, 18, yellow, "00:00.00")
timer.Size = UDim2.fromOffset(116, 26)
timer.Position = UDim2.fromOffset(172, 7)
local hint = text(bar, 41, 14, white, "Qua vạch trắng để bắt đầu")

local result = panel(296, 216, 0.5, 0)
result.Visible = false
text(result, 18, 20, mint, "ĐÃ VỀ ĐÍCH!")
local score = text(result, 49, 36, white, "")
local best = text(result, 102, 16, yellow, "")
local button = Instance.new("TextButton")
button.Size = UDim2.new(1, -40, 0, 48)
button.Position = UDim2.fromOffset(20, 146)
button.BackgroundColor3 = mint
button.TextColor3 = navy
button.Font = Enum.Font.GothamBold
button.TextSize = 18
button.Text = "Chơi lại"
round(button, 14)
button.Parent = result
button.Activated:Connect(function()
	replay:FireServer()
end)

local function formatTime(seconds)
	local ticks = math.floor(math.max(seconds, 0) * 100)
	return string.format("%02d:%02d.%02d", ticks // 6000, ticks // 100 % 60, ticks % 100)
end

local function refresh()
	local passed = player:GetAttribute("Checkpoint") or 0
	local count = player:GetAttribute("GateCount")
	local started = player:GetAttribute("StartTime")
	local finished = player:GetAttribute("FinishTime")
	status.Text = if count then string.format("ĐẢO MÂY   •   %d/%d", passed, count) else "ĐẢO MÂY"
	result.Visible = finished ~= nil
	bar.Visible = not result.Visible
	if finished then
		score.Text = formatTime(finished)
		best.Text = "Kỷ lục phiên này   " .. formatTime(player:GetAttribute("BestTime") or finished)
	elseif started then
		hint.Text = if passed + 1 == count then "Băng qua cổng đích!" else "Đến cổng " .. (passed + 1)
	else
		timer.Text = "00:00.00"
		hint.Text = "Qua vạch trắng để bắt đầu"
	end
end

for _, key in { "Checkpoint", "GateCount", "StartTime", "FinishTime", "BestTime" } do
	player:GetAttributeChangedSignal(key):Connect(refresh)
end
refresh()
RunService.RenderStepped:Connect(function()
	local start = player:GetAttribute("StartTime")
	if start and bar.Visible then
		timer.Text = formatTime(workspace:GetServerTimeNow() - start)
	end
end)
