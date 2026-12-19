-- First-person bodycam, sprint, slide/dash animations, stamina and optical recon zoom.
local Players = game:GetService("Players")
local UserInput = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Field = require(RS:WaitForChild("Gear")).field

local WeaponMotion=require(script.Parent:WaitForChild("WeaponMotion"))
local motion=WeaponMotion.new(RunService,os.clock)
local M = {
    maxStamina = 100,
    walkSpeed = Field.walkSpeed,
    exhaustedSpeed = 13.5,
    sprintSpeed = 25,
    slideSpeed = 35,
    dashSpeed = 29,
    slideDuration = 0.64,
    dashDuration = 0.30,
    slideCost = 22,
    dashCost = 18,
    sprintDrain = 20,
    regenIdle = 26,
    regenWalk = 18,
    regenWait = 0.60,
    recoverGate = 20,
    baseFov = 84,
    minFov = 30,
    zoomStep = 9,
}

function M.createState()
    return {
        sprintSpeed = M.sprintSpeed,
        stamina = M.maxStamina,
        maxStamina = M.maxStamina,
        exhausted = false,
        regenDelay = 0,
        sprintHeld = false,
        sprinting = false,
        blocked = false,
        bodycam = false,
        reduced = false,
        mode = "walk",
        burstKind = nil,
        burstTimer = 0,
        burstDuration = 0,
        slideCooldown = 0,
        burstSpeed = 0,
        burstDir = Vector3.new(0, 0, -1),
        zoomTarget = M.baseFov,
        currentFov = M.baseFov,
        zoomRatio = 1,
        bobPhase = 0,
        bobAmount = 0,
        roll = 0,
        pitchKick = 0,
        dropKick = 0,
        crouchOffset = 0,
        wasAir = false,
        airFall = 0,
        lastLook = nil,
    }
end

function M.zoom(s, wheelDelta)
    if s.blocked or type(wheelDelta) ~= "number" or wheelDelta == 0 then return s.zoomTarget end
    s.zoomTarget = math.clamp(s.zoomTarget - wheelDelta * M.zoomStep, M.minFov, M.baseFov)
    return s.zoomTarget
end

function M.resetZoom(s)
    s.zoomTarget = M.baseFov
end

function M.trySlide(s, moving, moveDir, lookDir)
    if s.training then return false end
    if s.blocked or s.burstTimer > 0 or s.slideCooldown > 0 or s.exhausted then
        return false
    end
    local fast = s.sprinting or (s.sprintHeld and moving)
    local kind = if fast then "slide" else "dash"
    local cost = if kind == "slide" then M.slideCost else M.dashCost
    if s.stamina < cost then return false end
    local dir = if moveDir and moveDir.Magnitude > 0.05 then moveDir else lookDir
    if dir then
        local flat = Vector3.new(dir.X, 0, dir.Z)
        if flat.Magnitude > 0.01 then s.burstDir = flat.Unit end
    end
    s.stamina = math.max(0, s.stamina - cost)
    if s.stamina <= 0 then s.exhausted = true end
    s.burstKind = kind
    s.burstDuration = if kind == "slide" then M.slideDuration else M.dashDuration
    s.burstTimer = s.burstDuration
    s.slideCooldown = if kind == "slide" then 0.78 else 0.60
    s.regenDelay = M.regenWait
    s.sprinting = false
    s.mode = kind
    return true, kind
end

function M.stepState(s, dt, moving)
    dt = math.clamp(dt, 0, 0.1)
    if s.slideCooldown > 0 then
        s.slideCooldown = math.max(0, s.slideCooldown - dt)
    end
    if s.burstTimer > 0 then
        s.burstTimer = math.max(0, s.burstTimer - dt)
        local progress = 1 - (s.burstTimer / math.max(0.01, s.burstDuration))
        if s.burstKind == "slide" then
            s.burstSpeed = M.slideSpeed - (M.slideSpeed - 14.5) * (progress ^ 1.22)
            s.mode = "slide"
        else
            s.burstSpeed = M.dashSpeed - (M.dashSpeed - M.walkSpeed) * (progress ^ 1.1)
            s.mode = "dash"
        end
        if s.burstTimer <= 0 then
            s.burstKind = nil
            s.burstSpeed = 0
        end
    end
    if s.burstTimer <= 0 then
        local canSprint = not s.training and s.sprintHeld and moving and not s.blocked and not s.exhausted and s.stamina > 0
        s.sprinting = canSprint
        if canSprint then
            s.mode = "sprint"
            s.stamina = math.max(0, s.stamina - M.sprintDrain * dt)
            s.regenDelay = M.regenWait
            if s.stamina <= 0 then
                s.exhausted = true
                s.sprinting = false
                s.mode = "walk"
            end
        else
            s.mode = "walk"
            if s.regenDelay > 0 then
                s.regenDelay = math.max(0, s.regenDelay - dt)
            elseif s.stamina < s.maxStamina then
                local rate = if moving then M.regenWalk else M.regenIdle
                s.stamina = math.min(s.maxStamina, s.stamina + rate * dt)
                if s.exhausted and s.stamina >= M.recoverGate then
                    s.exhausted = false
                end
            end
        end
    end
    local zoomed = s.zoomTarget < (M.baseFov - 0.5)
    local fovGoal = if s.blocked then M.baseFov
        elseif zoomed then s.zoomTarget
        elseif s.reduced then M.baseFov
        elseif s.mode == "slide" then M.baseFov + 7
        elseif s.mode == "dash" then M.baseFov + 5
        elseif s.mode == "sprint" then M.baseFov + 4.5
        else M.baseFov
    local alpha = 1 - math.exp(-14 * dt)
    s.currentFov = s.currentFov + (fovGoal - s.currentFov) * alpha
    s.zoomRatio = M.baseFov / math.max(M.minFov, s.currentFov)
    local targetSpeed = if s.mode == "slide" then 14
        elseif s.mode == "sprint" then math.min(Field.maxSpeed, s.sprintSpeed)
        elseif s.exhausted then M.exhaustedSpeed
        else M.walkSpeed
    return if s.training then 0 else targetSpeed
end

local state = M.createState()
function M.setFitness(data)
    local level, speed, max = Field.fitness(data.xp)
    state.level, state.sprintSpeed = level, speed
    state.stamina = math.clamp(state.stamina + max - state.maxStamina, 0, max)
    state.maxStamina = max
    state.training = data.started ~= nil
    if state.training then
        state.sprintHeld, state.sprinting = false, false
        state.burstTimer, state.burstKind, state.mode = 0, nil, "walk"
    end
end

local lastChar = nil
local rigs = setmetatable({}, {__mode = "k"})
local reconPool = {}
local slideRemaining = setmetatable({}, {__mode="k"})

local plr = Players.LocalPlayer
local cameraOwner, oldMode, oldFov, oldSensitivity, oldDistance
local restoreMin
local function finishZoomRestore()
    if restoreMin then
        plr.CameraMinZoomDistance = restoreMin
        restoreMin = nil
    end
end
local bodyParts = setmetatable({}, {__mode="k"})
local function applyCamera()
    local cam = workspace.CurrentCamera
    local active = state.bodycam and not state.blocked and cam and cam.CameraType ~= Enum.CameraType.Scriptable
    if cameraOwner and (not active or cameraOwner ~= cam) then
        cameraOwner.FieldOfView = oldFov
        plr.CameraMode = oldMode
        -- Classic keeps the 0.5-stud first-person zoom until the camera
        -- controller sees the old orbit distance for one update.
        if oldMode == Enum.CameraMode.Classic and oldDistance and oldDistance > 1 then
            restoreMin = plr.CameraMinZoomDistance
            plr.CameraMinZoomDistance = math.clamp(oldDistance, restoreMin, plr.CameraMaxZoomDistance)
        end
        UserInput.MouseDeltaSensitivity = oldSensitivity
        cameraOwner = nil
        for part, value in pairs(bodyParts) do
            if part.Parent then part.LocalTransparencyModifier = value end
        end
        table.clear(bodyParts)
        state.lastLook = nil
    end
    if active and not cameraOwner then
        finishZoomRestore()
        oldDistance = cam.Focus and (cam.Focus.Position - cam.CFrame.Position).Magnitude
        oldMode, oldFov = plr.CameraMode, cam.FieldOfView
        oldSensitivity = UserInput.MouseDeltaSensitivity
        cameraOwner = cam
        plr.CameraMode = Enum.CameraMode.LockFirstPerson
    end
end

local function inspectRig(char)
    local cached = rigs[char]
    if cached and cached.joints.root.Parent and
        (not cached.r15 or (cached.joints.rWrist and cached.joints.rWrist.Parent)) then return cached end
    local r15 = char:FindFirstChild("LowerTorso") ~= nil
    local joints, originals = {}, {}
    local names = if r15 then {
        root = {"LowerTorso", "Root"},
        waist = {"UpperTorso", "Waist"},
        neck = {"Head", "Neck"},
        rHip = {"RightUpperLeg", "RightHip"},
        lHip = {"LeftUpperLeg", "LeftHip"},
        rKnee = {"RightLowerLeg", "RightKnee"},
        lKnee = {"LeftLowerLeg", "LeftKnee"},
        rShoulder = {"RightUpperArm", "RightShoulder"},
        lShoulder = {"LeftUpperArm", "LeftShoulder"},
        rElbow = {"RightLowerArm", "RightElbow"},
        lElbow = {"LeftLowerArm", "LeftElbow"},
        rWrist = {"RightHand", "RightWrist"},
        lWrist = {"LeftHand", "LeftWrist"},
        rAnkle = {"RightFoot", "RightAnkle"},
        lAnkle = {"LeftFoot", "LeftAnkle"},
    } else {
        root = {"HumanoidRootPart", "RootJoint"},
        rHip = {"Torso", "Right Hip"},
        lHip = {"Torso", "Left Hip"},
        rShoulder = {"Torso", "Right Shoulder"},
        lShoulder = {"Torso", "Left Shoulder"},
    }
    for key, path in pairs(names) do
        local part = char:FindFirstChild(path[1])
        local joint = part and part:FindFirstChild(path[2])
        if joint and joint:IsA("Motor6D") then
            joints[key] = joint
            originals[key] = joint.C0
        end
    end
    if not joints.root then return nil end
    cached = {r15 = r15, joints = joints, originals = originals, phase = 0}
    rigs[char] = cached
    return cached
end

local function poseJoint(rig, key, delta, alpha)
    local joint = rig.joints[key]
    local base = rig.originals[key]
    if not joint or not base then return end
    local goal
    if rig.r15 then
        goal = base * delta
    else
        local rot = base.Rotation
        goal = base * rot:Inverse() * delta * rot
    end
    joint.C0 = joint.C0:Lerp(goal, alpha)
end

-- Blend a short weapon-specific upper-body motion over walking or running.
-- No movement impulse, camera kick, or hit calculation occurs here.
local attacks=setmetatable({},{__mode="k"})
local poses={
    [-1]={.09,.14,82,0,-8,70}, -- shove
    [0]={.065,.15,88,-8,-6,20},
    [1]={.14,.21,72,43,-32,22},
    [2]={.12,.23,101,-5,16,32},
    [3]={.095,.24,80,16,-21,85},
    [4]={.075,.14,68,24,-17,12},
}
M.confirmStrike=WeaponMotion.confirm
function M.miss(track,remaining)
    motion:miss(track,remaining)
end
function M.attack(char,weapon,art)
    if state.reduced then return end
    local rig=char:FindFirstChild("LowerTorso") and inspectRig(char)
    local track=motion:play(char,rig,weapon,art)
    if track then
        attacks[char]=nil
        return track
    end
    if poses[weapon] then attacks[char]={pose=poses[weapon],start=os.clock()} end
end

local function animateCharacter(char, mode, speed, dt)
    if mode=="slide" or mode=="dash" then motion:stop(char) end
    local rig = inspectRig(char)
    if not rig then return end
    local alpha = 1 - math.exp(-16 * dt)
    local cf, ang = CFrame.new, CFrame.Angles
    if mode == "slide" then
        poseJoint(rig, "root", cf(0, -1.32, 0.15) * ang(math.rad(38), math.rad(8), 0), alpha)
        poseJoint(rig, "waist", ang(math.rad(-10), math.rad(-6), 0), alpha)
        poseJoint(rig, "neck", ang(math.rad(-24), 0, 0), alpha)
        poseJoint(rig, "rHip", ang(math.rad(54), 0, math.rad(6)), alpha)
        poseJoint(rig, "rKnee", ang(math.rad(-14), 0, 0), alpha)
        poseJoint(rig, "lHip", ang(math.rad(-26), 0, math.rad(-8)), alpha)
        poseJoint(rig, "lKnee", ang(math.rad(-78), 0, 0), alpha)
        poseJoint(rig, "rShoulder", ang(math.rad(-28), 0, math.rad(22)), alpha)
        poseJoint(rig, "lShoulder", ang(math.rad(34), 0, math.rad(-24)), alpha)
        poseJoint(rig, "rElbow", ang(math.rad(36), 0, 0), alpha)
        poseJoint(rig, "lElbow", ang(math.rad(42), 0, 0), alpha)
    elseif mode == "dash" then
        poseJoint(rig, "root", cf(0, -0.34, -0.12) * ang(math.rad(-24), 0, 0), alpha)
        poseJoint(rig, "waist", ang(math.rad(-10), 0, 0), alpha)
        poseJoint(rig, "neck", ang(math.rad(18), 0, 0), alpha)
        poseJoint(rig, "rHip", ang(math.rad(38), 0, 0), alpha)
        poseJoint(rig, "lHip", ang(math.rad(-34), 0, 0), alpha)
        poseJoint(rig, "rKnee", ang(math.rad(-24), 0, 0), alpha)
        poseJoint(rig, "lKnee", ang(math.rad(-32), 0, 0), alpha)
        poseJoint(rig, "rShoulder", ang(math.rad(-36), 0, math.rad(14)), alpha)
        poseJoint(rig, "lShoulder", ang(math.rad(-36), 0, math.rad(-14)), alpha)
    elseif mode == "sprint" then
        rig.phase += dt * math.max(9, speed * 0.56)
        local swing = math.sin(rig.phase)
        local bounce = math.abs(math.cos(rig.phase)) * 0.10
        poseJoint(rig, "root", cf(0, bounce - 0.08, 0) * ang(math.rad(-12), math.rad(swing * 4), 0), alpha)
        poseJoint(rig, "waist", ang(math.rad(-7), math.rad(-swing * 5), 0), alpha)
        poseJoint(rig, "neck", ang(math.rad(13), 0, 0), alpha)
        poseJoint(rig, "rHip", ang(math.rad(swing * 26), 0, 0), alpha)
        poseJoint(rig, "lHip", ang(math.rad(-swing * 26), 0, 0), alpha)
        poseJoint(rig, "rKnee", ang(math.rad(-math.max(0, -swing) * 32 - 8), 0, 0), alpha)
        poseJoint(rig, "lKnee", ang(math.rad(-math.max(0, swing) * 32 - 8), 0, 0), alpha)
        poseJoint(rig, "rShoulder", ang(math.rad(-swing * 34 + 10), 0, math.rad(8)), alpha)
        poseJoint(rig, "lShoulder", ang(math.rad(swing * 34 + 10), 0, math.rad(-8)), alpha)
        poseJoint(rig, "rElbow", ang(math.rad(52), 0, 0), alpha)
        poseJoint(rig, "lElbow", ang(math.rad(52), 0, 0), alpha)
    else
        for key in pairs(rig.joints) do
            poseJoint(rig, key, CFrame.identity, alpha)
        end
    end
    local strike=attacks[char]
    if not strike then return end
    local t=os.clock()-strike.start
    local p=strike.pose
    if t>=p[1]+p[2] then attacks[char]=nil return end
    if mode=="slide" or mode=="dash" then return end
    local k=if t<p[1] then math.sin(t/p[1]*math.pi/2) else math.cos((t-p[1])/p[2]*math.pi/2)
    local weight=k*(1-math.exp(-50*dt))
    local rad=math.rad
    poseJoint(rig,"waist",ang(rad(-6),rad(p[4]*.35),0),weight)
    poseJoint(rig,"rShoulder",ang(rad(p[3]),rad(p[4]),rad(p[5])),weight)
    poseJoint(rig,"rElbow",ang(rad(14),0,0),weight)
    poseJoint(rig,"lShoulder",ang(rad(p[6]),0,rad(-10)),weight)
end

local function tint(part, value)
    if bodyParts[part] == nil then bodyParts[part] = part.LocalTransparencyModifier end
    part.LocalTransparencyModifier = value
end

local function updateFirstPersonBody(char)
    -- Avoid clipping a leg or a held model through the lowered camera.
    local hide = state.burstTimer > 0 or state.crouchOffset < -0.15
    for _, obj in ipairs(char:GetChildren()) do
        if obj:IsA("Accessory") then
            for _, part in ipairs(obj:GetDescendants()) do
                if part:IsA("BasePart") then tint(part, 1) end
            end
        elseif obj:IsA("BasePart") then
            local name = obj.Name
            if name == "Head" or name == "UpperTorso" or name == "Torso" or name == "HumanoidRootPart" then
                tint(obj, 1)
            else
                tint(obj, if hide then 1 else 0)
            end
        elseif obj.Name == "HeldRelic" then
            for _, part in ipairs(obj:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "Grip" then
                    tint(part, if hide then 1 else 0)
                end
            end
        end
    end
end

local function ensureRecon(other, char, root)
    local entry = reconPool[other]
    if entry and entry.char == char and entry.highlight.Parent then
        return entry
    end
    if entry then
        if entry.highlight then entry.highlight:Destroy() end
        if entry.tag then entry.tag:Destroy() end
    end
    local hl = Instance.new("Highlight")
    hl.Name = "BodycamRecon"
    hl.DepthMode = Enum.HighlightDepthMode.Occluded
    hl.Adornee = char
    hl.Enabled = false
    hl.Parent = char

    local bb = Instance.new("BillboardGui")
    bb.Name = "BodycamReconTag"
    bb.Adornee = root
    bb.AlwaysOnTop = false
    bb.Size = UDim2.fromOffset(186, 36)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
    bb.MaxDistance = 950
    bb.Enabled = false

    local box = Instance.new("Frame")
    box.Size = UDim2.fromScale(1, 1)
    box.BackgroundColor3 = Color3.fromHex("081328")
    box.BackgroundTransparency = 0.16
    box.BorderSizePixel = 0
    box.Parent = bb
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = box
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.4
    stroke.Parent = box

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -10, 1, 0)
    title.Position = UDim2.fromOffset(5, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = box
    bb.Parent = root

    entry = {char = char, highlight = hl, tag = bb, stroke = stroke, label = title}
    reconPool[other] = entry
    return entry
end

-- Names, outlines and the count share one viewport and line-of-sight check.
function M.canSpot(camera, origin, target, character, params)
    local delta = target - origin
    local _, onScreen = camera:WorldToViewportPoint(target)
    if not onScreen or delta.Magnitude > 900 then return false end
    local hit = workspace:Raycast(origin, delta, params)
    return not hit or hit.Instance:IsDescendantOf(character)
end

local function updateRecon(localPlayer, camPos)
    if not Players.GetPlayers then return 0 end
    local activeZoom = cameraOwner and camPos and state.zoomRatio > 1.12
    if not activeZoom and not next(reconPool) then return 0 end
    local params
    if activeZoom then
        params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {localPlayer.Character}
    end
    local intensity = if activeZoom then math.clamp((state.zoomRatio - 1.12) / 1.15, 0, 1) else 0
    local spotted = 0
    local present = {}
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= localPlayer then
            present[other] = true
            local char = other.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if char and hum and hum.Health > 0 and root then
                local entry = reconPool[other]
                if activeZoom then
                    local delta = root.Position - camPos
                    local dist = delta.Magnitude
                    if M.canSpot(cameraOwner, camPos, root.Position, char, params) then
                        entry = ensureRecon(other, char, root)
                        spotted += 1
                        local inCore = Field.inCore(root.Position)
                        local tone = if inCore then Color3.fromHex("FF5E6C") else Color3.fromHex("57E8FF")
                        entry.highlight.FillColor = tone
                        entry.highlight.OutlineColor = tone
                        entry.highlight.OutlineTransparency = 0.80 - 0.74 * intensity
                        entry.highlight.FillTransparency = 0.95 - 0.23 * intensity
                        entry.highlight.Enabled = true
                        entry.stroke.Color = tone
                        entry.label.TextColor3 = tone
                        local zone = if inCore then "LÕI" else "NGOÀI"
                        entry.label.Text = string.format("▲ %s • %d stud [%s]", other.DisplayName or other.Name, math.round(dist), zone)
                        entry.tag.Enabled = true
                    elseif entry then
                        entry.highlight.Enabled = false
                        entry.tag.Enabled = false
                    end
                elseif entry then
                    entry.highlight.Enabled = false
                    entry.tag.Enabled = false
                end
            elseif reconPool[other] then
                reconPool[other].highlight.Enabled = false
                reconPool[other].tag.Enabled = false
            end
        end
    end
    for other, entry in pairs(reconPool) do
        if not present[other] then
            if entry.highlight then entry.highlight:Destroy() end
            if entry.tag then entry.tag:Destroy() end
            reconPool[other] = nil
        end
    end
    return spotted
end

function M.toggleCamera()
    state.bodycam = not state.bodycam
    M.resetZoom(state)
    state.currentFov, state.zoomRatio = M.baseFov, 1
    applyCamera()
    state.spotted = updateRecon(plr, nil)
end

function M.toggleSprint()
    if not state.blocked then state.sprintHeld = not state.sprintHeld end
end

function M.burst()
    if state.blocked then return end
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local camera = workspace.CurrentCamera
    if not camera or not hum or hum.Health <= 0 or hum.Sit or hum.FloorMaterial == Enum.Material.Air then return end
    return M.trySlide(state, hum.MoveDirection.Magnitude > 0.08, hum.MoveDirection, camera.CFrame.LookVector)
end

function M.toggleZoom()
    if state.blocked or not state.bodycam then return end
    if state.zoomTarget < M.baseFov then M.resetZoom(state) else M.zoom(state, 4) end
end

function M.reduceMotion(flag)
    state.reduced = flag == true
    if state.reduced then motion:clear() table.clear(attacks) end
end

function M.setBlocked(flag)
    local nextBlocked = flag == true
    if nextBlocked and not state.blocked then
        if plr.Character then motion:stop(plr.Character) end
        state.sprintHeld = false
        state.sprinting = false
        state.burstTimer, state.burstKind, state.mode = 0, nil, "walk"
        state.currentFov, state.zoomRatio = M.baseFov, 1
        M.resetZoom(state)
    end
    state.blocked = nextBlocked
    applyCamera()
    if nextBlocked then state.spotted = updateRecon(plr, nil) end
end

function M.getState()
    return state
end

function M.step(dt)
    dt = math.clamp(dt or (1 / 60), 0, 0.1)
    finishZoomRestore()
    applyCamera()
    local char = plr and plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char.FindFirstChild and char:FindFirstChild("HumanoidRootPart")
    local camera = workspace.CurrentCamera

    if char ~= lastChar then
        if lastChar then motion:stop(lastChar) end
        lastChar = char
        if char then
            state.stamina = state.maxStamina
            state.exhausted = false
            state.burstTimer = 0
            state.mode = "walk"
        end
    end

    if state.blocked then UserInput.MouseBehavior = Enum.MouseBehavior.Default end
    if not char or not hum or not root or hum.Health <= 0 then
        state.burstTimer = 0
        state.sprintHeld = false
        state.spotted = updateRecon(plr, nil)
        return state
    end

    local moveDir = hum.MoveDirection or Vector3.zero
    local vel = root.AssemblyLinearVelocity or Vector3.zero
    local horizVel = Vector3.new(vel.X, 0, vel.Z)
    local horizSpeed = horizVel.Magnitude
    local moving = moveDir.Magnitude > 0.08
    local targetSpeed = M.stepState(state, dt, moving)
    hum.WalkSpeed = targetSpeed

    if state.burstTimer > 0 then
        local blockedAhead = false
        if hum.Sit then
            blockedAhead = true
        elseif workspace.Raycast and RaycastParams then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {char}
            params.RespectCanCollide = true
            local hit = workspace:Raycast(root.Position, state.burstDir * 2.6, params)
            blockedAhead = hit ~= nil
        end
        if blockedAhead then
            state.burstTimer = 0
            state.burstKind = nil
            state.mode = "walk"
        else
            local steer = if moving then (state.burstDir * 0.78 + Vector3.new(moveDir.X, 0, moveDir.Z) * 0.22) else state.burstDir
            if steer.Magnitude > 0.01 then state.burstDir = steer.Unit end
            root.AssemblyLinearVelocity = Vector3.new(
                state.burstDir.X * state.burstSpeed,
                vel.Y,
                state.burstDir.Z * state.burstSpeed
            )
        end
    end

    local grounded = hum.FloorMaterial ~= nil and hum.FloorMaterial ~= Enum.Material.Air
    if not grounded then
        state.wasAir = true
        state.airFall = math.min(state.airFall, vel.Y)
    elseif state.wasAir then
        local impact = math.clamp(-state.airFall / 46, 0, 1)
        state.dropKick = -0.34 * impact
        state.pitchKick = -math.rad(4.5 * impact)
        state.wasAir = false
        state.airFall = 0
    end

    if cameraOwner then updateFirstPersonBody(char) end
    animateCharacter(char, state.training and "sprint" or state.mode, state.training and state.sprintSpeed or horizSpeed, dt)

    if Players.GetPlayers then
        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= plr and other.Character then
                local oRoot = other.Character:FindFirstChild("HumanoidRootPart")
                local oHum = other.Character:FindFirstChildOfClass("Humanoid")
                if oRoot and oHum and oHum.Health > 0 then
                    local oVel = oRoot.AssemblyLinearVelocity
                    local oSpd = Vector3.new(oVel.X, 0, oVel.Z).Magnitude
                    local oGround = oHum.FloorMaterial ~= Enum.Material.Air
                    local remaining = math.max(0, (slideRemaining[other.Character] or 0) - dt)
                    local training = other:GetAttribute("OnTreadmill")
                    local sprint = other:GetAttribute("SprintSpeed") or M.sprintSpeed
                    if oGround and oSpd > math.max(sprint, M.dashSpeed) + 1 and remaining == 0 then
                        remaining = M.slideDuration
                    end
                    slideRemaining[other.Character] = if oGround and oSpd > 2 then remaining else 0
                    local oMode = if slideRemaining[other.Character] > 0 then "slide"
                        elseif oSpd > 20.2 then "sprint"
                        else "walk"
                    animateCharacter(other.Character, training and "sprint" or oMode, training and sprint or oSpd, dt)
                end
            end
        end
    end

    if cameraOwner then
        camera.FieldOfView = state.currentFov
        local sens = if state.blocked then 1 else math.clamp(state.currentFov / M.baseFov, 0.28, 1)
        UserInput.MouseDeltaSensitivity = oldSensitivity * sens

        local motionScale = (if state.reduced then 0 else 1) / math.sqrt(math.max(1, state.zoomRatio))
        local camCF = camera.CFrame
        local look = camCF.LookVector

        local yawTurn = 0
        if state.lastLook then
            local crossY = state.lastLook:Cross(look).Y
            yawTurn = math.clamp(crossY / math.max(dt, 0.004), -8, 8)
        end
        state.lastLook = look

        local strafe = camCF.RightVector:Dot(horizVel) / M.sprintSpeed
        local targetCrouch = if state.mode == "slide" then -0.65 elseif state.mode == "dash" then -0.28 else 0
        local fastAlpha = 1 - math.exp(-15 * dt)
        state.crouchOffset += (targetCrouch - state.crouchOffset) * fastAlpha
        state.dropKick += (0 - state.dropKick) * (1 - math.exp(-12 * dt))
        state.pitchKick += (0 - state.pitchKick) * (1 - math.exp(-11 * dt))

        local activeBob = if grounded and horizSpeed > 1.2 and state.mode ~= "slide" then math.clamp(horizSpeed / M.sprintSpeed, 0.2, 1.25) else 0
        state.bobAmount += (activeBob - state.bobAmount) * (1 - math.exp(-10 * dt))
        local freq = if state.mode == "sprint" then 13.5 else 8.8
        state.bobPhase += dt * (if activeBob > 0 then freq else 1.6)

        local bobX = math.cos(state.bobPhase * 0.5) * 0.065 * state.bobAmount * motionScale
        local bobY = math.abs(math.sin(state.bobPhase)) * 0.095 * state.bobAmount * motionScale
        local breathPitch = math.sin(os.clock() * 1.7) * math.rad(0.28) * motionScale
        local breathRoll = math.cos(os.clock() * 1.15) * math.rad(0.24) * motionScale
        local stepRoll = math.sin(state.bobPhase * 0.5) * math.rad(if state.mode == "sprint" then 2.8 else 1.3) * state.bobAmount
        local slideRoll = if state.mode == "slide" then math.rad(5.4) else 0
        local targetRoll = (yawTurn * math.rad(0.52) - strafe * math.rad(2.1) + stepRoll + slideRoll) * motionScale + breathRoll
        state.roll += (targetRoll - state.roll) * (1 - math.exp(-13 * dt))

        local flatLook = Vector3.new(look.X, 0, look.Z)
        local forwardPush = if flatLook.Magnitude > 0.01 then flatLook.Unit * 0.30 else Vector3.zero
        local worldOffset = forwardPush + Vector3.new(0, state.crouchOffset + state.dropKick * motionScale + bobY - 0.10, 0)
        local cameraFilter = RaycastParams.new()
        cameraFilter.FilterType = Enum.RaycastFilterType.Exclude
        cameraFilter.FilterDescendantsInstances = {char}
        if workspace:Raycast(camCF.Position, worldOffset, cameraFilter) then worldOffset = Vector3.zero end
        camera.CFrame = (camCF + worldOffset)
            * CFrame.new(bobX + 0.06 * motionScale, 0, 0)
            * CFrame.Angles(breathPitch + state.pitchKick * motionScale, 0, state.roll)

        state.spotted = updateRecon(plr, camera.CFrame.Position)
    end

    return state
end

if RunService.BindToRenderStep then
    M.bound = true
    RunService:BindToRenderStep("LastCoreBodycam", Enum.RenderPriority.Camera.Value + 2, M.step)
end

UserInput.InputBegan:Connect(function(ev, used)
    if used or (UserInput.GetFocusedTextBox and UserInput:GetFocusedTextBox()) then return end
    local code = ev.KeyCode
    if code == Enum.KeyCode.LeftShift or code == Enum.KeyCode.RightShift or code == Enum.KeyCode.ButtonL3 then
        state.sprintHeld = not state.blocked
    elseif code == Enum.KeyCode.C or code == Enum.KeyCode.ButtonB then
        M.burst()
    elseif code == Enum.KeyCode.V and not state.blocked then
        M.toggleCamera()
    elseif ev.UserInputType == Enum.UserInputType.MouseButton3 then
        M.resetZoom(state)
    end
end)

UserInput.InputEnded:Connect(function(ev)
    local code = ev.KeyCode
    if code == Enum.KeyCode.LeftShift or code == Enum.KeyCode.RightShift or code == Enum.KeyCode.ButtonL3 then
        state.sprintHeld = false
    end
end)

UserInput.InputChanged:Connect(function(ev, used)
    if used or state.blocked or not state.bodycam then return end
    if ev.UserInputType == Enum.UserInputType.MouseWheel then
        M.zoom(state, ev.Position.Z)
    end
end)

UserInput.WindowFocusReleased:Connect(function()
    state.sprintHeld = false
end)

return M
