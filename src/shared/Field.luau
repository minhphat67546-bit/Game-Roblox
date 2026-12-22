-- Rules shared by the HUD and server. Only the server resolves an action.
local Field = {
    radius = 120,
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
    -- Step 2: Fair supply/orbital drops (35s lead warning, 1.5s server-verified hold,
    -- symmetric plazas around the Core perimeter ring at r = 145 studs).
    dropLead = 35,
    dropHold = 1.5,
    dropHoldTolerance = 0.2,
    dropRadius = 145,
    dropRing = {
        {id="N", name="Vành đai Lõi • Bắc", short="Bắc", angle=0, x=0, z=-145},
        {id="E", name="Vành đai Lõi • Đông", short="Đông", angle=math.pi/2, x=145, z=0},
        {id="S", name="Vành đai Lõi • Nam", short="Nam", angle=math.pi, x=0, z=145},
        {id="W", name="Vành đai Lõi • Tây", short="Tây", angle=3*math.pi/2, x=-145, z=0},
    },
    -- Step 3: Four shared contested mid-ring clusters (N/E/S/W) serving all 12 bases A-L,
    -- plus opposite-pair rotation of 2 active offshore workshops per 5-minute cycle.
    clusters = {
        {id="N", name="Cụm Bắc", short="Bắc", angle=0, x=0, z=-233, color="5BE4F8",
            chests={"Outer_15","Outer_16","Outer_01","Outer_02"}, bases={"L","A","I"}},
        {id="E", name="Cụm Đông", short="Đông", angle=math.pi/2, x=233, z=0, color="FFC663",
            chests={"Outer_03","Outer_04","Outer_05","Outer_06"}, bases={"B","C","J"}},
        {id="S", name="Cụm Nam", short="Nam", angle=math.pi, x=0, z=233, color="FF9EAD",
            chests={"Outer_07","Outer_08","Outer_09","Outer_10"}, bases={"D","E","K"}},
        {id="W", name="Cụm Tây", short="Tây", angle=3*math.pi/2, x=-233, z=0, color="4BE1AB",
            chests={"Outer_11","Outer_12","Outer_13","Outer_14"}, bases={"F","G","H"}},
    },
}

local clusterByChest, clusterByBase = {}, {}
for _, cluster in ipairs(Field.clusters) do
    for _, key in ipairs(cluster.chests) do clusterByChest[key] = cluster end
    for _, unit in ipairs(cluster.bases) do clusterByBase[unit] = cluster end
end

function Field.clusterForChest(key)
    return clusterByChest[key]
end

function Field.clusterForBase(unit)
    return clusterByBase[unit]
end

function Field.workshopForChest(key)
    if type(key) ~= "string" then return nil end
    local index = tonumber(key:match("^Outer_(%d%d)$"))
    if not index or index <= 16 or index > 32 then return nil end
    return math.ceil((index - 16) / 2)
end

function Field.activeWorkshops(slot)
    local first = (math.max(0, math.floor(slot or 0)) % 4) + 1
    return {first, first + 4}
end

function Field.isWorkshopActive(workshopId, slot)
    if type(workshopId) ~= "number" or workshopId < 1 or workshopId > 8 then return false end
    local pair = Field.activeWorkshops(slot)
    return workshopId == pair[1] or workshopId == pair[2]
end

function Field.inCore(position)
    return position.X^2 + position.Z^2 <= Field.radius^2
end

function Field.action(position, weapon, broken)
    if not Field.inCore(position) then return Field.outside end
    if broken then return Field.combat[0] end
    return Field.combat[weapon] or Field.combat[0]
end

-- Pick the nearest visible player in front, never across the boundary.
function Field.target(root, action, candidates, visible)
    local inCore = Field.inCore(root.Position)
    local nearest, best = nil, action.range
    for _,candidate in ipairs(candidates) do
        local target = candidate.root
        local delta = target.Position - root.Position
        local distance = delta.Magnitude
        if distance > 0 and distance <= best and Field.inCore(target.Position) == inCore
            and root.CFrame.LookVector:Dot(delta.Unit) >= action.aim and visible(target) then
            nearest, best = candidate, distance
        end
    end
    return nearest
end

-- One whole second on the treadmill earns one XP.
Field.session=30
Field.thresholds={0,15,45,90,150,225,315,420,540,675,825}
Field.maxFitness=Field.thresholds[#Field.thresholds]
Field.walkSpeed=16
Field.maxSpeed=Field.walkSpeed*2.5
function Field.fitness(xp)
    local level=0
    while level<10 and xp>=Field.thresholds[level+2] do level+=1 end
    return level,math.min(Field.maxSpeed,25+level*1.5),100+level*10,Field.thresholds[level+2]
end

return Field
