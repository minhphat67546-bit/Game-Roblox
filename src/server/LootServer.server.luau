-- Last Core | Quản lý lượt mở, kho tại căn cứ và đồ rơi. 8 căn cứ, mỗi người một căn cứ.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Map=workspace:WaitForChild("LastCore")
local Loot=require(script.Parent:WaitForChild("Loot"))
local Career=require(script.Parent:WaitForChild("Career"))
local Field=require(RS:WaitForChild("Field"))
local Encounter=require(script.Parent:WaitForChild("Encounter"))
local Contracts=require(script.Parent:WaitForChild("Contracts"))
local Shuttle=require(script.Parent:WaitForChild("Shuttle"))
local cfg=require(RS:WaitForChild("Gear"))
local Robot=require(script.Parent:WaitForChild("Robot"))
local shuttle
local function busy(p) return not p or p.dead or p.exiting or p.redeeming or p.aboard end
local disaster=nil
local net=RS:WaitForChild("LastCoreEvents")
local rng=Random.new()
local started=workspace:GetServerTimeNow()
local function clock() return workspace:GetServerTimeNow()-started end
local function random(a,b) return rng:NextInteger(a,b) end
local profiles,shared,homes={}, {}, {}
local occupied,waiting={},{}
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
-- Only successful server actions count. Buffer milestones while the client
-- reports its input mode. Analytics failures never block a game operation.
local variant="P3"
local function flush(plr,p)
    if not p.device or not p.queue then return end
    for _,event in ipairs(p.queue) do
        local ok=pcall(function()
            local keys=Enum.AnalyticsCustomFieldKeys
            game:GetService("AnalyticsService"):LogCustomEvent(plr,"LC_"..event,1,{
                [keys.CustomField01.Name]=p.device,
                [keys.CustomField02.Name]=variant,
                [keys.CustomField03.Name]=p.fresh and "New" or "Returning",
            })
        end)
        if not ok and not p.logError then
            p.logError=true
            warn("LastCore: không thể ghi mốc hành trình.")
        end
    end
    table.clear(p.queue)
end
-- Studio observation only. No user identifiers, DataStore writes or analytics.
local function observe(p,event)
    local trial=p.trial
    if not trial or trial[event] then return end
    local elapsed=os.clock()-trial.start
    trial[event]=elapsed
    local result="pending"
    if trial.Assisted then result="excluded"
    elseif trial.Open and trial.Cargo then
        result=trial.Open<=60 and trial.Cargo<=300 and "pass" or "late"
    elseif event=="Exit" then result="incomplete" end
    print(string.format("[LC18] %s %s %s %.3fs %s",p.unit,p.device or "Unknown",event,elapsed,result))
end
local function mark(plr,p,event)
    if p.trial then observe(p,event) return end
    if not p.marks or p.marks[event] then return end
    p.marks[event]=true
    table.insert(p.queue,event)
    flush(plr,p)
end
local lids={}
local slot=0
local function reachable(plr,key)
    local lid=lids[key]
    if not near(plr,lid,10) then return false end
    local v=lid.CFrame:PointToObjectSpace(alive(plr).Position)
    if key:sub(1,5)=="Outer" then
        local side=tonumber(key:sub(-2))%2==1 and -1 or 1
        return math.abs(v.X+16.5*side)<22.5 and v.Z> -5 and v.Z<9.7
    elseif key:sub(1,5)=="Inner" then
        return math.abs(v.X+5)<14 and v.Z> -4.9 and v.Z<7.3
    end
    return true
end
local function send(plr,msg,special,inspect,blockedThrough)
    local p=profiles[plr]
    if not p or plr.Parent~=Players then return end
    local s=Loot.view(p,shared,clock())
    s.reset=s.reset+started
    s.coreNext=s.coreNext+started
    s.home=isHome(plr)
    if s.home and p.marks and p.marks.Take then mark(plr,p,"Return") end
    if s.home and p.trial and p.trial.Take and (#p.bag>0 or #p.safe>0) then observe(p,"Cargo") end
    s.protectedUntil=p.protectedUntil
    if disaster and disaster.slot==Loot.clock(clock()) then
        s.disaster=disaster.kind
    end
    s.jobs=Contracts.view(p,math.floor(os.time()/86400),lids,slot)
    p.lastDay=s.jobs.day
    s.evac=shuttle:view(p)
    s.flights=p.flights
    local level=cfg.collectorLevel(s.discovered)
    if level~=p.display then
        p.display=level
        Map:SetAttribute("Gallery_"..p.unit,level)
    end
    s.bot=Robot.view(p,level)
    if s.bot.personal and s.bot.ready and s.found and s.found>0 then mark(plr,p,"RescueOffer") end
    if special=="radar" then
        local root=alive(plr)
        s.radar=root and Robot.radar(p,lids,shared,Loot.clock(clock()),root.Position)
        if not s.radar then special,msg="notice","Chưa có rương ngoài mới cho radar." end
    end
    s.unit=p.unit
    s.counter=homes[p.unit].part.Position
    s.persist=p.persist==true
    p.glass=s.scan and s.scan.glass
    s.test=Run:IsStudio() and #Players:GetPlayers()==1
    s.msg=msg
    s.event=special
    s.inspect=inspect
    if blockedThrough and s.found then s.blockedThrough=math.min(blockedThrough,s.found) end
    plr:SetAttribute("LastCoreHeld",Loot.heldId(p))
    plr:SetAttribute("LastCoreWeapon",p.weapon)
    p.lastFound=s.found
    p.home=s.home
    net:FireClient(plr,s)
end
local function all(except,msg)
    for plr in pairs(profiles) do if plr~=except then send(plr,msg) end end
end
shuttle=Shuttle(profiles,homes,alive,near,all,mark)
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
        prompt.ActionText=pending() and "Đang lưu đồ rơi…" or event and "Nhận tiếp tế" or "Nhặt đồ rơi"
        local contents=#drop.items==1 and drop.items[1].name or #drop.items.." món"
        prompt.ObjectText=(drop.core and "Pin lõi + " or "")..contents.."  •  "..math.max(0,math.ceil(remaining())).."s"
    end
    update()
    prompt.Triggered:Connect(function(plr)
        local p=profiles[plr]
        if busy(p) or not bag.Parent or remaining()<=0 or not near(plr,bag,12) then return end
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
    p.uid=plr.UserId
    p.joined=os.clock()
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
    Loot.restoreJournal(p)
    Robot.init(p)
    refresh(clock())
    profiles[plr]=p
    if p.persist then
        p.marks,p.queue={},{}
        mark(plr,p,"Join")
        if p.d1 then mark(plr,p,"D1") end
        if p.d7 then mark(plr,p,"D7") end
    end
    local function lost(ch,leaving)
        if p.character~=ch or p.dead then return end
        p.dead=true
        shuttle:leave(p)
        while p.redeeming do task.wait(.08) end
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
        while p.redeeming do task.wait(.08) end
        if p.character==ch or p.exiting or plr.Character~=ch then return end
        p.character=ch
        p.dead=false
        p.last=nil
        local hum=ch:WaitForChild("Humanoid",15)
        if hum and profiles[plr]==p and p.character==ch then
            local root=ch:WaitForChild("HumanoidRootPart",10)
            if not root or profiles[plr]~=p or p.character~=ch then return end
            ch:PivotTo(spawn.CFrame+Vector3.new(0,4,0))
            if Run:IsStudio() and not p.trial then
                p.trial={start=os.clock()}
                observe(p,"Spawn")
            end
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
        if busy(p) or not reachable(plr,key) then return end
        local t=clock()
        refresh(t)
        local ok,msg=Loot.open(p,shared,key,kind,t,random)
        if ok then
            mark(plr,p,"Open")
            if p.deposited and kind=="Outer" then mark(plr,p,"SecondTrip") end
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
        if busy(profiles[plr]) or not near(plr,part,13) then return end
        if profiles[plr].unit~=key or not isHome(plr) then send(plr,"Căn cứ riêng của người khác.") return end
        Loot.close(profiles[plr])
        send(plr,nil,"locker")
    end)
end
for _,model in ipairs(Map:GetDescendants()) do
    if model:IsA("Model") then
        local kind=model.Name:match("^(%a+)_%d%d$")
        if kind and Loot.chances[kind] then mount(model,kind)
        elseif model.Name:match("^Base_[A-H]$") then locker(model) end
    end
end
Players.PlayerAdded:Connect(bindPlayer)
local closing=0
local function release(plr)
    local p=profiles[plr]
    if not p or p.exiting then return end
    closing=closing+1
    p.exiting=true
    while p.redeeming do task.wait(.08) end
    observe(p,"Exit")
    p.device=p.device or "Unknown"
    if os.clock()-p.joined>=300 then mark(plr,p,"FiveMinutes") end
    flush(plr,p)
    if p.onExit then p.onExit() end
    if occupied[p.unit]==plr then occupied[p.unit]=nil end
    profiles[plr]=nil
    Map:SetAttribute("Gallery_"..p.unit,nil)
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
    if op=="sync" and (i=="Touch" or i=="Keyboard" or i=="Other") then
        local joining=p or waiting[plr]
        if joining and not joining.device then
            joining.device=i
            flush(plr,joining)
        end
    end
    if not p or type(op)~="string" then return end
    local t=os.clock()
    if op=="sync" then
        if not p.synced or t-p.synced>0.35 then p.synced=t send(plr) end
        return
    end
    if busy(p) then return end
    if op=="close" then
        if p.search then Loot.close(p) send(plr) end
        return
    end
    if p.request and t-p.request<0.045 then return end
    p.request=t
    if not alive(plr) then send(plr,"Hãy đợi hồi sinh.") return end
    if op=="act" then act(plr) return end
    if op=="sample" then
        if Run:IsStudio() and #Players:GetPlayers()==1 and not p.persist and not p.search then
            observe(p,"Assisted")
            local index,msg=Loot.sample(p)
            send(plr,msg,index and "sample" or "notice",index)
        end
        return
    end
    if op=="skip" or op=="hour" then
        if Run:IsStudio() and #Players:GetPlayers()==1 then
            observe(p,"Assisted")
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
    if op=="radar" then
        if p.seq==seq then send(plr,nil,"radar") end
        return
    end
    if op=="robot" then
        local ok,msg,event=Robot.request(p,i,seq,isHome(plr),clock())
        if ok and event then
            mark(plr,p,event)
            if (event=="Rescue" or event=="Repair") and p.persist and not p.writing then
                task.spawn(Career.save,p,false)
            end
        end
        if not p.exiting and not p.dead then send(plr,msg,ok and "robot" or "notice") end
        return
    end
    if op=="acceptJob" or op=="finishJob" then
        local ok,msg=Contracts.request(p,op,i,seq,isHome(plr),Career)
        local event=if op=="acceptJob" then "jobAccepted" else "jobDone"
        if ok then mark(plr,p,if op=="acceptJob" then "JobAccepted" else "JobDone") end
        if not p.exiting and not p.dead then send(plr,msg,ok and event or "notice") end
        return
    end
    if op=="recall" then
        shuttle:step()
        if not isHome(plr) or p.search or seq~=p.seq or not shuttle:recall() then
            send(plr,"Chưa thể gọi tàu tại đây.","notice")
        end
        return
    end
    local before=#p.vault
    local ok,msg,event,inspect,blocked
    if op=="assist" then
        ok,msg,event,inspect,blocked=Robot.assist(p,i,seq,clock())
        if ok then mark(plr,p,"RobotPickup") end
    else
        ok,msg,event,inspect,blocked=Loot.manage(p,op,i,isHome(plr),seq,clock())
    end
    if ok and (op=="assist" or op=="takeAll" or (op=="move" and i.src=="loot")) then mark(plr,p,"Take") end
    if ok and #p.vault>before and not p.deposited then
        p.deposited=true
        mark(plr,p,"FirstDeposit")
    end
    if p.trial then
        if ok and p.cells>=2 then observe(p,"TwoCells") end
        if ok and #p.vault>before then observe(p,"Deposit") end
        if ok and op=="move" and i.protect then observe(p,"ProtectTake") end
        if blocked and (op=="takeAll" or (op=="move" and i.src=="loot")) then
            local used=0
            for _,item in p.bag do used+=item.w*item.h end
            observe(p,if used==6*Loot.rows(p,"bag") then "BagFull" else "NoFit")
        end
    end
    if blocked then p.bagBlocked=true
    elseif ok and (op=="move" or op=="assist" or op=="takeAll" or op=="all" or op=="discard" or op=="pack" or op=="sell" or op=="sort") then
        p.bagBlocked=nil
    end
    if event=="delivered" then
        shuttle:step()
        shuttle:charge()
        mark(plr,p,"Charge")
    end
    send(plr,msg,ok and (op=="lock" and "locked" or "moved") or "notice",inspect,
        if blocked and op=="takeAll" then i.found else nil)
    if event=="delivered" then all(plr,"Căn cứ "..p.unit.." đã giao pin lõi!")
    elseif event=="red" then all(plr,"Lõi Xích Nhật đã có chủ.")
    elseif event then all(plr,event=="Core" and "Có người vừa lấy pin lõi!" or nil) end
end)
task.spawn(function()
    while true do
        task.wait(0.08)
        shuttle:step()
        local day=math.floor(os.time()/86400)
        refresh(clock())
        for plr,p in pairs(profiles) do
            if p.marks then
                local elapsed=os.clock()-p.joined
                if not p.device and elapsed>=10 then
                    p.device="Unknown"
                    flush(plr,p)
                end
                if elapsed>=300 then mark(plr,p,"FiveMinutes") end
            end
            local root=alive(plr)
            if root and root.Position.Y>0 then p.last=root.Position end
            local b=p.search
            if not p.botAwake and os.time()>=p.bot.readyAt then send(plr) end
            if b and (not Loot.current(p,clock()) or not reachable(plr,b.key)) then
                Loot.close(p)
                send(plr,"Lượt tìm đã kết thúc.","end")
            elseif b then
                local k,glass=Loot.progress(p,clock())
                if k~=p.lastFound or (k<b.total and p.glass~=glass) then send(plr) end
            elseif p.lastDay~=day or isHome(plr)~=p.home then send(plr)
            end
        end
    end
end)
