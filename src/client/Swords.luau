-- Local Y points to the tip. The origin is the centre of the grip.
-- Built from native solids so the rack also works without mesh permissions.
local Swords={}
local palettes={
    {"443332","80614B","98887A","BBBAB6","E9E3D8","261C18","4F3929"},
    {"152328","364340","647476","A2BABF","E2F9FF","55FF68","CDFF63"},
    {"102340","24507C","D4E7FF","1C91E3","67E8FF","13ECFF","DCFFFF"},
    {"201535","463164","83639D","541896","A347EA","CA52FF","FFC2FF"},
    {"703709","F79616","FFF2CC","E87608","FFC634","FFDE3E","FFFFC0"},
    {"190F1B","45222E","77515C","920F24","F33138","FF3126","FFAB66"},
}
function Swords.build(level)
    local c=assert(palettes[level])
    local model=Instance.new("Model")
    model.Name="SW0"..level
    local function part(name,x,y,w,h,d,color,angle,wedge)
        local p=Instance.new(wedge and "WedgePart" or "Part")
        p.Name=name
        p.Size=Vector3.new(wedge and d or w,wedge and w or h,wedge and h or d)
        local pose=CFrame.new(x,y,0)
        if wedge then
            -- Local +Z is the wide end of a wedge. Mirror across the centre line.
            pose*=CFrame.fromMatrix(Vector3.zero,Vector3.new(0,0,-wedge),Vector3.new(wedge,0,0),Vector3.new(0,-1,0))
        else pose*=CFrame.Angles(0,0,math.rad(angle or 0)) end
        p.CFrame=pose
        p.Color=Color3.fromHex(c[color])
        p.Material=if level>1 and color>=6 then Enum.Material.Neon else Enum.Material.Metal
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.Massless,p.CastShadow=true,false,false,false,true,false
        p.Parent=model
        return p
    end
    local function hex(name,y,r,d,tone)
        for angle=0,120,60 do part(name,0,y,r,1.732*r,d,tone,angle+30) end
    end
    local scrap=level==1
    local wings=level>=3
    local crystal=level>=4
    local red=level==6
    local top=2.65+level*.095
    local tip=crystal and .66 or .48
    local width=red and .26 or .196
    part("Grip",0,0,.157,.83,.155,1)
    for i=-2,2 do
        part("Wrap",0,i*.132,.194,.09,.19,scrap and 2 or level==5 and 3 or 2,scrap and 17 or 0)
        if not scrap then part("Contact",0,i*.132-.05,.16,.023,.17,6) end
    end
    hex("Pommel",-.416,red and .196 or .15,.212,1)
    part("Jewel",0,-.416,.128,.128,.23,scrap and 3 or 6,45)
    part("Blade",0,(top+.47)/2,width*2-.084,top-.47,.106,4)
    for _,side in {-1,1} do
        local function pair(name,x,y,w,h,d,tone,angle)
            part(name,x*side,y,w,h,d,tone,(angle or 0)*side)
        end
        part("Point",side*width*.5,top+tip*.5,width,tip,.098,side==1 and 4 or 5,0,side)
        pair("Edge",width-.022,(top+.47)/2,.044,top-.47,.07,5)
        if scrap then
            pair("Patch",.109,side==1 and 2.25 or .84,.186,.34,.135,2,-12)
            for _,dy in {-.1,.1} do
                pair("Rivet",.115,(side==1 and 2.25 or .84)+dy,.053,.053,.16,5,45)
            end
            pair("Chip",.141,side==1 and 1.39 or 1.91,.152,.021,.12,1,-36)
        else
            pair("Shoulder",.178,.932,.133,wings and .82 or .48,.174,1,-6)
            pair("Plating",.18,.955,.082,wings and .78 or .44,.188,3,-6)
            pair("Circuit",.185,.96,.033,.26,.20,6,-6)
        end
        if crystal then
            pair("Facet",width-.028,top-.16,.084,.38,.12,5,-10)
            pair("Vein",.089,top-.41,.023,.352,.14,6,-29)
            pair("Spur",.29,.48,.115,.93,.178,1,33)
            pair("SpurInset",.3,.48,.057,.796,.185,2,33)
        end
        if red then
            for j=1,3 do
                pair("Fracture",.11,1.38+.39*j+side*.139,.018,.30,.15,7,(-1)^j*43)
            end
            pair("Talon",.43,.56,.113,.92,.144,1,-35)
            pair("Talon",.366,.29,.108,.643,.14,2,60)
            pair("Fang",.114,-.43,.109,.281,.166,1,48)
        end
        local span=wings and .435 or .31
        local ang=wings and 20 or 0
        local y=wings and .548 or .48
        pair("Guard",span,y,span*1.42,.222,.243,1,ang)
        pair("GuardPlate",span,y,span*1.32,.162,.258,level==3 and 3 or 2,ang)
        pair("GuardLight",span,y,span*.75,.054,.27,scrap and 3 or 6,ang)
        pair("EndCap",span*1.61,wings and .648 or y,.086,.235,.28,scrap and 2 or 3,-19)
    end
    if not scrap then
        part("Channel",0,(top+.55)/2,.09,top-.55,.121,level==2 and 1 or 5)
        part("Conduit",0,(top+.55)/2,.041,top-.55,.139,6)
    end
    hex("Socket",.48,.266,.301,1)
    hex("Bezel",.48,.221,.321,3)
    hex("Reactor",.48,.167,.344,6)
    if level>=5 then
        local sun=part("Sun",0,.48,.177,.177,.39,7)
        sun.Shape=Enum.PartType.Ball
        for a=0,150,30 do part("Ray",0,.48,.016,.274,.352,7,a) end
    elseif not scrap then
        hex("Core",.48,.1,.367,7)
    end
    model.WorldPivot=CFrame.identity
    return model
end
return Swords
