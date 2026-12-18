-- Server-only training clock and relay progress. Neither follows Studio loot skips.
local Field=require(game:GetService("ReplicatedStorage"):WaitForChild("Field"))
local Circuit={}
local function whole(n,maximum)
    if type(n)~="number" or n~=n then return 0 end
    return math.floor(math.clamp(n,0,maximum))
end
local function now() return workspace:GetServerTimeNow() end

function Circuit.restore(p)
    p.fitness=whole(p.fitness,Field.maxFitness)
    p.stamps=whole(p.stamps,255)
    p.relayReady=whole(p.relayReady,math.ceil(now()+Field.relayDelay))
    p.route={}
end

function Circuit.view(p)
    local run=p.training
    return {limit=Field.maxFitness,xp=p.fitness,stamps=p.stamps,ready=p.relayReady,route=p.route,
        started=run and run.started,initial=run and run.initial}
end

local function release(p,player)
    local run=p.training
    if not run then return end
    p.training=nil
    if run.root.Parent then run.root.Anchored=false end
    player:SetAttribute("OnTreadmill",false)
end

function Circuit.tick(p,player,root,stop)
    local run=p.training
    if not run then return end
    if root~=run.root or not root.Anchored or (root.Position-run.belt.Position).Magnitude>6 then
        release(p,player)
        return "Đã rời máy chạy."
    end
    local before=Field.fitness(p.fitness)
    local seconds=whole(now()-run.started,Field.session)
    p.fitness=math.min(Field.maxFitness,run.initial+seconds)
    local level,speed,capacity=Field.fitness(p.fitness)
    if stop or seconds==Field.session or p.fitness==Field.maxFitness then
        release(p,player)
        return string.format("+%d XP  •  Cấp %d  •  %.1f stud/s  •  %d thể lực",p.fitness-run.initial,level,speed,capacity)
    end
    if level>before then return "Thể lực lên cấp "..level.."!" end
end

function Circuit.toggle(p,player,root,belt)
    if p.training then return Circuit.tick(p,player,root,true) end
    if p.fitness>=Field.maxFitness then return "Đã đạt tối đa 40 stud/s và 200 thể lực." end
    local hum=p.character:FindFirstChildOfClass("Humanoid")
    if root.Anchored or hum.Sit or p.search or p.stall then return "Hãy đứng trên máy và đóng các bảng." end
    local height=(hum.HipHeight or 0)+(root.Size and root.Size.Y/2 or 1)
    if hum.RigType==Enum.HumanoidRigType.R6 then
        local leg=p.character:FindFirstChild("Left Leg")
        height+=leg and leg.Size.Y or 2
    end
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    root.Anchored=true
    root.CFrame=belt.CFrame*CFrame.new(0,belt.Size.Y/2+math.max(height,2),0)
    p.training={belt=belt,started=now(),initial=p.fitness,root=root}
    player:SetAttribute("OnTreadmill",true)
    return "Bắt đầu tập • Dùng máy lần nữa để dừng."
end

function Circuit.scan(p,id)
    local t=now()
    if t<p.relayReady then return "Còn "..math.ceil(p.relayReady-t).." giây tới chuyến mới." end
    if #p.route==2 then return "Đã đủ tín hiệu. Về mở kho tại nhà "..p.unit.."." end
    if p.route[1]==id then return "Trạm đã quét. Hãy đến trạm khác." end
    if p.route[1] and t<p.nextScan then return "Đang đồng bộ tín hiệu." end
    table.insert(p.route,id)
    -- Adjacent antennas are over 380 studs apart even along a straight line.
    p.nextScan=t+8
    if #p.route==1 then return "Đã quét 1/2 • Đi theo đường vòng tới trạm khác." end
    return "Đủ 2/2 • Về mở kho "..p.unit.." để nhận thưởng."
end

function Circuit.deposit(p)
    local t=now()
    if #p.route~=2 or t<p.relayReady then return end
    if t<p.nextScan then return "Đang đồng bộ. Mở lại kho sau "..math.ceil(p.nextScan-t).." giây." end
    local bonus=0
    for _,id in ipairs(p.route) do
        local flag=bit32.lshift(1,id-1)
        if bit32.band(p.stamps,flag)==0 then
            bonus+=Field.stampXP
            p.stamps=bit32.bor(p.stamps,flag)
        end
    end
    local earned=math.min(Field.maxFitness-p.fitness,Field.relayXP+bonus)
    p.fitness+=earned
    p.cash+=Field.relayPay
    p.relayReady=math.ceil(t+Field.relayDelay)
    p.route={}
    p.seq+=1
    return string.format("Giao tín hiệu • +%d xu • +%d XP • %d/8 dấu trạm",Field.relayPay,earned,Field.stampCount(p.stamps))
end

function Circuit.cancel(p,player)
    release(p,player)
    p.route={}
end
return Circuit
