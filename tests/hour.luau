-- Boot the packaged server with a simulated solo Studio player and clock.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local function signal()
    return {Connect=function(self,cb)self.dispatch=cb end}
end
local function mock(t)
    t.WaitForChild=function(self,name)return assert(self[name],name) end
    return t
end
local clock=0
local request
local queue={}
local items={}
local function instance(class)
    local obj={ClassName=class}
    function obj:Clone()return instance(class) end
    function obj:IsDescendantOf()return self.Parent~=nil end
    function obj:Destroy()self.Parent=nil end
    function obj:SetAttribute(k,v)self[k]=v end
    if class=="ProximityPrompt" then obj.Triggered=signal() end
    return setmetatable(obj,{__newindex=function(self,k,v)
        rawset(self,k,v)
        if k=="Parent" and class=="ProximityPrompt" then v.prompt=self end
        if k=="Parent" and self.Name=="LostPack" then table.insert(items,self) end
        if k=="Position" then rawset(self,"CFrame",rb.CFrame.new(v)) end
    end})
end
local players={PlayerAdded=signal(),PlayerRemoving=signal()}
local player={Name="A",UserId=1,Parent=players,CharacterAdded=signal(),CharacterRemoving=signal(),SetAttribute=function()end}
local function root()
    return {Position=rb.Vector3.new(0,0,0),IsDescendantOf=function() return true end}
end
local torso=root()
function players:GetPlayers()return {player} end
local base=mock({Name="Base_A",IsA=function()return true end})
base.Shelter=mock({Store=mock({Position=rb.Vector3.zero,Locker={Triggered=signal()},IsDescendantOf=function()return true end})})
base.Landing=mock({Spawn_A={}})
local world=mock({LastCore={GetDescendants=function()return {base} end},GetServerTimeNow=function()return clock end})
local remote={OnServerEvent=signal(),FireClient=function(_,p,s)assert(p==player)request=s end}
local services={
    ReplicatedStorage=mock({LastCoreEvents=remote,Field="Field",Gear="Gear",Collection="Collection"}),
    Players=players,RunService={IsStudio=function()return true end},
}
local env=table.clone(rb)
env.Instance={new=instance}
env.workspace=world
env.game={GetService=function(_,k)return services[k]end,BindToClose=function()end}
env.task={
    defer=function(cb) cb() end,
    spawn=function(cb,...)
        local t=coroutine.create(cb)
        assert(coroutine.resume(t,...))
        table.insert(queue,t)
    end,
    wait=coroutine.yield,
}
env.script={Parent=mock({Packing="Packing",Career="Career",Encounter="Encounter",Loot="Loot"})}
env.Random={new=function()return {NextInteger=function(_,a)return a end}end}
env.os={clock=function()return clock end}
local mods={}
env.require=function(name)
    if not mods[name] then
        local obj=place.ReplicatedStorage:FindFirstChild(name) or place.ServerScriptService[name]
        local e=table.clone(env)
        if obj.Parent==place.ReplicatedStorage then e.script={Parent=services.ReplicatedStorage} end
        mods[name]=luau.load(obj.Source,{environment=e,debugName=name})()
    end
    return mods[name]
end
luau.load(place.ServerScriptService.LootServer.Source,{environment=env})()
player.Character={FindFirstChild=function()return torso end, FindFirstChildOfClass=function()return {Health=100} end}
assert(request.test and not request.disaster)
local existingTasks=#queue
clock=1
remote.OnServerEvent.dispatch(player,"hour")
assert(request.disaster==1 and request.active and #items==3)
assert(items[1].Weather==1 and items[1].District=="Bệnh viện")
torso.Position=items[1].Position
items[1].prompt.Triggered.dispatch(player)
assert(#request.bag==2 and not items[1].Parent)
items[1].prompt.Triggered.dispatch(player)
assert(#request.bag==2)
clock=2
remote.OnServerEvent.dispatch(player,"skip")
assert(not request.disaster and not request.active)
torso.Position=items[2].Position
items[2].prompt.Triggered.dispatch(player)
assert(#request.bag==2)
for i=existingTasks+1,#queue do assert(coroutine.resume(queue[i])) end
assert(not items[2].Parent and not items[3].Parent)
print("PASS: actual LootServer hour button, red window, 3 world packs, pickup, expiry and cleanup")
