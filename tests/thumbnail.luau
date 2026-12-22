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
    local calls,swordBuilds={},0
    local trackedSwords={build=function(...)
        swordBuilds+=1
        return swords.build(...)
    end}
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
    env.require=function(name) return if withSwords~=false and name=="Swords" then trackedSwords else {} end
    env.Content={fromObject=function() return r.Content.fromObject(r.Instance.new("EditableImage")) end}
    return luau.load(source,{environment=env,debugName="ItemModels"})(),calls,function() return swordBuilds end
end
for _,allowed in {true,false} do
    local art,calls,getSwordBuilds=loadArt(allowed)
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
            local cam=assert(view:FindFirstChildOfClass("Camera"))
            assert(cam:IsA("Camera") and cam.Parent==view and cam.FieldOfView==28 and cam.CFrame.Position.Z>0)
            local display=assert(view:FindFirstChild("Display"..id))
            local hasPart=false
            for _,p in display:GetDescendants() do
                if p:IsA("BasePart") then hasPart=true assert(not p.CanCollide and p.Massless) end
            end
            assert(hasPart and view.Ambient==r.Color3.fromHex("B7CBE5") and view.LightDirection.Z<0)
            assert(view.Size.X.Offset==48 and view.Size.Y.Offset==48)
            assert(view.Rotation==(if turn then 90 else 0))
            tile:ClearAllChildren()
        end
        assert(not art.thumbnail(tile,id,52,67,false,true) and #tile:GetChildren()==0)
    end
    assert(getSwordBuilds()==1,"weapon template must cache without rebuilding Swords.build(1)")
    assert(#calls==32)
end
-- Also verify cloned ViewportFrame rebinds CurrentCamera to its own cloned Camera (not nil or template).
do
    local boundViews={}
    local function fakeInst(cls)
        local obj={ClassName=cls,Name=cls,children={},CFrame=r.CFrame.identity,Size=r.Vector3.new(1,2,1),
            IsA=function(s,k) return s.ClassName==k or (k=="BasePart" and (s.ClassName=="Part" or s.ClassName=="WedgePart")) end,
            FindFirstChild=function(s,n) for _,c in ipairs(s.children) do if c.Name==n then return c end end end,
            FindFirstChildOfClass=function(s,k) for _,c in ipairs(s.children) do if c.ClassName==k then return c end end end,
            GetDescendants=function(s)
                local out={}
                for _,c in ipairs(s.children) do
                    table.insert(out,c)
                    for _,d in ipairs(c:GetDescendants()) do table.insert(out,d) end
                end
                return out
            end,
            Destroy=function(s) s.Parent=nil end}
        function obj:Clone()
            local c=fakeInst(self.ClassName)
            c.Name=self.Name c.CFrame=self.CFrame c.Size=self.Size c.FieldOfView=self.FieldOfView
            for _,ch in ipairs(self.children) do ch:Clone().Parent=c end
            return c
        end
        local proxy=setmetatable({},{__index=obj,__newindex=function(s,k,v)
            if k=="Parent" then
                if obj.Parent and obj.Parent.children then
                    local idx=table.find(obj.Parent.children,s)
                    if idx then table.remove(obj.Parent.children,idx) end
                end
                if v and v.children then table.insert(v.children,s) end
            end
            obj[k]=v
            if cls=="ViewportFrame" and k=="CurrentCamera" then boundViews[s]=v end
        end})
        return proxy
    end
    local env2=table.clone(r)
    env2.Instance={new=fakeInst}
    env2.game={GetService=function(_,n)
        if n=="Players" then return {PlayerAdded={Connect=function() end},GetPlayers=function() return {} end} end
        if n=="ReplicatedStorage" then return {WaitForChild=function(_,k) return rs[k] end} end
        return {}
    end}
    env2.script={Parent={WaitForChild=function(_,n) return n end}}
    env2.require=function() return {} end
    local art2=luau.load(source,{environment=env2,debugName="ItemModelsCam"})()
    local host=fakeInst("Frame")
    assert(art2.thumbnail(host,15,52,67,false))
    local v1=assert(host:FindFirstChild("Art_Weapon15"))
    local c1=assert(v1:FindFirstChildOfClass("Camera"))
    assert(boundViews[v1]==c1 and c1.Parent==v1 and c1.CFrame.Position.Z>0,"cloned ViewportFrame must bind its own Camera")
end
local fallbackArt=loadArt(true,false)
local fallbackTile=r.Instance.new("Frame")
assert(not fallbackArt.thumbnail(fallbackTile,14,52,67,false) and #fallbackTile:GetChildren()==0)
assert(fallbackArt.thumbnail(fallbackTile,15,52,67,false) and fallbackTile:FindFirstChild("Art_Weapon15"))
print("PASS: LC48-79 original buffers, 3D weapon thumbnails (14-17), fitted rotated previews, cache and safe fallback")
