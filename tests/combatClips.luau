-- Offline PR19 sampling test: real Luau modules and Roblox CFrame values.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local place=require("./gameplayPlace")
local client=place.StarterPlayer.StarterPlayerScripts
local frames=luau.load(client.WeaponFrames.Source,{environment=rb})()
local env=table.clone(rb)
env.script={Parent={WaitForChild=function(_,k) assert(k=="WeaponFrames") end}}
env.require=function() return frames end
local Motion=luau.load(client.WeaponMotion.Source,{environment=env})()
local C=rb.CFrame
local ids={"SW01","ST01","BW01","DG01"}
for _,layout in {"R15 Motor6D","R15 AnimationConstraint","R6 Motor6D"} do
    local now=0
    local engine=Motion.new(function() return now end)
    for weapon,clip in frames do
        assert(clip.id==ids[weapon])
        local char={Parent=place}
        local hum={Parent=char,Health=100}
        local root={Parent=char,AssemblyLinearVelocity=rb.Vector3.new(0,0,18)}
        function char:FindFirstChildOfClass() return hum end
        function char:FindFirstChild(name) return if name=="HumanoidRootPart" then root else nil end
        local rig={r15=layout~="R6 Motor6D",joints={},originals={}}
        local function joint(key)
            local j={Parent=char,Transform=C.identity}
            if layout~="R15 AnimationConstraint" then j.C0=C.identity; rig.originals[key]=C.identity end
            rig.joints[key]=j
            return j
        end
        local shoulder=joint("rShoulder")
        local leg=joint("rHip")
        if rig.r15 then joint("rWrist");joint("rElbow");joint("waist") end
        leg.Transform=C.Angles(.7,0,0)
        local steps,finishes,valid=0,0,true
        local art={beginClip=function(_,id,grip)
            assert(id==weapon and grip==clip.grip)
            return {valid=function() return valid end,finish=function() finishes+=1 end,
                step=function(_,f,w,trail)
                    steps+=1
                    assert(f>=0 and w>=0 and w<=1)
                    if weapon~=1 then
                        assert(trail==false,"sword cue leaked to "..clip.id)
                    elseif rig.r15 then
                        -- SwordLight1 reference at 60 Hz: 14/20/26, local SW01 contact 13.
                        assert(clip.contact==13 and clip.contact~=20)
                        local refFrame=f-clip.contact+20
                        assert(trail==(refFrame>=14 and refFrame<26),"wrong relative trail phase")
                    else
                        assert(trail==(f>=9 and f<23.4),"R6 fallback changed")
                    end
                end}
        end}
        local start=now
        assert(engine:play(char,rig,weapon,art,false))
        local largestChange=0
        local prev
        for frame=0,#clip.frames-2 do
            engine:restore()
            assert(shoulder.Transform==C.identity)
            now=start+(frame+.01)/60
            engine:step()
            local axis=shoulder.Transform.LookVector
            if prev then largestChange=math.max(largestChange,(prev-axis).Magnitude) end
            prev=axis
            assert(leg.Transform==C.Angles(.7,0,0))
        end
        assert(largestChange>.02 and steps==#clip.frames-1,layout.." "..clip.id)
        now+=1;engine:restore();engine:step()
        assert(shoulder.Transform==C.identity and finishes==1)
        -- A complete whiff uses the faster contact timing but still restores
        -- the arm pose, including constraints, without touching locomotion.
        local missStart=now
        assert(engine:play(char,rig,weapon,art,true))
        local rate=math.max(1,(clip.contact+3)/26)
        for frame=0,#clip.frames-2 do
            engine:restore()
            now=missStart+(frame+.01)/(60*rate)
            engine:step()
            assert(leg.Transform==C.Angles(.7,0,0))
        end
        now=missStart+#clip.frames/(60*rate)
        engine:restore();engine:step()
        assert(shoulder.Transform==C.identity and finishes==2)
        for _,reason in {"swap","death","respawn"} do
            hum.Health=100;root.Parent=char;valid=true
            assert(engine:play(char,rig,weapon,art,true))
            engine:step()
            if reason=="swap" then valid=false elseif reason=="death" then hum.Health=0 else root.Parent=nil end
            now+=.1;engine:restore();engine:step()
            assert(shoulder.Transform==C.identity)
        end
        assert(finishes==5)
        print("PASS",layout,clip.id,steps,"prop samples; peak axis delta",largestChange)
    end
end

-- Drive the real ItemModels session with a reusable grip and a Trail double.
-- No delayed tasks, server damage or second animation channel are involved.
do
    local visuals=table.clone(rb)
    local players={PlayerAdded={Connect=function() end},GetPlayers=function() return {} end}
    local services={Players=players,ReplicatedStorage={WaitForChild=function() return {} end}}
    visuals.game={GetService=function(_,k) return services[k] end}
    visuals.script={Parent={WaitForChild=function(_,k) assert(k=="Swords") end}}
    visuals.require=function() return {} end
    local art=luau.load(client.ItemModels.Source,{environment=visuals,debugName="ItemModels"})()
    local function node(t)
        function t:FindFirstChild(k) return self[k] end
        function t:GetAttribute(k) return self[k] end
        function t:SetAttribute(k,v) self[k]=v end
        return t
    end
    local char=node({Parent=place})
    char.Humanoid={Parent=char,Health=100}
    char.HumanoidRootPart={Parent=char}
    function char:FindFirstChildOfClass(k) return self[k] end
    local model=node({Parent=char,EquippedWeapon=1})
    char.HeldRelic=model
    local grip=node({Parent=model})
    local trail={Parent=grip,Enabled=false,clears=0}
    function trail:Clear() self.clears+=1 end
    grip.Slash=trail
    local rest=C.new(.2,-.1,0)
    model.Swing={Parent=model,Part0={Parent=char},Part1=grip,C0=rest}
    local rig={r15=true,joints={},originals={}}
    local now=0
    local engine=Motion.new(function() return now end)
    local function sample(frame)
        now=frame/60
        engine:restore()
        engine:step()
    end
    for _,miss in {false,true} do
        now=0
        assert(engine:play(char,rig,1,art,miss))
        sample(6.99);assert(not trail.Enabled)
        sample(7);assert(trail.Enabled and model.ClipActive)
        sample(13);assert(trail.Enabled and model.Swing.C0~=rest)
        sample(18.99);assert(trail.Enabled)
        sample(19);assert(not trail.Enabled)
        engine:stop(char)
        assert(not model.ClipActive and model.Swing.C0==rest)
    end
    for _,reason in {"swap","death","replace","reduced","stop"} do
        local clears=trail.clears
        now=0
        assert(engine:play(char,rig,1,art,false))
        sample(13);assert(trail.Enabled)
        if reason=="swap" then model.EquippedWeapon=2
        elseif reason=="death" then char.Humanoid.Health=0
        elseif reason=="replace" then assert(engine:play(char,rig,1,art,true))
        elseif reason=="reduced" then art.reduceMotion(true)
        else engine:stop(char) end
        sample(14)
        assert(not trail.Enabled,reason)
        if reason~="reduced" then assert(trail.clears==clears+1,reason) end
        engine:stop(char)
        assert(model.Swing.C0==rest and not model.ClipActive,reason.." left a stale pose")
        model.EquippedWeapon=1
        char.Humanoid.Health=100
        art.reduceMotion(false)
    end
    now=0
    assert(engine:play(char,rig,1,art,false))
    sample(22);assert(not trail.Enabled,"late sample replayed a missed window")
    engine:stop(char)
    print("PASS R15 SW01: hit/whiff trail [7,19), swap, death, replacement, reduced motion, late frame")
    -- Exercise actual nock creation and teardown without rendering Beams.
    local created={}
    visuals.Instance={new=function(kind)
        local obj={ClassName=kind,Destroy=function(self) self.Parent=nil end}
        table.insert(created,obj)
        return obj
    end}
    local bowArt=luau.load(client.ItemModels.Source,{environment=visuals})()
    local stringPart={Name="BowString",Parent=model,Transparency=0}
    function model:GetChildren() return {stringPart} end
    model.EquippedWeapon=3
    local hand=model.Swing.Part0
    hand.CFrame=C.new(1,3,-2)*C.Angles(.1,.3,-.2)
    local left=node({Name="LeftHand",CFrame=C.new(-1,3,0),LeftGripAttachment={Position=rb.Vector3.new(.1,-.2,0)}})
    char.LeftHand=left
    for _,reason in {"release","reduced","swap","death","lost hand"} do
        table.clear(created)
        now=0
        assert(engine:play(char,rig,3,bowArt,false))
        sample(23.99)
        assert(#created==0 and stringPart.Transparency==0)
        sample(24)
        assert(#created==9 and stringPart.Transparency==1)
        assert(created[1].Parent==left and created[1].Position==left.LeftGripAttachment.Position)
        sample(35)
        local mount=hand.CFrame*model.Swing.C0
        local pull=left.CFrame:PointToWorldSpace(created[1].Position)-mount.Position
        assert(mount.UpVector:Dot(rb.Vector3.yAxis)>.9999)
        assert((-mount.LookVector):Dot(rb.Vector3.new(pull.X,0,pull.Z).Unit)>.9999)
        assert((model.Swing.C0.Position-rest.Position).Magnitude<1e-5)
        sample(41.99)
        assert(#created==9 and stringPart.Transparency==1)
        if reason=="reduced" then bowArt.reduceMotion(true)
        elseif reason=="swap" then model.EquippedWeapon=4
        elseif reason=="death" then char.Humanoid.Health=0
        elseif reason=="lost hand" then char.LeftHand=nil end
        sample(if reason=="release" then 42 else 41.995)
        assert(stringPart.Transparency==0,reason)
        for _,obj in created do assert(not obj.Parent,reason) end
        engine:stop(char)
        assert(not model.ClipActive and model.Swing.C0==rest)
        bowArt.reduceMotion(false)
        model.EquippedWeapon=3
        char.Humanoid.Health=100
        char.LeftHand=left
    end
    print("PASS R15 BW01 draw [24,42), palm alignment, release and interruption cleanup")
end

-- Exercise the same Movement entry point on the attacker and an observer.
-- A shoulder streamed after acceptance must join the running clip at contact.
for _,observer in {false,true} do
    local function node(t)
        function t:FindFirstChild(k) return self[k] end
        t.FindFirstChildOfClass=t.FindFirstChild
        t.GetAttribute=t.FindFirstChild
        return t
    end
    local function signal() return {Connect=function(self,f) self.fire=f end} end
    local char=node({Parent=place,DescendantAdded=signal(),DescendantRemoving=signal()})
    local function motor()
        return {Parent=char,C0=C.identity,Transform=C.identity,IsA=function(_,k) return k=="Motor6D" end}
    end
    char.LowerTorso=node({Root=motor()})
    char.HumanoidRootPart=node({Parent=char,AssemblyLinearVelocity=rb.Vector3.zero})
    char.Humanoid=node({Parent=char,Health=100})
    local actor=node({Character=char,UserId=1})
    local sim,pre=signal(),signal()
    local services={
        Players={LocalPlayer=if observer then {} else actor,GetPlayers=function() return {actor} end},
        UserInputService={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),WindowFocusReleased=signal()},
        RunService={PreAnimation=pre,PreSimulation=sim},
        ReplicatedStorage={WaitForChild=function() return "Gear" end},
    }
    local now,starts,ends=0,0,0
    local visual=table.clone(rb)
    local modules=node({WeaponMotion=Motion,WeaponFrames=frames})
    modules.WaitForChild=modules.FindFirstChild
    visual.script={Parent=modules}
    visual.game={GetService=function(_,k) return services[k] end}
    visual.os={clock=function() return now end}
    visual.require=function(module)
        if module=="Gear" then return {field=require("../src/shared/Field")} end
        assert(module==Motion)
        return module
    end
    local movement=luau.load(client.Movement.Source,{environment=visual})()
    local function tick(t)
        now=t
        pre.fire()
        sim.fire(1/60)
    end
    local last
    local art={beginClip=function()
        starts+=1
        return {valid=function() return true end,finish=function() ends+=1 end,
            step=function(_,f) last=f end}
    end}
    local shoulder=motor()
    for weapon,clip in frames do
        char.HeldRelic=node({EquippedWeapon=weapon})
        for _,miss in {false,true} do
            local t=now
            local count=starts
            movement.playStrike(char,1,weapon,art,miss)
            tick(t+.01)
            if not char.RightUpperArm then
                char.RightUpperArm=node({RightShoulder=shoulder})
                char.DescendantAdded.fire(shoulder)
            end
            local rate=if miss then math.max(1,(clip.contact+3)/26) else 1
            tick(t+clip.contact/(60*rate))
            assert(math.abs(last-clip.contact)<1e-5 and starts==count+1)
            local expected=clip.frames[clip.contact+1][4].Rotation
            assert(((shoulder.C0*shoulder.Transform).LookVector-expected.LookVector).Magnitude<1e-4,clip.id)
            tick(t+2)
            assert(ends==starts)
        end
    end
    movement.playStrike(char,1,4,art,false)
    char.HeldRelic.EquippedWeapon=2
    tick(now+.1)
    assert(starts==8 and ends==8,"swap before first sample")
    char.HeldRelic=nil
    tick(now+1)
    modules.WeaponFrames=nil
    local fallback=luau.load(client.Movement.Source,{environment=visual})()
    fallback.playStrike(char,1,1,art,false)
    tick(now+.13)
    assert(starts==8 and (shoulder.C0.LookVector-C.identity.LookVector).Magnitude>.2,"missing frames")
    print("PASS",if observer then "observer" else "actor","8 contacts, streamed shoulder, pre-frame swap, fallback")
end

-- Reconstruct joint chains from the transforms actually written by the
-- player. Test both socket APIs, scaled limbs, and a live locomotion pose.
for _,constraint in {false,true} do
    for _,speed in {0,22} do
        local size=if constraint then .86 else 1
        local function cf(x,y,z) return C.new(x*size,y*size,z*size) end
        local rig={r15=true,joints={},originals={}}
        local char={Parent=place}
        char.Humanoid={Parent=char,Health=100}
        char.HumanoidRootPart={Parent=char,CFrame=C.new(3,4,5),AssemblyLinearVelocity=rb.Vector3.new(0,0,-speed)}
        function char:FindFirstChild(name) return self[name] end
        char.FindFirstChildOfClass=char.FindFirstChild
        local function joint(key,a,b)
            local j={Parent=char,Transform=C.identity}
            if constraint then j.Attachment0={CFrame=a}; j.Attachment1={CFrame=b}
            else j.C0=a; j.C1=b; rig.originals[key]=a end
            rig.joints[key]=j
            return function() return a*j.Transform*b:Inverse() end
        end
        local root=joint("root",cf(0,.1,0),cf(0,.1,0))
        local waist=joint("waist",cf(0,.3,0),cf(0,-.6,0))
        local hipR=joint("rHip",cf(.52,-.3,0),cf(0,.4,0))
        local hipL=joint("lHip",cf(-.52,-.3,0),cf(0,.4,0))
        local function arm(side,name,sign)
            local s=joint(side.."Shoulder",cf(sign*1.22,.5,0),cf(0,.4,0))
            local e=joint(side.."Elbow",cf(0,-.45,0),cf(0,.38,0))
            local w=joint(side.."Wrist",cf(0,-.4,0),cf(0,.17,0))
            local socket=cf(0,-.2,0)
            char[name.."Hand"]={FindFirstChild=function(_,key)
                assert(key==name.."GripAttachment")
                return {Position=socket.Position}
            end}
            return function() return s()*e()*w()*socket end
        end
        local right,left=arm("r","Right",1),arm("l","Left",-1)
        local function near(a,b)
            return (a.Position-b.Position).Magnitude<1e-4 and
                (a.LookVector-b.LookVector).Magnitude<1e-4 and (a.UpVector-b.UpVector).Magnitude<1e-4
        end
        for weapon,clip in frames do
            local now,offset=0,nil
            local player=Motion.new(function() return now end)
            local art={beginClip=function()
                return {valid=function() return true end,finish=function() end,
                    step=function(_,f,w,trail,grip) assert(grip);offset=grip end}
            end}
            assert(player:play(char,rig,weapon,art,false))
            local samples={}
            local previous
            for f=0,#clip.frames-2 do
                now=f/60
                player:restore()
                local stride=if speed>0 then math.sin(now*12)*.42 else 0
                rig.joints.rHip.Transform=C.Angles(stride,0,.03)
                rig.joints.lHip.Transform=C.Angles(-stride,0,-.03)
                local r0,l0=root()*hipR(),root()*hipL()
                player:step()
                assert(near(r0,root()*hipR()) and near(l0,root()*hipL()),"foot chain displaced")
                assert(char.HumanoidRootPart.CFrame==C.new(3,4,5))
                local chest=(root()*waist()).Rotation
                local r,l=chest*right(),chest*left()
                local direction=(r*offset).UpVector
                local palm=r.Position/size
                samples[f]={r=palm,l=l.Position/size,tip=direction}
                if f>=3 and f<=#clip.frames-5 then
                    if previous then
                        local delta=(previous-palm).Magnitude
                        assert(delta<1.1,clip.id.." jump "..f.." "..delta)
                    end
                    previous=palm
                    if weapon==2 then
                        local head=palm+direction*2.86
                        assert(head.X>0.75 and head.Z<-.65,"staff head near face")
                    end
                end
                if f==clip.contact then
                    local pelvis=root().LookVector.X
                    assert(pelvis<-.025 and math.abs(pelvis)<(if speed>0 then .07 else .21))
                    assert(palm.Z< -2.1,clip.id.." reach")
                end
            end
            player:stop(char)
            assert(near(root(),C.identity) and rig.joints.rShoulder.Transform==C.identity)
            if weapon==1 then
                assert(samples[9].r.X>1.5 and samples[9].r.Y>.90)
                assert(samples[13].r.X<0 and samples[18].r.Y<-.35)
                assert(samples[13].tip.Z<-.85)
            elseif weapon==2 then
                assert(samples[16].r.Z> -1.1 and samples[24].tip.Z<-.90 and samples[36].r.Z> -2)
            elseif weapon==3 then
                local draw=samples[41]
                assert(draw.l.X<-.35 and draw.l.Y>.88 and draw.l.Z>-.8,"draw to cheek")
                assert(draw.r.Z< -2.4 and draw.tip.Y>.99 and samples[45].l.Z>draw.l.Z+.15)
            else
                assert(samples[5].r.Z>-.95 and samples[10].tip.Z<-.95 and samples[15].r.Z> -1.8)
            end
            print("PASS",clip.id,if constraint then "constraint" else "motor",speed,"planted legs and hand path")
        end
    end
end
