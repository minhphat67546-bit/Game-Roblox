-- Exercise the current Movement PreSimulation path with Roblox CFrame values.
-- Joints/signals are doubles; this is not a rendered Roblox animation test.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local place=require("./gameplayPlace")
local movement=place.StarterPlayer.StarterPlayerScripts.Movement.Source
local function signal() return {Connect=function(self,fn) self.fire=fn end} end
local function node(t)
    t.FindFirstChild=function(self,key) return self[key] end
    t.FindFirstChildOfClass=t.FindFirstChild
    return t
end
for _,layout in {"R15 motor","R15 constraint","R6 motor"} do
    local sim=signal()
    local hum=node({Health=100})
    local char=node({Humanoid=hum,HumanoidRootPart=node({AssemblyLinearVelocity=rb.Vector3.zero})})
    local constraint=layout=="R15 constraint"
    local function joint()
        return {C0=rb.CFrame.identity,Transform=rb.CFrame.identity,IsA=function(_,kind)
            return kind==(if constraint then "AnimationConstraint" else "Motor6D")
        end}
    end
    local right,left=joint(),joint()
    if layout=="R6 motor" then
        char.HumanoidRootPart.RootJoint=joint()
        char.Torso=node({["Right Shoulder"]=right,["Left Shoulder"]=left})
    else
        char.LowerTorso=node({Root=joint()})
        char.RightUpperArm=node({RightShoulder=right})
        char.LeftUpperArm=node({LeftShoulder=left})
        char.RightLowerArm=node({RightElbow=joint()})
        char.LeftLowerArm=node({LeftElbow=joint()})
    end
    local services={Players={LocalPlayer={Character=char,UserId=1}},
        UserInputService={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),WindowFocusReleased=signal()},
        RunService={PreSimulation=sim},ReplicatedStorage={WaitForChild=function() return "Gear" end}}
    local env=table.clone(rb)
    env.game={GetService=function(_,key)return services[key] end}
    env.require=function() return {field=require("../src/shared/Field")} end
    local m=luau.load(movement,{environment=env})()
    local function frames() for _=1,90 do sim.fire(1/60) end end
    local function axis()
        return (right.C0*right.Transform).LookVector
    end
    local poses={}
    local C=rb.CFrame
    local torso=char.Torso or node({})
    torso.CFrame=C.Angles(.1,1.3,-.07)
    if not char.Torso then char.UpperTorso=torso end
    local hand={CFrame=C.Angles(.8,-.4,.7)}
    local grip={Part0=hand,C0=C.new(.09,-.2,-.1)}
    local socket=grip.C0.Position
    local aims={C.Angles(-.66,0,.44),C.Angles(-.19,0,-.20),C.Angles(-.10,0,-.14),C.Angles(-1.07,0,-.12)}
    if char.LowerTorso then
        aims[1],aims[2],aims[4]=C.Angles(-.78,0,.24),C.Angles(-.32,0,-.27),C.Angles(-.98,0,.18)
    end
    for weapon=1,4 do
        char.HeldRelic=node({Swing=grip,GetAttribute=function(_,key)
            if key=="EquippedWeapon" then return weapon end
            if key=="ReadyAim" then return aims[weapon] end
            if key=="ReadySocket" then return socket end
        end})
        frames()
        hand.CFrame=hand.CFrame*C.Angles(.6,-.3,.11)
        sim.fire(1/60)
        local target=torso.CFrame*aims[weapon]
        local actual=hand.CFrame*grip.C0
        assert((actual.UpVector-target.UpVector).Magnitude<1e-5 and (grip.C0.Position-socket).Magnitude<1e-6,
            "blade axis follows torso through wrist rotation, with fixed palm socket")
        local v=axis()
        if char.LowerTorso then
            local pitch=({62,42,60,52})[weapon]
            assert(math.abs(v.Y-math.sin(math.rad(pitch)))<.001,"R15 guard pitch")
        end
        for _,old in poses do assert((old-v).Magnitude>.03,layout) end
        table.insert(poses,v)
        frames()
        assert((axis()-v).Magnitude<.001,"idle drift")
        m.getState().mode="sprint"
        frames()
        assert((axis()-v).Magnitude>.001,"sprint")
        m.getState().mode="walk"
    end
    char.HeldRelic=nil
    frames()
    assert((axis()-rb.CFrame.identity.LookVector).Magnitude<.001,"unequip")
    print("PASS",layout,"four stances, stable idle, sprint and unequip")
end
