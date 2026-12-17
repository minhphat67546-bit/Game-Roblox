-- All coordinates describe the top of the platform. The route runs towards -Z.
local v = Vector3.new
local rgb = Color3.fromRGB
local mint = rgb(97, 221, 167)
local teal = rgb(28, 142, 137)
local cream = rgb(255, 247, 211)
local gold = rgb(255, 183, 58)
local coral = rgb(255, 105, 83)
local violet = rgb(145, 130, 236)
local rock = rgb(106, 91, 145)

-- Each row ends at a checkpoint. The smaller pads get narrower along the way.
local stages = {
	{ v(0, 0, -16), v(3, 1, -28), v(3, 1, -44) },
	{ v(-1, 2, -61), v(-7, 3, -73), v(-10, 3, -90) },
	{ v(-5, 3, -107), v(2, 4, -119), v(7, 5, -131), v(7, 5, -148) },
	{ v(3, 5, -165), v(-4, 4, -177), v(2, 4, -189), v(5, 4, -206) },
	{ v(0, 5, -223), v(-6, 6, -235), v(0, 7, -247), v(4, 8, -264) },
}

local function part(parent, name, size, position, color, solid)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(position)
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Parent = parent
	return p
end

local function puff(parent, center, size, color)
	local p = part(parent, "Puff", size, center, color)
	p.Shape = Enum.PartType.Ball
	p.CastShadow = false
end

local function tree(parent, base, color)
	part(parent, "Trunk", v(0.9, 4, 0.9), base + v(0, 2, 0), rock)
	puff(parent, base + v(0, 4.8, 0), v(4, 5, 4), color)
	puff(parent, base + v(1.2, 4, 0), v(3, 3, 3), color)
end

local function island(parent, center)
	part(parent, "Meadow", v(20, 1.5, 16), center - v(0, 0.75, 0), mint, true)
	part(parent, "Cliff", v(19, 3, 15), center - v(0, 3, 0), rock)
	part(parent, "Cliff", v(14, 3, 12), center - v(0, 6, 0), violet)
	part(parent, "Cliff", v(8, 4, 7), center - v(1, 9, 0), rock)
	tree(parent, center + v(8, 0, 5), coral)
	tree(parent, center + v(-8, 0, -4), teal)
end

local function gate(parent, center, index)
	local finish = index == #stages
	local color = if finish then coral else gold
	local pad = part(parent, tostring(index), v(14, 0.12, 5), center, color)
	pad.Material = Enum.Material.Neon
	for _, side in { -7, 7 } do
		part(pad, "Post", v(0.8, 10, 0.8), center + v(side, 5, 0), cream)
		part(pad, "Cap", v(1.4, 1.4, 1.4), center + v(side, 10, 0), color)
	end
	local beam = part(pad, "Arch", v(15, 1.4, 1), center + v(0, 9, 0), color)
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(120, 34)
	sign.MaxDistance = 68
	sign.Parent = beam
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 20
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.15
	label.Text = if finish then "ĐÍCH" else "CỔNG " .. index
	label.Parent = sign
end

local function step(parent, center, nextCenter, width, color)
	local pad = part(parent, "Step", v(width, 1.5, 8), center - v(0, 0.75, 0), color, true)
	part(pad, "Base", v(width - 1, 1, 7), center - v(0, 2, 0), rock)
	local direction = CFrame.lookAt(center, v(nextCenter.X, center.Y, nextCenter.Z))
	for _, side in { -1, 1 } do
		local stripe = part(pad, "Arrow", v(2.4, 0.08, 0.48), center, cream)
		stripe.CFrame = direction * CFrame.new(side * 0.84, 0.04, 0) * CFrame.Angles(0, -side * math.pi / 4, 0)
	end
end

return function()
	local course = Instance.new("Folder")
	course.Name = "DaoMay"
	local gates = Instance.new("Folder")
	gates.Name = "Gates"
	gates.Parent = course

	island(course, v(0, 0, 0))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Start"
	spawn.Size = v(6, 1, 6)
	spawn.CFrame = CFrame.new(0, -0.5, 0)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = course
	part(course, "StartLine", v(20, 0.1, 1), v(0, 0, -6), cream)

	for index, stage in stages do
		for i, center in stage do
			if i == #stage then
				island(course, center)
				gate(gates, center, index)
			else
				step(course, center, stage[i + 1], 10 - index, if i % 2 == 0 then violet else teal)
			end
		end
	end

	for i = 0, 17 do
		local side = if i % 2 == 0 then 1 else -1
		local center = v(side * (25 + i % 4 * 8), -12 - i % 3 * 3, -i * 16)
		for j = -1, 1 do
			puff(course, center + v(7 * j, -math.abs(j) * 3, 0), v(16, 12, 12), rgb(246, 250, 255))
		end
		if i % 3 == 0 then
			island(course, center + v(side * 24, 20 + i % 5 * 3, 0))
		end
	end
	return course
end
