-- A single reusable foliage mesh for the entire city. Native crowns remain
-- visible on devices without enough editable memory or mesh permissions.
local Canopy={}
local function prototype()
    local assets=game:GetService("AssetService")
    local mesh=assert(assets:CreateEditableMesh())
    local rng=Random.new(1837)
    local v=Vector3.new
    local colors={}
    for i=1,16 do
        local k=.25+.75*i/16
        colors[i]=mesh:AddColor(Color3.new(k,k*.99,k*.95),1)
    end
    local function face(a,b,c,tint)
        local f=mesh:AddTriangle(a,b,c)
        local n=mesh:AddNormal()
        mesh:SetFaceNormals(f,{n,n,n})
        local col=colors[math.clamp(tint,1,16)]
        mesh:SetFaceColors(f,{col,col,col})
    end
    -- Tilted crowns of tightly overlapping leaves. Shorter lobes hang over
    -- the rim, so the silhouette changes as the player walks around a tree.
    local function lobe(x,y,z,w,h,d,tone)
        local base=v(x,y,z)
        local top=mesh:AddVertex(base+v(.12*w,h*.95,-.17*d))
        local bottom=mesh:AddVertex(base+v(-.06*w,-.55*h,.09*d))
        local belt,upper={},{}
        local a=rng:NextNumber()*math.pi
        for j=1,7 do
            local angle=a+j*math.pi*2/7
            local r=rng:NextNumber(.84,1.19)
            upper[j]=mesh:AddVertex(base+v(math.cos(angle+.24)*w*r*.75,rng:NextNumber(.39,.8)*h,math.sin(angle+.24)*d*r*.75))
            belt[j]=mesh:AddVertex(base+v(math.cos(angle)*w*r,rng:NextNumber(-.26,.29)*h,math.sin(angle)*d*r))
        end
        for j=1,7 do
            local u,t=belt[j],belt[j%7+1]
            local a,b=upper[j],upper[j%7+1]
            face(top,b,a,tone+rng:NextInteger(0,3))
            face(u,a,b,tone+rng:NextInteger(-2,2))
            face(u,b,t,tone+rng:NextInteger(-2,2))
            face(bottom,u,t,tone-rng:NextInteger(2,4))
        end
    end
    lobe(0,0,0,.41,.43,.4,11)
    for j=1,8 do
        local a=j*math.pi/4
        local x,z=math.cos(a),math.sin(a)
        local r=rng:NextNumber(.25,.39)
        lobe(r*x,rng:NextNumber(-.13,.08),r*z,rng:NextNumber(.18,.28),
            rng:NextNumber(.29,.48),rng:NextNumber(.15,.27),rng:NextInteger(12,15))
    end
    lobe(.08,.24,.05,.28,.27,.29,15)
    -- Small sprays break up the outline between large clusters.
    for j=1,14 do
        local a=j*math.pi/7
        local radial=v(math.cos(a),0,math.sin(a))
        local tangent=v(-radial.Z,0,radial.X)
        local origin=radial*.36+v(0,rng:NextNumber(-.04,.18),0)
        local tip=origin+radial*rng:NextNumber(.15,.28)+v(0,rng:NextNumber(-.31,.21),0)
        local b=mesh:AddVertex(origin)
        local e=mesh:AddVertex(tip)
        local mid=origin:Lerp(tip,.51)+v(0,.045,0)
        local l=mesh:AddVertex(mid+tangent*.069)
        local r=mesh:AddVertex(mid-tangent*.069)
        face(b,l,e,15)
        face(b,e,r,12)
    end
    local part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
    part.Name="Canopy"
    part.Anchored=true
    part.CanCollide=false
    part.CanTouch=false
    part.CanQuery=false
    part.CastShadow=true
    part.Material=Enum.Material.SmoothPlastic
    Canopy.mesh=mesh
    return part
end

function Canopy.start(map)
    local ok,source=pcall(prototype)
    if not ok then return end
    local count=0
    for _,o in map:GetDescendants() do
        if o.Name=="LeafPad" and o:IsA("BasePart") then
            local leaves=source:Clone()
            leaves.Size=o.Size*Vector3.new(1.15,1.09,1.12)
            leaves.CFrame=o.CFrame
            leaves.Color=o.Color
            leaves.Parent=o
            o.LocalTransparencyModifier=1
            count+=1
            if count%55==0 then task.wait() end
        end
    end
    source:Destroy()
end
return Canopy
