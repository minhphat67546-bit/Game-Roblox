-- Play the authored local-space joint curves after Roblox's Animator has run.
-- Keep the existing locomotion controller in charge of movement and physics.
local clips = require(script.Parent:WaitForChild("WeaponFrames"))
local keys = {
    "root","waist","neck",
    "rShoulder","rElbow","rWrist","rHip","rKnee","rAnkle",
    "lShoulder","lElbow","lWrist","lHip","lKnee","lAnkle",
}
local legs = { [1]=true,[7]=true,[8]=true,[9]=true,[13]=true,[14]=true,[15]=true }
local Motion = {}

local function restore(track)
    for joint, base in pairs(track.previous) do
        if joint.Parent then joint.Transform = base end
    end
    table.clear(track.previous)
end

local function finish(track)
    restore(track)
    if track.prop then track.prop:finish() end
    track.effect=nil
    track.prop=nil
    track.done=true
end

-- Apply a confirmed effect once, even if the reply arrives after contact.
function Motion.confirm(track, effect)
    if not track or track.done or track.reached then
        effect()
    else
        track.effect=effect
    end
end

local function sample(track, frame, dt)
    local clip,rig = track.clip,track.rig
    local frames=clip.frames
    local last=#frames-1
    local left=math.min(math.floor(frame),last-1)
    local a,b=frames[left+1],frames[left+2]
    local blend=math.clamp(math.min(frame/3,(last-frame)/4),0,1)
    blend=blend*blend*(3-2*blend)
    local vel=track.root.AssemblyLinearVelocity
    local moving=vel.X*vel.X+vel.Z*vel.Z>2.25 or track.hum.FloorMaterial==Enum.Material.Air
    local target=if moving then 0 else 1
    track.lower=if track.lower==nil then target else track.lower+(target-track.lower)*math.min(1,dt*18)
    -- Retain the upper-body heading (especially the side-on bow stance)
    -- when the hips and legs are handed back to the walking animation.
    local torsoTurn=a[1]:Lerp(b[1],frame-left).Rotation
    for i,key in ipairs(keys) do
        local joint=rig.joints[key]
        if not joint or not joint.Parent then continue end
        local w=if legs[i] then blend*track.lower else blend
        if w<=0 then continue end
        local pose=a[i]:Lerp(b[i],frame-left)
        if i==2 and track.lower<1 then
            pose=CFrame.identity:Lerp(torsoTurn,1-track.lower)*pose
        end
        local base=joint.Transform
        track.previous[joint]=base
        -- Sprint uses C0. Cancel its offset only for joints owned by this clip.
        local goal=joint.C0:ToObjectSpace(rig.originals[key])*pose
        joint.Transform=base:Lerp(goal,w)
    end
    if not track.prop then
        track.prop=track.art.beginClip(track.char,track.weapon,clip.grip)
    end
    if track.prop then track.prop:step(frame,blend) end
end

function Motion.new(run,clock)
    local active={}
    local player={}
    -- A whiff can recover in 450 ms. Fit the remaining wind-up into that
    -- window so another legal input cannot endlessly restart a bow draw.
    function player:miss(track,remaining)
        if not track or track.done or track.reached then return end
        local now=clock()
        local at=(now-track.start)*60
        local rate=math.clamp((track.clip.contact+5-at)/(60*math.max(.01,remaining)),1,2.5)
        track.accelerateAt=now
        track.extra=rate-1
    end
    function player:stop(char)
        local track=active[char]
        if track then
            active[char]=nil
            finish(track)
        end
    end
    function player:clear()
        for char in pairs(active) do self:stop(char) end
    end
    function player:play(char,rig,weapon,art)
        self:stop(char)
        local clip=clips[weapon]
        if not clip or not rig or not rig.r15 or not rig.joints.rWrist then return end
        local hum=char:FindFirstChildOfClass("Humanoid")
        local root=char:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health<=0 or not root then return end
        local track={clip=clip,rig=rig,char=char,hum=hum,root=root,start=clock(),
            weapon=weapon,art=art,previous={}}
        active[char]=track
        return track
    end
    -- Restore before animation evaluation. Also works when the Animator
    -- skips a joint, so blending never accumulates from frame to frame.
    run.PreAnimation:Connect(function()
        for _,track in pairs(active) do restore(track) end
    end)
    run.PreSimulation:Connect(function(dt)
        local now=clock()
        for char,t in pairs(active) do
            if not char.Parent or t.root.Parent~=char or t.hum.Parent~=char or t.hum.Health<=0
                or t.hum.Sit or t.root.Anchored or not t.rig.joints.rWrist.Parent
                or (t.prop and not t.prop:valid()) then
                player:stop(char)
                continue
            end
            local frame=math.max(0,(now-t.start)*60)
            if t.accelerateAt then frame+=(now-t.accelerateAt)*t.extra*60 end
            local last=#t.clip.frames-1
            if frame<last then sample(t,frame,dt) end
            if frame>=t.clip.contact and not t.reached then
                t.reached=true
                if t.effect then
                    local callback=t.effect
                    t.effect=nil
                    callback()
                end
            end
            if frame>=last then player:stop(char) end
        end
    end)
    return player
end
return Motion
