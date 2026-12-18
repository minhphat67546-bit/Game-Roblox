-- Run the local dock builder over the actual eight sets of parts shipped in Studio.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local source=place.StarterPlayer.StarterPlayerScripts.Outposts.Source
local bases=place.Workspace.LastCore["02_Outposts"]
local parts,created,trim,added={},{},{},{}
local function event()
    local handlers={}
    return {
        Connect=function(_,f) table.insert(handlers,f) end,
        fire=function(...) for _,fn in handlers do fn(...) end end,
    }
end
for _,p in bases:GetDescendants() do
    if not p:IsA("BasePart") then continue end
    local item={Name=p.Name,Color=p.Color,Size=p.Size,CFrame=p.CFrame,Material=p.Material,Parent=p.Parent,
        IsA=function(_,k)return k=="BasePart" end, AncestryChanged=event(),
        IsDescendantOf=function(self) return self.inWorld end,inWorld=true}
    if p.Name=="Trim" then trim[p.Parent.Parent.Name]=item end
    table.insert(parts,item)
end
local tick=event()
local docks={GetDescendants=function()return parts end,DescendantAdded=event()}
local env=table.clone(rb)
env.workspace={WaitForChild=function(_,name)
    assert(name=="LastCore")
    return {WaitForChild=function(_,n)assert(n=="02_Outposts") return docks end}
end, CurrentCamera={CFrame=rb.CFrame.new(0,7,-300)}}
env.game={GetService=function()return {Heartbeat=tick} end}
env.os={clock=function()return 1 end}
env.task={wait=function()end}
env.Instance={new=function(class,parent)
    local p={ClassName=class,Parent=parent,Destroy=function(self)self.dead=true end}
    table.insert(created,p)
    return p
end}
local mod=luau.load(source,{environment=env,debugName="Outposts"})()
mod.start()
local rotors,signs={},{}
for _,p in created do
    if p.ClassName=="Model" then
        assert(not added[p.Name])
        added[p.Name]=p
    elseif p.ClassName=="Part" then
        assert(p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide)
        local base=bases[p.Parent.Name:gsub("Dock","Base")]
        if p.Name=="DockID" then
            signs[base.Name]=true
            assert(p.CFrame.Position.Y-p.Size.Y*.5>17.45)
        elseif p.Name=="Navigation" then
            assert((p.CFrame.Position-base.Shelter.Store.CFrame.Position).Magnitude<7)
        elseif p.Name=="RotorBlade" then
            rotors[p]=p.CFrame
        elseif p.Name=="LandingRing" then
            local spawn=base.Landing:FindFirstChildOfClass("SpawnLocation")
            assert(math.abs((p.CFrame.Position-spawn.CFrame.Position).Magnitude-9.16)<.05)
        end
    end
end
for i=65,72 do assert(added["Dock_"..string.char(i)] and signs["Base_"..string.char(i)]) end
tick.fire(1/20)
local moved,total=0,0
for p,cf in rotors do
    total+=1
    if p.CFrame~=cf then
        moved+=1
        assert(p.Parent.Name=="Dock_A")
    end
end
assert(moved==6 and total==48)
local function gems(unit)
    local count=0
    for _,p in created do
        if p.Name=="CollectionGem" and p.Parent.Name==unit and not p.Parent.dead and p.Transparency==0 then
            assert(not p.CanCollide and not p.CanQuery and not p.CanTouch)
            count+=1
        end
    end
    return count
end
local function lamp(letter)
    for _,p in created do
        if p.Name=="FirstDelivery" and not p.Parent.dead and p.Parent.Name=="Dock_"..letter then
            return p.Material==rb.Enum.Material.Neon
        end
    end
    error("missing lamp")
end
assert(not lamp("A"))
mod.award("A",0,"",true)
assert(lamp("A") and not lamp("B"))
mod.award("A",2,"Nhà sưu tập",true)
assert(gems("Dock_A")==2 and gems("Dock_B")==0)
mod.award("B",1,"Nhà thám hiểm")
assert(gems("Dock_A")==0 and gems("Dock_B")==1)
assert(not lamp("A"))
mod.award("A",4,"Bậc thầy quỹ đạo",true)
assert(gems("Dock_A")==4 and gems("Dock_B")==0)
local roof=trim.Base_A
roof.inWorld=false
roof.AncestryChanged.fire()
assert(added.Dock_A.dead)
local n=#created
roof.inWorld=true
docks.DescendantAdded.fire(roof)
assert(#created>n and gems("Dock_A")==4 and lamp("A"))
n=#created
docks.DescendantAdded.fire(roof)
assert(#created==n)
print("PASS: docks A-H, spawn and locker alignment, non-colliding trim, proximity animation and streaming")

local function visible(letter,name)
    local n=0
    for _,part in created do
        if part.Name==name and part.Parent.Name=="Dock_"..letter and not part.Parent.dead and part.Transparency==0 then
            assert(not part.CanCollide and not part.CanTouch and not part.CanQuery)
            n+=1
        end
    end
    return n
end
mod.visit("B",2,"Nhà sưu tập")
assert(gems("Dock_B")==2 and not lamp("B"))
mod.award("A",1,"Nhà thám hiểm",true,1,false)
assert(visible("A","Workbench")==0)
mod.award("A",1,"Nhà thám hiểm",true,2,false)
assert(visible("A","Workbench")==1 and visible("A","RobotDock")==0)
mod.award("A",1,"Nhà thám hiểm",true,3,true)
assert(visible("A","RobotDock")==1 and visible("A","PowerRail")==2 and visible("A","DockTool")==2)
mod.award("A",1,"Nhà thám hiểm",true,4,true)
assert(visible("A","TrophyStar")==3 and gems("Dock_B")==2)
mod.visit("B",0,"")
mod.award("C",1,"Nhà thám hiểm",true,4,true)
assert(gems("Dock_B")==0 and visible("A","Workbench")==0 and visible("A","TrophyStar")==0)
assert(visible("C","TrophyStar")==3 and visible("C","PowerRail")==2)
print("PASS: local base tiers and power, visitor gallery and owner cleanup")
