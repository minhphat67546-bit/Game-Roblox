-- PR19 curves, sampled at 60 Hz after the Animator and local locomotion.
-- Only upper-body joints are owned. The character is the lifetime of a track.
local clips=require(script.Parent:WaitForChild("WeaponFrames"))
local channels={waist=2,neck=3,rShoulder=4,rElbow=5,rWrist=6,lShoulder=10,lElbow=11,lWrist=12}
-- Visual markers only. Light1's 7/10/13 ticks at 30 Hz surround its own
-- contact by 100 ms on each side. Anchor those offsets to the local clip.
local function trailVisible(t,frame)
    if t.clip.id~="SW01" then return false end
    if not t.rig.r15 then return frame>=9 and frame<9+.24*60 end
    local relative=(frame-t.clip.contact)/60
    return relative>=-3/30 and relative<3/30
end
local Motion={}
function Motion.new(clock)
    local active={}
    local player={}
    local function restore(t)
        for joint,base in pairs(t.previous) do
            if joint.Parent and joint.Transform==t.output[joint] then joint.Transform=base end
        end
        table.clear(t.previous)
        table.clear(t.output)
    end
    function player:restore()
        for _,t in pairs(active) do restore(t) end
    end
    function player:stop(char)
        local t=active[char]
        if not t then return end
        active[char]=nil
        restore(t)
        if t.prop then t.prop:finish() end
    end
    function player:play(char,rig,weapon,art,miss)
        self:stop(char)
        local clip=clips[weapon]
        local hum=char:FindFirstChildOfClass("Humanoid")
        local root=char:FindFirstChild("HumanoidRootPart")
        if not clip or not rig or not hum or hum.Health<=0 or not root then return false end
        -- Finish the contact before another legal whiff (450 ms).
        active[char]={char=char,rig=rig,hum=hum,root=root,clip=clip,weapon=weapon,art=art,
            start=clock(),rate=if miss then math.max(1,(clip.contact+3)/26) else 1,
            previous={},output={}}
        return true
    end
    function player:step()
        local now=clock()
        for char,t in pairs(active) do
            local last=#t.clip.frames-1
            local f=math.max(0,(now-t.start)*60*t.rate)
            if f>=last or not char.Parent or t.root.Parent~=char or t.hum.Health<=0
                or t.hum.Parent~=char or t.root.Anchored or t.hum.Sit or (t.prop and not t.prop:valid()) then
                self:stop(char)
                continue
            end
            local i=math.floor(f)
            local a,b=t.clip.frames[i+1],t.clip.frames[i+2]
            local w=math.clamp(math.min(f/3,(last-f)/4),0,1)
            w=w*w*(3-2*w)
            local function at(k) return a[k]:Lerp(b[k],f-i).Rotation end
            for key,k in pairs(channels) do
                local j=t.rig.joints[key]
                if not j or not j.Parent then continue end
                local pose=at(k)
                if key=="waist" then pose=at(1)*pose end
                if not t.rig.r15 then
                    -- R6 has one rigid segment per arm; project part of the elbow bend.
                    pose=pose*CFrame.identity:Lerp(at(k+1),.42)
                    local axes=t.rig.originals[key].Rotation
                    pose=axes:Inverse()*pose*axes
                end
                -- Constraints expose Transform and attachments, not Motor6D.C0.
                if t.rig.originals[key] then pose=j.C0:ToObjectSpace(t.rig.originals[key])*pose end
                t.previous[j]=j.Transform
                j.Transform=j.Transform:Lerp(pose,w)
                t.output[j]=j.Transform
            end
            if not t.prop then t.prop=t.art.beginClip(char,t.weapon,t.clip.grip) end
            if t.prop then t.prop:step(f,w,trailVisible(t,f)) end
        end
    end
    return player
end
return Motion
