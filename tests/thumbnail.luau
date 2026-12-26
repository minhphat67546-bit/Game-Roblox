-- Use the packed PNG buffers, simulating both outcomes of CreateEditableImage.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local r=require("@lune/roblox")
local decode=require("./base64")
local place=r.deserializePlace(fs.readFile("LastCore.rbxlx"))
local rs=place.ReplicatedStorage
local source=fs.readFile("src/client/ItemModels.luau")
local function loadArt(allowed,artFolder)
    local calls={}
    local services={
        Players={PlayerAdded={Connect=function() end},GetPlayers=function() return {} end},
        ReplicatedStorage={WaitForChild=function(_,name) return artFolder or rs[name] end},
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
    return luau.load(source,{environment=env,debugName="ItemModels"})(),calls,env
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

-- Exercise the UI adapter with the actual ItemModels implementation. Load the
-- same Collection rows and RGBA buffers that the client would see in Studio.
local style=luau.load(fs.readFile("src/client/PackStyle.luau"),{environment=table.clone(r)})()
local catalog=luau.load(rs.Collection.Source)()
local cfg={byIcon={},pix={}}
for _,entry in catalog do
    local id=entry.row[5]
    assert(entry.code=="LC"..id and not cfg.byIcon[id])
    cfg.byIcon[id]=entry
    cfg.pix[id]=entry.pix
end
local host=r.Instance.new("Frame")
for _,allowed in {true,false} do
    local art,calls=loadArt(allowed)
    local fallback
    local draw=style.itemRenderer(cfg,art,function(_,source) fallback=source end)
    for id=48,79 do
        local entry=assert(cfg.byIcon[id])
        for _,box in {{47,148,false},{148,47,true},{170,95,false},{52,52,true},{42,42,false}} do
            local w,h,rotated=table.unpack(box)
            host:ClearAllChildren()
            draw(host,id,entry.row[1],w,h,rotated,false)
            local sprite=assert(host:FindFirstChild("Art_"..entry.code),entry.code)
            assert(not fallback and sprite.BackgroundTransparency==1)
            local x,y=sprite.Size.X.Offset,sprite.Size.Y.Offset
            assert(sprite.Rotation==(rotated and 90 or 0))
            assert((if rotated then y<=w and x<=h else x<=w and y<=h))
            if allowed then
                local rect=sprite.ImageRectSize
                assert(math.abs(x*rect.Y-y*rect.X)<=math.max(rect.X,rect.Y))
            end
        end
        host:ClearAllChildren()
        draw(host,id,entry.row[1],170,95,false,true)
        if allowed then
            assert(host:GetChildren()[1].ImageColor3==r.Color3.fromHex("091128"))
        else
            assert(#host:GetChildren()==0 and fallback==entry.pix:gsub("%a","#"))
            fallback=nil
        end
    end
    assert(#calls==32)
end
do
    local partial=rs.ItemArt:Clone()
    partial.LC48:Destroy()
    local art=loadArt(true,partial)
    local pixels
    local draw=style.itemRenderer(cfg,art,function(_,src) pixels=src end)
    host:ClearAllChildren()
    draw(host,48,cfg.byIcon[48].row[1],52,52,false,false)
    assert(pixels==48 and #host:GetChildren()==0)
    draw(host,48,cfg.byIcon[48].row[1],52,52,false,true)
    assert(pixels==cfg.pix[48]:gsub("%a","#"))
    draw(host,49,cfg.byIcon[48].row[1],52,52,false,false)
    assert(host:FindFirstChild("MissingItemArt") and not host:FindFirstChild("Art_LC49"))
    host:ClearAllChildren()
    draw(host,49,cfg.byIcon[49].row[1],52,52,false,false)
    assert(host:FindFirstChild("Art_LC49"))
end
print("PASS: 32 collection IDs in UI, RGBA fit, rotation, masked, missing and mismatched art")

-- Run against the private copy produced by scripts/pack_item_ui.py.
local extra=rs:FindFirstChild("ExtraItemArt")
if table.find(require("@lune/process").args,"--extra") then assert(extra,"missing 44 PNG pack") end
if extra then
    local gear=luau.load(rs.Gear.Source,{environment={
        script={Parent={WaitForChild=function(_,name) return rs[name] end}},require=function(module) return if module==rs.Collection then catalog else {} end,
    }})()
    local _,calls,env=loadArt(true)
    local adapter=luau.load(fs.readFile("src/client/PackStyle.luau"),{environment=env})()
    local failed
    local function fallback(_,id) failed=id end
    local draw=adapter.itemRenderer(gear,{},fallback,rs)
    local seen={}
    local function verify(key,row,id)
        local packed=assert(extra:FindFirstChild(key))
        local encoded=assert(packed.Value:match("|([^|]+)$"))
        local raw=buffer.tostring(decode(nil,buffer.fromstring(encoded)))
        assert(not seen[raw],key)
        seen[raw]=key
        local before=#calls
        for _,turn in {false,true} do
            host:ClearAllChildren()
            draw(host,id,row[1],84,46,turn)
            local label=assert(host:FindFirstChild("Art_"..key),key)
            assert(label.ImageContent~=r.Content.none and label.Rotation==(if turn then 90 else 0))
            assert(label.Size.X.Offset==label.Size.Y.Offset and label.Size.X.Offset<=46)
            assert(#calls==before+1 and calls[#calls]==raw)
        end
    end
    for grade,rows in gear.items do
        for i,row in rows do verify("Gear.items["..grade.."]["..i.."]",row,row[5]) end
    end
    for i,row in gear.spec do verify("Gear.spec["..i.."]",row,row[5]) end
    for i,row in gear.weapons do verify("Gear.weapons["..i.."]",row,row[3]) end
    assert(#calls==44 and not failed)
    host:ClearAllChildren()
    draw(host,7,"Bộ lọc khí",52,52,false,true)
    assert(type(failed)=="string" and not failed:find("%a") and #host:GetChildren()==0)
    local copy=rs:Clone()
    copy.ExtraItemArt["Gear.items[2][3]"].Value=extra["Gear.items[2][4]"].Value
    failed=nil
    adapter.itemRenderer(gear,{},fallback,copy)(host,7,"Bộ lọc khí",52,52,false)
    assert(failed==7 and #calls==44)
    local _,denied,limited=loadArt(false)
    local low=luau.load(fs.readFile("src/client/PackStyle.luau"),{environment=limited})()
    local retry=low.itemRenderer(gear,{},fallback,rs)
    for _=1,2 do
        failed=nil
        retry(host,7,"Mô-tơ nhỏ",52,52,false)
        assert(failed==7 and #denied==1 and #host:GetChildren()==0)
    end
    print("PASS: 44 unique Gear images, icon 7, rotation, cache, hidden, swapped and denied")
end
