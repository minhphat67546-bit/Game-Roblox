local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local module=place.StarterPlayer.StarterPlayerScripts.Swords
local S=luau.load(module.Source,{environment=rb})()
local out={}
for _,i in {1,6,2,3,4,5} do
    local m=S.build(i)
    local parts={}
    out[i]=parts
    assert(m.Grip.CFrame.Position.Magnitude<.001 and m.WorldPivot.Position.Magnitude<.001)
    for _,p in m:GetChildren() do
        assert(p.Anchored and p.Massless and not p.CanCollide and not p.CanQuery and not p.CanTouch)
        table.insert(parts,{cf={p.CFrame:GetComponents()},s={p.Size.X,p.Size.Y,p.Size.Z},
            color=p.Color:ToHex(),neon=p.Material==rb.Enum.Material.Neon,wedge=p:IsA("WedgePart"),ball=p.Name=="Sun"})
    end
    assert(#parts<=90 and m.Point and m.Reactor and m.Pommel)
    print("SW0"..i,#parts)
end
local dest=require("@lune/process").args[1]
if dest then fs.writeFile(dest,require("@lune/serde").encode("json",out)) end
print("PASS: six native sword models, shared grip, part budget and collision flags")
