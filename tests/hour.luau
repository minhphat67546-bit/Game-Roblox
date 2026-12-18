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
-- Use the packaged booth geometry and native-like prompt events.
local function market(unit)
    local model=place.Workspace.LastCore.TradeStations["Market_"..unit]
    local copy=mock({Name=model.Name,IsA=function()return true end})
    for _,name in {"Sell","Upgrade"} do
        local cf=model["Counter"..name].CFrame
        copy["Counter"..name]=mock({Position=cf.Position,CFrame=cf,IsDescendantOf=function()return true end,
            ["Trade"..name]={Triggered=signal()}})
    end
    return copy
end
local own,other=market("A"),market("E")
local world=mock({LastCore={GetDescendants=function()return {base,own,other} end},GetServerTimeNow=function()return clock end})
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

-- Exercise the actual server handler, including proximity and sequence checks.
local function command(op,cmd,seq)
    clock+=.12
    remote.OnServerEvent.dispatch(player,op,cmd,seq or request.seq)
end
local function approach(counter)
    torso.Position=counter.CFrame:PointToWorldSpace(rb.Vector3.new(0,1,4))
end
local sale={src="bag",i=1}
local bulk={src="bag",below=6}
torso.Position=rb.Vector3.zero
command("sample")
local balance=request.cash
sale.i=#request.bag
local amount=request.bag[sale.i].value
assert(request.home and amount>=50000)
command("sell",sale)
assert(request.event=="notice" and request.cash==balance)
command("sellAll",bulk)
assert(request.event=="notice" and request.cash==balance)
approach(other.CounterSell)
other.CounterSell.TradeSell.Triggered.dispatch(player)
assert(not request.stall)
approach(own.CounterSell)
own.CounterSell.TradeSell.Triggered.dispatch(player)
assert(request.event=="market" and request.stall=="sell" and not request.home)
command("pack",0)
assert(request.event=="notice" and request.packLv==1)
command("all",0)
assert(request.event=="notice" and #request.vault==0)
command("lock",sale)
command("sell",sale)
assert(request.event=="notice" and request.cash==balance)
command("lock",sale)
local old=request.seq
command("sell",sale)
assert(request.event=="moved" and request.cash==balance+amount)
command("sell",sale,old)
assert(request.event=="notice" and request.cash==balance+amount)
approach(own.CounterUpgrade)
own.CounterUpgrade.TradeUpgrade.Triggered.dispatch(player)
assert(request.stall=="upgrade")
command("sell",sale)
assert(request.event=="notice")
command("sellAll",bulk)
assert(request.event=="notice" and request.cash==balance+amount)
command("pack",0)
command("base",0)
command("weapon",1)
assert(request.weapon==1 and request.packLv==2 and request.baseLv==2)
assert(request.cash==balance+amount-2000-1800-1400)
command("close")
assert(not request.stall)
command("pack",0)
assert(request.event=="notice" and request.packLv==2)
own.CounterUpgrade.TradeUpgrade.Triggered.dispatch(player)
torso.Position=rb.Vector3.zero
command("base",0)
assert(request.event=="notice" and request.baseLv==2)
assert(coroutine.resume(queue[existingTasks]))
assert(request.event=="end" and not request.stall)
print("PASS: server enforces owner, separate counters, distance, locks, duplicate sale, fees, close and departure")

approach(own.CounterSell)
own.CounterSell.TradeSell.Triggered.dispatch(player)
local prev=request.seq
local expected=request.cash+request.bag[1].value+request.bag[2].value
torso.Position=rb.Vector3.zero
command("sellAll",bulk)
assert(request.event=="notice" and request.seq==prev)
approach(own.CounterSell)
own.CounterSell.TradeSell.Triggered.dispatch(player)
command("sellAll",bulk)
assert(request.event=="moved" and #request.bag==0 and request.cash==expected and request.seq==prev+1)
command("sellAll",bulk,prev)
assert(request.event=="notice" and request.cash==expected)
print("PASS: bulk sale restricted to the selling counter, with distance and stale request checks")
