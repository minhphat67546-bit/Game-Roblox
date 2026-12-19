-- Run the packaged LootServer with controllable signals and clocks. Keep the
-- map's actual lids, counters and spawns. Network and DataStore copy values.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))

local function signal()
    return {Connect=function(self,cb) self.dispatch=cb end}
end
local function mock(t)
    function t:SetAttribute(k,v) self[k]=v end
    function t:WaitForChild(name) return assert(self[name],name) end
    function t:FindFirstChild(name) return self[name] end
    function t:IsDescendantOf() return true end
    function t:IsA(class) return class=="Model" end
    return t
end
local function copy(v)
    if type(v)~="table" then return v end
    local result={}
    for k,item in v do result[k]=copy(item) end
    return result
end
local function map()
    local models,lids,stores,ports={},{},{},{}
    for _,m in place.Workspace.LastCore:GetDescendants() do
        if not m:IsA("Model") then continue end
        if m.Name:match("^Planet_") or m.Name:match("^Launch_") then
            local children,prompts={},{}
            local model=mock({Name=m.Name,Preview={Destroy=function() end},Destroy=function() end})
            function model:GetChildren() return children end
            function model:GetDescendants() return prompts end
            for _,part in m:GetDescendants() do
                if not part:IsA("BasePart") then continue end
                local obj=mock({Name=part.Name,Position=part.CFrame.Position,CFrame=part.CFrame})
                if part.Name=="Forward" then model.Preview.Forward=obj end
                model[part.Name]=obj
                table.insert(children,obj)
                for _,prompt in part:GetChildren() do
                    if not prompt:IsA("ProximityPrompt") then continue end
                    local op={Name=prompt.Name,Parent=obj,Triggered=signal(),IsA=function(_,k) return k=="ProximityPrompt" end}
                    obj.prompt=op
                    obj[prompt.Name]=op
                    table.insert(prompts,op)
                end
            end
            ports[m.Name]=model
            table.insert(models,model)
        elseif m:FindFirstChild("Lid") then
            local lid=mock({Position=m.Lid.CFrame.Position,CFrame=m.Lid.CFrame,OpenChest={Triggered=signal()}})
            lids[m.Name]=lid
            table.insert(models,mock({Name=m.Name,Lid=lid}))
        elseif m.Name:match("^Relay_") or m.Name:match("^Treadmill_") then
            local part,op="Console","ScanRelay"
            if m.Name:match("^Treadmill_") then part,op="Belt","Train" end
            local obj=m[part]
            local port=mock({Position=obj.CFrame.Position,CFrame=obj.CFrame,Size=obj.Size,[op]={Triggered=signal()}})
            ports[m.Name]=port
            table.insert(models,mock({Name=m.Name,[part]=port}))
        elseif m.Name:match("^Base_[A-H]$") then
            local key=m.Name:sub(-1)
            stores[key]=mock({Position=m.Shelter.Store.CFrame.Position,Locker={Triggered=signal()}})
            table.insert(models,mock({Name=m.Name,Shelter=mock({Store=stores[key]}),
                Landing=mock({["Spawn_"..key]=m.Landing["Spawn_"..key]})}))
        end
    end
    return mock({GetDescendants=function() return models end}),lids,stores,ports
end

return function(studio)
    local sim={time=0,drops={},data={}}
    local island,lids,stores,ports=map()
    sim.ports=ports
    sim.gallery=island
    sim.lids,sim.stores=lids,stores
    local function instance(class)
        local obj={ClassName=class}
        function obj:PivotTo(cf) self.position=cf.Position end
        function obj:Clone() return instance(class) end
        function obj:IsDescendantOf() return self.Parent~=nil end
        function obj:Destroy() self.Parent=nil end
        function obj:SetAttribute(k,v) self[k]=v end
        if class=="ProximityPrompt" then obj.Triggered=signal() end
        return setmetatable(obj,{__newindex=function(self,k,v)
            rawset(self,k,v)
            if k=="Parent" and class=="ProximityPrompt" then v.prompt=self end
            if k=="Parent" and self.Name=="Impact" then
                self.Position=self.CFrame.Position
                table.insert(v:GetChildren(),self)
                function self:Destroy() table.remove(v:GetChildren(),table.find(v:GetChildren(),self)) end
            end
            if k=="Parent" and self.Name=="EvacGate" then sim.gate=self end
            if k=="Parent" and self.Name=="LostPack" then table.insert(sim.drops,self) end
            if k=="Position" then rawset(self,"CFrame",rb.CFrame.new(v)) end
        end})
    end
    local players={PlayerAdded=signal(),PlayerRemoving=signal(),list={}}
    function players:GetPlayers() return self.list end
    local remote={OnServerEvent=signal(),FireClient=function(_,p,s) if s.effect then p.fx=copy(s) else p.state=copy(s) end end}
    function remote:FireAllClients(s) sim.effect=copy(s) end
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
    env.workspace=mock({LastCore=island,Gravity=196.2,GetServerTimeNow=function() return sim.time end})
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
    env.script={Parent=mock({Packing="Packing",Career="Career",Encounter="Encounter",Circuit="Circuit",Shuttle="Shuttle",Robot="Robot",Contracts="Contracts",Voyages="Voyages",Loot="Loot"})}
    env.Random={new=function() return {NextInteger=function(_,lo,hi) return if hi==10000 and sim.roll then sim.roll else lo end} end}
    sim.spawnTask=env.task.spawn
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
    sim.contracts=mods.Contracts
    sim.field,sim.loot,sim.gear=mods.Field,mods.Loot,mods.Gear
    function sim:spawn(p)
        local ch=mock({Humanoid={Health=100,Died=signal(),HipHeight=2,RigType=rb.Enum.HumanoidRigType.R15},HumanoidRootPart=mock({})})
        ch.HumanoidRootPart.Parent=ch
        ch.HumanoidRootPart.AssemblyMass=10
        ch.Humanoid.MaxHealth=100
        function ch.Humanoid:TakeDamage(n) self.Health-=n end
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
        table.insert(players.list,p)
        players.PlayerAdded.dispatch(p)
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
