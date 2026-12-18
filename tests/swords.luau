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
