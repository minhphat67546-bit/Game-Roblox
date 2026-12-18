local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local map=place.Workspace.LastCore
local dest=require("@lune/process").args[1]
local data={}
local signatures={Hospital="Scanner",Harbour="Roller",Orchard="Water",PowerStation="Transformer",
    Apartments="Suitcase",Radio="HoloOrbit",FuelStop="Cockpit",Salvage="RobotArm"}
-- Sweep a 3x5x3 avatar along a marked approach in foundation coordinates.
-- Test in each obstacle's own axes, including the rotated room partitions.
local v=rb.Vector3.new
local function intersects(cf,size,a,b,radius)
    local start=cf:PointToObjectSpace(a)
    local delta=cf:VectorToObjectSpace(b-a)
    local lo,hi=0,1
    for i,axis in {"X","Y","Z"} do
        local u=({cf.XVector,cf.YVector,cf.ZVector})[i]
        local h=size[axis]/2+math.abs(u.X)*radius.X+math.abs(u.Y)*radius.Y+math.abs(u.Z)*radius.Z
        if math.abs(delta[axis])<.0001 then
            if math.abs(start[axis])>h then return false end
        else
            local t1=(-h-start[axis])/delta[axis]
            local t2=(h-start[axis])/delta[axis]
            lo=math.max(lo,math.min(t1,t2))
            hi=math.min(hi,math.max(t1,t2))
            if lo>hi then return false end
        end
    end
    return true
end
local function checkRoute(d,art,f,lid)
    local target=f:ToObjectSpace(lid.CFrame).Position
    local start,corner,stop=v(0,3.25,12),v(0,3.25,-9),v(target.X,3.25,-9)
    local radius=v(1.5,2.5,1.5)
    assert((stop-target).Magnitude<lid.OpenChest.MaxActivationDistance)
    local prompt=lid.OpenChest.ObjectText
    assert(not prompt:find("Rương cá nhân") and prompt:sub(-2)==lid.Parent.Name:sub(-2))
    for _,container in {d,art} do
        for _,part in container:GetDescendants() do
            if not part:IsA("BasePart") then continue end
            local cf=f:ToObjectSpace(part.CFrame)
            local reason=d.Name.."/"..lid.Parent.Name.." blocked by "..part.Name
            if part.CanCollide then
                assert(not intersects(cf,part.Size,start,corner,radius),reason)
                assert(not intersects(cf,part.Size,corner,stop,radius),reason)
            end
            if part.Parent~=lid.Parent and not part.Name:match("^Door") then
                -- Standing, lowered bodycam and an over-the-shoulder viewpoint.
                for _,eye in {v(0,2,0),v(0,.6,0),v(-math.sign(stop.X)*1.6,3,1.7)} do
                    assert(not intersects(cf,part.Size,stop+eye,target,v(0,0,0)),reason)
                end
            end
        end
    end
end
local styles={Hospital="MedCross",Harbour="Webbing",Orchard="Sprout",PowerStation="TerminalPin",
    Apartments="SuitcaseBelt",Radio="ServerBay",FuelStop="HammerHead",Salvage="RecyclerFin"}
local lids=0
for name,signature in signatures do
    local d=map["05_Districts"][name]
    local art=map.DistrictArt[name]
    local f=d.Foundation.CFrame

    assert(art[signature] and #art:GetDescendants()<=80 and art.Luminaire.RoomLight)
    for _,panel in {art.DoorLeft,art.DoorRight} do
        assert(panel.Anchored and not panel.CanCollide and not panel.CanQuery and panel.Transparency>.4)
        local pos=f:PointToObjectSpace(panel.CFrame.Position)
        assert(math.abs(math.abs(pos.X)-2.59)<.01 and math.abs(pos.Z-8)<.01)
    end
    local parts={}
    data[name]=parts
    local found=0
    local left,right=false,false
    for _,group in {art,d.Interior} do
        for _,p in group:GetDescendants() do
            if not p:IsA("BasePart") then continue end
            local cf=f:ToObjectSpace(p.CFrame)
            local pos=cf.Position
            if p.Name==styles[name] then
                assert(not p.CanCollide and not p.CanQuery and math.abs(pos.Z+14.4)<3)
                left=left or pos.X<0
                right=right or pos.X>0
            end
            if p.Name=="Lid" then
                assert(math.abs(math.abs(pos.X)-16.5)<.01 and math.abs(pos.Z+14.4)<.01 and p.OpenChest)
                checkRoute(d,art,f,p)
                found+=1
            end
            if p.CanCollide and group==art then
                assert(math.abs(pos.X)-p.Size.X/2>=4.9 and pos.Z-p.Size.Z/2>=-6.1)
            end
            if group==d.Interior and p.Name=="Screen" and p.Size.X==14 then
                assert(math.abs(math.abs(pos.X)-16)<.01 or math.abs(math.abs(pos.X)-21.5)<.01)
            end
            if dest then
                table.insert(parts,{n=p.Name,cf={cf:GetComponents()},s={p.Size.X,p.Size.Y,p.Size.Z},
                    c=p.Color:ToHex(),l=p.Material==rb.Enum.Material.Neon,ball=p.Shape==rb.Enum.PartType.Ball})
            end
        end
    end
    assert(found==2 and left and right,name)
    lids+=found
end
assert(#map.DistrictArt.Corona:GetChildren()==24)
for i=1,8 do
    local room=map["06_Foundry"][string.format("Sector_%02d",i)]
    local rotor=map.DistrictArt["Turbine"..i].Rotor
    local pos=room.BunkerFloor.CFrame:PointToObjectSpace(rotor.CFrame.Position)
    assert(not rotor.CanCollide and math.abs(pos.Z+11.15)<.01)
end
if dest then fs.writeFile(dest,require("@lune/serde").encode("json",data)) end
print("PASS: 8 district landmarks, clear central lanes, lighting budget and",lids,"unchanged loot positions")

-- Run the shipped client loop against real Parts with a movable simulated player.
local root={Position=rb.Vector3.zero}
local function wrap(t)
    t.WaitForChild=function(self,k)return self[k] end
    return t
end
local services={Players={LocalPlayer={Character=wrap({HumanoidRootPart=root})}},ReplicatedStorage=wrap({})}
services.Players.LocalPlayer.Character.FindFirstChild=services.Players.LocalPlayer.Character.WaitForChild
local signal={Connect=function()end}
local art={Parent=map,GetDescendants=function()return map.DistrictArt:GetDescendants()end,
    DescendantAdded=signal,DescendantRemoving=signal}
local world=wrap({LastCore=wrap({DistrictArt=art,GetAttributeChangedSignal=function()return signal end,GetAttribute=function()return 0 end}),CurrentCamera={CFrame=rb.CFrame.identity},GetServerTimeNow=function()return 4 end})
local worker
local env=table.clone(rb)
env.game={GetService=function(_,k)return services[k]end}
env.workspace=world
env.script={Parent=wrap({})}
env.Instance={new=function()return {} end}
env.require=function()return {radius=120,start=function()end,visit=function()end,titles={}} end
env.task={defer=function(fn) worker=coroutine.create(fn) end,wait=coroutine.yield}
local view=require("@lune/luau").load(place.StarterPlayer.StarterPlayerScripts.FieldView.Source,{environment=env})()
local room=map.DistrictArt.Hospital
local door=room.DoorLeft
local base=door.CFrame.Position
local scan=room.ScanLine.CFrame.Position
local function tick()
    for _=1,8 do assert(coroutine.resume(worker)) end
end
tick()
assert((door.CFrame.Position-base).Magnitude<.01)
root.Position=base
world.CurrentCamera.CFrame=rb.CFrame.new(base)
tick()
assert((door.CFrame.Position-base).Magnitude>5 and (room.ScanLine.CFrame.Position-scan).Magnitude>.1)
view.reduceMotion(true)
root.Position=rb.Vector3.zero
world.CurrentCamera.CFrame=rb.CFrame.identity
tick()
assert((door.CFrame.Position-base).Magnitude>5 and (room.ScanLine.CFrame.Position-scan).Magnitude<.01)
print("PASS: door approach, scan animation and motion reduction")
