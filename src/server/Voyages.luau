-- Per-character gravity, server-owned checkpoints and a shared lunar guardian.
local Field=require(game:GetService("ReplicatedStorage"):WaitForChild("Field"))
local function now() return workspace:GetServerTimeNow() end
local V=Vector3.new
local preview=game:GetService("RunService"):IsStudio()
local names={"Mặt Trăng","Sao Hỏa","Europa"}
local gravity={.34,.65,.48}
local function distance(a,b)
    return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude
end
local function number(ps)
    local n=0
    for _ in pairs(ps) do n+=1 end
    return n
end

return function(profiles,homes,alive,near,send,net,activeWeapon)
    local self={}
    local areas,ports={},{}
    local boss={phase="idle",nodes={},hp=0,shielded={}}
    local sequence={2,1,3}

    local function broadcast(msg)
        for user,p in pairs(profiles) do if p.world==1 then send(user,msg) end end
    end
    local function clearRings()
        for _,ring in ipairs(boss.rings or {}) do ring:Destroy() end
        boss.rings,boss.marks=nil,nil
        for _,p in pairs(profiles) do p.mark=nil end
    end
    function self:leave(p)
        p.mark=nil
        if p.force then p.force:Destroy() p.anchor:Destroy() end
        p.force,p.anchor,p.world,p.progress,p.heat,p.deadline=nil,nil,nil,nil,nil,nil
        p.hit,p.helped,p.contributed=nil,nil,nil
    end
    local function pivot(p,root,cf)
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        p.character:PivotTo(cf)
        p.last=cf.Position
    end
    local function enter(user,p,root,id)
        self:leave(p)
        p.stall=nil
        if not id then
            pivot(p,root,homes[p.unit].spawn.CFrame+V(0,4,0))
            send(user,"Đã trở về căn cứ "..p.unit,"end")
            return
        end
        p.world,p.progress=id,{}
        p.heat=if id==2 then now()+18 else nil
        p.anchor=Instance.new("Attachment")
        p.anchor.Name="GravityAnchor"
        p.anchor.Parent=root
        p.force=Instance.new("VectorForce")
        p.force.Attachment0=p.anchor
        p.force.RelativeTo=Enum.ActuatorRelativeTo.World
        p.force.ApplyAtCenterOfMass=true
        p.force.Force=V(0,root.AssemblyMass*workspace.Gravity*(1-gravity[id]),0)
        p.force.Parent=root
        local offset=(string.byte(p.unit)-68.5)*3
        pivot(p,root,areas[id].Land.CFrame*CFrame.new(offset,10,70))
        send(user,names[id].." • Trọng lực "..math.round(gravity[id]*100).."%","end")
    end
    local function earn(p,id)
        local key=tostring(id)
        if p.expeditions[key] then return end
        p.expeditions[key]=true
        p.fitness=math.min(Field.maxFitness,p.fitness+30)
        p.seq+=1
    end
    function self:view(p)
        local lift=ports[p.unit]
        local s={id=p.world,awards=p.expeditions,unlocked=next(p.jobsDone)~=nil or p.flights>0,
            gate=lift and lift.Position}
        local id=p.world
        if not id then return s end
        local area=areas[id]
        s.name=names[id]
        s.back=area.Home.Position
        local function target(part,verb) s.position=part.Position s.verb=verb end
        if id==1 then
            s.phase=boss.phase
            s.spent=p.hit==true
            s.cooled=boss.cooled
            s.shield=p.bot.level>=3 and not boss.shielded[p.uid]
            s.marks=boss.marks
            s.weak=area.Weak.Position
            s.untilTime=boss.untilTime
            s.hp=boss.hp
            s.total=boss.total
            s.count=number(boss.nodes)
            if boss.phase=="warn" then
                s.danger=p.mark
                target(area.Support,"Làm mát")
            elseif boss.phase=="open" then
                target(area.Weak,if p.hit then "Chờ đợt sau" else "Đánh lõi xanh")
            elseif p.expeditions["1"] then
                if preview then target(area.Preview.Forward,"Sang Sao Hỏa")
                else target(area.Home,"Về căn cứ") end
            else
                for i=1,3 do
                    if not boss.nodes[i] then target(area["Node"..i],"Bật trụ "..i) break end
                end
            end
        else
            s.count=number(p.progress)
            s.untilTime=p.heat or p.deadline
            if id==2 and p.expeditions["2"] then target(area.Preview.Forward,"Sang Europa")
            elseif id==3 and p.expeditions["3"] then target(area.Home,"Về căn cứ")
            else
                for i=1,3 do
                    local j=if id==2 then i else sequence[i]
                    if not p.progress[j] then
                        target(area["Node"..j],if id==2 then "Lấy mẫu "..j else "Căn chỉnh "..j)
                        break
                    end
                end
            end
        end
        return s
    end
    local function color(code)
        local area=areas[1]
        area.Weak.Color=Color3.fromHex(code)
        area.Eye.Color=area.Weak.Color
        area.Weak.Strike.Enabled=boss.phase=="open"
        area.Weak.Strike.ObjectText="Vệ binh • Lõi xanh"
    end
    local function warnWave()
        boss.phase,boss.untilTime,boss.cooled="warn",now()+Field.windup,false
        boss.rings,boss.marks={},{}
        color("FF654F")
        for user,p in pairs(profiles) do
            local root=alive(user)
            if p.world~=1 or not root then continue end
            p.hit,p.helped=false,false
            local ring=Instance.new("Part")
            ring.Name="Impact"
            ring.Anchored,ring.CanCollide,ring.CanQuery,ring.CanTouch=true,false,false,false
            ring.Shape=Enum.PartType.Cylinder
            ring.Size=V(.12,Field.impactRadius*2,Field.impactRadius*2)
            ring.Material=Enum.Material.Neon
            ring.Color=Color3.fromHex("FF5436")
            ring.Transparency=.48
            ring.CFrame=CFrame.new(root.Position.X,.54,root.Position.Z)*CFrame.Angles(0,0,math.pi/2)
            ring.Parent=areas[1]
            p.mark=ring.Position
            table.insert(boss.rings,ring)
            table.insert(boss.marks,p.mark)
        end
        broadcast("Tránh vùng đỏ! Trụ hai bên giảm sát thương.")
    end
    local function reset()
        clearRings()
        boss={phase="idle",nodes={},hp=0,shielded={}}
        color("FF7658")
        for _,p in pairs(profiles) do
            if p.world==1 then
                p.contributed,p.hit,p.helped=nil,nil,nil
            end
        end
    end
    function self:step()
        local t,people=now(),0
        for user,p in pairs(profiles) do
            if not p.world then continue end
            local root=alive(user)
            if not root then continue end
            local area=areas[p.world]
            if root.Position.Y< -3 or distance(root.Position,area.Land.Position)>108 then
                enter(user,p,root,nil)
            elseif p.world==1 then people+=1
            elseif p.heat and t>=p.heat then
                local safe=false
                for i=1,3 do
                    if distance(root.Position,area["Node"..i].Position)<=12 then safe=true end
                end
                p.heat=t+18
                if not safe then p.character:FindFirstChildOfClass("Humanoid"):TakeDamage(20) end
                send(user,safe and "Đã trú bão." or "Bão cát • Nấp sát trụ lấy mẫu.")
            elseif p.deadline and t>=p.deadline then
                p.deadline,p.progress=nil,{}
                send(user,"Hết giờ • Bắt đầu lại từ trụ 2.")
            end
        end
        if people==0 then
            if next(boss.nodes) or boss.phase~="idle" then reset() end
            return
        end
        if not boss.untilTime or t<boss.untilTime then return end
        if boss.phase=="open" then warnWave()
        elseif boss.phase=="warn" then
            boss.phase,boss.untilTime="open",t+Field.exposure
            color("55FFD1")
            for user,p in pairs(profiles) do
                local root=alive(user)
                if not root or p.world~=1 then continue end
                local struck=Field.inImpact(root.Position,boss.marks)
                local result={effect="impact",to=root.Position,origin=areas[1].Eye.Position}
                -- Dodge credit requires clearing every marked impact, including team-mates' circles.
                if p.mark and not struck then p.contributed=true end
                if struck then
                    if p.bot.level>=3 and not boss.shielded[p.uid] then
                        boss.shielded[p.uid]=true
                        result.shield=true
                    else
                        local hum=p.character:FindFirstChildOfClass("Humanoid")
                        local hp=hum.Health
                        hum:TakeDamage(boss.cooled and 10 or 30)
                        result.damage=math.max(0,math.ceil(hp-hum.Health))
                    end
                end
                if struck or p.mark then net:FireClient(user,result) end
            end
            clearRings()
            broadcast("Lõi xanh mở 8 giây • Tiến vào giữa để đánh!")
        elseif boss.phase=="rest" then
            reset()
            broadcast("Vệ binh đã trở lại trạng thái chờ.")
        end
    end

    local function explore(user,p,id,node)
        if id==1 then
            if boss.phase~="idle" or boss.nodes[node] then return end
            boss.nodes[node]=true
            p.contributed=true
            if number(boss.nodes)==3 then
                local count=0
                for _,q in pairs(profiles) do if q.world==1 then count+=1 end end
                boss.total=3+2*(count-1)
                boss.hp=boss.total
                warnWave()
            else broadcast("Khởi động "..number(boss.nodes).."/3 trụ trước khi đấu.") end
            return
        end
        if p.expeditions[tostring(id)] or p.progress[node] then return end
        if id==3 then
            local goal=sequence[number(p.progress)+1]
            if node~=goal then send(user,"Cần trụ "..goal.." trước.") return end
            p.deadline=p.deadline or now()+45
        end
        p.progress[node]=true
        if number(p.progress)==3 then
            earn(p,id)
            p.deadline,p.heat=nil,nil
            send(user,id==2 and "Đã mở tuyến Europa!" or "Đã nhận huy hiệu băng • Về kho xem bộ huy hiệu.")
        else send(user,"Tiến độ "..number(p.progress).."/3") end
    end

    -- Prompt and primary action share a single, server-owned hit per opening.
    -- Never treat an arena shot as a PvP attack or a durability purchase.
    function self:attack(user,prompt)
        local p=profiles[user]
        if not p or p.world~=1 or p.dead or p.exiting or p.redeeming or p.aboard or p.training or p.search or p.stall then return end
        self:step()
        local root=alive(user)
        if not root or root.Parent~=p.character or root.Anchored or p.world~=1 or boss.phase~="open" or p.hit then return end
        local weak=areas[1].Weak
        local weapon=activeWeapon(p)
        if prompt then
            if not near(user,weak,8) then return end
        else
            local ok,reason=Field.lunarAim(root.CFrame,weak.Position,weapon)
            if not ok then send(user,reason) return end
        end
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.RespectCanCollide=true
        local ignore={}
        for _,member in pairs(profiles) do
            if member.world==1 and member.character then table.insert(ignore,member.character) end
        end
        params.FilterDescendantsInstances=ignore
        if workspace:Raycast(root.Position,weak.Position-root.Position,params) then
            send(user,"Lõi bị chắn • Vòng ra trước Vệ binh")
            return
        end
        p.hit,p.contributed=true,true
        boss.hp-=1
        local down=boss.hp<=0
        local hit={effect="strike",actor=user.UserId,weapon=weapon,from=root.Position,to=weak.Position,
            damage=1,lunar=true,down=down,prompt=prompt}
        for other,q in pairs(profiles) do
            if q.world==1 then net:FireClient(other,hit) end
        end
        if down then
            boss.phase,boss.untilTime="rest",now()+30
            boss.nodes={}
            color("6BA7FF")
            for _,member in pairs(profiles) do
                if member.world==1 and member.contributed then earn(member,1) end
            end
            broadcast("Đã thắng! Tinh thể Trăng mở màu Bạc Trăng cho Lumi.")
        else broadcast() end
    end
    function self:mount(model)
        local unit=model.Name:match("^Launch_([A-H])$")
        local id=tonumber(model.Name:sub(-1))
        if not preview and id then
            if id>1 then model:Destroy() return end
            model.Preview:Destroy()
        end
        if unit then ports[unit]=model.Lift else areas[id]=model end
        if id==1 then color("FF7658") end
        for _,obj in ipairs(model:GetDescendants()) do
            if not obj:IsA("ProximityPrompt") then continue end
            local part=obj.Parent
            obj.Triggered:Connect(function(user)
                local p=profiles[user]
                if not p or p.dead or p.exiting or p.redeeming or p.training or p.aboard
                    or p.search or p.stall or not near(user,part,8) then return end
                local root=alive(user)
                if root.Parent~=p.character or root.Anchored then return end
                if unit then
                    if unit~=p.unit or p.world then return end
                    if p.core then send(user,"Giao pin lõi trước khi bay.") return end
                    if not next(p.jobsDone) and p.flights==0 then
                        send(user,"Hoàn thành một nhiệm vụ ở kho hoặc đi tàu sơ tán để mở cổng.")
                        return
                    end
                    enter(user,p,root,1)
                    return
                end
                if p.world~=id then return end
                self:step()
                if p.world~=id or not alive(user) then return end
                if part.Name=="Home" then enter(user,p,root,nil)
                elseif preview and part.Name=="Forward" then
                    if not p.expeditions[tostring(id)] then send(user,"Hoàn tất mục tiêu trên hành tinh này trước.") return end
                    enter(user,p,root,id+1)
                elseif obj.Name=="Explore" then explore(user,p,id,tonumber(part.Name:sub(-1)))
                elseif obj.Name=="Assist" and boss.phase=="warn" and not p.helped then
                    boss.cooled,p.helped,p.contributed=true,true,true
                    broadcast("Đã làm mát • Cả đội giảm sát thương đợt này.")
                elseif obj.Name=="Strike" then self:attack(user,true)
                else send(user,"Tránh vòng đỏ, làm mát khi cảnh báo hoặc đánh lõi khi xanh.") end
            end)
        end
    end
    return self
end
