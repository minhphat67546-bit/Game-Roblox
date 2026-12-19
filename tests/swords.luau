local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local module=place.StarterPlayer.StarterPlayerScripts.Swords
local S=luau.load(module.Source,{environment=rb})()
local out={}
for _,i in {1,6,2,3,4,5} do
    local m=S.build(i)
    local parts={}
    out[i]=parts
    assert(m.Grip.CFrame.Position.Magnitude<.001 and m.WorldPivot.Position.Magnitude<.001)
    for _,p in m:GetChildren() do
        assert(p.Anchored and p.Massless and not p.CanCollide and not p.CanQuery and not p.CanTouch)
        table.insert(parts,{cf={p.CFrame:GetComponents()},s={p.Size.X,p.Size.Y,p.Size.Z},
            color=p.Color:ToHex(),neon=p.Material==rb.Enum.Material.Neon,wedge=p:IsA("WedgePart"),ball=p.Name=="Sun"})
    end
    assert(#parts<=90 and m.Point and m.Reactor and m.Pommel)
    print("SW0"..i,#parts)
end
local dest=require("@lune/process").args[1]
if dest then fs.writeFile(dest,require("@lune/serde").encode("json",out)) end
print("PASS: six native sword models, shared grip, part budget and collision flags")

-- Exercise the actual presenter. Lune supplies Instances but no player events,
-- weld solver, tween clock or PivotTo, so emulate those engine boundaries.
local function signal()
    return {Connect=function(self,cb)
        self.fire=cb
        return {Disconnect=function() self.fire=nil end}
    end}
end
local cf,v=rb.CFrame,rb.Vector3
local signals={}
rb.implementProperty("Model","ChildAdded",function(self)
    if not signals[self] then signals[self]=signal() end
    return signals[self]
end)
rb.implementMethod("Model","PivotTo",function(self,pose)
    local delta=pose*self.WorldPivot:Inverse()
    for _,part in self:GetChildren() do
        if part:IsA("BasePart") then part.CFrame=delta*part.CFrame end
    end
    self.WorldPivot=pose
end)
local function rig(r6)
    local char=rb.Instance.new("Model")
    local function piece(name,x)
        local p=rb.Instance.new("Part")
        p.Parent=char
        p.Name=name
        p.CFrame=cf.new(x,4,0)
        p.Size=v.new(1,1,1)
        return p
    end
    return char,piece(r6 and "Right Arm" or "RightHand",1),piece(r6 and "Torso" or "UpperTorso",0)
end
local attrs={LastCoreWeapon=1}
local listeners={}
local player={CharacterAdded=signal(),CharacterRemoving=signal(),
    GetAttribute=function(_,key)return attrs[key] end,
    GetAttributeChangedSignal=function(_,key) listeners[key]=signal() return listeners[key] end}
local function set(key,val)
    attrs[key]=val
    listeners[key].fire()
end
local players={GetPlayers=function()return {player} end,PlayerAdded=signal(),
    GetPlayerByUserId=function(_,uid) if uid==1 then return player end end}
local queue,tweens={},{}
local services={
    -- Force the built-in LC76 fallback, as on a client without mesh permissions.
    Players=players,ReplicatedStorage={WaitForChild=function()return rb.Instance.new("Folder") end},
    TweenService={Create=function(_,joint,info,goal)
        return {Play=function()
            table.insert(tweens,info)
            if not info.reverse then joint.C0=goal.C0 end
        end}
    end},
}
local env=table.clone(rb)
env.Instance={new=function(class,parent) local o=rb.Instance.new(class) o.Parent=parent return o end}
env.game={GetService=function(_,name)return services[name] end}
env.script={Parent={WaitForChild=function()return module end}}
env.require=function()return S end
env.TweenInfo={new=function(duration,_,_,_,reverse)return {duration=duration,reverse=reverse}end}
env.task={spawn=function(cb,...)cb(...)end,delay=function(t,cb,...)
    local args={...}
    table.insert(queue,{t,function() cb(table.unpack(args)) end})
end}
local function flush()
    while #queue>0 do
        table.sort(queue,function(a,b)return a[1]<b[1] end)
        table.remove(queue,1)[2]()
    end
end
local art=luau.load(module.Parent.ItemModels.Source,{environment=env,debugName="ItemModels"})()
for _,r6 in {true,false} do
    local char,hand,torso=rig(r6)
    player.Character=char
    player.CharacterAdded.fire(char)
    local first=char.HeldRelic
    assert(first.Swing.Part0==torso)
    art.swing(1,1)
    assert(first.Swing.Part0==hand and tweens[#tweens].duration==.12)
    flush()
    assert(first.Swing.Part0==torso and tweens[#tweens].duration==.24)
    assert(not first.WeaponPivot.Slash.Enabled)
    art.swing(1,1)
    local oldStow=table.remove(queue,2)
    table.remove(queue,1)[2]()
    art.swing(1,1)
    oldStow[2]()
    assert(first.Swing.Part0==hand,"A previous timer interrupted a new swing")
    set("LastCoreHeld",76)
    flush()
    assert(not char.HeldRelic:FindFirstChild("Swing"))
    set("LastCoreHeld",nil)
    set("LastCoreSwordLevel",6)
    assert(char.HeldRelic.Fracture and char.HeldRelic.Swing.Part0==torso)
    art.reduceMotion(true)
    art.swing(1,1)
    assert(not char.HeldRelic.WeaponPivot:FindFirstChild("Slash"))
    art.reduceMotion(false)
    player.CharacterRemoving.fire(char)
    player.Character=nil
    flush()
    assert(not char:FindFirstChild("HeldRelic") and not char.ChildAdded.fire)
    attrs.LastCoreSwordLevel=nil
end
print("PASS: R6/R15 draw, slash, stow, held relic, tier replacement and respawn")

-- Drive the shipped character/prop code with a controlled Animator clock.
do
    local run={PreAnimation=signal(),PreSimulation=signal()}
    services.RunService=run
    services.UserInputService={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),WindowFocusReleased=signal()}
    services.ReplicatedStorage={WaitForChild=function()return {field={walkSpeed=16}} end}
    players.LocalPlayer=player
    player.UserId=1
    local now=0
    local scope=table.clone(env)
    scope.os={clock=function() return now end}
    scope.workspace={GetServerTimeNow=function()return now end}
    scope.script={Parent={WaitForChild=function(_,name)return module.Parent[name] end}}
    local loaded={}
    scope.require=function(m)
        if type(m)=="table" then return m end
        if not loaded[m] then loaded[m]=luau.load(m.Source,{environment=scope,debugName=m.Name})() end
        return loaded[m]
    end
    local motion=scope.require(module.Parent.Movement)
    local frames=scope.require(module.Parent.WeaponFrames)
    local char,hand,torso=rig(false)
    char.Parent=rb.Instance.new("Folder")
    local function part(name)
        local p=rb.Instance.new("Part")
        p.Name=name
        p.Anchored=false
        p.Parent=char
        return p
    end
    local root=part("HumanoidRootPart")
    root.Position=v.zero
    local hum=rb.Instance.new("Humanoid")
    hum.Health,hum.Sit,hum.Parent=100,false,char
    root.AssemblyLinearVelocity=v.zero
    hum.FloorMaterial=rb.Enum.Material.Grass
    local joints={}
    local function motor(name,parent)
        local j=rb.Instance.new("Motor6D")
        j.Name=name
        j.C0=cf.identity
        j.Transform=cf.identity
        j.Parent=parent
        joints[name]=j
    end
    motor("Root",part("LowerTorso"))
    motor("Waist",torso)
    motor("Neck",part("Head"))
    for _,s in {"Left","Right"} do
        motor(s.."Shoulder",part(s.."UpperArm"))
        motor(s.."Elbow",part(s.."LowerArm"))
        motor(s.."Wrist",s=="Right" and hand or part("LeftHand"))
        motor(s.."Hip",part(s.."UpperLeg"))
        motor(s.."Knee",part(s.."LowerLeg"))
        motor(s.."Ankle",part(s.."Foot"))
    end
    local function tick(time)
        now=time
        run.PreAnimation.fire(1/60)
        run.PreSimulation.fire(1/60)
    end
    local function close(a,b)
        local delta=a:ToObjectSpace(b)
        assert(delta.Position.Magnitude<.0005 and delta.XVector.X>.9999 and delta.YVector.Y>.9999)
    end
    local function beams()
        local n=0
        for _,o in char:GetDescendants() do if o:IsA("Beam") then n+=1 end end
        return n
    end
    player.Character=char
    player.CharacterAdded.fire(char)
    local ui={Destroying=signal()}
    local combat=scope.require(module.Parent.CombatFeel)
    local hits,sends=0,0
    local function element()return rb.Instance.new("TextLabel") end
    local control=combat.new(ui,element,element,player,{},art,motion,{combat=function()end},
        {strike=function(d,muzzle)
            if d.weapon==2 or d.weapon==3 then assert(muzzle) end
            hits+=1
        end},{FireServer=function(_,op,...) assert(op=="act" and select("#",...)==0) sends+=1 end})
    for id,clip in ipairs(frames) do
        local start=id*3
        tick(start)
        set("LastCoreWeapon",id)
        local model=char.HeldRelic
        local rest=model.Swing.C0
        control:input("core"..id,id,true)
        local track=assert(control.predicted)
        tick(start+.04)
        control:event({effect="strike",actor=1,weapon=id,damage=4,to=v.zero,ready=start+1,delay=1})
        assert(not track.done and not track.reached and hits==id-1 and sends==id)
        if id==3 then tick(start+.6) assert(beams()==4) end
        tick(start+(clip.contact+.01)/60)
        assert(track.reached and hits==id and beams()==0)
        local key=clip.frames[clip.contact+1]
        close(joints.RightWrist.Transform,key[6])
        close(joints.LeftElbow.Transform,key[11])
        close(joints.Waist.Transform,key[2])
        close(joints.Root.Transform,key[1])
        if clip.grip then close(model.Swing.C0,clip.grip) end
        if id==1 then assert(model.Swing.Part0==hand and model.WeaponPivot.Slash.Enabled) end
        tick(start+1.1)
        assert(track.done and hits==id)
        flush()
        close(model.Swing.C0,rest)
        for _,j in joints do close(j.Transform,cf.identity) end
    end
    set("LastCoreWeapon",3)
    tick(20)
    control:input("core3",3,true)
    local missed=assert(control.predicted)
    tick(20.05)
    control:event({effect="miss",ready=20.45,delay=.45})
    tick(20.42)
    assert(missed.reached and hits==4 and beams()==0,"bow needs to release before the next legal shot")
    tick(21)
    -- Received strikes play for nearby observers. Boss prompt attacks have
    -- no predicted input and must also play once.
    players.GetPlayerByUserId=function(_,uid) return uid==2 and player or nil end
    control:event({effect="strike",actor=2,weapon=3,to=v.zero,damage=1})
    tick(21.58)
    assert(beams()==4 and hits==4)
    tick(21.74)
    assert(beams()==0 and hits==5)
    tick(22.1)
    control:event({effect="strike",actor=1,lunar=true,prompt=true,weapon=3,to=v.zero,damage=1})
    tick(22.64)
    assert(beams()==4 and hits==5)
    tick(22.83)
    assert(beams()==0 and hits==6)
    tick(23.2)
    root.AssemblyLinearVelocity=v.new(14,0,0)
    local old=motion.attack(char,3,art)
    tick(now+.58)
    assert(beams()==4)
    close(joints.LeftKnee.Transform,cf.identity)
    local nextShot=motion.attack(char,3,art)
    assert(old.done and beams()==0)
    tick(now+.58)
    assert(beams()==4)
    motion.reduceMotion(true)
    assert(nextShot.done and beams()==0)
    motion.reduceMotion(false)
    local die=motion.attack(char,3,art)
    tick(now+.54)
    hum.Health=0
    tick(now+.02)
    assert(die.done and beams()==0)
    hum.Health=100
    local switch=motion.attack(char,3,art)
    tick(now+.52)
    set("LastCoreWeapon",1)
    tick(now+.02)
    assert(switch.done and beams()==0)
    player.CharacterRemoving.fire(char)
    player.Character=nil
    print("PASS: four R15 clips, confirmed markers, no double play, grips, movement, bow cleanup, interruption and death")
end

-- Project all part bounding corners at the narrowest supported preview aspect.
local orbit=luau.load(module.Parent.Inspection.Source)().new()
for level=1,6 do
    local view=rb.Instance.new("ViewportFrame")
    local step=art.previewSword(view,level)
    local cam=view:FindFirstChildOfClass("Camera")
    local sword=view:FindFirstChildOfClass("Model")
    orbit.auto=false
    for yaw=0,345,15 do
        for pitch=-90,90,30 do
            orbit.yaw,orbit.pitch=math.rad(yaw),math.rad(pitch)
            step(orbit,.016)
            for _,p in sword:GetChildren() do
                local rel=cam.CFrame:ToObjectSpace(p.CFrame)
                for i=0,7 do
                    local corner=rel:PointToWorldSpace(p.Size*v.new(i%2-.5,math.floor(i/2)%2-.5,math.floor(i/4)-.5))
                    local height=-corner.Z*math.tan(math.rad(cam.FieldOfView/2))
                    assert(math.abs(corner.Y)<height and math.abs(corner.X)<height*408/322)
                end
            end
        end
    end
    view:Destroy()
end
print("PASS: all six swords fit the unzoomed viewport across 1,008 poses")
