-- Use the packed PNG buffers, simulating both outcomes of CreateEditableImage.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local r=require("@lune/roblox")
local decode=require("./base64")
local place=r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local rs=place.ReplicatedStorage
local source=fs.readFile("src/client/ItemModels.luau")
local swords=luau.load(place.StarterPlayer.StarterPlayerScripts.Swords.Source,{environment=r})()
local function loadArt(allowed,withSwords)
    local calls={}
    local services={
        Players={PlayerAdded={Connect=function() end},GetPlayers=function() return {} end},
        ReplicatedStorage={WaitForChild=function(_,name) return rs[name] end},
        EncodingService={Base64Decode=decode},
        AssetService={CreateEditableImage=function(_,options)
            assert(options.Size==r.Vector2.new(80,80))
            table.insert(calls,false)
            if not allowed then return nil end
            return {WritePixelsBuffer=function(_,origin,size,bytes)
                assert(origin==r.Vector2.zero and size==options.Size)
                assert(buffer.len(bytes)==80*80*4)
                calls[#calls]=buffer.tostring(bytes)
            end}
        end},
    }
    local env=table.clone(r)
    env.game={GetService=function(_,name) return services[name] end}
    env.script={Parent={WaitForChild=function(_,name) return name end}}
    env.require=function(name) return if withSwords~=false and name=="Swords" then swords else {} end
    env.Content={fromObject=function() return r.Content.fromObject(r.Instance.new("EditableImage")) end}
    return luau.load(source,{environment=env,debugName="ItemModels"})(),calls
end
for _,allowed in {true,false} do
    local art,calls=loadArt(allowed)
    local tile=r.Instance.new("Frame")
    assert(not art.thumbnail(tile,1,50,65,false))
    for id=48,79 do
        for _,turn in {false,true} do
            local w,h=if turn then 143 else 48,if turn then 48 else 143
            assert(art.thumbnail(tile,id,w,h+15,turn))
            local label=assert(tile:FindFirstChild("Art_LC"..id))
            local width,height=label.Size.X.Offset,label.Size.Y.Offset
            assert(label.Rotation==(if turn then 90 else 0))
            assert(width<=44 and height<=139 and width>0 and height>0)
            if id==48 or id==77 then assert(height>=90) end
            if allowed then
                assert(label:IsA("ImageLabel") and label.ImageContent~=r.Content.none)
                assert(label.ImageRectSize.X<80 and label.ImageRectSize.Y<80)
                assert(calls[#calls]==buffer.tostring(decode(nil,buffer.fromstring(rs.ItemArt["LC"..id].Value))))
            else
                assert(label:IsA("Frame") and #label:GetDescendants()<=32)
                local visible=false
                for _,row in label:GetChildren() do
                    for _,key in row.UIGradient.Transparency.Keypoints do
                        if key.Value<.25 then visible=true end
                    end
                end
                assert(visible)
            end
            tile:ClearAllChildren()
        end
    end
    assert(#calls==32)
    assert(art.thumbnail(tile,48,52,67,false,true)==allowed)
    assert(#calls==32)
    for id=14,17 do
        for _,turn in {false,true} do
            assert(art.thumbnail(tile,id,52,67,turn))
            local view=assert(tile:FindFirstChild("Art_Weapon"..id))
            assert(view:IsA("ViewportFrame") and not view.Active)
            assert(view.CurrentCamera and view.CurrentCamera:IsA("Camera") and view.CurrentCamera.Parent==view)
            assert(view.CurrentCamera.CFrame.Position.Z>0 and view:FindFirstChild("Display"..id))
            assert(view.Rotation==(if turn then 90 else 0))
            tile:ClearAllChildren()
        end
        assert(not art.thumbnail(tile,id,52,67,false,true) and #tile:GetChildren()==0)
    end
    assert(#calls==32)
end
local fallbackArt=loadArt(true,false)
local fallbackTile=r.Instance.new("Frame")
assert(not fallbackArt.thumbnail(fallbackTile,14,52,67,false) and #fallbackTile:GetChildren()==0)
assert(fallbackArt.thumbnail(fallbackTile,15,52,67,false) and fallbackTile:FindFirstChild("Art_Weapon15"))
print("PASS: LC48-79 original buffers, 3D weapon thumbnails (14-17), fitted rotated previews, cache and safe fallback")
