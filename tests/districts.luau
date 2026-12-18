local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local map=place.Workspace.LastCore
local dest=require("@lune/process").args[1]
local data={}
local signatures={Hospital="Scanner",Harbour="Roller",Orchard="Water",PowerStation="Transformer",
    Apartments="Suitcase",Radio="HoloOrbit",FuelStop="Cockpit",Salvage="RobotArm"}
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
    for _,group in {art,d.Interior} do
        for _,p in group:GetDescendants() do
            if not p:IsA("BasePart") then continue end
            local cf=f:ToObjectSpace(p.CFrame)
            local pos=cf.Position
            if p.Name=="Lid" then
                assert(math.abs(math.abs(pos.X)-16.5)<.01 and math.abs(pos.Z+14.4)<.01 and p.OpenChest)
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
    assert(found==2)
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
local world=wrap({LastCore=wrap({DistrictArt=art}),CurrentCamera={CFrame=rb.CFrame.identity},GetServerTimeNow=function()return 4 end})
local worker
local env=table.clone(rb)
env.game={GetService=function(_,k)return services[k]end}
env.workspace=world
env.script={Parent=wrap({})}
env.Instance={new=function()return {} end}
env.require=function()return {radius=120,start=function()end} end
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
