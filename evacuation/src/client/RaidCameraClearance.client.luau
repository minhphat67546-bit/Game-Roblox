-- Raid Aftermath. Client-side third-person obstruction correction only.
-- Roblox drives the orbit, zoom, FOV and camera subject. Leave bodycam and aiming alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local map = workspace:WaitForChild("Map")
local filter = RaycastParams.new()
filter.FilterType = Enum.RaycastFilterType.Include
local function includeDistricts()
    local list = {}
    for _, key in {"Geometry","Interiors","Aftermath","Landmarks","ArtPass","Cover"} do
        local group = map:FindFirstChild(key)
        if group then table.insert(list, group) end
    end
    filter.FilterDescendantsInstances = list
end
includeDistricts()
filter.RespectCanCollide = true
filter.IgnoreWater = true

local binding = "RaidThirdPersonWallClearance"
local clearance = 0.48
local releaseRate = 16
local limit = math.huge
local lastSubject, lastFocus

-- A tight corner can put the camera inside a hat. Fade just our own avatar,
-- never the cover or other players. Restore before Roblox's next camera update.
local changed = {}
local fadingCharacter, fadeParts

local function restore()
    for part, previous in pairs(changed) do
        if part.Parent then
            part.LocalTransparencyModifier = previous
        end
    end
    table.clear(changed)
end

-- In the archive aisle, the stock orbit can pull up against the back of the
-- cabinet. Hide only the local character while looking into the narrow alcove.
-- Check the actual wall occlusion first. Do not change the orbit, aim or controls.
local aftermath = map:FindFirstChild("Aftermath")
local schoolCase
local function viewOfArchive(character, eye, look)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    if not schoolCase or not schoolCase:IsDescendantOf(map) then
        local area = aftermath:FindFirstChild("SCHOOL")
        schoolCase = area and area:FindFirstChild("Sealed case", true)
    end
    local target = schoolCase
    if not target then return false end
    local delta = root.Position - target.Position
    if math.abs(delta.Y) > 4.75 or delta.Magnitude > 8.25 then return false end
    local aim = target.Position - eye
    if aim.Magnitude < 0.1 or look:Dot(aim.Unit) < 0.52 then return false end
    local hit = workspace:Raycast(eye, aim, filter)
    return not hit or hit.Instance == target or hit.Instance.Parent == target.Parent
end

local function fadeNearCamera(character, eyeDistance, archive)
    if eyeDistance >= 3.65 and not archive then
        fadingCharacter, fadeParts = nil, nil
        return
    end
    if fadingCharacter ~= character or not fadeParts then
        fadingCharacter = character
        fadeParts = {}
        for _, part in character:GetDescendants() do
            if (part:IsA("BasePart") or part:IsA("Decal"))
                and not part:FindFirstAncestorOfClass("Tool") then
                table.insert(fadeParts, part)
            end
        end
    end
    local fade = archive and 1 or math.clamp((3.65 - eyeDistance) / 1.6, 0, 1)
    for _, part in fadeParts do
        if part.Parent and part.LocalTransparencyModifier < fade then
            changed[part] = part.LocalTransparencyModifier
            part.LocalTransparencyModifier = fade
        end
    end
end

local function update(dt)
    local active = workspace:FindFirstChild("Map")
    if not active then return end
    if active ~= map or not aftermath then
        if not active:FindFirstChild("Aftermath") then return end
        map, aftermath, schoolCase = active, active.Aftermath, nil
        includeDistricts()
        limit = math.huge
    end
    local camera = workspace.CurrentCamera
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not (head and camera and camera.CameraType == Enum.CameraType.Custom)
        or player.CameraMode ~= Enum.CameraMode.Classic
        or camera.CameraSubject ~= character:FindFirstChildOfClass("Humanoid") then
        limit = math.huge
        lastSubject, fadingCharacter, fadeParts = nil, nil, nil
        return
    end
    local raw = camera.CFrame
    local focus = camera.Focus.Position
    local offset = raw.Position - focus
    local distance = offset.Magnitude
    if distance < 1 or lastSubject ~= head or (lastFocus and (focus - lastFocus).Magnitude > 12) then
        limit = math.huge
    end
    lastSubject, lastFocus = head, focus
    if distance < 1 then
        if viewOfArchive(character, raw.Position, raw.LookVector) then
            fadeNearCamera(character, distance, true)
        end
        return
    end

    -- Use the stock focus for stable framing, then check the actual head at corners.
    local hit = workspace:Spherecast(focus, clearance, offset, filter)
    local safe = hit and math.max(0, hit.Distance - 0.10) or distance
    local wanted = math.min(distance, safe)
    if wanted > limit then
        wanted = limit + (wanted - limit) * (1 - math.exp(-releaseRate * dt))
        if distance - wanted < 0.015 then wanted = math.min(distance, safe) end
    end
    local eye = focus + offset * (wanted / distance)
    local toEye = eye - head.Position
    local obstruction = workspace:Raycast(head.Position, toEye, filter)
    if obstruction and toEye.Magnitude > 0.01 then
        eye = head.Position + toEye.Unit * math.max(0, obstruction.Distance - clearance)
        wanted = math.min(wanted, (eye - focus).Magnitude)
    end
    limit = wanted
    fadeNearCamera(character, (eye - head.Position).Magnitude, viewOfArchive(character, eye, raw.LookVector))
    if (eye - raw.Position).Magnitude > 0.001 then
        camera.CFrame = CFrame.new(eye) * raw.Rotation
    end
end

RunService:BindToRenderStep(binding .. "Restore", Enum.RenderPriority.Camera.Value - 2, restore)
RunService:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value + 1, update)
script.Destroying:Connect(function()
    RunService:UnbindFromRenderStep(binding .. "Restore")
    RunService:UnbindFromRenderStep(binding)
    restore()
end)
