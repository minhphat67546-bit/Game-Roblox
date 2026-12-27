-- Run LootServer with controllable signals and clocks. Keep the
-- map's actual lids, counters and spawns. Network and DataStore copy values.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local place=require("./gameplayPlace")

local function signal()
    return {Connect=function(self,cb) self.dispatch=cb end}
end
local function mock(t)
    function t:WaitForChild(name) return assert(self[name],name) end
    function t:FindFirstChild(name) return self[name] end
    function t:IsDescendantOf() return true end
    function t:IsA(class) return class=="Model" end
    return t
end
local function copy(v)
    if type(v)~="table" or v.FindFirstChildOfClass then return v end
    local result={}
    for k,item in v do result[k]=copy(item) end
    return result
end
local function map()
    local models,lids,stores,markets,ports={},{},{},{},{}
    for _,m in place.Workspace.LastCore:GetDescendants() do
        if not m:IsA("Model") then continue end
        if m:FindFirstChild("Lid") then
            local lid=mock({Position=m.Lid.CFrame.Position,CFrame=m.Lid.CFrame,OpenChest={Triggered=signal()}})
            lids[m.Name]=lid
            table.insert(models,mock({Name=m.Name,Lid=lid}))
        elseif m.Name:match("^Treadmill_[A-L]$") then
            local obj=m.Belt
            local belt=mock({Position=obj.CFrame.Position,CFrame=obj.CFrame,Size=obj.Size,Train={Triggered=signal()}})
            ports[m.Name]=belt
            table.insert(models,mock({Name=m.Name,Belt=belt}))
        elseif m.Name:match("^Market_[A-L]$") then
            local market=mock({Name=m.Name})
            for _,side in {"Sell","Upgrade"} do
                local desk=m["Counter"..side]
                market["Counter"..side]=mock({Position=desk.CFrame.Position,CFrame=desk.CFrame,
                    ["Trade"..side]={Triggered=signal()}})
            end
            markets[m.Name:sub(-1)]=market
            table.insert(models,market)
        elseif m.Name:match("^Base_[A-L]$") then
            local key=m.Name:sub(-1)
            stores[key]=mock({Position=m.Shelter.Store.CFrame.Position,Locker={Triggered=signal()}})
            table.insert(models,mock({Name=m.Name,Shelter=mock({Store=stores[key],Trim=m.Shelter.Trim}),
                Landing=mock({["Spawn_"..key]=m.Landing["Spawn_"..key]})}))
        end
    end
    local bases={}
    for _,model in models do
        if model.Name:match("^Base_[A-L]$") then
            local spawn=model.Landing["Spawn_"..model.Name:sub(-1)]
            function model:GetBoundingBox() return spawn.CFrame,rb.Vector3.new(60,86,106) end
            table.insert(bases,model)
        end
    end
    return {["02_Outposts"]={GetChildren=function() return bases end},GetDescendants=function() return models end},lids,stores,markets,ports
end

return function(studio)
    local sim={time=0,drops={},data={},roofs={}}
    local island,lids,stores,markets,ports=map()
    sim.ports=ports
    sim.markets=markets
    sim.gallery={}
    function island:SetAttribute(key,value)
        assert(key:match("^Gallery_[A-L]$"))
        assert(value==nil or (type(value)=="number" and value%1==0 and value>=0 and value<=4))
        sim.gallery[key]=value
    end
    sim.lids,sim.stores=lids,stores
    local function instance(class)
        local obj={ClassName=class,Destroying=signal()}
        function obj:Clone() return instance(class) end
        function obj:IsDescendantOf() return self.Parent~=nil end
        function obj:Destroy() if self.Destroying.dispatch then self.Destroying.dispatch() end  self.Parent=nil end
        function obj:SetAttribute(k,v) self[k]=v end
        function obj:GetAttribute(k) return self[k] end
        function obj:ClearAllChildren() self.children={} end
        function obj:PivotTo(frame) self.WorldPivot=frame end
        if class=="ProximityPrompt" then
            obj.Triggered=signal()
            obj.PromptButtonHoldBegan=signal()
            obj.PromptButtonHoldEnded=signal()
        end
        return setmetatable(obj,{__newindex=function(self,k,v)
            rawset(self,k,v)
            if k=="Parent" and self.Name=="CityPower" then sim.grid=self self.children={} end
            if k=="Parent" and v and v.Name=="CityPower" then table.insert(v.children,self) end
            if k=="Parent" and self.Name=="VaultArchitecture" then
                sim.roofs[v.Name:sub(-1)]=self
            elseif k=="Parent" and v and v.Name=="VaultArchitecture" then
                v.panels=v.panels or {}
                table.insert(v.panels,self)
            end
            if k=="Parent" and class=="PointLight" then v.lamp=self end
            if k=="Parent" and class=="ProximityPrompt" then v.prompt=self end
            if k=="Parent" and self.Name=="LostPack" then table.insert(sim.drops,self) end
            if k=="Position" then rawset(self,"CFrame",rb.CFrame.new(v)) end
        end})
    end
    local players={PlayerAdded=signal(),PlayerRemoving=signal(),list={}}
    function players:GetPlayers() return self.list end
    sim.effects={}
    local remote={OnServerEvent=signal(),FireClient=function(_,p,s) if s.effect then p.effect=copy(s) else
        p.state=copy(s)
        if sim.onState then sim.onState(p,p.state) end
    end end}
    function remote:FireAllClients(s) local c=copy(s) sim.effect=c table.insert(sim.effects,c) end
    local db={}
    function db:UpdateAsync(key,update)
        if sim.beforeUpdate then sim.beforeUpdate(key) end
        local value=update(copy(sim.data[key]))
        if value then
            sim.data[key]=copy(value)
            if sim.afterWrite then sim.afterWrite(key) end
        end
        return value
    end
    local services={
        ReplicatedStorage=mock({LastCoreEvents=remote,Field="Field",Gear="Gear",Collection="Collection"}),
        Players=players,RunService={IsStudio=function() return studio end},
        DataStoreService={GetDataStore=function() return db end},
    }
    local env=table.clone(rb)
    env.warn=function(msg)
        if sim.onWarn then sim.onWarn(msg) else warn(msg) end
    end
    env.Instance={new=instance}
    env.RaycastParams={new=function() return {} end}
    env.workspace=mock({LastCore=island,GetServerTimeNow=function() return sim.time end})
    function env.workspace:Raycast() return nil end
    env.game={PlaceId=1,JobId="sim",GetService=function(_,k) return services[k] end,BindToClose=function() end}
    local tasks={}
    local function resume(thread,...)
        local ok,delay=coroutine.resume(thread,...)
        assert(ok,delay)
        if coroutine.status(thread)~="dead" then tasks[thread]=sim.time+delay end
    end
    env.task={
        defer=function(cb) cb() end,
        spawn=function(cb,...) resume(coroutine.create(cb),...) end,
        wait=coroutine.yield,
    }
    -- One scheduler tick at the requested time, without replaying missed frames.
    function sim:step(t)
        assert(t>=self.time)
        self.time=t
        for thread,due in table.clone(tasks) do
            if due<=t then tasks[thread]=nil resume(thread) end
        end
    end
    env.script={Parent=mock({BaseAppearance="BaseAppearance",Packing="Packing",Career="Career",Training="Training",Encounter="Encounter",Loot="Loot"})}
    env.Random={new=function() return {NextInteger=function(_,lo) return lo end} end}
    env.os={clock=function() return sim.time end,time=function() return math.floor(sim.time) end}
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
    luau.load(place.ServerScriptService.LootServer.Source,{environment=env,debugName="LootServer"})()
    sim.field,sim.loot,sim.gear=mods.Field,mods.Loot,mods.Gear
    function sim:spawn(p)
        local ch=mock({Humanoid={Health=100,MaxHealth=100,Died=signal(),HipHeight=2,RigType=rb.Enum.HumanoidRigType.R15},HumanoidRootPart=mock({AssemblyLinearVelocity=rb.Vector3.zero})})
        ch.HumanoidRootPart.Parent=ch
        ch.HumanoidRootPart.CFrame=rb.CFrame.identity
        function ch:FindFirstChildOfClass(name) return self[name] end
        function ch:PivotTo(cf) self.HumanoidRootPart.Position=cf.Position end
        p.Character=ch
        p.root=ch.HumanoidRootPart
        p.CharacterAdded.dispatch(ch)
        return ch
    end
    function sim:join(uid)
        local p={UserId=uid,DisplayName="Player "..uid,Parent=players,CharacterAdded=signal(),CharacterRemoving=signal(),SetAttribute=function(self,k,v) self[k]=v end}
        function p:Kick(reason) self.kicked=reason end
        table.insert(players.list,p)
        players.PlayerAdded.dispatch(p)
        if p.kicked then
            table.remove(players.list)
            p.Parent=nil
            return p
        end
        self:spawn(p)
        return p
    end
    function sim:leave(p)
        env.task.spawn(players.PlayerRemoving.dispatch,p)
        table.remove(players.list,table.find(players.list,p))
        p.Parent=nil
    end
    function sim:open(p,key)
        local lid=lids[key]
        p.root.Position=lid.Position
        lid.OpenChest.Triggered.dispatch(p)
        return p.state
    end
    function sim:request(p,op,arg,seq)
        remote.OnServerEvent.dispatch(p,op,arg,seq or p.state.seq)
        return p.state
    end
    function sim:take(p)
        return self:request(p,"move",{src="loot",dst="bag",i=1,quick=true,key=p.state.key,slot=p.state.slot})
    end
    function sim:pickup(p,pack)
        p.root.Position=pack.Position
        pack.prompt.Triggered.dispatch(p)
        return p.state
    end
    return sim
end
