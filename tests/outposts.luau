-- Run the local dock builder over the actual twelve sets of parts shipped in Studio.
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
local levels={Gallery_A=2}
local signals={}
local map={WaitForChild=function(_,n)assert(n=="02_Outposts") return docks end}
function map:GetAttribute(k) return levels[k] end
function map:GetAttributeChangedSignal(k)
    signals[k]=signals[k] or event()
    return signals[k]
end
local function publish(unit,level)
    local key="Gallery_"..unit
    levels[key]=level
    signals[key].fire()
end
local env=table.clone(rb)
env.workspace={WaitForChild=function(_,name)
    assert(name=="LastCore")
    return map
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
mod.start({"Nhà thám hiểm","Nhà sưu tập","Thợ săn tinh tú","Bậc thầy quỹ đạo"})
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
        elseif p.Name=="Runway" then
            local spawn=base.Landing:FindFirstChildOfClass("SpawnLocation")
            local v=spawn.CFrame:PointToObjectSpace(p.CFrame.Position)
            assert(math.abs(math.abs(v.X)-9.1)<.01 and v.Z<=-8.99 and v.Z>=-32.41)
            assert(spawn.CFrame.LookVector:Dot(p.CFrame.ZVector)>.9999)
        elseif p.Name=="LandingRing" then
            local spawn=base.Landing:FindFirstChildOfClass("SpawnLocation")
            assert(math.abs((p.CFrame.Position-spawn.CFrame.Position).Magnitude-9.16)<.05)
        end
    end
end
for i=65,76 do assert(added["Dock_"..string.char(i)] and signs["Base_"..string.char(i)]) end
tick.fire(1/20)
local moved,total=0,0
for p,cf in rotors do
    total+=1
    if p.CFrame~=cf then
        moved+=1
        assert(p.Parent.Name=="Dock_A" or p.Parent.Name=="Dock_I")
    end
end
assert(moved==12 and total==72)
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
assert(gems("Dock_A")==2 and gems("Dock_B")==0)
publish("B",1)
assert(gems("Dock_A")==2 and gems("Dock_B")==1)
publish("A",nil)
assert(gems("Dock_A")==0 and gems("Dock_B")==1)
publish("B",0)
publish("A",4)
assert(gems("Dock_A")==4 and gems("Dock_B")==0)
local roof=trim.Base_A
roof.inWorld=false
roof.AncestryChanged.fire()
assert(added.Dock_A.dead)
publish("A",3)
local n=#created
roof.inWorld=true
docks.DescendantAdded.fire(roof)
assert(#created>n and gems("Dock_A")==3)
publish("A",nil)
assert(gems("Dock_A")==0)
for _,p in created do
    if p.Name=="CollectorTitle" and not p.Parent.Parent.Parent.dead then assert(p.Text=="") end
end
print("PASS: UI-12 simultaneous galleries, guest cleanup and changed tier during streaming")
n=#created
docks.DescendantAdded.fire(roof)
assert(#created==n)
print("PASS: docks A-L, spawn and locker alignment, non-colliding trim, proximity animation and streaming")
