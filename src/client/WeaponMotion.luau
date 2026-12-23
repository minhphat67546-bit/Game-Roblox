-- PR19 curves, sampled at 60 Hz after the Animator and local locomotion.
-- R15 balances over the live leg pose. R6 keeps the original arm projection.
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
-- R15 retarget. Distances are in a neutral chest frame (+Y up, -Z forward).
-- These are hand-authored controls, not imported bone transforms. Keep PR19's
-- sample clock, impact, neck detail, recovery length and rigid R6 projection.
-- frame, chest yaw, lean, right palm, left palm, weapon pitch, weapon roll,
-- chest bank and pelvis drop. Last two controls retime Meshy's shoulder-line
-- elevation (24%, mirrored for bow) and hip height delta (0.6 studs/metre).
-- Drop lateral travel and damp the exaggerated mannequin range for R15.
local V,rad=Vector3.new,math.rad
local paths={
    -- Meshy diagonal sweep. Lead with the hips, catch up with the shoulder,
    -- then pass below the opposite shoulder (Light1/3). No second strike.
    SW01={
        {0,  9,-3,V(1.30,.10,-1.62),V(-1.12,-.2,-1.2),-44,14,0.6,0.0},
        {6,-17, 3,V(2.23,1.08,-.85),V(-.74,.28,-1.62),-15,-26,-2.6,-0.002},
        {9, -6, 1,V(2.10,1.34,-1.43),V(-.85,.24,-1.53),-26,-24,1.9,0.005},
        {13,42,-9,V(-.24,.28,-2.36),V(-1.55,-.05,-.16),-87,12,2.1,0.009},
        {18,52,-12,V(-.64,-.60,-1.95),V(-1.68,-.25,.20),-109,35,-0.4,0.002},
        {23,38,-8,V(-.16,-.48,-1.88),V(-1.55,-.40,-.12),-98,28,1.9,0.003},
        {29,17,-4,V(.88,-.08,-1.85),V(-1.28,-.25,-.89),-64,21,3.6,0.0},
        {33,9,-3,V(1.30,.10,-1.62),V(-1.12,-.2,-1.2),-44,14,0.5,0.003},
    },
    -- Meshy long push. Keep the butt outside the right shoulder on recoil.
    ST01={
        {0,0,-2,V(1.75,-.32,-1.51),V(-1.18,-.40,-1.22),-18,-15,0.0,0.0},
        {12,-17,2,V(1.92,.12,-.70),V(-.76,.22,-1.74),-12,-16,3.7,-0.053},
        {16,-16,1,V(1.96,.17,-.74),V(-.74,.23,-1.72),-22,-15,3.9,-0.067},
        {20,2,-4,V(1.68,.25,-1.55),V(-1.14,.02,-1.26),-49,-10,-0.9,-0.026},
        {24,27,-9,V(.92,.38,-2.65),V(-1.61,-.26,-.19),-77,-2,-5.5,-0.006},
        {28,26,-8,V(.96,.39,-2.58),V(-1.59,-.24,-.23),-74,-3,-4.4,-0.002},
        {36,8,-4,V(1.53,.03,-1.86),V(-1.32,-.34,-.93),-37,-11,3.0,-0.002},
        {45,0,-2,V(1.75,-.32,-1.51),V(-1.18,-.40,-1.22),-18,-15,0.5,0.004},
    },
    -- Mirror Meshy's left-held bow. The string opens from the nock to the
    -- left cheek, holds through BW01 release, then the draw elbow recoils.
    BW01={
        {0,0,0,V(1.42,.10,-1.76),V(-1.23,.15,-1.44),-6,-8,-0.7,0.0},
        {14,10,0,V(.93,.48,-1.96),V(-.58,.46,-1.55),-4,-4,-0.7,0.0},
        {24,19,0,V(.46,.62,-2.10),V(-.16,.82,-1.30),0,0,-0.6,-0.0},
        {31,34,0,V(.19,.77,-2.43),V(-.35,.96,-.79),0,0,-0.1,-0.0},
        {38,43,0,V(.06,.79,-2.61),V(-.55,1.04,-.58),0,0,0.7,-0.001},
        {42,43,0,V(.06,.79,-2.61),V(-.55,1.04,-.58),0,0,0.9,-0.001},
        {45,44,0,V(.06,.82,-2.64),V(-.68,1.03,-.29),0,0,0.7,-0.001},
        {50,36,0,V(.26,.72,-2.43),V(-.93,.81,-.36),-2,-2,0.3,-0.001},
        {60,0,0,V(1.42,.10,-1.76),V(-1.23,.15,-1.44),-6,-8,-0.3,-0.001},
    },
    -- Compress the fast overhead acceleration into a short forward stab.
    -- Swift1's two visual beats bracket one DG01 contact.
    DG01={
        {0, 2,-5,V(1.36,.02,-1.49),V(-1.15,-.05,-1.36),-56,10,0.3,0.0},
        {5,-15,-3,V(1.56,.42,-.68),V(-.74,.28,-1.73),-63,-5,4.5,0.005},
        {7,-7,-6,V(1.42,.49,-1.12),V(-.88,.22,-1.52),-78,1,6.2,-0.001},
        {10,32,-12,V(.34,.48,-2.60),V(-1.56,-.15,-.18),-91,6,2.0,-0.023},
        {11,34,-12,V(.32,.46,-2.55),V(-1.59,-.17,-.10),-92,6,-0.3,-0.032},
        {15,12,-7,V(1.05,.14,-1.62),V(-1.23,-.14,-.95),-76,4,-5.5,-0.057},
        {21,2,-5,V(1.36,.02,-1.49),V(-1.15,-.05,-1.36),-56,10,-6.2,-0.043},
    },
}

-- Shape-preserving cubic interpolation. Zero the tangent at a reversal or
-- hold so an extended hand cannot overshoot and snap back at contact.
local function sample(path,f)
    local i=1
    while i<#path-1 and f>path[i+1][1] do i+=1 end
    local p,a,b,q=path[math.max(1,i-1)],path[i],path[i+1],path[math.min(#path,i+2)]
    local dt=b[1]-a[1]
    local t=math.clamp((f-a[1])/dt,0,1)
    local function tangent(x,y)
        if x*y<=0 then return 0 end
        return 2*x*y/(x+y)
    end
    local function curve(x,y,z,v)
        local slope=(z-y)/dt
        local m=tangent((y-x)/math.max(1,a[1]-p[1]),slope)
        local n=tangent(slope,(v-z)/math.max(1,q[1]-b[1]))
        return y+(z-y)*t*t*(3-2*t)+dt*t*(1-t)*(m*(1-t)-n*t)
    end
    local function number(k) return curve(p[k],a[k],b[k],q[k]) end
    local function point(k)
        local x,y,z,v=p[k],a[k],b[k],q[k]
        return V(curve(x.X,y.X,z.X,v.X),curve(x.Y,y.Y,z.Y,v.Y),curve(x.Z,y.Z,z.Z,v.Z))
    end
    return number(2),number(3),point(4),point(5),number(6),number(7),number(8),number(9)
end

local function sockets(rig,key)
    local j=rig.joints[key]
    if not j or not j.Parent then return end
    if rig.originals[key] then return rig.originals[key],j.C1 end
    if j.Attachment0 and j.Attachment1 then return j.Attachment0.CFrame,j.Attachment1.CFrame end
end

local function write(t,j,pose)
    t.previous[j]=j.Transform
    j.Transform=pose
    t.output[j]=j.Transform
end

-- Apply a small pelvis shift *after* locomotion. For each hip apply the
-- inverse in its own socket space: D * hip * (hip^-1 * D^-1 * hip) = hip.
-- Both legs retain the Animator's exact world pose, including mid-stride.
local function balance(t,yaw,drop)
    local rig=t.rig
    local _,rootSocket=sockets(rig,"root")
    local right=sockets(rig,"rHip")
    local left=sockets(rig,"lHip")
    if not (rootSocket and right and left) then return 0 end
    local d=CFrame.new(0,drop,0)*CFrame.Angles(0,yaw,0)
    local root=rig.joints.root
    write(t,root,root.Transform*rootSocket:Inverse()*d*rootSocket)
    for _,key in {"rHip","lHip"} do
        local j=rig.joints[key]
        local socket=if rig.originals[key] then j.C0 else j.Attachment0.CFrame
        write(t,j,socket:Inverse()*d:Inverse()*socket*j.Transform)
    end
    return yaw
end

-- Two-link solve in UpperTorso space. Use the avatar's bind lengths and
-- grip socket rather than moving the weapon off the palm to reach a target.
local function solve(t,side,body,goal,pole,poses)
    local shoulder,elbow,wrist=side.."Shoulder",side.."Elbow",side.."Wrist"
    local s0,s1=sockets(t.rig,shoulder)
    local e0,e1=sockets(t.rig,elbow)
    local w0,w1=sockets(t.rig,wrist)
    if not (s1 and e1 and w1) then return end
    local name=if side=="r" then "Right" else "Left"
    local hand=t.char:FindFirstChild(name.."Hand")
    if not hand then return end
    local socket=hand:FindFirstChild(name.."GripAttachment")
    local palm=if socket then socket.Position else V(0,-hand.Size.Y*.4,-.06)
    local upper=e0.Position-s1.Position
    local lower=w0.Position-e1.Position+palm-w1.Position
    local a,b=upper.Magnitude,lower.Magnitude
    if math.min(a,b)<.05 then return end
    local target=body:VectorToObjectSpace(goal*((a+b)/2))
    local offset=target-s0.Position
    if offset.Magnitude<.01 then return end
    local d=math.clamp(offset.Magnitude,math.abs(a-b)+.02,a+b-.015)
    local dir=offset.Unit
    local axis=pole:Cross(dir)
    if axis.Magnitude<.01 then return end
    axis=axis.Unit
    local c=math.clamp((a*a+d*d-b*b)/(2*a*d),-1,1)
    local u=dir*c+dir:Cross(axis)*math.sqrt(1-c*c)
    local v=(dir*d-u*a).Unit
    local function orient(bone,aim)
        local x=Vector3.xAxis
        local z=x:Cross(-bone.Unit)
        if z.Magnitude<.01 then return CFrame.identity end
        local bind=CFrame.fromMatrix(Vector3.zero,(-bone.Unit):Cross(z.Unit),-bone.Unit,z.Unit)
        return CFrame.fromMatrix(Vector3.zero,axis,-aim,axis:Cross(-aim))*bind:Inverse()
    end
    local first,second=orient(upper,u),orient(lower,v)
    poses[shoulder]=s0.Rotation:Inverse()*first*s1.Rotation
    poses[elbow]=e0.Rotation:Inverse()*first:Inverse()*second*e1.Rotation
    poses[wrist]=w0.Rotation:Inverse()*w1.Rotation
    return body*second,body:VectorToWorldSpace(s0.Position+dir*d)
end

local function retarget(t,f,w,at)
    local path=paths[t.clip.id]
    local rig=t.rig
    if not rig.r15 or not path or not rig.joints.waist then return end
    local yaw,lean,right,left,pitch,roll,bank,sink=sample(path,f)
    local velocity=t.root.AssemblyLinearVelocity or Vector3.zero
    local run=math.clamp(V(velocity.X,0,velocity.Z).Magnitude/16,0,1)
    local poses={}
    local body=CFrame.Angles(0,rad(yaw),0)*CFrame.Angles(rad(lean),0,rad(bank))
    local hand,r=solve(t,"r",body,right,V(.65,-1,.12),poses)
    if not hand then return end
    local bow=t.weapon==3
    local _,l=solve(t,"l",body,left,if bow then V(-1,-.44,.25) else V(-.75,-1,.15),poses)
    local lower=at(1)
    local weight=w*(1-.68*run)
    local hip=balance(t,rad(math.clamp(yaw*.24,-9,11))*weight,
        math.clamp(lower.Y*.72+sink,-.105,.018)*weight)
    poses.waist=CFrame.Angles(0,-hip,0)*body
    poses.neck=body:Inverse():Lerp(CFrame.identity,.28)*CFrame.identity:Lerp(at(3).Rotation,.16)
    local aim=CFrame.Angles(rad(pitch),0,rad(roll))
    if bow and l then
        local back=V(l.X-r.X,0,l.Z-r.Z)
        if back.Magnitude>.05 then
            local up=Vector3.yAxis
            local aligned=CFrame.fromMatrix(Vector3.zero,up:Cross(back.Unit),up,back.Unit)
            aim=aim:Lerp(aligned,math.clamp(math.min(f-19,47-f)/5,0,1))
        end
    end
    return poses,hand:Inverse()*aim
end

local Motion={}
function Motion.new(clock,resolveRig)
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
            -- Streaming can complete the arms after the accepted cue. Rebind
            -- on the existing timeline, without replaying the wind-up or trail.
            if resolveRig and t.rig.dirty then
                local rig=resolveRig(char)
                if not rig then self:stop(char) continue end
                t.rig=rig
            end
            if not t.prop then
                local held=char:FindFirstChild("HeldRelic")
                if held and held:GetAttribute("EquippedWeapon")~=t.weapon then
                    self:stop(char)
                    continue
                end
            end
            local i=math.floor(f)
            local a,b=t.clip.frames[i+1],t.clip.frames[i+2]
            local w=math.clamp(math.min(f/3,(last-f)/4),0,1)
            w=w*w*(3-2*w)
            local function at(k) return a[k]:Lerp(b[k],f-i) end
            local poses,grip=retarget(t,f,w,at)
            for key,k in pairs(channels) do
                local j=t.rig.joints[key]
                if not j or not j.Parent then continue end
                local pose=if poses and poses[key] then poses[key] else at(k).Rotation
                if not poses and key=="waist" then pose=at(1).Rotation*pose end
                if not t.rig.r15 then
                    -- R6 has one rigid segment per arm; project part of the elbow bend.
                    pose=pose*CFrame.identity:Lerp(at(k+1).Rotation,.42)
                    local axes=t.rig.originals[key].Rotation
                    pose=axes:Inverse()*pose*axes
                end
                -- Constraints expose Transform and attachments, not Motor6D.C0.
                if t.rig.originals[key] then pose=j.C0:ToObjectSpace(t.rig.originals[key])*pose end
                write(t,j,j.Transform:Lerp(pose,w))
            end
            if not t.prop then t.prop=t.art.beginClip(char,t.weapon,t.clip.grip) end
            if t.prop then t.prop:step(f,w,trailVisible(t,f),grip) end
        end
    end
    return player
end
return Motion
