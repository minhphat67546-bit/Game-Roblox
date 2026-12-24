-- #35. Paste into the client Command Bar during Play on an isolated Studio copy.
-- These test frames are detached. No UI is installed and no remote is fired.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Run on the Studio client only")
local player = game:GetService("Players").LocalPlayer
local scripts = assert(player:FindFirstChild("PlayerScripts"), "Wait for the client to load")
local art = require(assert(scripts:FindFirstChild("ItemModels")))
local gear = require(game:GetService("ReplicatedStorage"):WaitForChild("Gear"))
local frame = Instance.new("Frame")
local images, strips = 0, 0
for _, entry in ipairs(gear.collection) do
    local id = entry.row[5]
    assert(entry.code == "LC"..id and gear.byIcon[id] == entry, entry.code)
    local key = "Art_"..entry.code
    for _, turned in {false, true} do
        local w, h = if turned then 143 else 48, if turned then 48 else 143
        assert(art.thumbnail(frame, id, w, h+15, turned), key)
        local sprite = assert(frame:FindFirstChild(key), key)
        assert(sprite.Rotation == (if turned then 90 else 0), key)
        assert(sprite.Size.X.Offset > 0 and sprite.Size.Y.Offset > 0, key)
        if not turned then
            if sprite:IsA("ImageLabel") then
                images += 1
            else
                assert(sprite:IsA("Frame") and #sprite:GetChildren() > 0, key)
                strips += 1
                print("Fallback", key)
            end
        end
        frame:ClearAllChildren()
    end
    local shown = art.thumbnail(frame, id, 69, 84, false, true)
    if shown then
        assert(frame[key].ImageColor3 == Color3.fromHex("091128"), key)
    else
        assert(#frame:GetChildren() == 0, key)
    end
    frame:ClearAllChildren()
end
frame:Destroy()
assert(images + strips == 32)
print("PASS #35 thumbnail construction", images, "ImageLabel", strips, "fallback")
