-- Read-only. Run manually on a private GF05 copy, in the Studio Command Bar.
-- Output can contain private geometry. Keep it off Git.
local HttpService = game:GetService("HttpService")
local root = assert(workspace:FindFirstChild("LastCore"), "LastCore missing")
local outposts = assert(root:FindFirstChild("02_Outposts"), "02_Outposts missing")
local function vector(v)
    return {v.X, v.Y, v.Z}
end
local function bounds(frame, size)
    return {
        center = vector(frame.Position),
        size = vector(size),
        axisX = vector(frame.RightVector),
        axisZ = vector(-frame.LookVector),
    }
end

for n = 65, 76 do
    local letter = string.char(n)
    local base = outposts:FindFirstChild("Base_" .. letter)
    local landing = base and base:FindFirstChild("Landing")
    local spawnPart = landing and landing:FindFirstChild("Spawn_" .. letter)
    local row = {base = letter, placeVersion = game.PlaceVersion}
    if spawnPart and spawnPart:IsA("BasePart") then
        row.spawn = bounds(spawnPart.CFrame, spawnPart.Size)
    else
        row.missingSpawn = true
    end
    if landing and landing:IsA("Model") and landing:FindFirstChildWhichIsA("BasePart", true) then
        row.landingBounds = bounds(landing:GetBoundingBox())
    elseif landing and landing:IsA("BasePart") then
        row.landingBounds = bounds(landing.CFrame, landing.Size)
    end
    print(HttpService:JSONEncode(row))
end
