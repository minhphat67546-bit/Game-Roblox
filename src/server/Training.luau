-- Treadmill-only subset of PR #15. This clock is independent of loot skips.
local Field=require(game:GetService("ReplicatedStorage"):WaitForChild("Field"))
local Training={}
local function whole(n,maximum)
    if type(n)~="number" or n~=n or math.abs(n)==math.huge then return 0 end
    return math.floor(math.clamp(n,0,maximum))
end
local function now() return workspace:GetServerTimeNow() end

function Training.restore(p)
    p.fitness=whole(p.fitness,Field.maxFitness)
end

function Training.view(p)
    local run=p.training
    return {xp=p.fitness,limit=Field.maxFitness,started=run and run.started,initial=run and run.initial}
end

local function release(p,player)
    local run=p.training
    if not run then return end
    p.training=nil
    if run.root.Parent then run.root.Anchored=false end
    player:SetAttribute("OnTreadmill",false)
end

function Training.tick(p,player,root,stop)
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

function Training.toggle(p,player,root,belt)
    if p.training then return Training.tick(p,player,root,true) end
    if p.fitness>=Field.maxFitness then return "Đã đạt tối đa 40 stud/s và 200 thể lực." end
    local hum=p.character:FindFirstChildOfClass("Humanoid")
    if not hum or root.Anchored or hum.Sit or p.search or p.stall then return "Hãy đứng trên máy và đóng các bảng." end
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

Training.cancel=release
return Training
