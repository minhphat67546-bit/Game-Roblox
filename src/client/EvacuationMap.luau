-- Presentation only. No route planning, squad inference, or boarding authority.
local Map={}
Map.action={Interact_Deploy="deploy",Interact_Gallery="gallery",Interact_Leaderboard="leaderboard",
    Interact_Market="shop",Interact_Return="return",Interact_Storage="persistentStorage",Interact_Workshop="upgrade"}
Map.stations={
    Interact_Deploy={"Triển khai","deploy","Vào trận"},
    Interact_Gallery={"Trưng bày","index","Mở Index"},
    Interact_Leaderboard={"Bảng xếp hạng"},
    Interact_Market={"Chợ","trade","Bán"},
    Interact_Return={"Khu tiếp nhận"},
    Interact_Storage={"Kho cá nhân","persistentStorage","Chuyển"},
    Interact_Workshop={"Xưởng nâng cấp","upgrade","Nâng cấp"},
}
function Map.nearest(markers,pos)
    local folder=markers:FindFirstChild("InteractPoints")
    if not folder or not pos then return nil end
    for name in Map.stations do
        local p=folder:FindFirstChild(name)
        if p and p:IsA("BasePart") then
            local d=p.CFrame:PointToObjectSpace(pos)
            local half=p.Size*.5
            if math.abs(d.X)<=half.X and math.abs(d.Z)<=half.Z and math.abs(d.Y)<=half.Y+2 then return name end
        end
    end
end
function Map.target(markers,s,now)
    if not s or s.phase~="raid" or not s.spawn or not s.extraction or not s.startsAt
        or now<s.startsAt+180 or now>=s.endsAt then return nil end
    local id="Extraction_"..s.extraction
    local zones=markers:FindFirstChild("ExtractionPoints")
    local points=markers:FindFirstChild("InteractPoints")
    local zone=zones and zones:FindFirstChild(id)
    local pin=points and points:FindFirstChild(id.."_Interact")
    if not zone or not pin or not pin:IsA("BasePart") then return nil end
    for _,part in {zone,pin} do
        if part:GetAttribute("AllowedSquad")~=s.spawn or part:GetAttribute("StationId")~=s.extraction then return nil end
    end
    return pin
end
function Map.project(markers,pos)
    local folder=markers:FindFirstChild("ExtractionPoints")
    local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
    if not folder then return nil end
    for _,id in {"A","B","C","D"} do
        local part=folder:FindFirstChild("Extraction_"..id)
        if not part or not part:IsA("BasePart") then return nil end
        local p=part.CFrame.Position
        minX,maxX=math.min(minX,p.X),math.max(maxX,p.X)
        minZ,maxZ=math.min(minZ,p.Z),math.max(maxZ,p.Z)
    end
    if minX>=maxX or minZ>=maxZ then return nil end
    return math.clamp(.1+.8*(pos.X-minX)/(maxX-minX),.06,.94),
        math.clamp(.1+.8*(pos.Z-minZ)/(maxZ-minZ),.06,.94)
end
return Map
