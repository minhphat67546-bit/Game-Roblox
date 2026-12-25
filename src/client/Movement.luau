-- First-person bodycam, sprint, slide/dash animations, stamina and optical recon zoom.
local Players = game:GetService("Players")
local UserInput = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Field = require(RS:WaitForChild("Gear")).field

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
        looting = false,
        bodycam = false,
        reticle = false,
        reduced = false,
        boostTimer = 0,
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
    if s.boostTimer > 0 then
        s.boostTimer = math.max(0, s.boostTimer - dt)
    end
    local drainMult = if s.boostTimer > 0 then 0.45 else 1
    if s.burstTimer <= 0 then
        local canSprint = not s.training and s.sprintHeld and moving and not s.blocked and not s.exhausted and s.stamina > 0
        s.sprinting = canSprint
        if canSprint then
            s.mode = "sprint"
            s.stamina = math.max(0, s.stamina - M.sprintDrain * drainMult * dt)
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
local swings = {}
local onAudio = nil
local stepAcc = 0

local plr = Players.LocalPlayer
local cameraOwner, oldMode, oldFov, oldSensitivity, oldDistance, oldMouseIcon
local rawCamRotation = nil
local restoreMin
local function finishZoomRestore()
    if restoreMin then
        plr.CameraMinZoomDistance = restoreMin
        restoreMin = nil
        -- Release a one-frame first-person lock left by the Classic camera.
        if not state.bodycam and UserInput.MouseBehavior == Enum.MouseBehavior.LockCenter then
            UserInput.MouseBehavior = Enum.MouseBehavior.Default
        end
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
        UserInput.MouseIconEnabled = if state.blocked then true else (if oldMouseIcon == nil then true else oldMouseIcon)
        -- V can release the camera without opening a modal.
        if state.blocked or oldMode == Enum.CameraMode.Classic then
            UserInput.MouseBehavior = Enum.MouseBehavior.Default
        end
        cameraOwner = nil
        rawCamRotation = nil
        state.reticle = false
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
        oldMouseIcon = if UserInput.MouseIconEnabled == nil then true else UserInput.MouseIconEnabled
        cameraOwner = cam
        rawCamRotation = nil
        -- Snapshot before Roblox hides the avatar, not on its first hidden frame.
        local character = plr.Character
        if character and character.GetDescendants then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then bodyParts[part] = part.LocalTransparencyModifier end
            end
        end
        plr.CameraMode = Enum.CameraMode.LockFirstPerson
        UserInput.MouseIconEnabled = false
        UserInput.MouseBehavior = Enum.MouseBehavior.LockCenter
        state.reticle = true
    end
    if not active then
        state.reticle = false
        if state.blocked then
            UserInput.MouseIconEnabled = true
            UserInput.MouseBehavior = Enum.MouseBehavior.Default
        end
    end
end

local motion
local function inspectRig(char)
    local cached = rigs[char]
    if cached and not cached.dirty then return cached end
    local r15 = char:FindFirstChild("LowerTorso") ~= nil
    local joints, originals, offsets = {}, {}, {}
    local constraintRig = false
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
        if (not joint or not (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint"))) and char.GetDescendants then
            -- Streamed avatars can parent the motor/constraint on the proximal part.
            for _,v in char:GetDescendants() do
                if v.Name==path[2] and (v:IsA("Motor6D") or v:IsA("AnimationConstraint")) then joint=v break end
            end
        end
        if joint and joint:IsA("Motor6D") then
            joints[key] = joint
            originals[key] = if cached and cached.joints[key]==joint then cached.originals[key] else joint.C0
        elseif joint and joint:IsA("AnimationConstraint") then
            joints[key] = joint
            offsets[key] = CFrame.identity
            constraintRig = true
        end
    end
    if not joints.root and not joints.rShoulder then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    cached = {r15 = r15, constraint = constraintRig, animator = animator, written = {}, inputs = {}, joints = joints, originals = originals, offsets = offsets, phase = 0, mode = "walk", blend = 0}
    if not rigs[char] and char.DescendantAdded then
        local function invalidate(v)
            if v:IsA("Motor6D") or v:IsA("AnimationConstraint") then
                if rigs[char] then rigs[char].dirty=true end
            end
        end
        char.DescendantAdded:Connect(invalidate)
        char.DescendantRemoving:Connect(invalidate)
    end
    rigs[char] = cached
    return cached
end

local function poseJoint(rig, key, delta, alpha)
    local joint = rig.joints[key]
    if not joint then return end
    if rig.offsets[key] then
        local cur = (rig.offsets[key] or CFrame.identity):Lerp(delta, alpha)
        rig.offsets[key] = cur
        local baseTransform = joint.Transform
        -- A sleeping animator may leave our previous output in Transform.
        if baseTransform == rig.written[key] then baseTransform = rig.inputs[key] end
        rig.inputs[key] = baseTransform
        if rig.blend > 0.02 then
            joint.Transform = (cur * baseTransform):Lerp(cur, rig.blend)
        else
            joint.Transform = cur * baseTransform
        end
        rig.written[key] = joint.Transform
        return
    end
    local base = rig.originals[key]
    if not base then return end
    local goal
    if rig.r15 then
        goal = base * delta
    else
        local rot = base.Rotation
        goal = base * rot:Inverse() * delta * rot
    end
    joint.C0 = joint.C0:Lerp(goal, alpha)
end

-- Right/left shoulder pitch, right roll and right/left elbow bend (degrees).
local readyArms={
    [1]={52,17,15,38,20}, [2]={30,10,24,36,18},
    [3]={66,50,8,18,57}, [4]={38,22,19,36,30},
}

-- R15 has separate elbows and wrists. Keep the grip forward of the thigh
-- and bring the free arm up for the bow draw and the short dagger guard.
local readyR15={
    [1]={62,21,13,42,25}, [2]={42,13,20,39,19},
    [3]={60,55,7,22,60}, [4]={52,34,10,54,40},
}

local runningR15={
    [1]={49,27,21,58,32}, [2]={35,20,27,48,28},
    [3]={48,40,15,34,74}, [4]={40,29,18,62,48},
}

local function animateCharacter(char, mode, speed, dt, actorId, looting)
    local rig = inspectRig(char)
    if not rig then return end

    local alpha = 1 - math.exp(-16 * dt)
    local sw = actorId and swings[actorId]
    local swinging = sw and os.clock() < sw.ends
    if sw and not swinging then swings[actorId] = nil end
    local overrideGoal = if mode == "slide" then 0.92 elseif mode == "dash" then 0.80 elseif swinging or looting then 0.45 else 0
    rig.blend += (overrideGoal - rig.blend) * alpha
    local cf, ang = CFrame.new, CFrame.Angles
    local held=char:FindFirstChild("HeldRelic")
    local running=mode=="sprint" or speed>8
    local poses=if not rig.r15 then readyArms elseif running then runningR15 else readyR15
    local ready=held and poses[held:GetAttribute("EquippedWeapon")]
    if looting or swinging then ready=nil end
    local function arm(key,delta)
        local j=rig.joints[key]
        if not j then return end
        -- Blend to an absolute post-Animator orientation. Adding the same
        -- offset to an arbitrary run swing cannot keep a staff clear of the shoulder.
        local base=rig.originals[key]
        if base then
            j.C0=base
            if not rig.r15 then delta=base.Rotation:Inverse()*delta*base.Rotation end
        end
        rig.readyPose=rig.readyPose or {}
        local current=(rig.readyPose[key] or j.Transform):Lerp(delta,alpha)
        rig.readyPose[key]=current
        rig.readyBase=rig.readyBase or {}
        rig.readyBase[key]=j.Transform
        j.Transform=current
    end
    local function armedPose(bob)
        arm("rShoulder",ang(math.rad(ready[1]+bob),0,math.rad(ready[3])))
        arm("lShoulder",ang(math.rad(ready[2]-bob),0,math.rad(-12)))
        arm("rElbow",ang(math.rad(ready[4]),0,0))
        arm("lElbow",ang(math.rad(ready[5]),0,0))
        arm("rWrist",CFrame.identity)
        arm("lWrist",CFrame.identity)
        local weld=held:FindFirstChild("Swing")
        local aim=held:GetAttribute("ReadyAim")
        local torso=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        if weld and weld.Part0 and aim and torso and not held:GetAttribute("ClipActive") then
            local rot=weld.Part0.CFrame.Rotation:Inverse()*torso.CFrame.Rotation*aim
            weld.C0=rot+(held:GetAttribute("ReadySocket") or weld.C0.Position)
        end
    end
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
        if ready then
            armedPose(swing*6)
        else
            poseJoint(rig, "rShoulder", ang(math.rad(-swing * 34 + 10), 0, math.rad(8)), alpha)
            poseJoint(rig, "lShoulder", ang(math.rad(swing * 34 + 10), 0, math.rad(-8)), alpha)
            poseJoint(rig, "rElbow", ang(math.rad(52), 0, 0), alpha)
            poseJoint(rig, "lElbow", ang(math.rad(52), 0, 0), alpha)
        end
    elseif looting then
        poseJoint(rig, "root", cf(0, -0.14, 0) * ang(math.rad(-12), 0, 0), alpha)
        poseJoint(rig, "waist", ang(math.rad(-14), 0, 0), alpha)
        poseJoint(rig, "neck", ang(math.rad(18), 0, 0), alpha)
        poseJoint(rig, "rShoulder", ang(math.rad(42), math.rad(-14), math.rad(8)), alpha)
        poseJoint(rig, "lShoulder", ang(math.rad(42), math.rad(14), math.rad(-8)), alpha)
        poseJoint(rig, "rElbow", ang(math.rad(46), 0, 0), alpha)
        poseJoint(rig, "lElbow", ang(math.rad(46), 0, 0), alpha)
    else
        for key in pairs(rig.joints) do
            if not ready or (key~="rShoulder" and key~="lShoulder" and key~="rElbow" and key~="lElbow") then
                poseJoint(rig, key, CFrame.identity, alpha)
            end
        end
        if ready then armedPose(0) end
    end
    if swinging then
        local p = math.clamp(1 - (sw.ends - os.clock()) / sw.dur, 0, 1)
        local arc = math.sin(p * math.pi)
        local fastAlpha = 1 - math.exp(-26 * dt)
        poseJoint(rig, "waist", ang(math.rad(-8 * arc), math.rad(-26 * arc), 0), fastAlpha)
        poseJoint(rig, "rShoulder", ang(math.rad(88 * arc), math.rad(-24 * arc), math.rad(18 * arc)), fastAlpha)
        poseJoint(rig, "rElbow", ang(math.rad(34 * arc), 0, 0), fastAlpha)
    end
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
    local ok, kind = M.trySlide(state, hum.MoveDirection.Magnitude > 0.08, hum.MoveDirection, camera.CFrame.LookVector)
    if ok and onAudio then onAudio("slide") end
    return ok, kind
end

function M.setAudio(fn)
    onAudio = fn
end

function M.setLooting(flag)
    state.looting = flag == true
end

function M.applyBoost(duration)
    state.stamina = state.maxStamina
    state.exhausted = false
    state.boostTimer = math.max(state.boostTimer or 0, duration or 6)
end

function M.playStrike(char,actorId,weapon,art,miss)
    if weapon and weapon>0 then
        -- Never wait on an optional visual module inside an accepted cue.
        -- A partial client sync must still show the procedural swing.
        if not motion then
            local module=script.Parent:FindFirstChild("WeaponMotion")
            if module and script.Parent:FindFirstChild("WeaponFrames") then
                local ok,result=pcall(function() return require(module).new(os.clock,inspectRig) end)
                if ok then motion=result else warn("WeaponMotion unavailable",result) end
            end
        end
        if motion and motion:play(char,inspectRig(char),weapon,art,miss) then
            if actorId then swings[actorId]=nil end
            return
        end
    end
    if motion then motion:stop(char) end
    M.triggerSwing(actorId,weapon)
end

function M.triggerSwing(actorId, weapon)
    if not actorId then return end
    swings[actorId] = {ends = os.clock() + 0.26, dur = 0.26, weapon = weapon or 0}
end

function M.toggleZoom()
    if state.blocked or not state.bodycam then return end
    if state.zoomTarget < M.baseFov then M.resetZoom(state) else M.zoom(state, 4) end
end

function M.reduceMotion(flag)
    state.reduced = flag == true
end

function M.setBlocked(flag)
    local nextBlocked = flag == true
    if nextBlocked and not state.blocked then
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
        lastChar = char
        if char then
            state.stamina = state.maxStamina
            state.boostTimer = 0
            state.exhausted = false
            state.burstTimer = 0
            state.mode = "walk"
        end
    end

    if state.blocked then
        UserInput.MouseBehavior = Enum.MouseBehavior.Default
        UserInput.MouseIconEnabled = true
        state.reticle = false
    elseif cameraOwner then
        UserInput.MouseBehavior = Enum.MouseBehavior.LockCenter
        UserInput.MouseIconEnabled = false
        state.reticle = true
    end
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
    if grounded and horizSpeed > 3.5 and state.mode ~= "slide" and state.mode ~= "dash" then
        local cadence = if state.mode == "sprint" then 0.29 else 0.44
        stepAcc += dt
        if stepAcc >= cadence then
            stepAcc = 0
            if onAudio then onAudio(if state.mode == "sprint" then "sprintStep" else "step") end
        end
    else
        stepAcc = 0
    end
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
    if not RunService.PreSimulation then
        animateCharacter(char, state.training and "sprint" or state.mode, state.training and state.sprintSpeed or horizSpeed, dt, plr and plr.UserId, state.looting)
    end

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
                    if not RunService.PreSimulation then
                        animateCharacter(other.Character, training and "sprint" or oMode, training and sprint or oSpd, dt, other.UserId, false)
                    end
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
        rawCamRotation = camCF.Rotation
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

local function restoreArms()
    if motion then motion:restore() end
    for _,rig in pairs(rigs) do
        if rig.readyBase then
            for key,base in pairs(rig.readyBase) do
                local j=rig.joints[key]
                if j.Transform==rig.readyPose[key] then j.Transform=base end
            end
            table.clear(rig.readyBase)
        end
    end
end
if RunService.PreAnimation then RunService.PreAnimation:Connect(restoreArms) end
if RunService.PreSimulation then
    RunService.PreSimulation:Connect(function(dt)
        if not RunService.PreAnimation then restoreArms() end
        local char = plr and plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            local root = char:FindFirstChild("HumanoidRootPart")
            local vel = (root and root.AssemblyLinearVelocity) or Vector3.zero
            animateCharacter(char, state.training and "sprint" or state.mode, state.training and state.sprintSpeed or Vector3.new(vel.X, 0, vel.Z).Magnitude, dt, plr and plr.UserId, state.looting)
        end
        if Players.GetPlayers then
            for _, other in ipairs(Players:GetPlayers()) do
                if other ~= plr and other.Character then
                    local oRoot = other.Character:FindFirstChild("HumanoidRootPart")
                    local oHum = other.Character:FindFirstChildOfClass("Humanoid")
                    if oRoot and oHum and oHum.Health > 0 then
                        local oVel = oRoot.AssemblyLinearVelocity
                        local oSpd = Vector3.new(oVel.X, 0, oVel.Z).Magnitude
                        local training = other:GetAttribute("OnTreadmill")
                        local sprint = other:GetAttribute("SprintSpeed") or M.sprintSpeed
                        local oMode = if (slideRemaining[other.Character] or 0) > 0 then "slide"
                            elseif oSpd > 20.2 then "sprint"
                            else "walk"
                        animateCharacter(other.Character, training and "sprint" or oMode, training and sprint or oSpd, dt, other.UserId, false)
                    end
                end
            end
        end
        if motion then motion:step() end
    end)
end

if RunService.BindToRenderStep then
    M.bound = true
    RunService:BindToRenderStep("LastCoreBodycamPre", Enum.RenderPriority.Camera.Value - 1, function()
        local camera = workspace.CurrentCamera
        if cameraOwner and rawCamRotation and camera and camera.CameraType == Enum.CameraType.Custom then
            camera.CFrame = CFrame.new(camera.CFrame.Position) * rawCamRotation
        end
    end)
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
    if state.blocked or not state.bodycam then return end
    if ev.UserInputType == Enum.UserInputType.MouseWheel then
        M.zoom(state, ev.Position.Z)
        return
    end
    if used then return end
end)

UserInput.WindowFocusReleased:Connect(function()
    state.sprintHeld = false
end)

return M
