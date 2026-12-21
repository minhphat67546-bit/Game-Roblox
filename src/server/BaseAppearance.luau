-- Server-owned roof additions. Level one is the original shelter. Keep the
-- front ID, rear residential block and all interactive parts untouched.
local Appearance={}
local steel=Color3.fromHex("395878")
local white=Color3.fromHex("DBECF6")
local dark=Color3.fromHex("132841")
local warm=Color3.fromHex("FFCC79")
local neon=Enum.Material.Neon

local function build(trim,level)
    local model=Instance.new("Model")
    model.Name="VaultArchitecture"
    model:SetAttribute("Level",level)
    local origin=trim.CFrame*CFrame.new(0,-16.8,0)
    local accent=trim.Color
    local function panel(name,x,y,z,w,h,d,color,material,tilt)
        local part=Instance.new("Part")
        part.Name=name
        part.Anchored=true
        part.CanCollide,part.CanTouch,part.CanQuery=false,false,false
        part.CastShadow=false
        part.Size=Vector3.new(w,h,d)
        part.Color=color
        part.Material=material or Enum.Material.Metal
        part.CFrame=origin*CFrame.new(x,y,z)*CFrame.Angles(0,0,tilt or 0)
        part.Parent=model
        return part
    end
    local function glow(source,range)
        local lamp=Instance.new("PointLight")
        lamp.Color=source.Color
        lamp.Brightness=1.15
        lamp.Range=range
        lamp.Shadows=false
        lamp.Parent=source
    end

    for _,s in {-1,1} do
        -- Level 2: overhanging split canopy with armoured side cheeks.
        local x=s*16
        panel("Eave",x,15,11,13.5,1.6,5,steel)
        panel("Cladding",x,15.1,13.6,13.8,1.4,.45,white)
        panel("EndCap",s*22,14.6,11,2.4,3.8,5.6,dark,nil,-s*.24)
        glow(panel("Downlight",x,14.12,12.7,9,.22,.95,accent,neon),13)
        panel("RoofWing",x,19.2,-2.7,14,3.6,7,steel)
        panel("Ridge",x,21.2,-2.7,14.6,.7,7.4,white,nil,s*.09)
        if level>=3 then
            -- Glazed twin upper storeys, set behind the existing fins.
            panel("Gallery",x,25,-2.7,12,8,6,dark)
            panel("WindowBay",x,25,.4,11,4.7,.4,accent,neon)
            for j=-1,1 do
                panel("Mullion",x+3*j,25,.7,.54,5.5,.45,steel)
            end
            panel("Cornice",x,29.4,-2.7,14.5,1.2,7.4,white)
            glow(panel("RoofBand",x,29.35,1.1,13,.42,.24,warm,neon),10)
        end
        if level>=4 then
            panel("PylonCap",x,31.6,-2.7,7,3.4,6,steel)
            panel("Crest",s*8.7,36,-2.7,19,1.6,7.2,white,nil,-s*.25)
            panel("CrestLight",s*8.7,36,1,19,.5,.32,accent,neon,-s*.25)
        end
    end
    if level>=4 then
        -- Bridge above the circular identifier (top at Y=30.65).
        panel("Skybridge",0,33.2,-2.7,36,2.9,6.8,dark)
        panel("Clerestory",0,35.6,-2.7,17,3.1,5.8,steel)
        panel("Lantern",0,39,-2.7,5,3,5,dark)
        glow(panel("Beacon",0,40.8,-2.7,4.8,1,4.8,warm,neon),16)
    end
    return model
end

function Appearance.new(base)
    local trim=base:WaitForChild("Shelter"):WaitForChild("Trim")
    local current,level=nil,1
    return function(nextLevel)
        if nextLevel==level then return end
        local replacement=if nextLevel>1 then build(trim,nextLevel) else nil
        if current then current:Destroy() end
        current,level=replacement,nextLevel
        if current then current.Parent=base end
    end
end
return Appearance
