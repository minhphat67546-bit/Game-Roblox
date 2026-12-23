-- Use the packed PNG buffers, simulating both outcomes of CreateEditableImage.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local r=require("@lune/roblox")
local decode=require("./base64")
local place=r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local rs=place.ReplicatedStorage
local source=fs.readFile("src/client/ItemModels.luau")
local function loadArt(allowed)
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
    env.script={Parent={WaitForChild=function() end}}
    env.require=function() return {} end
    env.Content={fromObject=function() return r.Content.fromObject(r.Instance.new("EditableImage")) end}
    return luau.load(source,{environment=env,debugName="ItemModels"})(),calls
end
for _,allowed in {true,false} do
    local art,calls=loadArt(allowed)
    local tile=r.Instance.new("Frame")
    assert(not art.thumbnail(tile,1,50,65,false))
    for _,outside in {27,47,80} do assert(not art.thumbnail(tile,outside,50,65,false)) end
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
        -- Both Journal layouts use the same ID as the bag. Unknown
        -- entries must not leak the color image or tint the cached original.
        for _,size in {69,99} do
            assert(art.thumbnail(tile,id,size,size+15,false,true)==allowed)
            local masked=tile:FindFirstChild("Art_LC"..id)
            if allowed then
                assert(masked and masked.ImageColor3==r.Color3.fromHex("091128"))
            else
                assert(not masked and #tile:GetChildren()==0)
            end
            tile:ClearAllChildren()
            assert(art.thumbnail(tile,id,size,size+15,false,false))
            local known=assert(tile:FindFirstChild("Art_LC"..id))
            if allowed then assert(known.ImageColor3~=r.Color3.fromHex("091128")) end
            assert(known.Size.X.Offset<=size-4 and known.Size.Y.Offset<=size-4)
            tile:ClearAllChildren()
        end
    end
    assert(#calls==32)
    assert(art.thumbnail(tile,48,52,67,false,true)==allowed)
    assert(#calls==32)
end
print("PASS: LC48-79 original buffers, rotation, both Index sizes, masks, cache and bounded fallback")
