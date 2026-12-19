-- Run from the Server Command Bar during a Studio playtest.
-- Read-only. Measure all 104 routes without jumping or moving the player.
local map=workspace.LastCore
local streets=map["08_Workshops"]
local bases=map["02_Outposts"]
local districts={"Observatory","Geode","Shipyard","ReefLab","Beacon","Cryo","WindFarm","Caldera"}
local path=game:GetService("PathfindingService"):CreatePath({
    AgentRadius=2, AgentHeight=5, AgentCanJump=false, WaypointSpacing=5,
})
local result={failed={},passed=0,hidden=0,longest=0,lowest=100,longestRamp=0}

local function check(a,b,key)
    path:ComputeAsync(a,b)
    if path.Status~=Enum.PathStatus.Success then
        table.insert(result.failed,key)
        return
    end
    local points=path:GetWaypoints()
    local low,length=100,0
    for i,p in points do
        low=math.min(low,p.Position.Y)
        if i>1 then length+=(p.Position-points[i-1].Position).Magnitude end
    end
    if low< -2 then
        table.insert(result.failed,key.." (below deck)")
        return
    end
    if key:find(" ramp ") then
        -- Catch a false positive when the route uses a different station's ramp.
        result.longestRamp=math.max(result.longestRamp,math.round(length))
        if length>110 then
            table.insert(result.failed,key.." (detour)")
            return
        end
    end
    result.passed+=1
    result.longest=math.max(result.longest,math.round(length))
    result.lowest=math.min(result.lowest,low)
end

local function pos(o,x,y,z)
    return o.CFrame:PointToWorldSpace(Vector3.new(x,y,z))
end
local function entrance(i)
    return pos(streets[("Avenue_%02d"):format(i)].Span,0,4,76)
end

for i,name in districts do
    local area=streets[name]
    for j=1,2 do
        local key=("Outer_%02d"):format(14+2*i+j)
        local chest=area[key]
        local from=pos(area.Deck,0,7,7)
        local hit=workspace:Raycast(from,chest.Lid.Position-from)
        if hit and hit.Instance:IsDescendantOf(area) and not hit.Instance:IsDescendantOf(chest) then
            result.hidden+=1
        else
            table.insert(result.failed,key.." visible from street")
        end
        check(entrance(i),pos(chest.Lid,0,0,6),key)
    end
    local neighbor=streets[districts[i%8+1]]
    check(pos(area.Deck,0,5,7),pos(neighbor.Deck,0,5,7),"ring "..name)
end
for _,base in bases:GetChildren() do
    local unit=base.Name:sub(-1)
    local start=base.Landing["Spawn_"..unit].Position+Vector3.yAxis*3
    local gate,box
    local gateDistance,boxDistance=math.huge,math.huge
    for i=1,8 do
        local loc=entrance(i)
        local distance=(loc-start).Magnitude
        if distance<gateDistance then gate,gateDistance=loc,distance end
    end
    for _,o in map["05_Districts"]:GetDescendants() do
        if o.Name=="Lid" and (o.Position-start).Magnitude<boxDistance then
            box=o
            boxDistance=(o.Position-start).Magnitude
        end
    end
    local belt=map.Training["Treadmill_"..unit].Belt
    check(start,pos(belt,0,3,3),"gym "..unit)
    check(start,gate,"to avenue "..unit)
    check(start,pos(box,0,0,6),"first loot "..unit)
    check(start,pos(base.Shelter.Store,0,2,6),"vault "..unit)
    local market=map.TradeStations["Market_"..unit]
    for _,side in {"Sell","Upgrade"} do
        check(start,pos(market["Counter"..side],0,2,4),side.." "..unit)
    end
end
for _,block in map["09_ArkCity"]:GetChildren() do
    local platform=block:FindFirstChild("Platform")
    if platform then
        for _,side in {-1,1} do
            check(pos(platform,side*76,-16,1.5),pos(platform,side*8,4,-1),block.Name.." ramp "..side)
        end
    end
end
print(game:GetService("HttpService"):JSONEncode(result))
assert(result.passed==104 and #result.failed==0,"Check route failures in Output")
return result
