-- Read only. Paste into the SERVER Command Bar during a Studio playtest.
-- Report world X/Z waypoints and the first hit on each segment, not a chord
-- through the hospital, greenhouse, filling station or radio station.
local map=workspace.LastCore
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={map}
params.RespectCanCollide=true
local box=Vector3.new(5,4.5,1)
local function point(a,r)
    return Vector3.new(r*math.sin(a),3.25,-r*math.cos(a))
end
local passed=0
for i=0,11 do
    local unit=string.char(65+i)
    local spawn=map["02_Outposts"]["Base_"..unit].Landing["Spawn_"..unit]
    local angle=if i<8 then i*math.pi/4 else (i-8)*math.pi/2
    local route={Vector3.new(spawn.Position.X,3.25,spawn.Position.Z)}
    if i>=8 then
        for j=3,0,-1 do table.insert(route,point(angle+j*math.pi/32,253)) end
    end
    table.insert(route,point(angle,127))
    local ok=spawn.CFrame.LookVector:Dot((route[2]-route[1]).Unit)>.9999
    if not ok then warn(unit,"spawn facing") end
    local trim=map["02_Outposts"]["Base_"..unit].Shelter.Trim
    local door=trim.CFrame:PointToWorldSpace(Vector3.new(0,0,8))
    local start=Vector3.new(door.X,3.25,door.Z)
    local entry=workspace:Blockcast(CFrame.lookAt(start,route[1]),box,route[1]-start,params)
    if entry then
        ok=false
        warn(unit,"door",entry.Instance:GetFullName())
    end
    local trace={}
    for n,a in ipairs(route) do
        table.insert(trace,("(%.3f, %.3f)"):format(a.X,a.Z))
        local b=route[n+1]
        if not b then break end
        local cf=CFrame.lookAt(a,b)
        local hit=workspace:Blockcast(cf,box,b-a,params)
        if hit then
            ok=false
            warn(unit,n,hit.Instance:GetFullName(),hit.Distance)
        end
        local steps=math.ceil((b-a).Magnitude)
        for _,side in {-2.5,0,2.5} do
            local last=nil
            for k=0,steps do
                local foot=a:Lerp(b,k/steps)+side*cf.RightVector
                local ground=workspace:Raycast(foot,Vector3.new(0,-4,0),params)
                if not ground or ground.Position.Y<.29 or ground.Position.Y>1
                    or (last and math.abs(last-ground.Position.Y)>.51) then
                    ok=false
                    warn(unit,n,"paving",foot,ground and ground.Instance:GetFullName())
                    break
                end
                last=ground.Position.Y
            end
        end
    end
    print(unit,if ok then "PASS" else "FAIL",table.concat(trace," -> "))
    if ok then passed+=1 end
end
print("Exits",passed,"/ 12")
assert(passed==12,"Inspect failed segments in Output")
