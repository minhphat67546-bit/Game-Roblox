-- Last Core | Quản lý lượt mở, kho tại căn cứ và đồ rơi. 12 căn cứ, mỗi người một căn cứ.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Map=workspace:WaitForChild("LastCore")
local Loot=require(script.Parent:WaitForChild("Loot"))
local Career=require(script.Parent:WaitForChild("Career"))
local Gear=require(RS:WaitForChild("Gear"))
local Field=require(RS:WaitForChild("Field"))
local Encounter=require(script.Parent:WaitForChild("Encounter"))
local BaseAppearance=require(script.Parent:WaitForChild("BaseAppearance"))
local Training=require(script.Parent:WaitForChild("Training"))
local disaster=nil
local net=RS:WaitForChild("LastCoreEvents")
local rng=Random.new()
local started=workspace:GetServerTimeNow()
local function clock() return workspace:GetServerTimeNow()-started end
local function random(a,b) return rng:NextInteger(a,b) end
local cityDark=false
local profiles,shared,homes={}, {}, {}
local occupied,waiting={},{}
local function reserve(plr)
    -- Tách các người chơi đầu tiên ra các phía của đảo.
    for _,n in ipairs({1,5,3,7,2,6,4,8,9,11,10,12}) do
        local unit=string.char(64+n)
        if homes[unit] and not occupied[unit] then occupied[unit]=plr return unit end
    end
end
local packs=Instance.new("Folder")
packs.Name="LastCoreDrops"
packs.Parent=workspace
local function alive(plr)
    local p=profiles[plr]
    local ch=plr.Character
    -- CharacterRemoving can precede destruction of the still-healthy root.
    -- Prompts/remotes must not acquire or deposit anything after loss/exit.
    if not p or p.dead or p.exiting or not ch or ch~=p.character then return end
    local hum=ch:FindFirstChildOfClass("Humanoid")
    local root=ch:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health>0 and root and root:IsDescendantOf(workspace) then
        -- Record at interaction time too: the root may disappear before the
        -- next heartbeat (e.g. disconnect immediately after acquiring a pin).
        if root.Position.Y>0 then p.last=root.Position end
        return root
    end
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
local lids,dropExpiry={},{}
local dropSeq=0
local function reachable(plr,key)
    local lid=lids[key]
    if dropExpiry[key] and dropExpiry[key]()<=0 then return false end
    if not near(plr,lid,key:sub(1,5)=="Drop_" and 12 or 10) then return false end
    local v=lid.CFrame:PointToObjectSpace(alive(plr).Position)
    if key:sub(1,5)=="Outer" then
        local index=tonumber(key:sub(-2))
        if index>16 then return Gear.atWorkshop(index,alive(plr).Position,v) end
        local side=index%2==1 and -1 or 1
        return math.abs(v.X+16.5*side)<22.5 and v.Z> -5 and v.Z<9.7
    elseif key:sub(1,5)=="Inner" then
        return math.abs(v.X+5)<14 and v.Z> -4.9 and v.Z<7.3
    end
    return true
end
-- Session-only receipt. Never replay transactions or read earnings from the client.
-- Later sales amend the same return until the next confirmed field interaction.
local tripSerial=0
local function trip(p,depart)
    if not p.trip or (depart and p.trip.revision>0) then
        tripSerial+=1
        p.trip={id=tripSerial,revision=0,stored={},sold={},lost={},pins=0,
            sales=0,bonus=0,contractCoins=0,contracts=0}
        p.tripStored={}
        p.tripSummary=nil
    end
    return p.trip
end
local function detail(it)
    return {name=it.name,icon=it.icon,cond=it.cond,value=it.value}
end
local function receipt(p,r,outcome)
    r.revision+=1
    r.remaining=#p.bag
    r.earned=r.sales+r.bonus+r.contractCoins
    r.streak=p.streak or 0
    local any=#r.stored>0 or #r.sold>0 or r.pins>0
    r.status=if outcome then outcome elseif r.remaining>0 then (if any then "partial" else "full")
        elseif any then "success" else "empty"
    p.tripSummary=r
end
local function advanceContract(plr,p,kind,amount)
    local cmsg,reward=Loot.contractProgress(p,kind,amount,random)
    if cmsg then
        local r=trip(p,kind~="sell")
        r.contractCoins+=reward
        r.contracts+=1
        net:FireClient(plr,{effect="reward",msg=cmsg})
        return cmsg
    end
end
-- One public wave per scheduled slot. Never serialize drop contents or scan state.
local wave
-- Sync and transfer callbacks can precede the next cleanup tick.
-- Flag a broadcast for the remaining viewers without recursing into send.
local function expireSites()
    if wave and wave.phase=="active" then
        for i=#wave.keys,1,-1 do
            local remaining=dropExpiry[wave.keys[i]]
            if not remaining or remaining()<=0 then
                table.remove(wave.keys,i)
                table.remove(wave.areas,i)
                wave.dirty=true
            end
        end
        if #wave.keys==0 then
            wave.phase="expired"
            wave.areas=nil
            wave.endsAt=math.min(wave.endsAt,workspace:GetServerTimeNow())
        end
    end
end
local function publicSupply(p)
    if not wave then return end
    expireSites()
    local phase=wave.phase
    local notify=p.supplyId~=wave.id or p.supplyPhase~=phase
    if phase=="expired" and p.supplyId~=wave.id then return end
    p.supplyId,p.supplyPhase=wave.id,phase
    return {id=wave.id,phase=phase,startsAt=wave.startsAt,endsAt=wave.endsAt,
        areas=wave.areas,notify=notify}
end

local function supplyAvailable(p)
    if p.contract and p.contract.selected and p.contract.kind=="supply" then
        for _,remaining in pairs(dropExpiry) do
            if remaining(p.uid)>0 then return true end
        end
    end
    return false
end
-- Read-only offer details. Loot.manage still validates the live price and seq.
local function upgrades(p)
    local function capacity(level,key,fees,width)
        local cost=fees[level]
        local slots=6*Loot.rows(p,key)
        return {level=level,slots=slots,nextSlots=cost and slots+width,cost=cost,
            missing=cost and math.max(0,cost-p.cash),maxed=cost==nil}
    end
    local weapons={}
    for id,spec in ipairs(Gear.weapons) do
        local owned=p.owned[tostring(id)]==true
        local cost=owned and 0 or spec[2]
        weapons[id]={name=spec[1],owned=owned,cost=cost,missing=math.max(0,cost-p.cash),
            maxDur=spec[4],keepCount=spec[7]}
    end
    local level,speed,stamina,target=Field.fitness(p.fitness)
    local training={level=level,speed=speed,stamina=stamina,nextXP=target,maxed=target==nil}
    if target then
        training.missingXP=target-p.fitness
        local _,nextSpeed,nextStamina=Field.fitness(target)
        training.nextSpeed,training.nextStamina=nextSpeed,nextStamina
    end
    return {pack=capacity(p.packLv,"bag",Gear.packFee,6),
        base=capacity(p.baseLv,"vault",Gear.baseFee,30),weapons=weapons,training=training}
end

local function send(plr,msg,special,inspect)
    local p=profiles[plr]
    if not p or plr.Parent~=Players then return end
    Loot.contractEnsure(p,random)
    local s=Loot.view(p,shared,clock(),workspace:GetServerTimeNow())
    s.reset=s.reset+started
    s.coreNext=s.coreNext+started
    for _,state in pairs(s.chests) do
        if state.resetAt then state.resetAt+=started end
    end
    s.home=isHome(plr)
    s.tripSummary=p.tripSummary
    s.supplyEvent=publicSupply(p)
    s.supplyAvailable=supplyAvailable(p)
    p.supplyAvailable=s.supplyAvailable
    s.stall=p.stall
    s.protectedUntil=p.protectedUntil
    if disaster and disaster.slot==Loot.clock(clock()) then
        s.disaster=disaster.kind
    end
    s.unit=p.unit
    s.fitness=Training.view(p)
    s.upgrades=upgrades(p)
    local _,speed=Field.fitness(p.fitness)
    plr:SetAttribute("SprintSpeed",speed)
    local tier=Gear.collectorLevel(s.discovered)
    if tier~=p.galleryTier and occupied[p.unit]==plr and not p.exiting then
        p.galleryTier=tier
        Map:SetAttribute("Gallery_"..p.unit,tier)
    end
    s.persist=p.persist==true
    p.glass=s.scan and s.scan.glass
    s.test=Run:IsStudio() and #Players:GetPlayers()==1
    s.msg=msg
    s.event=special
    s.inspect=inspect
    plr:SetAttribute("LastCoreHeld",Loot.heldId(p))
    plr:SetAttribute("LastCoreWeapon",Loot.activeWeapon(p))
    p.lastFound=s.found
    p.home=s.home
    net:FireClient(plr,s)
end
local function all(except,msg)
    for plr in pairs(profiles) do if plr~=except then send(plr,msg) end end
end
local alertSeq=0
local announcedRare=setmetatable({}, {__mode="k"})
local function robbery(reason,actor,position,items,target)
    local best
    for _,it in ipairs(items) do
        if reason~="rare" or ((it.grade or 1)>=5 and not announcedRare[it]) then
            if not best or (it.grade or 1)>(best.grade or 1) then best=it end
        end
    end
    if not best then return end
    if reason=="rare" or reason=="stolen" then
        for _,it in ipairs(items) do
            if (it.grade or 1)>=5 then announcedRare[it]=true end
        end
    end
    local area=Gear.areas[Gear.coreArea]
    if not Field.inCore(position) then
        local nearest=math.huge
        for key,lid in pairs(lids) do
            local index=tonumber(key:match("^Outer_(%d+)$"))
            if index then
                local distance=(lid.Position-position).Magnitude
                if distance<nearest then nearest=distance area=Gear.areas[math.ceil(index/2)] end
            end
        end
    end
    local actorName=actor.DisplayName or actor.Name or ("Player "..tostring(actor.UserId))
    local verb=reason=="jostle" and "Va chạm làm rơi" or reason=="loss" and "Đánh rơi" or reason=="stolen" and "Cướp được" or "Nhặt đồ hiếm"
    local msg=verb.." tại "..area.." • "..actorName.." • "..best.name
    alertSeq+=1
    net:FireAllClients({effect="robbery",kind=reason,id=alertSeq,area=area,item=best.name,
        grade=best.grade,position=position,actor=actor.UserId,actorName=actorName,
        target=target,at=workspace:GetServerTimeNow(),duration=5,msg=msg})
end
local function makeDrop(drop,position,owner)
    if owner then
        local r=trip(owner,true)
        for _,it in ipairs(drop.items) do table.insert(r.lost,detail(it)) end
        if drop.core then r.lostPin=true end
        if owner.dead then receipt(owner,r,"loss") end
    end
    local event=drop.kind and Field.events[drop.kind]
    local orbital=drop.orbital==true
    local color=if event then Color3.fromHex(event.color) elseif orbital then Color3.fromRGB(94,240,224) else Color3.fromRGB(255,175,76)
    local bag=Instance.new("Part")
    bag.Name="LostPack"
    bag.Size=Vector3.new(3.6,2.5,2.6)
    bag.Anchored=true
    bag.CanCollide=false
    bag.CanTouch=false
    bag.CanQuery=false
    bag.Material=Enum.Material.Metal
    bag.Color=if orbital then Color3.fromRGB(48,68,94) else Color3.fromRGB(78,55,64)
    bag.Position=Vector3.new(position.X,math.max(2,position.Y-1.45),position.Z)
    if event then
        bag:SetAttribute("District",drop.area)
        bag:SetAttribute("Weather",drop.kind)
    elseif orbital then
        bag:SetAttribute("District",drop.area)
        bag:SetAttribute("Orbital",true)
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
    if event or orbital then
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
    prompt.HoldDuration=if (orbital or event) then 0.15 else 0.35
    prompt.MaxActivationDistance=11
    prompt.RequiresLineOfSight=not (orbital or event)
    prompt.ActionText=if event then "Mở hòm tiếp tế" elseif orbital then "Mở kiện quỹ đạo" else "Nhặt đồ rơi"
    prompt.Parent=bag
    dropSeq+=1
    local dropKey="Drop_"..dropSeq
    -- Vòng đời đồ rơi dùng đồng hồ thực, độc lập với nút tua thử rương.
    local deadline=os.clock()+Loot.lifetime
    local function remaining(uid)
        if #drop.items==0 and (event or orbital) then return 0 end
        if uid and drop.contracted and drop.contracted[uid] then return 0 end
        if event then return (drop.slot+1)*Loot.period-clock() end
        return deadline-os.clock()
    end
    if orbital or event then
        lids[dropKey]=bag
        dropExpiry[dropKey]=remaining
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
        local contents=not (event or orbital) and #drop.items==1 and drop.items[1].name or #drop.items.." món"
        prompt.ObjectText=(drop.core and "Pin lõi + " or "")..contents.."  •  "..math.max(0,math.ceil(remaining())).."s"
    end
    update()
    prompt.Triggered:Connect(function(plr)
        local p=profiles[plr]
        if not p or p.training or p.dead or p.exiting or not bag.Parent or remaining()<=0 or not near(plr,bag,12) then return end
        if pending() then
            send(plr,"Đang lưu đồ rơi. Hãy thử nhặt lại sau ít giây.")
            return
        end
        if orbital or event then
            p.stall=nil
            local ok,msg=Loot.openDrop(p,drop,dropKey,clock())
            if ok then
                trip(p,true)
                drop.contracted=drop.contracted or {}
                if not drop.contracted[p.uid] then
                    drop.contracted[p.uid]=true
                    advanceContract(plr,p,"supply",1)
                end
            end
            send(plr,msg,ok and "search" or "notice")
            return
        end
        local before=#p.bag
        local ok,msg=Loot.pickup(p,drop)
        if ok then
            trip(p,true)
            local acquired={}
            for index=before+1,#p.bag do table.insert(acquired,p.bag[index]) end
            robbery(owner and owner.uid~=plr.UserId and "stolen" or "rare",plr,bag.Position,acquired,owner and owner.uid)
        end
        if ok and #drop.items==0 and not drop.core then bag:Destroy() else update() end
        send(plr,msg)
    end)
    bag.Destroying:Connect(function()
        if drop.box then drop.box.retired=true end
        lids[dropKey]=nil
        dropExpiry[dropKey]=nil
    end)
    bag.Parent=packs
    task.spawn(function()
        while bag.Parent and remaining()>0 and (#drop.items>0 or drop.core) do update() task.wait(1) end
        if bag.Parent then bag:Destroy() end
    end)
    return dropKey
end
-- Prompts and joins can arrive at a slot boundary before the next timer tick.
local slot=0
local warned=-1
local function trackSupply(site)
    local key=makeDrop(site.drop,Vector3.new(site.x,3,site.z))
    table.insert(wave.keys,key)
    table.insert(wave.areas,site.drop.area)
    wave.endsAt=workspace:GetServerTimeNow()+dropExpiry[key]()
end
local function pruneSupply()
    expireSites()
    if wave and wave.dirty then
        wave.dirty=nil
        all(nil)
    end
end
local function warnSupply(t,current)
    -- #30 lead time, anchored before the existing landing. No advance RNG draw.
    local upcoming=current+1
    local landing=upcoming*Loot.period
    if upcoming%2==0 and landing-t<=35 and (not wave or wave.id~=upcoming) then
        wave={id=upcoming,phase="upcoming",startsAt=started+landing}
        all(nil)
    end
end
local function refresh(t)
    local current,on,_,nextCore=Loot.clock(t)
    pruneSupply()
    if current~=slot then
        slot=current
        disaster=Loot.disaster(current,random)
        if current>0 and current%2==0 then
            wave={id=current,phase="active",startsAt=started+current*Loot.period,keys={},areas={}}
        end
        if disaster then
            for _,site in ipairs(disaster.sites) do
                trackSupply(site)
            end
        elseif current>0 and current%2==0 then
            local pod=Loot.supplyDrop(current,random)
            trackSupply(pod)
            all(nil,"Kiện hàng quỹ đạo (100% nguyên bản) đang rơi tại "..pod.drop.area.."!")
        end
        local district=Loot.redDrop(shared,current,random)
        all(nil,on and ("Lõi mở 5 phút! Đồ đỏ xuất hiện tại "..district..".") or "Đợt rương mới đã xuất hiện.")
    elseif nextCore-t<=60 and warned~=nextCore then
        warned=nextCore
        all(nil,"Còn 1 phút tới đợt mở lõi.")
    end
    warnSupply(t,current)
end
local act=Encounter(profiles,alive,net,send,makeDrop,robbery)
local function bindPlayer(plr)
    if profiles[plr] or waiting[plr] then return end
    local p=Loot.new()
    p.uid=plr.UserId
    p.unit=reserve(plr)
    if not p.unit then plr:Kick("12 căn cứ đã có chủ. Hãy vào máy chủ khác.") return end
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
    homes[p.unit].dress(p.baseLv)
    Training.restore(p)
    Loot.ensureWeapons(p)
    Loot.restoreJournal(p)
    refresh(clock())
    profiles[plr]=p
    local function lost(ch,leaving)
        if p.character~=ch or p.dead then return end
        local root=ch:FindFirstChild("HumanoidRootPart")
        -- Credit the last whole second before the disconnect save, even
        -- if the next training update has not run yet.
        if leaving and p.training and root then
            Training.tick(p,plr,root,true)
        else
            Training.cancel(p,plr)
        end
        p.dead=true
        p.stall=nil
        local v=root and root.Position or p.last
        if not v or v.Y< -5 then v=p.last or spawn.Position end
        local inside=Field.inCore(v)
        local previous=p.seq
        local drop=Loot.loss(p,inside)
        -- A death with no dropped items still invalidates requests from the
        -- previous life. Do not let an in-flight deposit reach the new life.
        if p.seq==previous then p.seq+=1 end
        if drop then
            makeDrop(drop,v,p)
            if not leaving then robbery("loss",plr,v,drop.items) end
            if not leaving then send(plr,"Rơi "..#drop.items.." món"..(drop.core and " và pin lõi" or "")..". Có 120 giây để nhặt lại.","death") end
        elseif not leaving then
            if p.trip and p.trip.revision==0 then receipt(p,p.trip,"empty") end
            send(plr,"Đồ trong túi và kho vẫn an toàn.","death")
        end
    end
    local function attach(ch)
        if p.character==ch then return end
        Training.cancel(p,plr)
        p.character=ch
        p.dead=false
        p.last=nil
        local hum=ch:WaitForChild("Humanoid",15)
        if hum and profiles[plr]==p and p.character==ch and not p.dead and not p.exiting then
            local root=ch:WaitForChild("HumanoidRootPart",10)
            if not root or profiles[plr]~=p or p.character~=ch or p.dead or p.exiting then return end
            ch:PivotTo(spawn.CFrame+Vector3.new(0,4,0))
            p.last=root.Position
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
        if not p or p.dead or p.training or not reachable(plr,key) then return end
        p.stall=nil
        local t=clock()
        refresh(t)
        local previous=shared[key]
        local ok,msg=Loot.open(p,shared,key,kind,t,random,cityDark)
        if shared[key]~=previous then all(plr) end
        if ok then
            trip(p,true)
            local cSlot=Loot.clock(t)
            p.openedContract=p.openedContract or {}
            if p.openedContract[key]~=cSlot then
                p.openedContract[key]=cSlot
                if kind=="Outer" or not (p.contract and p.contract.selected) then
                    advanceContract(plr,p,"open",1)
                end
            end
        end
        send(plr,msg,ok and "search" or "notice")
    end)
end
local function locker(base)
    local key=base.Name:sub(-1)
    local part=base:WaitForChild("Shelter"):WaitForChild("Store")
    homes[key]={part=part,dress=BaseAppearance.new(base),spawn=base:WaitForChild("Landing"):WaitForChild("Spawn_"..key)}
    local prompt=part:WaitForChild("Locker")
    prompt.Triggered:Connect(function(plr)
        if not profiles[plr] or profiles[plr].training or profiles[plr].dead or not near(plr,part,13) then return end
        if profiles[plr].unit~=key or not isHome(plr) then send(plr,"Căn cứ riêng của người khác.") return end
        profiles[plr].stall=nil
        Loot.close(profiles[plr])
        send(plr,nil,"locker")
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
            if not p or p.training or p.unit~=unit or not atCounter(plr,p,side) then return end
            Loot.close(p)
            p.stall=side
            send(plr,nil,"market")
        end)
    end
end
local function mountTraining(model,unit)
    local belt=model:WaitForChild("Belt")
    belt:WaitForChild("Train").Triggered:Connect(function(plr)
        local p=profiles[plr]
        if not p or p.dead or p.exiting or p.unit~=unit or occupied[unit]~=plr then return end
        if not near(plr,belt,8) then return end
        local root=alive(plr)
        if root.Parent~=p.character then return end
        send(plr,Training.toggle(p,plr,root,belt))
    end)
end
for _,model in ipairs(Map:GetDescendants()) do
    if model:IsA("Model") then
        local kind=model.Name:match("^(%a+)_%d%d$")
        local gym=model.Name:match("^Treadmill_([A-L])$")
        if gym then mountTraining(model,gym)
        elseif kind and Loot.chances[kind] then mount(model,kind)
        elseif model.Name:match("^Base_[A-L]$") then locker(model)
        elseif model.Name:match("^Market_[A-L]$") then mountMarket(model) end
    end
end
Players.PlayerAdded:Connect(bindPlayer)
local closing=0
local function release(plr)
    local p=profiles[plr]
    if not p or p.exiting then return end
    closing=closing+1
    p.exiting=true
    if p.onExit then p.onExit() end
    if occupied[p.unit]==plr then
        homes[p.unit].dress(1)
        Map:SetAttribute("Gallery_"..p.unit,nil)
        occupied[p.unit]=nil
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
    if not p or p.exiting or type(op)~="string" then return end
    local t=os.clock()
    if op=="sync" then
        if not p.synced or t-p.synced>0.35 then p.synced=t send(plr) end
        return
    end
    if op=="close" then
        if p.stall then p.stall=nil send(plr)
        elseif p.search then Loot.close(p) send(plr) end
        return
    end
    if p.request and t-p.request<0.045 then return end
    p.request=t
    if not alive(plr) then send(plr,"Hãy đợi hồi sinh.") return end
    if p.training then return end
    if op=="chooseContract" then
        if p.nextChoice and t<p.nextChoice then return end
        p.nextChoice=t+.35
        local ok,msg=Loot.chooseContract(p,i,seq)
        send(plr,msg,ok and "contract" or "notice")
        return
    end
    if op=="act" then act(plr) return end
    if op=="sample" then
        if Run:IsStudio() and #Players:GetPlayers()==1 and not p.persist and not p.search then
            local index,msg=Loot.sample(p)
            send(plr,msg,index and "sample" or "notice",index)
        end
        return
    end
    if op=="drop" then
        if Run:IsStudio() and #Players:GetPlayers()==1 then
            local pod=Loot.supplyDrop(slot,random)
            local root=alive(plr)
            local pos=if root then root.Position+root.CFrame.LookVector*14 else Vector3.new(pod.x,3,pod.z)
            makeDrop(pod.drop,Vector3.new(pos.X,3.5,pos.Z))
            send(plr,"Kiện hàng quỹ đạo (100% nguyên bản) đang rơi trước mặt bạn!")
        end
        return
    end
    if op=="use" and type(i)=="table" then
        local ch=plr.Character
        local hum=ch and ch:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 then return end
        local nowT=workspace:GetServerTimeNow()
        if (p.nextUse or 0)>nowT then send(plr,"Đang hồi vật phẩm tiêu hao.","notice") return end
        local slotName=Gear.consumableSlots[i.slot]
        local row=(i.src=="bag" or i.src=="safe") and p[i.src][i.i]
        local name=slotName or (row and row.name)
        if name=="Túi cứu thương" and hum.Health>=hum.MaxHealth then
            send(plr,"Máu đã đầy.","notice")
            return
        end
        local ok,msg,_,info=Loot.manage(p,"use",i,isHome(plr),seq,nowT)
        if not ok or not info then send(plr,msg,"notice") return end
        p.nextUse=nowT+info.cooldown
        if info.kind=="heal" then
            hum.Health=math.min(hum.MaxHealth,hum.Health+info.amount)
        elseif info.kind=="shield" then
            p.shield=info.amount
            p.shieldUntil=nowT+info.duration
        end
        advanceContract(plr,p,"use",1)
        send(plr,msg,"moved")
        net:FireClient(plr,{effect="boost",kind=info.kind,duration=info.duration or 0,msg=msg})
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
    local required=counters[op]
    if required and (p.stall~=required or not atCounter(plr,p,required)) then
        send(plr,"Hãy đến đúng quầy tại căn cứ của bạn.","notice")
        return
    end
    -- Only matching trade operations may borrow the commerce flag.
    -- A booth never authorizes vault transfers, deposits or deliveries.
    local cashBefore=p.cash or 0
    local vaultBefore,pinsBefore=#p.vault,p.delivered
    local sale=op=="sell" or op=="sellAll"
    local previous
    if sale and type(i)=="table" and (i.src=="vault" or i.src=="safe" or i.src=="bag") then
        previous=table.clone(p[i.src])
    end
    local lootItem=(op=="move" and type(i)=="table" and type(i.i)=="number" and i.src=="loot" and p.search and p.search.items) and p.search.items[i.i] or nil
    local ok,msg,event,inspect,taken=Loot.manage(p,op,i,required~=nil or isHome(plr),seq,clock())
    if ok then
        if lootItem then taken={lootItem} end
        if op=="base" and occupied[p.unit]==plr then homes[p.unit].dress(p.baseLv) end
        if sale then
            local r=trip(p)
            local proceeds=p.cash-cashBefore
            r.sales+=proceeds
            local kept={}
            for _,it in ipairs(p[i.src]) do kept[it]=true end
            for _,it in ipairs(previous) do
                if not kept[it] then table.insert(r.sold,detail(it)) end
            end
            if proceeds>0 then advanceContract(plr,p,"sell",proceeds) end
            receipt(p,r)
        elseif op=="all" or #p.vault>vaultBefore then
            local r=trip(p)
            local changed=r.revision==0 or p.delivered~=pinsBefore
            for index=vaultBefore+1,#p.vault do
                local it=p.vault[index]
                if not p.tripStored[it] then
                    p.tripStored[it]=true
                    table.insert(r.stored,detail(it))
                    changed=true
                end
            end
            r.pins+=p.delivered-pinsBefore
            r.bonus+=p.cash-cashBefore
            if changed then receipt(p,r) end
        elseif taken then
            local count=0
            for _,item in ipairs(taken) do
                if (item.grade or 1)>=2 then count+=1 end
            end
            if count>0 then advanceContract(plr,p,"grade2",count) end
        end
        local box=p.search
        if taken and box then
            -- A shared array shrinks on pickup. Invalidate every stale selection
            -- before a second player can take the item now at the same index.
            local sharedBox=box.isDrop or box.kind=="Outer"
            local empty=sharedBox and #box.items==0
            local notified={[plr]=true}
            for other,viewer in pairs(profiles) do
                if viewer.search~=box then continue end
                local denied=empty or (box.owner and box.owner~=viewer.uid)
                if denied then Loot.close(viewer) end
                if other~=plr then
                    notified[other]=true
                    send(other,empty and "Rương đã hết." or denied and "Rương không còn khả dụng." or "Rương vừa thay đổi.",denied and "end" or "search")
                end
            end
            local bag=lids[box.key]
            if empty and box.isDrop then
                if bag and bag.Parent then bag:Destroy() end
                pruneSupply()
            end
            if box.kind=="Outer" then
                for other in pairs(profiles) do
                    if not notified[other] then send(other) end
                end
            end
        end
        if taken then robbery("rare",plr,alive(plr).Position,taken) end
    end
    send(plr,msg,ok and (op=="lock" and "locked" or "moved") or "notice",inspect)
    if event=="extracted" or event=="delivered" then
        net:FireClient(plr,{effect="reward",msg=msg})
    end
    if event=="delivered" then all(plr,"Căn cứ "..p.unit.." đã giao pin lõi!")
    elseif event=="red" then all(plr,"Lõi Xích Nhật đã có chủ.")
    elseif event then all(plr,event=="Core" and "Có người vừa lấy pin lõi!" or nil) end
end)
task.spawn(function()
    while true do
        task.wait(0.08)
        refresh(clock())
        local renewed=false
        for _,box in pairs(shared) do
            if box.kind=="Outer" and not box.red and not box.retired and box.resetAt and clock()>=box.resetAt then
                box.retired=true
                renewed=true
            end
        end
        if renewed then all(nil) end
        for plr,p in pairs(profiles) do
            local root=alive(plr)
            if root and root.Position.Y>0 then p.last=root.Position end
            if p.supplyAvailable and not supplyAvailable(p) then send(plr) end
            if p.shieldUntil and p.shieldUntil<=workspace:GetServerTimeNow() then
                p.shield,p.shieldUntil=nil,nil
                send(plr)
            end
            local b=p.search
            if p.training then
                local msg=Training.tick(p,plr,root)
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

-- LastCore 0.9 | Municipal power grid
task.spawn(function()
    local grid=Instance.new("Folder")
    grid.Name="CityPower"
    grid.Parent=workspace
    local now=function() return workspace:GetServerTimeNow() end
    local function phase(name,seconds)
        grid:SetAttribute("Until",now()+seconds)
        grid:SetAttribute("Phase",name)
    end
    local function part(parent,name,size,cf,color,lit)
        local p=Instance.new("Part")
        p.Name=name
        p.Anchored=true
        p.CanTouch=false
        p.CanCollide=false
        p.CanQuery=false
        p.Size=size
        p.CFrame=cf
        p.Color=Color3.fromHex(color)
        p.Material=lit and Enum.Material.Neon or Enum.Material.Metal
        p.Parent=parent
        return p
    end
    local v,cf=Vector3.new,CFrame.new
    local bases={}
    for _,base in Map["02_Outposts"]:GetChildren() do
        if base:IsA("Model") then
            local frame,size=base:GetBoundingBox()
            table.insert(bases,{frame=frame,half=size*.5+v(3,3,3)})
        end
    end
    local walls=RaycastParams.new()
    walls.FilterType=Enum.RaycastFilterType.Include
    walls.FilterDescendantsInstances={Map}
    walls.RespectCanCollide=true
    local function sheltered(pos)
        for _,b in bases do
            local q=b.frame:PointToObjectSpace(pos)
            if math.abs(q.X)<b.half.X and math.abs(q.Z)<b.half.Z then return true end
        end
        return false
    end
    local function visible(root,pos)
        return not workspace:Raycast(root.Position,pos-root.Position,walls)
    end
    local function begin()
        local running=true
        local holds={}
        local hunters={}
        local hurts={}
        local function finish()
            if not running then return end
            running=false
            cityDark=false
            phase("Restored",5)
            grid:ClearAllChildren()
        end
        for i=0,3 do
            local frame=CFrame.Angles(0,i*math.pi/2,0)*cf(8,2.1,-204)
            local unit=Instance.new("Model")
            unit.Name="Generator"
            local function panel(name,size,x,y,z,color,lit)
                return part(unit,name,size,frame*cf(x,y,z),color,lit)
            end
            local body=panel("Power",v(5,3.8,2.8),0,0,0,"253447")
            body.CanCollide=true
            body.CanQuery=true
            for _,x in {-2.25,2.25} do
                panel("Guard",v(.46,4,3),x,0,0,"E99C32")
            end
            for _,z in {-1.43,1.43} do
                for j=-3,3 do panel("Vent",v(1.7,.1,.09),-.92,j*.34,z,"0B1422") end
                panel("Meter",v(1.25,1.7,.1),1,.25,z,"0B1422")
                for j=0,2 do panel("Fuse",v(.2,.8,.16),.65+j*.35,.25,z,"FFC954",true) end
            end
            panel("Base",v(5.3,.32,3.2),0,-1.85,0,"101723")
            local beacon=panel("Beacon",v(.65,.55,.65),0,2.24,0,"FFAC26",true)
            local light=Instance.new("PointLight")
            light.Color=beacon.Color
            light.Range=15
            light.Brightness=2
            light.Parent=beacon
            local prompt=Instance.new("ProximityPrompt")
            prompt.ObjectText="Máy phát điện"
            prompt.ActionText="Khôi phục điện"
            prompt.HoldDuration=3
            prompt.MaxActivationDistance=10
            prompt.RequiresLineOfSight=false
            prompt.KeyboardKeyCode=Enum.KeyCode.E
            prompt.Parent=body
            local function valid(p)
                local root=alive(p)
                return running and root and near(p,body,11) and visible(root,body.Position)
            end
            prompt.PromptButtonHoldBegan:Connect(function(p)
                if valid(p) then holds[p]={part=body,start=now(),check=valid,char=p.Character} end
            end)
            prompt.PromptButtonHoldEnded:Connect(function(p)
                local h=holds[p]
                if h and h.part==body then
                    task.delay(.2,function() if holds[p]==h then holds[p]=nil end end)
                end
            end)
            prompt.Triggered:Connect(function(p)
                local h=holds[p]
                if h and h.part==body and p.Character==h.char and valid(p) and now()-h.start>=2.8 then finish() end
            end)
            unit.Parent=grid
            local monster=Instance.new("Model")
            monster.Name="Listener"
            local start=frame*cf(-8,1,39)
            local function limb(size,x,y,z,color,lit)
                return part(monster,"Shade",size,start*cf(x,y,z),color or "0C1020",lit)
            end
            limb(v(2,3,1.2),0,.1,0)
            limb(v(1.55,1.5,1.45),0,2,-.18).Shape=Enum.PartType.Ball
            limb(v(1.29,.14,.23),0,2,-.83,"FF374A",true)
            for _,sign in {-1,1} do
                limb(v(.45,3.9,.55),sign*1.24,-.6,0).CFrame*=CFrame.Angles(-.18,0,sign*.15)
                limb(v(.46,1.6,.6),sign*.51,-1.94,0)
                limb(v(.16,1.3,.23),sign*.74,2.62,0,"EA3945",true)
            end
            monster.WorldPivot=start
            monster.Parent=grid
            table.insert(hunters,{model=monster,pos=start.Position,home=start.Position,goal=start.Position})
        end
        cityDark=true
        phase("Dark",180)
        local prev=now()
        while running do
            local t=now()
            if t>=grid:GetAttribute("Until") then finish() break end
            local dt=math.min(.25,t-prev)
            prev=t
            for p,h in holds do
                if not p.Parent or not h.check(p) or t-h.start>6 then holds[p]=nil end
            end
            for _,hunter in hunters do
                local best=135
                for _,p in Players:GetPlayers() do
                    local root=alive(p)
                    if not root or sheltered(root.Position) then continue end
                    local distance=(hunter.pos-root.Position).Magnitude
                    if distance>best or math.abs(root.Position.Y-hunter.pos.Y)>6 then continue end
                    local speed=(root.AssemblyLinearVelocity*v(1,0,1)).Magnitude
                    if distance<4.6 and t>(hurts[p] or 0) and visible(root,hunter.pos) then
                        hurts[p]=t+2
                        root.Parent:FindFirstChildOfClass("Humanoid"):TakeDamage(15)
                        hunter.goal=hunter.home
                        hunter.retreat=t+2
                    elseif speed>17 and (hunter.retreat or 0)<t and visible(root,hunter.pos) then
                        best=distance
                        hunter.goal=v(root.Position.X,3.1,root.Position.Z)
                    end
                end
                local d=hunter.goal-hunter.pos
                if d.Magnitude>.2 then
                    local step=d.Unit*math.min(d.Magnitude,dt*19)
                    local nextPos=hunter.pos+step
                    if sheltered(nextPos) or workspace:Raycast(hunter.pos,step,walls) then
                        hunter.goal=hunter.pos
                    else
                        hunter.pos=nextPos
                        local pos=nextPos+v(0,.19*math.sin(5*t),0)
                        hunter.model:PivotTo(CFrame.lookAt(pos,pos+d.Unit))
                    end
                end
            end
            task.wait(.1)
        end
    end
    while true do
        phase("Normal",random(900,1200))
        repeat task.wait(1) until now()>=grid:GetAttribute("Until") or (Run:IsStudio() and grid:GetAttribute("TestNow"))
        grid:SetAttribute("TestNow",nil)
        phase("Warning",8)
        task.wait(8)
        begin()
        task.wait(5)
    end
end)
