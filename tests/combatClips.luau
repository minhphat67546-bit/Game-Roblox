-- Offline PR19 sampling test: real Luau modules and Roblox CFrame values.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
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
                step=function(_,f,w) steps+=1; assert(f>=0 and w>=0 and w<=1) end}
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
