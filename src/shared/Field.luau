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
        {label="Côn nhị khúc", range=7.5, aim=0.48, cooldown=0.62, damage=20, color="FFB86C"},
        {label="Gậy chiến", range=9.5, aim=0.48, cooldown=0.78, damage=22, color="7CF2B8"},
        {label="Chùy titan", range=8.5, aim=0.46, cooldown=1.05, damage=29, color="FF8F70"},
        {label="Giáo năng lượng", range=13, aim=0.72, cooldown=0.95, damage=26, color="6FE3FF"},
        {label="Katana", range=11, aim=0.5, cooldown=0.72, damage=28, color="FF74B8"},
        {label="Đại rìu lõi", range=10.5, aim=0.52, cooldown=1.2, damage=36, color="FF5E6C"},
    },
    events = {
        {name="Mưa thiên thạch", color="FF9960"},
        {name="Bão điện từ", color="80D7FF"},
    },
}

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

return Field
