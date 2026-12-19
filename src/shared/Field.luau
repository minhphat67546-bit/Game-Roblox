-- Rules shared by the HUD and server. Only the server resolves an action.
local Field = {
    radius = 120,
    dockCenter=315, dockWidth=28, dockDepth=29,
    protection = 10,
    outside = {label="Va chạm", range=7, aim=0.5, cooldown=3, damage=0, color="81F3CA"},
    combat = {
        [0]={label="Đấm", range=6, aim=0.5, cooldown=0.85, damage=12, color="FFD7BD"},
        {label="Kiếm sao", range=10, aim=0.45, cooldown=0.85, damage=24, color="FFD169"},
        {label="Trượng băng", range=22, aim=0.82, cooldown=1.1, damage=27, color="83E9FF"},
        {label="Cung nhật thực", range=40, aim=0.94, cooldown=1.45, damage=32, color="E3AAFF"},
        {label="Dao găm", range=8, aim=0.5, cooldown=0.75, damage=17, color="9EEBFF"},
    },
    events = {
        {name="Mưa thiên thạch", color="FF9960"},
        {name="Bão điện từ", color="80D7FF"},
    },
}

function Field.inCore(position)
    return position.X^2 + position.Z^2 <= Field.radius^2
end

-- Eight identical docks rotated in 45 degree steps. Positive inside,
-- zero on the painted line. Jumping does not switch off protection.
function Field.safeMargin(position)
    local x,z=position.X,position.Z
    local angle=math.round(math.atan2(x,-z)*4/math.pi)*math.pi/4
    local s,c=math.sin(angle),math.cos(angle)
    return math.min(Field.dockWidth-math.abs(x*c+z*s),
        Field.dockDepth-math.abs(x*s-z*c-Field.dockCenter))
end

-- Chests 1–16 come in pairs. Each offshore station is its own area.
function Field.zone(key)
    local index=tonumber(key:match("^Outer_(%d+)$"))
    if not index then return nil end
    return if index<=16 then math.ceil(index/2) else index-8
end

function Field.action(position, weapon, broken)
    if not Field.inCore(position) then return Field.outside end
    if broken then return Field.combat[0] end
    return Field.combat[weapon] or Field.combat[0]
end

-- Both the warning overlay and the simulation use the same horizontal footprint.
Field.impactRadius=16
Field.windup=3.5
Field.exposure=8
function Field.inImpact(point,marks)
    for _,v in ipairs(marks or {}) do
        if (point.X-v.X)^2+(point.Z-v.Z)^2<=Field.impactRadius^2 then return true end
    end
    return false
end

-- In the arena every loadout retains the original close-range interaction.
function Field.lunarAim(cf,point,weapon)
    local delta=point-cf.Position
    local style=Field.combat[weapon] or Field.combat[0]
    local range=math.max(8,style.range)
    if delta.Magnitude>range then return false,"Tiến gần • "..range.." stud" end
    if delta.Magnitude>1 and cf.LookVector:Dot(delta.Unit)<style.aim then return false,"Quay về lõi xanh" end
    return true,"Đánh lõi"
end

-- Pick the nearest visible player in front, never across the boundary.
function Field.target(root, action, candidates, visible)
    if Field.safeMargin(root.Position)>=0 then return nil end
    local inCore = Field.inCore(root.Position)
    local nearest, best = nil, action.range
    for _,candidate in ipairs(candidates) do
        local target = candidate.root
        local delta = target.Position - root.Position
        local distance = delta.Magnitude
        if distance > 0 and distance <= best and Field.safeMargin(target.Position)<0 and Field.inCore(target.Position) == inCore
            and root.CFrame.LookVector:Dot(delta.Unit) >= action.aim and visible(target) then
            nearest, best = candidate, distance
        end
    end
    return nearest
end

-- XP is measured in whole training seconds. Expedition awards use the same scale.
Field.session=30
Field.relayDelay=300
Field.relayPay=360
Field.relayXP=30
Field.stampXP=15
Field.thresholds={0,15,45,90,150,225,315,420,540,675,825}
Field.maxFitness=Field.thresholds[#Field.thresholds]
Field.walkSpeed=16
Field.maxSpeed=Field.walkSpeed*2.5
function Field.fitness(xp)
    local level=0
    while level<10 and xp>=Field.thresholds[level+2] do level+=1 end
    return level,math.min(Field.maxSpeed,25+level*1.5),100+level*10,Field.thresholds[level+2]
end

function Field.stampCount(mask)
    local n=0
    for i=0,7 do
        if bit32.btest(mask,bit32.lshift(1,i)) then n+=1 end
    end
    return n
end

return Field
