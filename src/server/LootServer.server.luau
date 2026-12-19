-- Last Core | Quản lý lượt mở, kho tại căn cứ và đồ rơi. 8 căn cứ, mỗi người một căn cứ.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Map=workspace:WaitForChild("LastCore")
local Loot=require(script.Parent:WaitForChild("Loot"))
local Career=require(script.Parent:WaitForChild("Career"))
local Field=require(RS:WaitForChild("Field"))
local Encounter=require(script.Parent:WaitForChild("Encounter"))
local Circuit=require(script.Parent:WaitForChild("Circuit"))
local cfg=require(RS:WaitForChild("Gear"))
local Contracts=require(script.Parent:WaitForChild("Contracts"))
local Robot=require(script.Parent:WaitForChild("Robot"))
local Shuttle=require(script.Parent:WaitForChild("Shuttle"))
local Voyages=require(script.Parent:WaitForChild("Voyages"))
local shuttle,voyages
local function unavailable(p)
    return not p or p.exiting or p.dead or p.aboard or p.redeeming or p.world
end
local disaster=nil
local net=RS:WaitForChild("LastCoreEvents")
local rng=Random.new()
local started=workspace:GetServerTimeNow()
local function clock() return workspace:GetServerTimeNow()-started end
local function random(a,b) return rng:NextInteger(a,b) end
local profiles,shared,homes={}, {}, {}
local occupied,waiting={},{}
-- Studio-only milestones. No account identifiers or writes to live analytics.
local function observe(p,event)
    local trial=p.trial
    if not trial or trial[event] then return end
    local elapsed=workspace:GetServerTimeNow()-trial.start
    trial[event]=elapsed
    local result=if trial.Assisted then "excluded" elseif trial.Open and trial.Cargo then
        (if trial.Open<=60 and trial.Cargo<=300 then "pass" else "late")
        elseif event=="Exit" then "incomplete" else "pending"
    print(string.format("[LC18] %s %s %.2fs %s",p.unit,event,elapsed,result))
end
local function reserve(plr)
    -- Tách các người chơi đầu tiên ra các phía của đảo.
    for _,n in ipairs({1,5,3,7,2,6,4,8}) do
        local unit=string.char(64+n)
        if homes[unit] and not occupied[unit] then occupied[unit]=plr return unit end
    end
end
local packs=Instance.new("Folder")
packs.Name="LastCoreDrops"
packs.Parent=workspace
local function alive(plr)
    local ch=plr.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health>0 and root and root:IsDescendantOf(workspace) then return root end
end
local function near(plr,part,dist)
    local root=alive(plr)
    return root and part and part:IsDescendantOf(workspace) and (root.Position-part.Position).Magnitude<=dist or false
end
local function isHome(plr)
    local p=profiles[plr]
    return p and occupied[p.unit]==plr and near(plr,homes[p.unit].part,13) or false
end
-- Booth access is temporary. The locker keeps its independent home radius.
local stations={}
local counters={sell="sell",sellAll="sell",pack="upgrade",base="upgrade",weapon="upgrade",repair="upgrade"}
local function atCounter(plr,p,side)
    local station=stations[p.unit]
    local desk=station and station[side]
    if p.dead or occupied[p.unit]~=plr or not near(plr,desk,8) then return false end
    local localPos=desk.CFrame:PointToObjectSpace(alive(plr).Position)
    return localPos.Z>=0 and math.abs(localPos.X)<=5.6
end
local lids={}
local function reachable(plr,key)
    local lid=lids[key]
    if not near(plr,lid,10) then return false end
    local v=lid.CFrame:PointToObjectSpace(alive(plr).Position)
    if key:sub(1,5)=="Outer" then
        if tonumber(key:sub(-2))>16 then return true end
        local side=tonumber(key:sub(-2))%2==1 and -1 or 1
        return math.abs(v.X+16.5*side)<22.5 and v.Z> -5 and v.Z<9.7
    elseif key:sub(1,5)=="Inner" then
        return math.abs(v.X+5)<14 and v.Z> -4.9 and v.Z<7.3
    end
    return true
end
local function send(plr,msg,special,inspect)
    local p=profiles[plr]
    if not p or plr.Parent~=Players then return end
    local s=Loot.view(p,shared,clock())
    s.reset=s.reset+started
    s.coreNext=s.coreNext+started
    s.home=isHome(plr)
    s.stall=p.stall
    s.protectedUntil=p.protectedUntil
    if disaster and disaster.slot==Loot.clock(clock()) then
        s.disaster=disaster.kind
    end
    s.unit=p.unit
    s.circuit=Circuit.view(p)
    s.jobs=Contracts.view(p,math.floor(os.time()/86400),lids,Loot.clock(clock()))
    p.lastDay=s.jobs.day
    s.evac=shuttle:view(p)
    s.flights=p.flights
    local level=cfg.collectorLevel(p.discovered)
    if level~=p.display then
        p.display=level
        Map:SetAttribute("Gallery_"..p.unit,level)
    end
    s.bot=Robot.view(p,level)
    s.expedition=voyages:view(p)
    if special=="radar" then
        local root=alive(plr)
        s.radar=root and Robot.radar(p,lids,shared,Loot.clock(clock()),root.Position)
        if not s.radar then special="notice" msg="Chưa có rương ngoài chưa lấy. Chờ đợt mới." end
    end
    s.persist=p.persist==true
    p.glass=s.scan and s.scan.glass
    s.test=Run:IsStudio() and #Players:GetPlayers()==1
    s.msg=msg
    s.event=special
    s.inspect=inspect
    local _,speed=Field.fitness(p.fitness)
    plr:SetAttribute("SprintSpeed",speed)
    plr:SetAttribute("LastCoreHeld",Loot.heldId(p))
    plr:SetAttribute("LastCoreWeapon",Loot.activeWeapon(p))
    p.lastFound=s.found
    p.home=s.home
    net:FireClient(plr,s)
end
local function all(except,msg)
    for plr in pairs(profiles) do if plr~=except then send(plr,msg) end end
end
shuttle=Shuttle(profiles,homes,alive,near,all,function(_,p,event) observe(p,event) end)
voyages=Voyages(profiles,homes,alive,near,send,net,Loot.activeWeapon)
local function makeDrop(drop,position,owner)
    local event=drop.kind and Field.events[drop.kind]
    local color=event and Color3.fromHex(event.color) or Color3.fromRGB(255,175,76)
    local bag=Instance.new("Part")
    bag.Name="LostPack"
    bag.Size=Vector3.new(3.6,2.5,2.6)
    bag.Anchored=true
    bag.CanCollide=false
    bag.CanTouch=false
    bag.CanQuery=false
    bag.Material=Enum.Material.Metal
    bag.Color=Color3.fromRGB(78,55,64)
    bag.Position=Vector3.new(position.X,math.max(2,position.Y-1.45),position.Z)
    if event then
        bag:SetAttribute("District",drop.area)
        bag:SetAttribute("Weather",drop.kind)
    end
    local bar=Instance.new("Part")
    bar.Name="Signal"
    bar.Anchored=true
    bar.CanCollide=false
    bar.CanTouch=false
    bar.CanQuery=false
    bar.Size=Vector3.new(3.77,0.45,2.74)
    bar.CFrame=bag.CFrame
    bar.Material=Enum.Material.Neon
    bar.Color=color
    bar.Parent=bag
    if event then
        local light=Instance.new("PointLight")
        light.Color=color
        light.Brightness=2
        light.Range=18
        light.Parent=bag
        for _,sign in ipairs({-1,1}) do
            local strap=bar:Clone()
            strap.Size=Vector3.new(.24,2.58,2.66)
            strap.CFrame=bag.CFrame*CFrame.new(1.2*sign,0,0)
            strap.Parent=bag
        end
    end
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name="Salvage"
    prompt.HoldDuration=0.55
    prompt.MaxActivationDistance=11
    prompt.RequiresLineOfSight=true
    prompt.ActionText=event and "Nhận tiếp tế" or "Nhặt đồ rơi"
    prompt.Parent=bag
    -- Vòng đời đồ rơi dùng đồng hồ thực, độc lập với nút tua thử rương.
    local deadline=os.clock()+Loot.lifetime
    local function remaining()
        if event then return (drop.slot+1)*Loot.period-clock() end
        return deadline-os.clock()
    end
    -- A saved item cannot change hands until the owner's stored bag
    -- excludes it. Supplies and core-only drops have no persisted source.
    local lossSeq=owner and owner.persist and #drop.items>0 and owner.seq
    local function pending()
        return lossSeq and owner.savedSeq<lossSeq
    end
    if lossSeq and not owner.exiting then
        task.spawn(Career.save,owner,false)
    end
    local function update()
        local contents=#drop.items==1 and drop.items[1].name or #drop.items.." món"
        prompt.ObjectText=(drop.core and "Pin lõi + " or "")..contents.."  •  "..math.max(0,math.ceil(remaining())).."s"
    end
    update()
    prompt.Triggered:Connect(function(plr)
        local p=profiles[plr]
        if unavailable(p) or p.training or not bag.Parent or remaining()<=0 or not near(plr,bag,12) then return end
        if pending() then
            send(plr,"Đang lưu đồ rơi. Hãy thử nhặt lại sau ít giây.")
            return
        end
        local ok,msg=Loot.pickup(p,drop)
        if ok and #drop.items==0 and not drop.core then bag:Destroy() else update() end
        send(plr,msg)
    end)
    bag.Parent=packs
    task.spawn(function()
        while bag.Parent and remaining()>0 do update() task.wait(1) end
        if bag.Parent then bag:Destroy() end
    end)
end
-- Prompts and joins can arrive at a slot boundary before the next timer tick.
local slot=0
local warned=-1
local function refresh(t)
    local current,on,_,nextCore=Loot.clock(t)
    if current~=slot then
        slot=current
        disaster=Loot.disaster(current,random)
        if disaster then
            for _,site in ipairs(disaster.sites) do
                makeDrop(site.drop,Vector3.new(site.x,3,site.z))
            end
        end
        local district=Loot.redDrop(shared,current,random)
        all(nil,on and ("Lõi mở 5 phút! Đồ đỏ xuất hiện tại "..district..".") or "Đợt rương mới đã xuất hiện.")
    elseif nextCore-t<=60 and warned~=nextCore then
        warned=nextCore
        all(nil,"Còn 1 phút tới đợt mở lõi.")
    end
end
local act=Encounter(profiles,alive,net,send,makeDrop)
local function bindPlayer(plr)
    if profiles[plr] or waiting[plr] then return end
    local p=Loot.new()
    if Run:IsStudio() then p.trial={start=workspace:GetServerTimeNow()} end
    p.uid=plr.UserId
    p.unit=reserve(plr)
    if not p.unit then plr:Kick("8 căn cứ đã có chủ. Hãy vào máy chủ khác.") return end
    local spawn=homes[p.unit].spawn
    plr.RespawnLocation=spawn
    waiting[plr]=p
    local ok=Career.enter(p)
    waiting[plr]=nil
    if not ok or plr.Parent~=Players then
        if occupied[p.unit]==plr then occupied[p.unit]=nil end
        if ok then Career.save(p,true)
        elseif plr.Parent==Players then plr:Kick("Chưa thể tải kho. Vui lòng thử lại sau để bảo toàn đồ.") end
        return
    end
    p.jobsDone=p.jobsDone or {}
    p.flights=p.flights or 0
    p.expeditions=p.expeditions or {}
    Robot.init(p)
    Circuit.restore(p)
    Loot.ensureWeapons(p)
    Loot.restoreJournal(p)
    refresh(clock())
    profiles[plr]=p
    observe(p,"Join")
    local function lost(ch,leaving)
        if p.character~=ch or p.dead then return end
        Circuit.cancel(p,plr)
        shuttle:leave(p)
        voyages:leave(p)
        p.dead=true
        while p.redeeming do task.wait(.08) end
        p.stall=nil
        local root=ch:FindFirstChild("HumanoidRootPart")
        local v=root and root.Position or p.last
        if not v then return end
        if v.Y< -5 and p.last then v=p.last end
        local inside=Field.inCore(v)
        local drop=Loot.loss(p,inside)
        if drop then
            makeDrop(drop,v,p)
            if not leaving then send(plr,"Rơi "..#drop.items.." món"..(drop.core and " và pin lõi" or "")..". Có 120 giây để nhặt lại.","death") end
        elseif not leaving then send(plr,"Đồ trong túi và kho vẫn an toàn.","death") end
    end
    local function attach(ch)
        if p.character==ch then return end
        Circuit.cancel(p,plr)
        shuttle:leave(p)
        voyages:leave(p)
        p.character=ch
        p.dead=false
        p.last=nil
        local hum=ch:WaitForChild("Humanoid",15)
        if hum and profiles[plr]==p and p.character==ch then
            local root=ch:WaitForChild("HumanoidRootPart",10)
            if not root or profiles[plr]~=p or p.character~=ch then return end
            ch:PivotTo(spawn.CFrame+Vector3.new(0,4,0))
            hum.Died:Connect(function() lost(ch,false) end)
            if hum.Health<=0 then lost(ch,false) end
            send(plr)
        end
    end
    p.onExit=function()
        if p.character then lost(p.character,true) end
    end
    plr.CharacterAdded:Connect(attach)
    plr.CharacterRemoving:Connect(function(ch) lost(ch,false) end)
    if plr.Character then task.spawn(attach,plr.Character) end
    task.defer(function() all(nil) end)
end
local function mount(model,kind)
    local key=model.Name
    local lid=model:FindFirstChild("Lid")
    lids[key]=lid
    local prompt=lid:WaitForChild("OpenChest")
    prompt.Triggered:Connect(function(plr)
        local p=profiles[plr]
        if unavailable(p) or p.training or not reachable(plr,key) then return end
        p.stall=nil
        local t=clock()
        refresh(t)
        local ok,msg=Loot.open(p,shared,key,kind,t,random)
        if ok then
            observe(p,"Open")
            if p.trial and p.trial.Cargo then observe(p,"NextOpen") end
        end
        send(plr,msg,ok and "search" or "notice")
    end)
end
local function locker(base)
    local key=base.Name:sub(-1)
    local part=base:WaitForChild("Shelter"):WaitForChild("Store")
    homes[key]={part=part,spawn=base:WaitForChild("Landing"):WaitForChild("Spawn_"..key)}
    local prompt=part:WaitForChild("Locker")
    prompt.Triggered:Connect(function(plr)
        if unavailable(profiles[plr]) or profiles[plr].training or not near(plr,part,13) then return end
        if profiles[plr].unit~=key or not isHome(plr) then send(plr,"Căn cứ riêng của người khác.") return end
        profiles[plr].stall=nil
        Loot.close(profiles[plr])
        observe(profiles[plr],"Locker")
        send(plr,Circuit.deposit(profiles[plr]),"locker")
    end)
end
local function mountMarket(model)
    local unit=model.Name:sub(-1)
    stations[unit]={}
    for side,suffix in pairs({sell="Sell",upgrade="Upgrade"}) do
        local desk=model:WaitForChild("Counter"..suffix)
        stations[unit][side]=desk
        desk:WaitForChild("Trade"..suffix).Triggered:Connect(function(plr)
            local p=profiles[plr]
            if unavailable(p) or p.training or p.unit~=unit or not atCounter(plr,p,side) then return end
            Loot.close(p)
            p.stall=side
            send(plr,nil,"market")
        end)
    end
end
local function mountCircuit(model,unit,id)
    local part=model:WaitForChild(unit and "Belt" or "Console")
    part:WaitForChild(unit and "Train" or "ScanRelay").Triggered:Connect(function(plr)
        local p=profiles[plr]
        if unavailable(p) or not near(plr,part,8) then return end
        local root=alive(plr)
        if root.Parent~=p.character then return end
        if unit then
            if p.unit~=unit or occupied[unit]~=plr then return end
            send(plr,Circuit.toggle(p,plr,root,part))
        elseif not p.training and not p.stall and not p.search then
            local msg,owner,result=Circuit.use(p,plr,id,part)
            send(plr,msg)
            if owner then send(owner,result) end
        end
    end)
end
for _,model in ipairs(Map:GetDescendants()) do
    if model:IsA("Model") then
        local kind=model.Name:match("^(%a+)_%d%d$")
        local unit=model.Name:match("^Treadmill_([A-H])$")
        if model.Name:match("^Launch_[A-H]$") or model.Name:match("^Planet_[123]$") then voyages:mount(model)
        elseif unit or kind=="Relay" then mountCircuit(model,unit,tonumber(model.Name:sub(-2)))
        elseif kind and Loot.chances[kind] then mount(model,kind)
        elseif model.Name:match("^Base_[A-H]$") then locker(model)
        elseif model.Name:match("^Market_[A-H]$") then mountMarket(model) end
    end
end
Players.PlayerAdded:Connect(bindPlayer)
local closing=0
local function release(plr)
    local p=profiles[plr]
    if not p or p.exiting then return end
    closing=closing+1
    while p.redeeming do task.wait(.08) end
    observe(p,"Exit")
    p.exiting=true
    if p.onExit then p.onExit() end
    if occupied[p.unit]==plr then
        occupied[p.unit]=nil
        Map:SetAttribute("Gallery_"..p.unit,nil)
    end
    profiles[plr]=nil
    if not Career.save(p,true) then warn("LastCore: chưa lưu được hồ sơ khi rời đảo.") end
    closing=closing-1
end
Players.PlayerRemoving:Connect(release)
game:BindToClose(function()
    for plr in pairs(profiles) do task.spawn(release,plr) end
    local limit=os.clock()+25
    while (closing>0 or next(waiting)) and os.clock()<limit do task.wait(.1) end
end)
task.spawn(function()
    while true do
        task.wait(12)
        for plr,p in pairs(profiles) do
            if p.persist and not p.writing and os.time()-p.saved>=45 then
                task.spawn(function(p1,u)
                    if not Career.save(p1,false) and profiles[u]==p1 then
                        send(u,"Tạm mất kết nối với kho. Đang lưu lại.")
                        if os.time()-p1.saved>105 then u:Kick("Kết nối kho gián đoạn. Vui lòng vào lại.") end
                    end
                end,p,plr)
            end
        end
    end
end)
for _,plr in ipairs(Players:GetPlayers()) do task.spawn(bindPlayer,plr) end
net.OnServerEvent:Connect(function(plr,op,i,seq)
    local p=profiles[plr]
    if not p or type(op)~="string" then return end
    local t=os.clock()
    if op=="sync" then
        if not p.synced or t-p.synced>0.35 then p.synced=t send(plr) end
        return
    end
    if p.redeeming or p.exiting or p.aboard then return end
    if op=="close" then
        if p.stall then p.stall=nil send(plr)
        elseif p.search then Loot.close(p) send(plr) end
        return
    end
    if p.request and t-p.request<0.045 then return end
    p.request=t
    if not alive(plr) then send(plr,"Hãy đợi hồi sinh.") return end
    if p.training or p.dead then return end
    if op=="lunarStrike" then voyages:attack(plr,false) return end
    if p.world and op~="robot" and op~="move" and op~="sort" and op~="auto" and op~="lock" then return end
    if op=="act" then act(plr) return end
    if op=="sample" or op=="skip" or op=="hour" then observe(p,"Assisted") end
    if op=="sample" then
        if Run:IsStudio() and #Players:GetPlayers()==1 and not p.persist and not p.search then
            local index,msg=Loot.sample(p)
            send(plr,msg,index and "sample" or "notice",index)
        end
        return
    end
    if op=="skip" or op=="hour" then
        if Run:IsStudio() and #Players:GetPlayers()==1 then
            local _,_,upcoming=Loot.clock(clock())
            if op=="hour" then upcoming=(math.floor(clock()/3600)+1)*3600 end
            started=workspace:GetServerTimeNow()-upcoming-0.1
            refresh(clock())
        end
        return
    end
    if p.search and (not Loot.current(p,clock()) or not reachable(plr,p.search.key)) then
        Loot.close(p)
        send(plr,"Bạn đã rời rương.","end")
        return
    end
    if op=="acceptJob" or op=="finishJob" then
        local ok,msg=Contracts.request(p,op,i,seq,isHome(plr),Career)
        local tag=if op=="acceptJob" then "jobAccepted" else "jobDone"
        if ok then observe(p,tag) end
        send(plr,msg,ok and tag or "notice")
        return
    elseif op=="recall" then
        shuttle:step()
        if not isHome(plr) or seq~=p.seq or p.search or not shuttle:recall() then send(plr,"Chưa thể gọi tàu.","notice") end
        return
    elseif op=="robot" then
        local ok,msg=Robot.request(p,i,seq,isHome(plr),clock())
        send(plr,msg,ok and "robot" or "notice")
        return
    elseif op=="radar" and not p.world then
        send(plr,nil,"radar")
        return
    end
    local required=counters[op]
    if required and (p.stall~=required or not atCounter(plr,p,required)) then
        send(plr,"Hãy đến đúng quầy tại căn cứ của bạn.","notice")
        return
    end
    -- Only matching trade operations may borrow the commerce flag.
    -- A booth never authorizes vault transfers, deposits or deliveries.
    local before,wallet=#p.vault,p.cash
    local ok,msg,event,inspect=Loot.manage(p,op,i,required~=nil or isHome(plr),seq,clock())
    if ok and (op=="takeAll" or (op=="move" and i.src=="loot")) then observe(p,"Take") end
    if ok and #p.vault>before then observe(p,"Cargo") end
    if ok and wallet>p.cash then
        if op=="weapon" then observe(p,"FirstWeapon") end
        if op=="pack" then observe(p,"FirstPack") end
    end
    if p.bagBlocked then observe(p,"Blocked") end
    if event=="delivered" then
        shuttle:step()
        shuttle:charge()
        observe(p,"Charge")
    end
    send(plr,msg,ok and (op=="lock" and "locked" or "moved") or "notice",inspect)
    if event=="delivered" then all(plr,"Căn cứ "..p.unit.." đã giao pin lõi!")
    elseif event=="red" then all(plr,"Lõi Xích Nhật đã có chủ.")
    elseif event then all(plr,event=="Core" and "Có người vừa lấy pin lõi!" or nil) end
end)
task.spawn(function()
    while true do
        task.wait(0.08)
        shuttle:step()
        voyages:step()
        refresh(clock())
        for plr,p in pairs(profiles) do
            local root=alive(plr)
            if root and root.Position.Y>0 then p.last=root.Position end
            local b=p.search
            local expired=Circuit.expire(p)
            if expired then send(plr,expired) end
            if p.lastDay~=math.floor(os.time()/86400) then send(plr) end
            if p.training then
                local msg=Circuit.tick(p,plr,root)
                if msg then send(plr,msg) end
            elseif p.stall and not atCounter(plr,p,p.stall) then
                p.stall=nil
                send(plr,"Bạn đã rời quầy.","end")
            elseif b and (not Loot.current(p,clock()) or not reachable(plr,b.key)) then
                Loot.close(p)
                send(plr,"Lượt tìm đã kết thúc.","end")
            elseif b then
                local k,glass=Loot.progress(p,clock())
                if k~=p.lastFound or (k<b.total and p.glass~=glass) then send(plr) end
            elseif isHome(plr)~=p.home then send(plr)
            end
        end
    end
end)
