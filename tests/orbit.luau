-- Load the actual orbit art packed in the Studio file and exercise both render paths.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local place=rb.deserializePlace(fs.readFile("LastCore.rbxlx"))
local art=place.ReplicatedStorage.OrbitArt
local source=place.StarterPlayer.StarterPlayerScripts.Orbit.Source
assert(#art:GetChildren()==16 and place.Lighting.FogStart>1800)
local env=table.clone(rb)
local clock,step,drawn=0,nil,0
local objects={}
local function obj(class,parent)
    local t={ClassName=class,Parent=parent,PivotTo=function(self,cf) self.pivot=cf end}
    table.insert(objects,t)
    return t
end
local function waitFor(t)
    t.WaitForChild=function(self,n) return assert(self[n]) end
    return t
end
local sea={Name="SeaSurface",IsA=function()return true end}
local island={GetDescendants=function()return {sea} end,DescendantAdded={Connect=function()end}}
env.workspace=waitFor({CurrentCamera={CFrame=rb.CFrame.new(10,15,32)},LastCore=waitFor({["01_Island"]=island})})
env.os={clock=function()return clock end}
env.task={wait=function()end,spawn=function(fn)fn()end}
env.Instance={new=obj}
env.Random={new=function()return {NextNumber=function(_,a,b)return a and (a+b)/2 or .5 end}end}
env.Content={fromObject=function(i)return i end}
local lut={}
local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for i=1,#chars do lut[chars:byte(i)]=i-1 end
local function decode(_,buf)
    local str=buffer.tostring(buf)
    local out=buffer.create(#str/4*3-#str:match("=*$"))
    local n,bits,k=0,0,0
    for i=1,#str do
        local value=lut[str:byte(i)]
        if not value then break end
        n=n*64+value
        bits+=6
        if bits>=8 then
            bits-=8
            buffer.writeu8(out,k,bit32.rshift(n,bits))
            n=bit32.band(n,2^bits-1)
            k+=1
        end
    end
    return out
end
local services={
    ReplicatedStorage=waitFor({OrbitArt=art}),
    Lighting={GetSunDirection=function()return rb.Vector3.new(-1,.32,0).Unit end},
    RunService={BindToRenderStep=function(_,_,_,f)step=f end},
    EncodingService={
        Base64Decode=decode,
        DecompressBuffer=function(_,buf,method)
            assert(method==rb.Enum.CompressionAlgorithm.Zstd)
            return buffer.fromstring(serde.decompress("zstd",buffer.tostring(buf)))
        end,
    },
    AssetService={CreateEditableImage=function(_,opts)
        return {WritePixelsBuffer=function(_,_,size,data)
            assert(size==opts.Size and size.X%1==0 and size.X<=1024 and size.X*size.Y*4==buffer.len(data))
            drawn+=1
        end}
    end},
}
env.game={GetService=function(_,k)return services[k]end}
local orbit=luau.load(source,{environment=env,debugName="Orbit"})()
local function run()
    table.clear(objects)
    clock=0
    orbit.start()
    local earth,sky,panels=nil,nil,0
    for _,o in objects do
        if o.ClassName=="Part" then
            assert(o.Anchored and o.CanQuery==false and not o.CanCollide and not o.CanTouch and not o.CastShadow)
            assert(o.Size.X<=2048 and o.Size.Y<=2048)
        elseif o.ClassName=="SurfaceGui" then panels+=1 end
        if o.Name=="Earth" then earth=o end
        if o.Name=="LastCoreOrbit" then sky=o end
    end
    assert(panels==16 and sea.LocalTransparencyModifier==1)
    local prev=0
    for _,t in {0,5,75,180,600,1800} do
        clock=t
        local pos=rb.Vector3.new(87,21,-200+t*.1)
        env.workspace.CurrentCamera.CFrame=rb.CFrame.new(pos)
        step()
        local d=(earth.CFrame.Position-pos).Magnitude
        assert(sky.pivot.Position==pos and d>prev and d<930 and math.abs(d-orbit.flight(t))<.01)
        prev=d
    end
end
run()
assert(drawn==16,"Decoded "..drawn.." / 16")
print("PASS: 16 embedded Zstd textures, Earth retreat, camera follow and cosmetic hull")
services.AssetService.CreateEditableImage=function()return nil end
run()
assert(drawn==16)
print("PASS: orbit fallback without EditableImage")
