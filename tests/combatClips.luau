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
        function char:FindFirstChild() return root end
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
end
