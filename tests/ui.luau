-- Run the packaged LocalScript with a small GUI tree. Exercise real button
-- callbacks on both form factors. This does not simulate fonts or 3D rendering.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local args=require("@lune/process").args
local packaged=args[1]=="--packaged"
local noAtlas=table.find(args,"--no-atlas")~=nil
local dump=args[1+(packaged and 1 or 0)+(noAtlas and 1 or 0)]
local evac=args[1]=="--evacuation-place"
local place=r.deserializePlace(fs.readFile(if evac then args[2] else "LastCore.rbxlx"))
local extra=place.ReplicatedStorage:FindFirstChild("ExtraItemArt")
local client=place.StarterPlayer.StarterPlayerScripts
if evac then client=client.FinalEvacuationUI end
-- Compare the exact UI modules under review. Never write back to the place.
local replaced=0
for _,name in {"FlightHUD","LootHUD","PackStyle","PackMenu","PackLayout","Journal","TradeUI","LootFeedback"} do
    local path="src/client/"..name..(name=="LootHUD" and ".client" or "")..".luau"
    if evac and name=="LootHUD" then path="evacuation/"..path end
    local source=fs.readFile(path)
    if client[name].Source~=source then
        assert(not packaged and not evac,"Stale packaged UI: "..path)
        client[name].Source=source
        replaced+=1
    end
end
print(if replaced==0 then "PACKAGED UI: all eight modules match" else "SOURCE UI: "..replaced.." modules updated in memory only")
local E=r.Enum
local function signal(activation)
    local handlers={}
    return {Connect=function(_,f)
        table.insert(handlers,f)
        return {Disconnect=function() table.remove(handlers,assert(table.find(handlers,f))) end}
    end,clear=function() table.clear(handlers) end,count=function() return #handlers end,fire=function(...)
        if activation then
            -- Adversarial order: a redraw can disconnect earlier listeners.
            for i=#handlers,1,-1 do
                if handlers[i] then handlers[i](...) end
            end
        else
            for _,f in ipairs(handlers) do f(...) end
        end
    end}
end
local function wrap(p)
    return {FindFirstChild=function(_,name)if name~="UIClickSFX" then return p[name] end end,WaitForChild=function(_,name)return assert(p[name],name) end}
end
local clickCount=0
local screen,resize,now=nil,signal(),0
local function new(class,parent)
    local props={ClassName=class,Name=class,children={},Activated=signal(true),InputBegan=signal(),InputEnded=signal(),MouseLeave=signal(),
        AbsolutePosition=r.Vector2.zero,AbsoluteSize=r.Vector2.new(1120,684),Destroying=signal(),
        Visible=true,BackgroundTransparency=0,ZIndex=1}
    local t=setmetatable({},{
        __index=props,
        __newindex=function(self,k,v)
            if k=="Parent" then
                if props.Parent then
                    local old=props.Parent.children
                    table.remove(old,assert(table.find(old,self)))
                end
                if v then table.insert(v.children,self) end
            end
            props[k]=v
        end,
    })
    if evac then
        function t:WaitForChild(id) return assert(self:FindFirstChild(id),id) end
        if class=="BindableEvent" then t.Event=signal() t.Fire=function(_,p)t.Event.fire(p)end end
    end
    if class=="Sound" then
        t.Ended=signal()
        t.IsLoaded=true
        function t:Play()
            if self.Name:match("^ArkUIClick") then clickCount+=1 end
            self.IsPlaying=true self.IsLoaded=true
        end
        function t:Pause() self.IsPlaying=false end
        function t:Resume() self.IsPlaying=true end
        function t:Stop() self.IsPlaying=false end
    end
    t.DescendantAdded=signal()
    function t:IsA(kind) return self.ClassName==kind or (kind=="GuiButton" and self.ClassName=="TextButton") end
    function t:GetChildren() return self.children end
    function t:GetDescendants()
        local all={}
        for _,child in ipairs(self.children) do
            table.insert(all,child)
            for _,o in ipairs(child:GetDescendants()) do table.insert(all,o) end
        end
        return all
    end
    function t:FindFirstChild(name,recursive)
        for _,child in ipairs(self.children) do if child.Name==name then return child end end
        if recursive then
            for _,child in self.children do
                local result=child:FindFirstChild(name,true)
                if result then return result end
            end
        end
    end
    function t:FindFirstChildOfClass(kind)
        for _,child in self.children do if child.ClassName==kind then return child end end
    end
    function t:GetPropertyChangedSignal(prop)
        if prop=="TextBounds" then
            t.measured=t.measured or signal()
            return t.measured
        end
        if prop=="IsLoaded" then
            t.loaded=t.loaded or signal()
            return t.loaded
        end
        return resize
    end
    function t:Destroy() self.Activated.clear() self:ClearAllChildren() self.Parent=nil end
    function t:ClearAllChildren()
        while #self.children>0 do self.children[#self.children]:Destroy() end
    end
    function t:GetAttribute(key) return props[key] end
    function t:SetAttribute(key,value) props[key]=value end
    if class=="ScreenGui" then screen=t end
    t.Parent=parent
    return t
end
local net={OnClientEvent=signal()}
function net:FireServer(op,cmd,seq) self.op=op self.cmd=cmd self.seq=seq end
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),
    LastInputTypeChanged=signal(),
    WindowFocusReleased=signal(),GetFocusedTextBox=function()return nil end}
local touchChanged=signal()
function input:GetPropertyChangedSignal(name)
    assert(name=="TouchEnabled")
    return touchChanged
end
local function setTouch(value)
    if input.TouchEnabled==value then return end
    input.TouchEnabled=value
    touchChanged.fire()
end
local playerGui=new("PlayerGui")
local flip=signal()
function playerGui:GetPropertyChangedSignal(property)
    assert(property=="CurrentScreenOrientation")
    return flip
end
local notch,rightNotch,top=0,0,36
local topLeft=215
local listEnabled=true
local starter={}
function starter:GetCoreGuiEnabled(kind)
    assert(kind==E.CoreGuiType.PlayerList)
    return listEnabled
end
function starter:SetCoreGuiEnabled(kind,enabled)
    assert(kind==E.CoreGuiType.PlayerList)
    listEnabled=enabled
end
local services={
    StarterGui=starter,Players={LocalPlayer=wrap({PlayerGui=playerGui})},
    UserInputService=input,ProximityPromptService={},GuiService={GetInsetArea=function(_,kind)
        assert(kind==E.ScreenInsets.TopbarSafeInsets)
        return r.Rect.new(topLeft,-top,screen.AbsoluteSize.X,0)
    end,GetGuiInset=function()return r.Vector2.new(0,top),r.Vector2.zero end},
    ReplicatedStorage=wrap({ExtraItemArt=extra,PackArt=place.ReplicatedStorage.PackArt,LastCoreEvents=net,Gear=place.ReplicatedStorage.Gear,SlotGrid=place.ReplicatedStorage.SlotGrid}),
    RunService={RenderStepped=signal()},SoundService=new("SoundService"),
    TweenService={Create=function() return {Play=function()end} end},
}
function services.SoundService:PlayLocalSound(click) assert(click.SoundId=="rbxassetid://111174530730534") end
services.Workspace=new("Workspace")
function services.ReplicatedStorage:GetChildren() return {} end
-- Validate outside the production pcall so an absent checkout asset cannot
-- masquerade as an allocation failure. Recompression must preserve every pixel.
local decode=require("./base64")
local function pixels(zstd)
    local raw=serde.decompress("zstd",zstd)
    assert(#raw==512*320*4,"Invalid PackArt RGBA dimensions")
    assert(serde.hash("sha256",raw)=="3933d76ee31ed8c88d6d7ba6d4668eff1f9bc0f6addf44a76e5f7af62e2dbbde","PackArt pixels differ from the Ark atlas")
    return raw
end
local embedded=place.ReplicatedStorage.PackArt.Value:gsub("%s","")
local canonical=pixels(buffer.tostring(decode(nil,buffer.fromstring(embedded))))
if fs.isFile("assets/ui/Pack.zst") then assert(pixels(fs.readFile("assets/ui/Pack.zst"))==canonical) end
local atlases,attempts=0,0
local ptptWrites=0
local ptptHash="9b8fc9264eb511a294c2a7fcffb6bac97bd642afbc9cf583a5b47316cb015d56"
services.EncodingService={Base64Decode=require("./base64"),DecompressBuffer=function(_,data,method)
    assert(method==E.CompressionAlgorithm.Zstd)
    local packed=buffer.tostring(data)
    local raw=serde.decompress("zstd",packed)
    if #raw==357*414*4 then
        assert(serde.hash("sha256",raw)==ptptHash)
        return buffer.fromstring(raw)
    end
    return buffer.fromstring(pixels(packed))
end}
services.AssetService={CreateEditableImage=function(_,options)
    if options.Size==r.Vector2.new(357,414) then
        if noAtlas then return nil end
        return {WritePixelsBuffer=function(_,_,size,data)
            assert(options.Size==size and serde.hash("sha256",buffer.tostring(data))==ptptHash)
            ptptWrites+=1
        end}
    end
    if options.Size==r.Vector2.new(80,80) then
        if noAtlas then return nil end
        return {WritePixelsBuffer=function(self,_,_,data)
            assert(buffer.len(data)==25600)
            self.hash=serde.hash("sha256",buffer.tostring(data))
        end}
    end
    attempts+=1
    if noAtlas then return nil end
    return {WritePixelsBuffer=function(_,_,size,data)
        assert(options.Size==size and buffer.len(data)==size.X*size.Y*4)
        assert(buffer.tostring(data)==canonical)
        atlases+=1
    end}
end}
local mockMap={GetDescendants=function()return {} end,DescendantAdded=signal()}
local env=table.clone(r)
env.Instance={new=new}
env.Content={fromObject=function(image)return image end}
env.TweenInfo={new=function() return {} end}
env.workspace=wrap({LastCore=mockMap,
    LastCoreDrops={GetChildren=function()return {} end,ChildAdded=signal()}})
env.workspace.DescendantAdded=signal()
env.workspace.GetServerTimeNow=function()return now end
env.game={GetService=function(_,name) return services[name] end}
local deferred={}
env.task={spawn=function()end,delay=function()end,defer=function(fn) table.insert(deferred,fn) end}
env.os={clock=function()return now end}
local cache={
    [evac and "unusedFieldView" or client.FieldView]={reduceMotion=function()end,weather=function()end},
    [client.ItemModels]={model=function(id)
        assert(id>=14 and id<=17)
        local model=new("Model")
        model.Name="Display"..id
        function model:GetBoundingBox() return r.CFrame.new(0,1,0),r.Vector3.new(1,4,1) end
        function model:GetPivot() return r.CFrame.identity end
        function model:PivotTo(pose) self.pose=pose end
        return model
    end,reduceMotion=function() end,previewSword=function(_,id)
        assert(id>=1 and id<=6)
        return function(orbit,dt) assert(orbit:step(dt)>0) end
    end,thumbnail=function(parent,id,w,h,rotated,silhouette)
        if id<48 then return false end
        local f=new("ImageLabel",parent)
        f.Name="Art_LC"..id
        f.icon=id
        f.silhouette=silhouette
        f.BackgroundTransparency=1
        f.Position=r.UDim2.fromOffset(w/2,(h-15)/2)
        f.AnchorPoint=r.Vector2.new(.5,.5)
        local side=math.min(w-4,h-14)
        f.Size=r.UDim2.fromOffset(side,side)
        f.Rotation=rotated and 90 or 0
        return true
    end},
}
env.require=function(obj)
    if not cache[obj] then
        local scope=table.clone(env)
        scope.script={Parent=wrap(obj.Parent)}
        if evac then
            scope.script.Parent.Name=obj.Parent.Name
            scope.script.Parent.FindFirstChild=function(_,key)return obj.Parent:FindFirstChild(key) end
            local path=(obj.Parent==client and "src/client/" or "src/shared/")..obj.Name
            if obj.Name=="LootHUD" or obj.Name:match("^Evacuation") then path="evacuation/"..path end
            assert(obj.Source==fs.readFile(path..(obj.Name=="LootHUD" and ".client" or "")..".luau"),obj.Name)
        end
        cache[obj]=luau.load(obj.Source,{debugName=obj.Name,environment=scope})()
    end
    return cache[obj]
end
if evac then
    services.RunService.IsStudio=function() return false end
    services.Players.LocalPlayer.Character=nil
    env.workspace=wrap({Map=wrap({GameplayMarkers=place.Workspace.Map.GameplayMarkers})})
    env.workspace.GetServerTimeNow=function()return now end
end
local cfg=env.require(place.ReplicatedStorage.Gear)
env.require(client.LootHUD)
assert(screen.ScreenInsets==E.ScreenInsets.CoreUISafeInsets and screen.ClipToDeviceSafeArea)
assert(screen.SafeAreaCompatibility==E.SafeAreaCompatibility.None)
local function color(c)
    if c then return "#"..c:ToHex() end
    return "#FFFFFF"
end
local function layout(obj,x,y,w,h,scale,out)
    if not obj.Visible then return end
    local parentScale=scale
    for _,f in ipairs(obj.children) do
        if f.ClassName=="UIScale" then scale*=f.Scale end
    end
    if obj.Size then
        local pos,sz=obj.Position,obj.Size
        x+=w*pos.X.Scale+parentScale*pos.X.Offset
        y+=h*pos.Y.Scale+parentScale*pos.Y.Offset
        w=(w*sz.X.Scale+parentScale*sz.X.Offset)*scale/parentScale
        h=(h*sz.Y.Scale+parentScale*sz.Y.Offset)*scale/parentScale
        if obj.AnchorPoint then x-=w*obj.AnchorPoint.X y-=h*obj.AnchorPoint.Y end
        obj.AbsolutePosition=r.Vector2.new(x,y)
        obj.AbsoluteSize=r.Vector2.new(w,h)
        if input.TouchEnabled and obj.Text then
            assert(not obj.Text:match("%[%u%]"),"touch shortcut "..obj.Text)
        end
        if obj.ClassName=="TextButton" then
            assert(x>=-1 and x+w<=screen.AbsoluteSize.X+1 and y>=-1 and y+h<=screen.AbsoluteSize.Y+1,
                string.format("%s: (%.1f,%.1f) %.1fx%.1f",obj.Text,x,y,w,h))
        end
        if out then
            local record={name=obj.Name,x=x+notch,y=y+top,w=w,h=h,text=if obj.TextTransparency==1 then "" else obj.Text,align=obj.TextXAlignment~=E.TextXAlignment.Left,right=obj.TextXAlignment==E.TextXAlignment.Right,
                cls=obj.ClassName,alpha=1-obj.BackgroundTransparency,bg=color(obj.BackgroundColor3),
                font=(obj.TextSize or 14)*scale,icon=obj.icon,silhouette=obj.silhouette,rotation=obj.Rotation,fg=color(obj.TextColor3),
                scaled=obj.TextScaled,wrap=obj.TextWrapped,bold=obj.Font==E.Font.GothamBlack or obj.Font==E.Font.GothamBold}
            if obj.ImageRectOffset then
                local off,rect=obj.ImageRectOffset,obj.ImageRectSize
                record.sheet={off.X,off.Y,rect.X,rect.Y}
            end
            for _,c in ipairs(obj.children) do
                if c.ClassName=="UITextSizeConstraint" and obj.TextScaled then record.font=(c.MaxTextSize or obj.TextSize or 14)*scale end
                if c.ClassName=="UIGradient" then
                    record.gradient={color(c.Color.Keypoints[1].Value),color(c.Color.Keypoints[2].Value),c.Rotation}
                end
                if c.ApplyStrokeMode==E.ApplyStrokeMode.Border then record.rim=true end
                if c.ClassName=="UICorner" then
                    record.corner=math.min(w/2,h/2,scale*c.CornerRadius.Offset+math.min(w,h)*c.CornerRadius.Scale)
                end
                if c.ClassName=="UIStroke" then record.stroke=color(c.Color) record.line=scale*(c.Thickness or 1) end
            end
            table.insert(out,record)
        end
    end
    for z=0,50 do
        for _,child in ipairs(obj.children) do
            if child.ZIndex==z then layout(child,x,y,w,h,scale,out) end
        end
    end
end
local function frame(name)
    local out=dump and {} or nil
    local sz=screen.AbsoluteSize
    layout(screen,0,0,sz.X,sz.Y,1,out)
    if dump and name then
        fs.writeFile(dump.."/"..name..".json",serde.encode("json",{w=sz.X+notch+rightNotch,h=sz.Y+top,items=out}))
    end
end
local function find(obj,label)
    if not obj.Visible then return nil end
    if obj.Text==label or obj.Name==label then return obj end
    for _,f in ipairs(obj.children) do
        local hit=find(f,label)
        if hit then return hit end
    end
end
local function click(label,kind)
    local b=assert(find(screen,label),label)
    if b.ClassName=="TextLabel" then b=b.Parent end
    b.Activated.fire({UserInputType=kind or E.UserInputType.Gamepad1})
    for _,fn in ipairs(deferred) do fn() end
    table.clear(deferred)
end
local function key(code)
    input.InputBegan.fire({KeyCode=E.KeyCode[code],UserInputType=E.UserInputType.Keyboard},false)
    -- Layout cases use shortcuts to reach a screen, then resume touch input.
    if input.TouchEnabled then input.LastInputTypeChanged.fire(E.UserInputType.Touch) end
end
if evac then
    require("./evacuation_places")(place,env,services,screen,find,click,key,resize,function(t) now=t end,setTouch)
    return
end
local function specimen(id,x,y)
    local entry=cfg.byIcon[id]
    local a=entry.row
    return {x=x,y=y,name=a[1],value=a[2],w=a[3],h=a[4],icon=id,grade=entry.grade}
end
local function sample()
    local bag={specimen(78,1,1),specimen(76,4,1),specimen(77,6,1),specimen(74,1,4),
        specimen(48,5,3),specimen(49,4,3),specimen(70,3,4)}
    bag[2].locked=true
    local loot={specimen(79,1,1),specimen(68,4,1)}
    loot[1].order=1 loot[2].order=2
    return {event="search",reset=300,coreNext=1800,seq=1,unit="C",bag=bag,safe={},vault={},claimed={},loot=loot,label="Nhà máy điện  /  Tủ biến áp",
        key="Outer_07",slot=1,total=4,found=2,cash=374020,weapon=2,owned={},cells=3,delivered=2,packLv=1,baseLv=2,discovered={LC48=true,LC49=true,LC54=true},
        scan={glass=true,duration=3.1,remaining=1.7},shapes={
            {x=1,y=3,w=2,h=2,order=3},{x=5,y=1,w=1,h=2,order=4}}}
end
local function commands(maximum)
    local bar=assert(find(screen,"PackActions"))
    local visible=0
    for _,b in ipairs(bar.children) do
        if b.Visible then visible+=1 end
    end
    assert(visible>0 and visible<=maximum,"crowded action bar")
    return visible
end
-- Two real HUD prompt listeners and a moving local character, including a
-- partly looted chest that is deliberately absent from the claimed set.
local root={Position=r.Vector3.new(0,4,-305)}
services.Players.LocalPlayer.Character={FindFirstChild=function() return root end,FindFirstChildOfClass=function() return nil end}
local function chest(key,x,z)
    local model={Name=key,GetChildren=function()return {} end,Parent={FindFirstChild=function()end}}
    local lid=new("Part")
    lid.Size=r.Vector3.new(6.93,.88,4.18)
    model.children={}
    lid.Parent=model
    lid.Position=r.Vector3.new(x,4,z)
    lid.CFrame=r.CFrame.new(lid.Position)
    local prompt={Name="OpenChest",Parent=lid,IsA=function(_,k)return k=="ProximityPrompt" end}
    mockMap.DescendantAdded.fire(prompt)
    return lid
end
local one=chest("Outer_01",0,-240)
local two=chest("Outer_02",86,-240)
chest("Inner_01",0,-104)
chest("Core_01",0,0)
env.workspace.CurrentCamera={CFrame=r.CFrame.identity}
local function mockUpgrades(s)
    local weapons={}
    for id,spec in cfg.weapons do
        local owned=s.weapon==id or s.owned[tostring(id)]==true
        local cost=owned and 0 or spec[2]
        weapons[id]={owned=owned,name=spec[1],cost=cost,missing=math.max(0,cost-s.cash),maxDur=spec[4],keepCount=spec[7]}
    end
    s.fitness={xp=0}
    s.upgrades={
        pack=if s.packLv==4 then {level=4,slots=48,maxed=true}
            else {level=1,slots=30,nextSlots=36,cost=6500,missing=math.max(0,6500-s.cash),maxed=false},
        base={level=2,slots=90,nextSlots=120,cost=7000,missing=math.max(0,7000-s.cash),maxed=false},
        training={level=0,speed=25,stamina=100,nextXP=15,missingXP=15,nextSpeed=26.5,nextStamina=110,maxed=false},
        weapons=weapons,
    }
end
local function notify(s)
    net.OnClientEvent.fire(s)
    services.RunService.RenderStepped.fire(.016)
end
local function line(name)return assert(find(screen,name),name).Text end
local first=sample()
first.seq=0 first.event=nil first.key=nil first.cells=0 first.unit="A" first.cash=0 first.bag={}
first.discovered={} first.delivered=0 first.baseLv=1
local homePart={Position=r.Vector3.new(0,4,-310),Parent={Parent={Name="Base_A"}}}
mockMap.DescendantAdded.fire({Name="Locker",Parent=homePart,IsA=function(_,k)return k=="ProximityPrompt" end})
local hud=env.require(client.FlightHUD)
assert(hud.metric("25.0 stud/s • 40 stud/s • 100 stud.")=="7.0 m/s • 11.2 m/s • 28.0 m.")
do
    local changed=signal()
    local title={Text="▲ Alice • 20 stud [OK]",GetPropertyChangedSignal=function() return changed end}
    env.workspace.DescendantAdded.fire({Name="BodycamReconTag",FindFirstChildWhichIsA=function() return title end})
    assert(title.Text=="▲ Alice • 5.6 m [OK]")
    title.Text="▲ Alice • 30 stud [OK]"
    changed.fire()
    assert(title.Text=="▲ Alice • 8.4 m [OK]")
end
notify(first)
assert(line("Capacity")=="0/30 ô" and line("Cells")=="0/2")
assert(line("MapDistance")=="Rương · 18.2 m" and not find(one,"LocationTag"))
assert(find(screen,"Luna") and line("Advice"):find("mảnh pin"))
assert(line("LunaCallsign")=="LUNA" and find(screen,"CoinGlyph") and not find(screen,"ArkCrest"))
assert(not find(screen,"ChestBlip") and not find(screen,"CoreBlip"))
assert(not find(screen,"Direction") and not find(screen,"Mission") and not find(screen,"CoreBlip"))
assert(find(screen,"Base_A"))
assert(find(screen,"Map_Inner_01"):GetAttribute("Status")=="locked")
assert(hud.tutorialActive(nil,first))
assert(not hud.tutorialActive(nil,sample()))
assert(not hud.tutorialActive(true,{cells=1}))
assert(not hud.tutorialActive(false,first))
do
    local original=cfg.chestTier
    local function checkTier(expected)
        assert(find(screen,"Map_Outer_01"):GetAttribute("Tier")==expected,"Outer_01 tier must be "..tostring(expected))
    end
    if original==nil then
        checkTier("Outer")
    else
        assert(type(original)=="function" and original("Outer_01")=="small")
        checkTier("small")
    end

    -- Restore Gear even if a mock causes the HUD update or assertion to fail.
    local ok,err=pcall(function()
        cfg.chestTier=nil
        notify(first)
        checkTier("Outer")
        cfg.chestTier=function(key) return if key=="Outer_01" then "small" else nil end
        notify(first)
        checkTier("small")
        cfg.chestTier=function(key) return if key=="Outer_01" then 2 else nil end
        notify(first)
        checkTier(2)
    end)
    cfg.chestTier=original
    assert(ok,err)
    notify(first)
    checkTier(if original==nil then "Outer" else "small")
end
frame("first")
assert(math.abs(find(screen,"MapPlayer").Rotation)<.1)
env.workspace.CurrentCamera.CFrame=r.CFrame.Angles(0,math.pi,0)
services.RunService.RenderStepped.fire(.016)
assert(math.abs(math.abs(find(screen,"MapPlayer").Rotation)-180)<.1)
local mapClicks=clickCount
click("Minimap",E.UserInputType.MouseButton1)
assert(clickCount==mapClicks+1)
assert(not find(screen,"Map_Core_01") and find(screen,"Map_Outer_01"))
click("Minimap",E.UserInputType.Touch)
assert(clickCount==mapClicks+2)
assert(find(screen,"Map_Core_01"))
do
    local map=assert(find(screen,"Minimap"))
    assert(map.Active and map.Activated.count()==1)
    local snap=table.clone(first)
    snap.chests={Outer_01={depleted=true},Inner_01={depleted=true,resetAt=now+150}}
    notify(snap)
    assert(not find(map,"ChestReset") and not find(map,"ResetMarker"),"missing Outer deadline")
    snap.chests.Outer_01.remainingSeconds=12
    notify(snap)
    assert(line("ChestReset")=="Trống • Hồi sau 00:12")
    local marker=assert(find(map,"ResetMarker"))
    assert(marker.Position==find(map,"Map_Outer_01").Position)
    now+=5
    snap.reset+=300
    notify(snap)
    assert(line("ChestReset")=="Trống • Hồi sau 00:07","snapshot restarted countdown")
    snap.chests.Outer_01.resetAt=now+2
    notify(snap)
    assert(line("ChestReset")=="Trống • Hồi sau 00:02","absolute deadline takes precedence")
    notify({effect="robbery",kind="stolen",id=1,area="Bệnh viện",item="Đồng",
        position=two.Position,at=now,duration=5,msg="PRIVATE"})
    assert(line("RobberyArea")=="Cướp đồ  •  Bệnh viện" and line("RobberyItem")=="Đồng")
    assert(not find(screen,"PRIVATE") and find(map,"RobberyPing"))
    do
        local prior=screen.AbsoluteSize
        for _,size in {{609,258},{750,343},{1366,710}} do
            screen.AbsoluteSize=r.Vector2.new(size[1],size[2])
            resize.fire()
            frame()
            local banner=find(screen,"RobberyBanner")
            assert(banner.AbsolutePosition.Y+banner.AbsoluteSize.Y<=find(screen,"PackButton").AbsolutePosition.Y,
                "loot alert must not cover Ptpt buttons")
            assert(banner.AbsolutePosition.X+banner.AbsoluteSize.X<=find(screen,"CellGoal").AbsolutePosition.X)
        end
        screen.AbsoluteSize=prior
        resize.fire()
        frame()
    end
    for _,name in {"RobberyBanner","RobberyPing","ResetMarker","ChestReset"} do
        local obj=assert(find(screen,name))
        assert(not obj:IsA("GuiButton") and obj.Activated.count()==0)
    end
    now+=2
    services.RunService.RenderStepped.fire(.016)
    assert(line("ChestReset")=="Trống • Chờ cập nhật" and marker.Visible)
    local refill=table.clone(snap)
    refill.chests={Outer_01={depleted=false}}
    notify(refill)
    assert(not find(map,"ChestReset") and not marker.Visible)
    now+=3
    services.RunService.RenderStepped.fire(.016)
    assert(not find(screen,"RobberyBanner") and not find(map,"RobberyPing"))
    assert(clickCount==mapClicks+2,"passive alerts emitted a click")
    now=0
    notify(first)
    print("PASS: server deadlines, wave change, refill, expiry, silent alerts and one click per map toggle")
end
for _,size in {{390,786},{750,344},{480,262},{444,262},{320,444},{568,320},{1024,768}} do
    setTouch(size[1]<900)
    screen.AbsoluteSize=r.Vector2.new(size[1],size[2])
    flip.fire()
    services.RunService.RenderStepped.fire(.016)
    if size[1]==750 then
        notch,rightNotch,top=62,62,58
        frame("tutorialMobile")
        notch,rightNotch,top=0,0,36
    else frame() end
    local guide=find(screen,"Luna")
    assert(guide and find(screen,"SkipTutorial").AbsoluteSize.Y>=44)
    for _,id in {"Minimap","PackButton","IndexButton","FieldAction","StaminaBar","SprintButton","BurstButton"} do
        local other=find(screen,id)
        if not other then continue end
        local a,b=guide.AbsolutePosition,other.AbsolutePosition
        local u,v=guide.AbsoluteSize,other.AbsoluteSize
        assert(a.X>=b.X+v.X or b.X>=a.X+u.X or a.Y>=b.Y+v.Y or b.Y>=a.Y+u.Y,id)
    end
end
setTouch(false)
screen.AbsoluteSize=r.Vector2.new(1120,684)
flip.fire()
click("SkipTutorial")
notify(first)
assert(not find(screen,"Luna"))
click("PackButton")
frame()
assert(find(screen,"Grid_bag") and not find(screen,"Tab1") and not find(screen,"GuideTitle"))
local function checkTabs(first)
    local scale=find(screen,"Backpack"):FindFirstChildOfClass("UIScale").Scale
    local x=assert(find(screen,"Tab"..first)).Position.X.Offset
    local prev
    for i=first,3 do
        local tab=assert(find(screen,"Tab"..i))
        if prev then
            local gap=tab.Position.X.Offset-prev.Position.X.Offset-prev.Size.X.Offset
            assert(math.abs(tab.Size.X.Offset-prev.Size.X.Offset)<=2 and gap*scale>=7.99)
        end
        prev=tab
    end
    assert(math.abs(prev.Position.X.Offset+prev.Size.X.Offset-x-354)<.01)
end
checkTabs(2)
do
    local pack=assert(find(screen,"Backpack"))
    local shade=assert(find(pack,"DropShadow"))
    local face=assert(find(pack,"IndigoFace"))
    assert(shade.Position.X.Offset>0 and shade.Position.Y.Offset>0 and not shade.Active)
    assert(face.Size.Y.Offset==-6 and face:FindFirstChildOfClass("UIGradient"))
    local tray=assert(find(pack,"BagTray"))
    local rim=assert(find(tray,"ReflectedLight"))
    local storage=assert(find(pack,"StorageTray"))
    local safeTint=find(storage,"ReflectedLight").BackgroundColor3
    assert(rim.BackgroundColor3~=safeTint and rim.Position.Y.Scale==1)
    assert(find(find(pack,"Tab2"),"SelectedMark") and not find(find(pack,"Tab3"),"SelectedMark"))
    local grid=assert(find(pack,"Grid_bag"))
    assert(#grid.children==30 and line("BagSpace")=="0 / 30 ô")
    for _,cell in grid.children do
        assert(cell.Name=="EmptyCell" and #cell.children==1 and cell.children[1].ClassName=="UICorner")
        assert(cell.BackgroundColor3.B<tray:FindFirstChildOfClass("UIGradient").Color.Keypoints[2].Value.B)
    end
    click("Kho")
    assert(find(storage,"ReflectedLight").BackgroundColor3~=safeTint)
    assert(find(find(pack,"Tab3"),"SelectedMark") and not find(find(pack,"Tab2"),"SelectedMark"))
    click("An toàn")
    assert(find(storage,"ReflectedLight").BackgroundColor3==safeTint)
    print("PASS: recessed empty bag, no per-slot effects, passive shadow, safe and vault selection")
end
key("B")
notify(first)
assert(not find(screen,"Luna"))
click("IndexButton")
click("Tín hiệu đỏ")
click("Lõi Xích Nhật")
click("Đóng  [J]")
notify(first)
assert(line("MapDistance")=="Đã ghim" and not find(one,"LocationTag"))
first.redArea=cfg.areas[1]
notify(first)
assert(line("MapDistance")=="Khu đỏ · "..hud.distance((one.Position-root.Position).Magnitude) and find(screen,"MapPin"))
first.redArea=nil
key("J")
click("Bỏ ghim")
click("Bệnh viện")
key("J")
notify(first)
assert(not find(one,"LocationTag"))
root.Position=r.Vector3.new(0,4,-237)
notify(first)
assert(line("MapDistance")=="Rương · 0.8 m")
local pickup=sample()
pickup.cells=0 pickup.key="Outer_01"
notify(pickup)
assert(find(screen,"Kéo một món vào ba lô để lấy 1 mảnh pin."))
checkTabs(1)
assert(find(screen,"Grid_loot") and find(screen,"Grid_bag"))
pickup=table.clone(pickup)
pickup.cells=1 pickup.event="moved"
notify(pickup)
assert(find(screen,"Đã có 1 mảnh. Đổi rương hoặc chờ đợt mới."))
key("B")
key("B")
assert(not find(screen,"Tab1") and not find(screen,"Grid_loot") and find(screen,"Grid_bag"))
key("B")
pickup.key=nil pickup.event=nil
notify(pickup)
assert(line("Cells")=="1/2" and not find(one,"LocationTag") and not find(two,"LocationTag"))
assert(not find(screen,"Luna") and find(screen,"Map_Outer_01"):GetAttribute("Status")=="visited")
local renewed=table.clone(pickup)
renewed.reset+=300
notify(renewed)
assert(not find(one,"LocationTag") and not find(two,"LocationTag"))
local enough=table.clone(renewed)
enough.cells=2
notify(enough)
assert(line("MapDistance"):find("Máy") and find(screen,"Map_Inner_01"):GetAttribute("Status")=="ready")
root.Position=r.Vector3.new(0,4,45)
enough.active=true
notify(enough)
assert(line("MapDistance"):find("Lõi") and line("Risk"):find("PvP"))
local contested=table.clone(enough)
contested.claimed={Core_01=true}
notify(contested)
assert(line("MapDistance"):find("Máy") and line("Risk"):find("PvP"))
enough.core=true
notify(enough)
assert(line("MapDistance"):find("Nhà C"))
-- GP-01: bind each real locker prompt and verify the actual HUD destination.
do
    local homes={}
    local touch=input.TouchEnabled
    for _,model in place.Workspace.LastCore:GetDescendants() do
        local unit=model.Name:match("^Base_([A-L])$")
        if unit and model:IsA("Model") then
            local part={Position=model.Shelter.Store.CFrame.Position,Parent={Parent=model}}
            local locker={Name="Locker",Parent=part,IsA=function(_,k) return k=="ProximityPrompt" end}
            mockMap.DescendantAdded.fire(locker)
            homes[unit]=locker
        end
    end
    for i=1,12 do
        local s=sample()
        s.event=nil s.key=nil s.core=true s.unit=string.char(64+i)
        s.seq=10000+i
        setTouch(i%2==0)
        notify(s)
        local dest=homes[s.unit].Parent.Position
        assert(line("MapDistance")=="Nhà "..s.unit.." · "..hud.distance((dest-root.Position).Magnitude),s.unit)
        for key,prompt in homes do assert(prompt.Enabled==(key==s.unit),key) end
    end
    setTouch(touch)
    mockMap.DescendantAdded.fire({Name="Locker",Parent=homePart,IsA=function(_,k) return k=="ProximityPrompt" end})
    print("PASS: A-L Core carrier sees only their own locker as the destination")
end
first.reset=600
notify(first)
assert(not find(one,"LocationTag"))
root.Position=r.Vector3.new(0,4,-305)
print("PASS: first chest, cell earned, next chest, room, PvP, core return and reset")
do
    for i,id in {3,3,4,1,2} do
        local unit={Name="Log_"..id,Position=root.Position,Parent={}}
        local prompt={Name="ReadLog",Parent=unit,IsA=function(_,k)return k=="ProximityPrompt" end,Triggered=signal()}
        mockMap.DescendantAdded.fire(prompt)
        prompt.Triggered.fire(services.Players.LocalPlayer)
        assert(find(screen,"EvacuationLog") and prompt.ActionText=="Đọc lại")
        if i==5 then assert(find(screen,"4 / 4    •    Hạt giống cuối cùng đã nảy mầm.")) end
        click("CloseLog")
        assert(not find(screen,"EvacuationLog"))
    end
    print("PASS: four local evacuation logs, repeat visit, out-of-order reading, closure")
end
do
    local isle=cfg.isles[1]
    local a=chest("Outer_17",isle.x*457+26*isle.z,isle.z*457-26*isle.x)
    local b=chest("Outer_18",isle.x*481-9*isle.z,isle.z*481+9*isle.x)
    local inward=r.Vector3.new(-isle.z,0,isle.x)
    a.CFrame=r.CFrame.lookAt(a.Position,a.Position-inward)
    click("IndexButton")
    click("IslandGuide")
    for i=1,8 do assert(find(screen,"Isle"..i)) end
    if extra and not noAtlas then
        assert(find(find(screen,"Isle1"),"Art_Gear.spec["..isle.area.."]"))
    end
    click("Isle1")
    click("CloseIndex")
    notify(first)
    local function checkAnchor()
        -- A moved workshop must use its bound lid, even after the lid swings.
        local distance=hud.distance((a.Position-root.Position).Magnitude)
        assert(line("MapDistance")=="Ghim · "..distance and find(screen,"MapPin"))
        assert(not find(a,"LocationTag") and not find(screen,"Direction"))
    end
    checkAnchor()
    local trip=table.clone(first)
    trip.contract={kind="grade2",selected=true,goal=2,progress=1,title="Nhặt 2 món Hạng 2+",reward=900}
    trip.tripComplete=false
    notify(trip)
    assert(line("MapDistance"):find("Rương"))
    trip.tripComplete=true
    notify(trip)
    checkAnchor()
    trip.core=true
    notify(trip)
    assert(line("MapDistance"):find("Nhà A"))
    trip.core=false
    notify(trip)
    checkAnchor()
    for _,pos in {r.Vector3.new(isle.x*300,4,isle.z*300),
        r.Vector3.new(cfg.isles[6].x*440,4,cfg.isles[6].z*440),
        r.Vector3.new(isle.x*410,4,isle.z*410)} do
        root.Position=pos
        notify(first)
        checkAnchor()
    end
    root.Position=r.Vector3.new(isle.x*458,4,isle.z*458)
    notify(first)
    assert(line("MapDistance")=="Ghim · "..hud.distance((a.Position-root.Position).Magnitude))
    root.Position=a.Position+inward*6
    notify(first)
    assert(line("MapDistance")=="Ghim · 1.7 m" and not find(a,"LocationTag"))
    local taken=table.clone(first)
    taken.claimed={Outer_17=true}
    notify(taken)
    assert(not find(a,"LocationTag") and not find(b,"LocationTag") and line("MapDistance")=="Ghim · "..hud.distance((b.Position-root.Position).Magnitude) and find(screen,"Map_Outer_17"):GetAttribute("Status")=="empty")
    taken.core=true
    notify(taken)
    assert(line("MapDistance"):find("Nhà A"))
    click("IndexButton")
    click("IslandGuide")
    click("Isle1")
    click("CloseIndex")
    root.Position=r.Vector3.new(0,4,-305)
    notify(first)
    assert(not find(one,"LocationTag"))
    assert(line("MapDistance")=="Rương · "..hud.distance((one.Position-root.Position).Magnitude))
    local touch=input.TouchEnabled
    for _,mobile in {false,true} do
        setTouch(mobile)
        notify(trip)
        assert(line("MapDistance"):find("Tìm hạng 2+",1,true))
        assert(not find(screen,"Mission"))
    end
    setTouch(touch)
    notify(first)
    print("PASS: GP05 first trip, pin, carrier and unpin resume one contract hint on PC/touch")
    print("PASS: eight shop pins, live anchors, rotated chest, HUD-only guidance, second chest and delivery priority")
end
local state=sample()
state.event=nil
net.OnClientEvent.fire(state)
frame("index")
do
    local bag=assert(find(screen,"PackButton"))
    local index=assert(find(screen,"IndexButton"))
    assert(ptptWrites==(if noAtlas then 0 else 1),"missing Ptpt V4 button sheet")
    for slot,b in {bag,index,assert(find(screen,"HudOptions"))} do
        local art=find(b,"PtptSkin")
        if noAtlas then
            assert(not art and find(b,"PtptIcon"))
        else
            assert(art and art.ImageContent and not art.Active and not art.Selectable)
            assert(art.ImageRectOffset==r.Vector2.new(0,138*(slot-1)) and art.ImageRectSize==r.Vector2.new(357,138))
        end
    end
    assert(find(screen,"StaminaBar").ZIndex>find(screen,"Vitals").ZIndex,"meter must render above shared plate")
    assert(not find(bag,"IconSocket") and not find(index,"IconSocket"))
    assert(not find(find(screen,"Wallet"),"CoinInset"))
    assert(line("Capacity")=="26/30 ô" and line("Home")=="Nhà "..state.unit)
    assert(line("PackLabel")=="Ba lô" and line("IndexLabel")=="Index" and line("OptionsLabel")=="Tùy chọn")
    assert(not find(find(screen,"CompassBar"),"ReflectedLight"))
end
assert(find(screen,"IndexButton") and not find(screen,"PackActions"))
click("IndexButton")
frame("standalone")
assert(find(screen,"CollectionJournal") and not find(screen,"Grid_bag"))
do
    local journal=assert(find(screen,"CollectionJournal"))
    local shadow=assert(find(journal,"DropShadow"))
    local function indexPress(label,kind,redraw)
        local b=assert(find(screen,label),label)
        if b.ClassName=="TextLabel" then b=b.Parent end
        local listeners=b.Activated.count()
        local before=clickCount
        click(label,kind)
        if redraw then assert(not b.Parent and b.Activated.count()==0,"expected Index redraw: "..label) end
        assert(clickCount==before+1,"expected one Index click: "..label)
        assert(listeners==1,"expected one combined Activated handler: "..label)
    end
    for _,kind in {E.UserInputType.MouseButton1,E.UserInputType.Touch,E.UserInputType.Gamepad1} do
        indexPress("Trạm xăng",kind,true)
        assert(not find(screen,"Card_LC48"))
        indexPress("Bệnh viện",kind,true)
        local known=assert(find(find(journal,"Card_LC48"),"IndexArt2D"))
        local hidden=assert(find(find(journal,"Card_LC50"),"IndexArt2D"))
        assert(not find(known,"Art_LC48").silhouette and find(hidden,"Art_LC50").silhouette)
        indexPress("Card_LC50",kind,true)
        assert(not find(journal,"PinnedArt2D"),"pin revealed an undiscovered image")
        indexPress("Card_LC48",kind,true)
        assert(find(find(journal,"PinnedArt2D"),"Art_LC48"))
        local pinned=assert(find(journal,"Card_LC48"))
        assert(find(pinned,"SelectedMark") and find(pinned,"IndexCaptionPlate"))
        assert(find(journal,"DropShadow")==shadow and find(screen,"Bỏ ghim"))
        indexPress("Bỏ ghim",kind,true)
        assert(not find(screen,"Bỏ ghim") and not find(find(journal,"Card_LC48"),"SelectedMark"))
    end
    -- A cold account must never inherit the previously visible LC48 art.
    local cold=table.clone(state)
    cold.discovered={}
    cold.seq=state.seq+1
    notify(cold)
    local card=assert(find(screen,"Card_LC48"))
    assert(find(card,"Art_LC48").silhouette)
    indexPress("Card_LC48",E.UserInputType.Touch,true)
    assert(not find(journal,"PinnedArt2D"))
    indexPress("Bỏ ghim",E.UserInputType.Touch,true)
    state=table.clone(state)
    state.seq=cold.seq+1
    notify(state)
    assert(not find(find(screen,"Card_LC48"),"Art_LC48").silhouette)
    print("PASS: locked LC48 silhouette and pin, then restored known art")
    -- Keep pressed targets alive until release, even on a new server revision.
    do
        local pressed=assert(find(screen,"Card_LC48"))
        local close=assert(find(screen,"CloseIndex"))
        local packet=table.clone(state)
        packet.discovered=table.clone(state.discovered)
        notify(packet)
        assert(find(screen,"Card_LC48")==pressed,"same seq replaced target")
        packet=table.clone(packet)
        packet.seq+=1
        notify(packet)
        assert(pressed.Activated.count()==1 and close.Activated.count()==1,"held Index listeners changed")
        assert(find(screen,"Card_LC48")==pressed and find(screen,"CloseIndex")==close,
            "unrelated revision replaced held Index targets before Activated")
        local before=clickCount
        pressed.Activated.fire({UserInputType=E.UserInputType.Touch})
        assert(clickCount==before+1 and find(journal,"PinnedArt2D"),"lost or duplicate pin on release")
        indexPress("Bỏ ghim",E.UserInputType.Touch,true)
        close=assert(find(screen,"CloseIndex"))
        packet=table.clone(packet)
        packet.seq+=1
        notify(packet)
        assert(find(screen,"CloseIndex")==close and close.Activated.count()==1)
        print("PASS: Index release after unrelated revisions retains card and close handlers")
    end
    indexPress("Đóng  [J]",E.UserInputType.MouseButton1,false)
    print("PASS: Index tabs, LC48 pin, unpin and close emit one click even when redraw destroys the button")
end
assert(find(screen,"IndexButton") and not find(screen,"PackActions"))
key("J")
assert(find(screen,"CollectionJournal"))
key("B")
assert(find(screen,"IndexButton") and services.ProximityPromptService.Enabled)
-- GP-02: dispatch only one operation for the revealed portion of this chest.
do
    local s=sample()
    s.seq=205
    s.shapes={{x=1,y=3,w=2,h=2,order=3}}
    notify(s)
    local before=clickCount
    local bulk=assert(find(screen,"Nhặt tất cả"),"missing bulk pickup")
    local oldDelay=env.task.delay
    local timeout
    env.task.delay=function(seconds,fn)
        if seconds==2 then timeout=fn end
    end
    local oldFire=net.FireServer
    local calls=0
    function net:FireServer(op,...)
        if op=="lootAll" then calls+=1 end
        return oldFire(self,op,...)
    end
    click("Nhặt tất cả",E.UserInputType.Touch)
    assert(net.op=="lootAll" and net.seq==205 and net.cmd.key==s.key and net.cmd.slot==s.slot)
    for k in net.cmd do assert(k=="key" or k=="slot") end
    assert(calls==1 and clickCount==before+1 and #s.loot==2)
    local scan=table.clone(s)
    scan.event=nil
    notify(scan)
    bulk.Activated.fire({UserInputType=E.UserInputType.Touch})
    assert(calls==1 and clickCount==before+1,"pending batch repeated")
    assert(timeout,"missing recovery after throttled request")()
    assert(calls==1 and bulk.Interactable and find(screen,"Nhặt tất cả"))
    local expired=timeout
    click("Nhặt tất cả")
    expired()
    assert(calls==2 and not bulk.Interactable)
    env.task.delay=oldDelay
    local full=table.clone(s)
    full.event="notice"
    full.msg="Đã nhặt 0 món. Ba lô không đủ chỗ cho 2 món đã soi."
    notify(full)
    assert(line("PackHint")==full.msg)
    click("Nhặt tất cả",E.UserInputType.MouseButton1)
    assert(calls==3)
    local partial=table.clone(s)
    partial.seq=209
    partial.event="moved"
    partial.loot={s.loot[2]}
    partial.msg="Đã nhặt 1 món. Ba lô không đủ chỗ cho 1 món đã soi."
    notify(partial)
    assert(line("PackHint")==partial.msg and find(screen,"Nhặt tất cả"))
    local hidden=table.clone(partial)
    hidden.loot={} hidden.event=nil hidden.msg=nil
    notify(hidden)
    assert(not find(screen,"Nhặt tất cả") and find(screen,"SearchCover"))
    notify(s)
    click("Kho")
    assert(not find(screen,"Nhặt tất cả"))
    click("Rương")
    click("Nhặt tất cả")
    assert(calls==4)
    local empty=table.clone(s)
    empty.key=nil empty.event="moved" empty.loot={} empty.seq=213
    notify(empty)
    assert(not find(screen,"Nhặt tất cả"))
    net.FireServer=oldFire
    key("B")
    print("PASS: lootAll snapshot, partial scan, repeated activation, full, partial fit, tabs and depletion")
end
state.event="search"
net.OnClientEvent.fire(state)
assert(commands(3)==3 and not find(screen,"IndexButton"))
assert(not find(screen,"Tự xếp khi nhặt nhanh") and not find(screen,"Kho C ở xa"))
print("PASS: three chest actions, standalone Index button and J return directly to island")
services.RunService.RenderStepped.fire(.016)
frame("loot")
do
    -- Switch a live PC chest to a narrow landscape viewport with stale
    -- desktop preference. No device notification accompanies the grid tap.
    local U=E.UserInputType
    local size=screen.AbsoluteSize
    local before,op=clickCount,net.op
    input.PreferredInput=E.PreferredInput.KeyboardAndMouse
    assert(find(screen,"Xếp gọn [G]"))
    setTouch(true)
    screen.AbsoluteSize=r.Vector2.new(750,344)
    flip.fire()
    local grid=assert(find(screen,"Grid_loot"))
    assert(find(screen,"Xếp gọn"))
    frame()
    -- Replay Studio samples on the child, deliberately leaving the hidden
    -- TextButton unchanged. A zero reading during a resize is not a font.
    for _,id in {"ClosePack","Xếp gọn","Tùy chọn"} do
        local b=assert(find(screen,id))
        local child=assert(b:FindFirstChild("ButtonCaption"))
        local old,hidden=child.TextSize,b.TextSize
        assert(child.measured.count()==1)
        for _,height in {0,5,9,12} do
            child.TextSize=8
            child.TextBounds=r.Vector2.new(24,height)
            child.measured.fire()
            assert(child.TextSize==(if height==5 then 20 elseif height==9 then 12 else 8))
            assert(b.TextSize==hidden)
        end
        child.TextSize=old
    end
    local p=grid.AbsolutePosition+grid.AbsoluteSize*.94
    local tap={UserInputType=U.Touch,Position=r.Vector3.new(p.X,p.Y,0)}
    input.InputBegan.fire({UserInputType=U.Keyboard,KeyCode=E.KeyCode.LeftShift},false)
    assert(find(screen,"Xếp gọn [G]"))
    input.InputBegan.fire(tap,true)
    input.InputEnded.fire(tap)
    input.LastInputTypeChanged.fire(U.MouseMovement)
    assert(find(screen,"Grid_loot")==grid and find(screen,"Xếp gọn"))
    frame()
    net.OnClientEvent.fire(state)
    frame()
    assert(clickCount==before and net.op==op)
    setTouch(false)
    screen.AbsoluteSize=size
    flip.fire()
    key("LeftShift")
    assert(find(screen,"Xếp gọn [G]"))
    input.PreferredInput=nil
    print("PASS: open chest, narrow landscape, touch inside loot grid, refresh and keyboard return")
end
do
    local U=E.UserInputType
    local function pressButton(label,kind)
        local before=clickCount
        input.InputChanged.fire({UserInputType=U.MouseMovement,Position=r.Vector3.new(450,120,0)})
        assert(clickCount==before)
        click(label,kind)
        assert(clickCount==before+1,"expected one Activated click for "..label)
        frame()
    end
    for _,kind in {U.MouseButton1,U.Touch,U.Gamepad1} do
        pressButton("An toàn",kind)
        pressButton("Kho",kind)
        pressButton("Rương",kind)
        pressButton("Tùy chọn",kind)
        pressButton("Xong",kind)
    end
    local before=clickCount
    for _,name in {"PackHint","SearchCover","Grid_bag","Grid_loot"} do
        local obj=assert(find(screen,name))
        local p=obj.AbsolutePosition+obj.AbsoluteSize/2
        local ev={UserInputType=U.MouseButton1,Position=r.Vector3.new(p.X,p.Y,0)}
        input.InputBegan.fire(ev,true)
        input.InputEnded.fire(ev)
    end
    input.InputChanged.fire({UserInputType=U.MouseWheel,Position=r.Vector3.new(0,0,1)})
    assert(clickCount==before,"background, grid or wheel emitted a click")
    net.OnClientEvent.fire(state)
    frame()
    print("PASS: mouse movement before tabs/options, redraw, touch, gamepad and silent non-buttons")
end
do
    local grid=assert(find(screen,"Grid_loot"))
    local covers={}
    for _,node in grid.children do
        if node.Name=="SearchCover" then table.insert(covers,node) end
    end
    assert(#covers==2 and not find(grid,"?"))
    for i,cover in covers do
        local rect=state.shapes[i]
        local step=grid.Size.X.Offset/6
        assert(cover.Position.X.Offset==(rect.x-1)*step+2 and cover.Position.Y.Offset==(rect.y-1)*step+2)
        assert(cover.Size.X.Offset==rect.w*step-5 and cover.Size.Y.Offset==rect.h*step-5)
        assert((find(cover,"Lens")~=nil)==(i==1))
        assert(not find(cover,"ItemArt2D") and not find(cover,"Price"))
    end
    local done=table.clone(state)
    done.scan=nil done.shapes={} done.found=done.total done.event=nil
    net.OnClientEvent.fire(done)
    assert(not find(screen,"SearchCover") and not find(screen,"Lens"))
    net.OnClientEvent.fire(state)
end
do
    assert(attempts==1,"PackArt decode or allocation was not reached exactly once")
    local fallback
    if noAtlas then
        assert(atlases==0)
        fallback=assert(find(screen,"Stamp_bag"),"missing drawn backpack")
        assert(find(fallback,"LocalArt"))
    else
        assert(atlases==1,"expected exactly one atlas write")
        fallback=assert(find(screen,"PackIcon0"),"missing backpack sprite")
        assert(fallback.ImageContent and fallback.ImageRectSize==r.Vector2.new(128,128))
    end
    local img=assert(find(fallback,"ArkIcon_bag"))
    assert(img.Image=="rbxassetid://100502433134221" and not img.Active and not img.Selectable)
    local function check(loaded)
        img.IsLoaded=loaded
        img.loaded.fire()
        assert(img.ImageTransparency==(loaded and 0 or 1))
        if noAtlas then assert((find(fallback,"LocalArt")~=nil)==not loaded)
        else assert(fallback.ImageTransparency==(loaded and 1 or 0)) end
    end
    check(false) check(true) check(false)
    local tab=assert(find(screen,"Tab1"))
    local face=assert(find(tab,"Enamel"))
    local start=tab.AbsolutePosition
    local before=clickCount
    local finger={UserInputType=E.UserInputType.Touch}
    tab.InputBegan.fire(finger)
    assert(face.Position.Y.Offset==4 and face.Size.Y.Offset==-6)
    tab.InputEnded.fire(finger)
    assert(face.Position.Y.Offset==0 and tab.AbsolutePosition==start and clickCount==before)
    local header=assert(find(screen,"PackTitle")).Parent
    local stripes=0
    for _,child in ipairs(header:FindFirstChild("Enamel").children) do
        if child.Name=="CandyStripe" then
            stripes+=1
            assert(child.Rotation==32 and not child.Active)
        end
    end
    assert(stripes==6 and not find(find(screen,"Grid_loot"),"CandyStripe"))
    print("PASS: Ink & Candy, press without click, icon loading and "..(noAtlas and "drawn fallback" or "verified PackArt"))
end
assert(line("BagSpace")=="26 / 30 ô" and line("BagValue")=="418.710 xu")
assert(math.abs(find(screen,"CapacityMeter").Size.X.Scale-26/30)<.001)

assert(find(find(screen,"Grid_bag"),"104.960"))
assert(find(screen,"Price").TextColor3==r.Color3.fromHex("FFBF55"))
assert(find(find(screen,"Grid_bag"),"Locked") and find(find(screen,"Grid_bag"),"Rarity"))
click("An toàn")
frame("pack")
click("Rương")
key("J")
assert(find(screen,"CollectionJournal"))
assert(find(screen,"Card_LC48") and not find(screen,"MỚI"))
assert(find(find(screen,"Card_LC51"),"?"))
assert(line("CrystalHint")=="Thêm 5 món mới")
frame("journal")
click("Bình oxy y tế")
assert(find(screen,"Bỏ ghim"))
click("Tín hiệu đỏ")
frame("signal")
click("Lõi Xích Nhật")
assert(find(screen,"Bỏ ghim"))
local beforeKey=net.op
key("G")
assert(net.op==beforeKey)
click("Lõi Xích Nhật")
key("J")
key("G")
assert(net.op=="sort" and net.seq==state.seq)
state.event="moved"
state.seq+=1
state.canUndo=true
net.OnClientEvent.fire(state)
click("Hoàn tác [G]")
assert(net.op=="undo")
click("Tùy chọn")
frame("options")
do
    local before=clickCount
    local overlay=assert(find(screen,"PackOptions"))
    overlay.Activated.fire({UserInputType=E.UserInputType.MouseButton1})
    assert(clickCount==before and not overlay.Visible)
    click("Tùy chọn",E.UserInputType.MouseButton1)
    assert(clickCount==before+1)
end
click("Giảm chuyển động")
click("Lời nhắc của Luna")
assert(find(find(screen,"ReduceMotion"),"Bật") and find(find(screen,"LunaHints"),"Tắt"))
do
    local row=find(screen,"ReduceMotion")
    local face=assert(row:FindFirstChild("Enamel"))
    local event={UserInputType=E.UserInputType.Touch}
    local before,position,clicks=face.BackgroundColor3,row.Position,clickCount
    assert(find(row,"SelectedMark") and not find(find(screen,"LunaHints"),"SelectedMark"))
    row.InputBegan.fire(event)
    assert(face.Position.Y.Offset==0 and face.BackgroundColor3~=before)
    row.InputEnded.fire(event)
    assert(face.BackgroundColor3==before and row.Position==position and clickCount==clicks)
end
click("Giảm chuyển động")
click("Lời nhắc của Luna")
click("Tự xếp khi nhặt nhanh")
assert(net.op=="auto")
state.autoPack=true
state.seq+=1
net.OnClientEvent.fire(state)
assert(find(find(screen,"AutoPack"),"Bật"))
click("Giá mỗi ô")
assert(find(find(screen,"ShowPrices"),"Bật"))
assert(find(find(screen,"Grid_bag"),"26.240"))
click("Giá mỗi ô")
assert(find(find(screen,"Music"),"Bật"))
click("Nhạc nền")
assert(find(find(screen,"Music"),"Tắt") and find(find(screen,"DiscoverySound"),"Bật"))
click("Nhạc nền")
click("Hiệu ứng âm thanh")
assert(find(find(screen,"Music"),"Bật"))
click("Ánh sáng đồ vàng, đỏ")
assert(find(find(screen,"DiscoverySound"),"Tắt") and find(find(screen,"DiscoveryGlow"),"Tắt"))
do
    local before=clickCount
    click("Ánh sáng đồ vàng, đỏ")
    click("Ánh sáng đồ vàng, đỏ")
    assert(clickCount==before)
    click("OpenIndex",E.UserInputType.Touch)
    click("Trạm xăng",E.UserInputType.Touch)
    click("Bệnh viện",E.UserInputType.Touch)
    click("CloseIndex",E.UserInputType.Touch)
    click("Tùy chọn",E.UserInputType.Touch)
    assert(clickCount==before,"muted redraw emitted UIClick")
    click("Hiệu ứng âm thanh")
    assert(clickCount==before+1,"unmute must emit exactly one click")
    print("PASS: muted Index redraw, close, settings and one click on unmute")
    assert(find(find(screen,"DiscoverySound"),"Bật"))
end
key("G")
assert(net.op=="auto")
click("OpenIndex")
assert(find(screen,"CollectionJournal") and not find(screen,"PackOptions"))
key("J")
assert(find(screen,"PackActions") and not find(screen,"IndexButton"))
print("PASS: packaged controls, journal, tracking, modal keyboard capture, sort/undo and toggles")
local function coordinate(name,col,row,rows)
    local g=assert(find(screen,"Grid_"..name))
    local origin,sz=g.AbsolutePosition,g.AbsoluteSize
    return r.Vector3.new(origin.X+(col-.5)*sz.X/6,origin.Y+(row-.5)*sz.Y/rows,0)
end
local function touchDrag(level)
    local before=clickCount
    local finger={UserInputType=E.UserInputType.Touch,Position=coordinate("loot",4,2,4)}
    input.InputBegan.fire(finger,false)
    finger.Position=coordinate("bag",6,level+3,level+4)
    input.InputChanged.fire(finger)
    net.op=nil
    input.InputEnded.fire(finger)
    assert(clickCount==before,"unexpected click on drag")
    assert(net.op=="move" and net.cmd.i==2 and net.cmd.x==6 and net.cmd.y==level+3 and not net.cmd.quick)
    assert(net.seq==state.seq)
end
frame()
local selectFinger={UserInputType=E.UserInputType.Touch,Position=coordinate("bag",4,1,5)}
do
    local before=clickCount
    input.InputBegan.fire(selectFinger,false)
    input.InputEnded.fire(selectFinger)
    assert(clickCount==before,"grid tap emitted a click")
end
assert(find(screen,"Ngắm 3D") and not find(screen,"Bỏ") and commands(3)==3)
frame("selected")
key("Q")
assert(net.op=="move" and net.cmd.dst=="safe" and net.cmd.i==2 and net.cmd.quick)
key("L")
assert(net.op=="lock" and net.cmd.src=="bag" and net.cmd.i==2)
click("Thêm")
assert(find(screen,"Mở khóa [L]") and not find(screen,"Bỏ"))
frame("locked")
assert(find(find(screen,"SelectionArt2D"),"Art_LC76"))
assert(not find(screen,"AutoPack"))
click("Tùy chọn")
assert(find(screen,"AutoPack") and not find(screen,"Mở khóa [L]") and not find(screen,"SelectionArt2D"))
click("Xong")
click("Thêm")
assert(net.op=="lock")
state.event="locked" state.seq+=1 state.bag[2].locked=false
net.OnClientEvent.fire(state)
assert(find(screen,"Khóa [L]") and find(screen,"Bỏ"))
click("Bỏ")
assert(find(screen,"Bỏ hẳn?") and net.op=="lock")
click("Xong")
click("Thêm")
assert(find(screen,"Bỏ") and not find(screen,"Bỏ hẳn?"))
click("Bỏ")
assert(net.op=="lock")
click("Bỏ hẳn?")
assert(net.op=="discard" and net.cmd==2 and not find(screen,"PackOptions"))
click("Cất [Q]")
assert(net.op=="move" and net.cmd.dst=="safe" and net.seq==state.seq)
print("PASS: selecting a locked gold item, blocked discard, Q, lock state refresh and quick safe button")

-- PlayerList is a CoreGui overlay, outside this tree. Reserve the full
-- right column for the header even when the simulated list is collapsed.
local function checkHUD(testing,weather)
    local size=screen.AbsoluteSize
    local context=string.format(" (%dx%d)",size.X,size.Y)
    local controls={"PackButton","IndexButton","Wallet","Minimap","Risk","StaminaBar","FieldAction"}
    if size.X>=600 and size.Y>=250 then
        for _,id in {"HudOptions","Vitals","CellGoal"} do table.insert(controls,id) end
        local last=find(screen,"Wallet")
        for i,id in {"PackButton","IndexButton","HudOptions"} do
            local b=find(screen,id)
            local title=assert(find(b,({"PackLabel","IndexLabel","OptionsLabel"})[i]))
            assert(title.Text==({"Ba lô","Index","Tùy chọn"})[i])
            assert(b.AbsoluteSize.X>=119 and b.AbsoluteSize.X>2.5*b.AbsoluteSize.Y,"Ptpt labelled rail"..context)
            assert(b.AbsolutePosition.Y>=last.AbsolutePosition.Y+last.AbsoluteSize.Y,"rail order"..context)
            assert(math.abs(b.AbsolutePosition.X-last.AbsolutePosition.X)<1)
            last=b
        end
        assert(find(screen,"Vitals").AbsolutePosition.Y>size.Y*.55)
        assert(find(screen,"StaminaBar").AbsolutePosition.X==find(screen,"Vitals").AbsolutePosition.X)
    end
    if input.TouchEnabled then
        table.insert(controls,"SprintButton")
        table.insert(controls,"BurstButton")
    end
    if weather then table.insert(controls,"Event") end
    if testing then table.insert(controls,"Studio") end
    for _,id in {"FieldNotice","Luna","ContractCard","ContractSummary","CompassBar","BodycamBadge","ZoomButton","StreakBadge","Hotbar","ShieldTag"} do
        if find(screen,id) then table.insert(controls,id) end
    end
    local header={Event=true,Luna=true,ContractCard=true,ContractSummary=true,CompassBar=true}
    for i,id in ipairs(controls) do
        local item=assert(find(screen,id),id..context)
        local pos,sz=item.AbsolutePosition,item.AbsoluteSize
        local inTop=id=="CompassBar" and pos.Y<0
        if inTop then
            assert(pos.X>=topLeft and pos.Y+sz.Y<=0 and pos.Y==-top+2,"compass outside free top bar"..context)
        end
        assert(pos.X>=0 and pos.Y>=(if inTop then -top else 0) and pos.X+sz.X<=size.X+.01 and pos.Y+sz.Y<=size.Y+.01,id..context)
        if header[id] and not inTop and size.X>=480 then assert(pos.X+sz.X<=size.X-200,id.." under list"..context) end
        if id=="FieldAction" and size.X>=480 then
            assert(pos.Y>=math.min(420,size.Y/2),"action under list"..context)
        end
        if id=="FieldAction" and input.TouchEnabled and size.X>=600 and size.Y>=250 and size.Y<400 then
            -- Studio phone jump target at (width - 95, height - 90), 70 x 70.
            assert(pos.X+sz.X<=size.X-103 or pos.Y+sz.Y<=size.Y-98,"attack covers jump"..context)
        end
        if id=="IndexButton" or id=="PackButton" or id=="FieldAction" then
            assert(sz.Y>=44 and sz.X>=44,"small "..id..context)
        end
        for j=1,i-1 do
            local other=find(screen,controls[j])
            local origin,extent=other.AbsolutePosition,other.AbsoluteSize
            assert(pos.X>=origin.X+extent.X or pos.Y>=origin.Y+extent.Y or
                origin.X>=pos.X+sz.X or origin.Y>=pos.Y+sz.Y,id.." overlaps "..controls[j]..context)
        end
    end
end

-- The Studio report showed GetGuiInset = (0,58), yet only 750 of 874
-- horizontal pixels were usable. Mock the actual ScreenGui contract, keeping
-- InputObject and AbsolutePosition coordinates relative to that safe region.
-- Lune computes geometry, not glyphs. Inspect the opaque caption itself,
-- not the transparent accessibility text on the button behind it.
-- Geometry only. Studio still owns CoreGui hit testing and touch delivery.
local function checkTarget(button,points)
    local p,s=button.AbsolutePosition,button.AbsoluteSize
    for _,offset in points do
        local x,y=p.X+offset[1],p.Y+offset[2]
        assert(x>=0 and x<screen.AbsoluteSize.X and y>=0 and y<screen.AbsoluteSize.Y)
        local function check(obj)
            if not obj.Visible then return end
            if obj~=button and obj.ClassName=="TextButton" and obj.Active then
                local a,b=obj.AbsolutePosition,obj.AbsoluteSize
                assert(x<a.X or x>=a.X+b.X or y<a.Y or y>=a.Y+b.Y,
                    button.Name.." overlaps "..obj.Name.." "..obj.Text)
            end
            for _,child in obj.children do check(child) end
        end
        check(button.Parent.Parent)
    end
end
local function checkPackType()
    local root=assert(find(screen,"Backpack"))
    local scale=root:FindFirstChildOfClass("UIScale").Scale
    local title=assert(find(root,"PackTitle"))
    local bag,loot=assert(find(root,"Grid_bag")),assert(find(root,"Grid_loot"))
    assert(find(bag,"Art_LC48") and find(bag,"Art_LC78") and find(loot,"Art_LC79"))
    assert(not find(loot,"Art_LC48") and not find(bag,"Art_LC79"))
    local hint=assert(find(root,"PackHint"))
    local status=assert(find(root,"LootStatus"))
    assert(hint:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize*scale>=12)
    assert(status:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize*scale>=12)
    assert(status.AbsolutePosition.Y+status.AbsoluteSize.Y<=find(root,"StorageTray").AbsolutePosition.Y+find(root,"StorageTray").AbsoluteSize.Y)
    assert(title.Text=="BA LÔ" and not title.TextWrapped and not title.TextScaled)
    assert(title.TextSize*scale>=12 and title.AbsoluteSize.X>=title.TextSize*scale*3.2)
    local previous
    for _,name in {"ClosePack",input.TouchEnabled and "Xếp gọn" or "Xếp gọn [G]","Tùy chọn"} do
        local b=assert(find(root,name),name)
        local label=assert(b:FindFirstChild("ButtonCaption"))
        assert(b.TextTransparency==1 and label.Visible and (label.TextTransparency or 0)==0)
        assert(label.Text==b.Text and not label.TextScaled and not label.TextWrapped)
        assert(not label:FindFirstChildOfClass("UITextSizeConstraint"))
        assert(label.TextSize*scale>=12 and label.AbsoluteSize.Y>=label.TextSize*scale,name)
        assert(b.AbsoluteSize.X>=44 and b.AbsoluteSize.Y>=44,name)
        if previous then assert(b.AbsolutePosition.X-previous.AbsolutePosition.X-previous.AbsoluteSize.X>=7.99) end
        if name~="ClosePack" then previous=b end
    end
    checkTabs(1)
    for i=1,3 do
        local tab=find(root,"Tab"..i)
        assert(tab.AbsoluteSize.Y>=44 and tab.AbsoluteSize.X>=44)
        local caption=assert(find(tab,"TabCaption"))
        assert(not caption.TextScaled and caption.TextSize*scale>=12 and caption.AbsoluteSize.Y>=caption.TextSize*scale)
        assert(tab.AbsolutePosition.Y+tab.AbsoluteSize.Y<=find(root,"Grid_loot").AbsolutePosition.Y)
    end
end
state.canUndo=false
-- Simulated usable viewport and asymmetric cutouts, not device measurements.
local sizes={{705,338,48,48,58,22},{705,338,0,0,0},{874,402,62,62,58},{874,402,62,0,58},{874,402,0,62,58},{800,360,0,0,58},{844,390,44,0},{844,390,0,44},{1366,768},{1024,768},{812,375},{390,844},{360,740},{320,480},{320,568},{640,360},{568,320,44},{896,414,44}}
for _,size in ipairs(sizes) do
    notch=size[3] or 0
    rightNotch=size[4] or notch
    top=size[5] or 36
    screen.AbsoluteSize=r.Vector2.new(size[1]-notch-rightNotch,size[2]-top-(size[6] or 0))
    setTouch(size[1]<900)
    resize.fire()
    key("B")
    assert(find(screen,"IndexButton"))
    frame()
    if top>=26 and screen.AbsoluteSize.X>=600 then
        local nav=find(screen,"CompassBar")
        assert(nav.AbsolutePosition.Y==2-top,"compass must move above field HUD")
        local mid=(screen.AbsoluteSize.Y-top)/2
        local goal=assert(find(screen,"CellGoal"),"safe area must retain V4")
        assert(goal.AbsolutePosition.Y+goal.AbsoluteSize.Y<mid-20)
    end
    -- Left-side shortcut must never cover the Studio controls or event banner.
    for _,testing in {false,true} do
        for _,weather in {false,true} do
            local idle=sample()
            idle.event=nil
            idle.test=testing
            if not testing and not weather then idle.msg="Bạn đã rời quầy." end
            if weather then idle.disaster=1 end
            notify(idle)
            frame()
            if idle.msg then
                local notice=assert(find(screen,"FieldNotice"))
                assert(notice.Text==idle.msg)
                if screen.AbsoluteSize.X>=600 and screen.AbsoluteSize.Y>=250 then
                    assert(notice.AbsoluteSize.X>=150)
                elseif screen.AbsoluteSize.Y>=450 or screen.AbsoluteSize.X<480 then
                    assert(notice.AbsoluteSize.X==math.min(386,screen.AbsoluteSize.X-16))
                    assert(notice.AbsolutePosition.Y+notice.AbsoluteSize.Y<=find(screen,"StaminaBar").AbsolutePosition.Y)
                else
                    assert(notice.AbsoluteSize.X>=150)
                    assert(notice.AbsolutePosition.X+notice.AbsoluteSize.X<=find(screen,"StaminaBar").AbsolutePosition.X)
                end
            end
            checkHUD(testing,weather)
            if testing then
                click("Studio")
                frame()
                click("Tua 1 đợt")
                assert(net.op=="skip")
            end
        end
    end
    notify(first)
    frame("index"..size[1])
    if size[1]==874 then
        local width=if notch==62 and rightNotch==62 then 750 else 812
        assert(screen.AbsoluteSize==r.Vector2.new(width,344))
        local nextChest=table.clone(first)
        nextChest.cells=1
        notify(nextChest)
        frame("next874")
        local hint=find(screen,"MapDistance")
        assert(hint.Text:find("Rương") and hint.AbsolutePosition.X+hint.AbsoluteSize.X<=width)
    end
    if input.TouchEnabled then
        root.Position=r.Vector3.new(0,4,-237)
        notify(first)
        assert(line("MapDistance")=="Rương · 0.8 m")
        local pick=sample()
        pick.seq=state.seq+1
        pick.key="Outer_01"
        pick.cells=0
        notify(pick)
        assert(find(screen,"Chạm vào món vừa soi để lấy 1 mảnh pin."))
        key("B")
        root.Position=r.Vector3.new(0,4,-305)
    end
    local priorList=listEnabled
    click("IndexButton")
    assert(not listEnabled)
    frame()
    if input.TouchEnabled then
        local button=assert(find(screen,"CloseIndex"))
        assert(button.AbsoluteSize.X>=44 and button.AbsoluteSize.Y>=44,"Index target too small")
        assert(button.AbsolutePosition.Y+button.AbsoluteSize.Y<=find(screen,"Bệnh viện").Parent.AbsolutePosition.Y)
        if size[1]==705 or size[1]==874 then
            local w,h=button.AbsoluteSize.X,button.AbsoluteSize.Y
            checkTarget(button,{{1,1},{1,h-1},{w-1,1},{w-1,h-1}})
            print("PASS: Index close corners (geometry only)",size[1],size[2],notch,rightNotch)
        end
        click("IslandGuide")
        frame()
        for i=1,8 do
            local tile=find(screen,"Isle"..i)
            assert(tile.AbsoluteSize.Y>=44 and tile.AbsoluteSize.X>=44,"small island tile "..size[1])
            assert(tile.AbsolutePosition.Y+tile.AbsoluteSize.Y<=screen.AbsoluteSize.Y)
        end
        click("IslandGuide")
    end
    click(input.TouchEnabled and "Đóng" or "Đóng  [J]",if input.TouchEnabled then E.UserInputType.Touch else E.UserInputType.MouseButton1)
    assert(listEnabled==priorList and not find(screen,"CollectionJournal"))
    assert(not find(screen,"PackActions"))
    for level=1,4 do
        state.packLv=level
        state.seq+=1
        state.event="search"
        net.OnClientEvent.fire(state)
        frame(if level==4 then "bag"..size[1] elseif level==1 then "starter"..size[1] else nil)
        if size[1]==705 or size[1]==1366 or size[1]==874 then checkPackType() end
        if size[1]==705 or size[1]==844 or size[1]==874 then
            local function checkLandscape()
                local loot,bag=find(screen,"Grid_loot"),find(screen,"Grid_bag")
                assert(loot.AbsolutePosition.X+loot.AbsoluteSize.X<=bag.AbsolutePosition.X)
                local pack=find(screen,"Backpack")
                local center=pack.AbsolutePosition.X+pack.AbsoluteSize.X/2
                assert(math.abs(center-screen.AbsoluteSize.X/2)<.1)
                assert(loot.AbsolutePosition.X>=0 and bag.AbsolutePosition.X+bag.AbsoluteSize.X<=screen.AbsoluteSize.X)
                return bag.AbsolutePosition.X
            end
            local oldX=checkLandscape()
            local priorClicks=clickCount
            local finger={UserInputType=E.UserInputType.Touch,Position=coordinate("loot",4,2,4)}
            input.InputBegan.fire(finger,false)
            finger.Position=coordinate("bag",6,level+3,level+4)
            input.InputChanged.fire(finger)
            notch,rightNotch=rightNotch,notch
            flip.fire()
            frame()
            assert(math.abs(checkLandscape()-oldX)<.1)
            net.op=nil
            input.InputEnded.fire(finger)
            assert(not net.op and clickCount==priorClicks,"orientation change sent a move or click")
            notch,rightNotch=rightNotch,notch
            flip.fire()
            frame()
            checkLandscape()
        end
        assert(commands(3)==3)
        local bulk=assert(find(screen,"Nhặt tất cả"))
        local x,y=bulk.AbsolutePosition,bulk.AbsoluteSize
        assert(y.X>=44 and y.Y>=44 and x.X>=0 and x.Y>=0)
        assert(x.X+y.X<=screen.AbsoluteSize.X+.1 and x.Y+y.Y<=screen.AbsoluteSize.Y+.1)
        checkTarget(bulk,{{1,1},{y.X-1,y.Y-1}})
        click("Tùy chọn")
        frame(if level==1 then "settings"..size[1] else nil)
        local motion=assert(find(screen,"ReduceMotion"))
        local auto=assert(find(screen,"AutoPack"))
        local luna=assert(find(screen,"Lời nhắc của Luna"))
        assert(luna.TextScaled and luna.AbsoluteSize.Y>0 and utf8.len(luna.Text)==17)
        if size[1]==705 or size[1]==1366 then
            local menu=assert(find(screen,"PackOptions"))
            local previous
            for _,id in {"Xong","AutoPack","ShowPrices","DiscoverySound","DiscoveryGlow","ReduceMotion","LunaHints","Bodycam","Music","OpenIndex"} do
                local button=assert(find(menu,id),id)
                assert(button.AbsoluteSize.Y>=44 and button.AbsoluteSize.X>=44,id)
                if id=="OpenIndex" and size[6] then
                    local done=find(menu,"Xong")
                    assert(button.AbsolutePosition.X+button.AbsoluteSize.X+8<=done.AbsolutePosition.X)
                    assert(button.AbsolutePosition.Y+button.AbsoluteSize.Y+7.99<=auto.AbsolutePosition.Y)
                elseif previous and (id~="ReduceMotion" or size[1]==1366) then
                    assert(button.AbsolutePosition.Y-previous.AbsolutePosition.Y-previous.AbsoluteSize.Y>=7.99,id)
                end
                previous=button
            end
        end
        if size[1]==705 or size[1]==874 or size[1]==800 or size[1]==568 then
            assert(auto.AbsolutePosition.X+auto.AbsoluteSize.X<motion.AbsolutePosition.X)
            assert(auto.AbsolutePosition.Y==motion.AbsolutePosition.Y)
        else
            assert(auto.AbsolutePosition.Y~=motion.AbsolutePosition.Y or auto.AbsolutePosition.X~=motion.AbsolutePosition.X)
        end
        click("Xong")
        touchDrag(level)
        click("An toàn")
        frame(if level==1 then "safe"..size[1] else nil)
        key("J")
        if not find(screen,"Card_LC48") then click("Bệnh viện") end
        assert(find(find(screen,"Card_LC48"),"Art_LC48"))
        frame(if level==4 then "journal"..size[1] else nil)
        key("J")
        state.event="sample" state.inspect=2
        net.OnClientEvent.fire(state)
        assert(find(screen,"Đặt lại") and find(screen,"InspectCard"))
        frame(if level==4 then "view"..size[1] else nil)
        key("B")
        state.inspect=nil state.event="locker" state.home=true
        net.OnClientEvent.fire(state)
        frame(if level==1 then "store"..size[1] else nil)
        assert(commands(4)==4)
        click("Kho 1/3")
        frame()
        assert(find(screen,"Kho 2/3"))
        local choice={UserInputType=E.UserInputType.Touch,Position=coordinate("bag",4,1,level+4)}
        input.InputBegan.fire(choice,false)
        input.InputEnded.fire(choice)
        click("Thêm")
        frame()
        assert(not find(screen,"Bán  •  104.960 xu") and not find(screen,"Bỏ"))
        click("Xong")
        assert(not find(screen,"Mua đồ"))
        local offer=sample()
        offer.event="market"
        offer.stall="sell"
        offer.key=nil
        offer.seq=state.seq+1
        offer.packLv=level
        net.OnClientEvent.fire(offer)
        assert(find(screen,"TradingDesk") and not find(screen,"Backpack") and not find(screen,"Storage"))
        net.op=nil
        key("G") key("J")
        assert(not net.op and not find(screen,"CollectionJournal"))
        if level==1 then
            frame("sell"..size[1])
            local desk=assert(find(screen,"TradingDesk"))
            assert(find(desk,"IndigoFace") and find(find(desk,"SaleTray"),"ReflectedLight"))
            assert(find(find(desk,"Source_bag"),"SelectedMark"))
            assert(find(find(desk,"Offer1"),"Art_LC78") and find(find(desk,"TradeDetails"),"Art_LC78"))
            click("Bán tất cả")
            assert(line("TradeAction")=="Bán 3 món" and find(screen,"5.910 xu") and find(screen,"379.930 xu"))
            assert(find(screen,"Preview3") and not find(screen,"Preview4") and not find(screen,"Offer1"))
            frame("bulk"..size[1])
            click("TradeAction")
            assert(not net.op and find(screen,"Xác nhận bán 3 món"))
            click("Below5")
            assert(not net.op and line("TradeAction")=="Bán 4 món" and find(screen,"32.150 xu"))
            click("Below6")
            assert(find(screen,"Sẽ bán cả 2 món vàng!") and find(screen,"313.750 xu") and not find(screen,"104.960"))
            click("TradeAction")
            assert(not net.op and find(screen,"Xác nhận bán 6 món"))
            frame("gold"..size[1])
            click("Source_safe")
            assert(find(find(desk,"Source_safe"),"SelectedMark") and not find(find(desk,"Source_bag"),"SelectedMark"))
            click("TradeAction")
            assert(not net.op and find(screen,"Không có món phù hợp"))
            click("Source_bag")
            assert(line("TradeAction")=="Bán 3 món")
            click("Bán từng món")
            click("Offer2")
            click("TradeAction")
            assert(not net.op and find(screen,"Đang khóa"))
            assert(find(screen,"Giá món") and find(screen,"Số dư hiện tại") and not find(screen,"Số dư mới"))
            click("Source_safe")
            assert(find(screen,"Ngăn này đang trống") and not find(screen,"TradeAction"))
            click("Source_bag")
            click("TradeAction")
            assert(not net.op and find(screen,"Xác nhận bán"))
            click("Offer3")
            assert(not net.op and not find(screen,"Xác nhận bán"))
            click("TradeAction")
            click("TradeAction")
            assert(net.op=="sell" and net.cmd.src=="bag" and net.cmd.i==3 and net.seq==offer.seq)
            net.op=nil
            click("TradeAction")
            assert(not net.op)
        end
        click("CloseMarket")
        assert(net.op=="close" and not find(screen,"TradingDesk"))
        mockUpgrades(offer)
        offer.stall="upgrade"
        notify(offer)
        frame(if level==1 then "shop"..size[1] else nil)
        assert(not find(screen,"Source_bag") and not find(screen,"BulkMode"))
        net.op=nil
        for _,id in {"Upgrade1","Upgrade2","Upgrade3","TradeAction"} do
            assert(find(screen,id).Size.Y.Offset*(282-14)/424>=44,"small R2 touch target")
        end
        click("Upgrade3")
        assert(find(screen,"Tập luyện") and find(screen,"0 / 15 XP") and find(screen,"100 → 110"))
        click("TradeAction")
        assert(not net.op)
        click("SwordRack")
        for i=1,6 do
            click("Tier"..i)
            assert(find(screen,"SwordName") and not find(screen,"TradeAction"))
            if i==5 then assert(line("SwordRecipe")=="Trụ nhật hoa    1 / 1") end
        end
        frame(if level==1 then "swords"..size[1] else nil)
        click("ZoomIn") click("ZoomOut") click("ResetSword")
        services.RunService.RenderStepped.fire(.016)
        assert(not net.op)
        click("SwordRack")
        net.op=nil
        click("TradeAction")
        if level==1 then
            assert(not net.op and find(screen,"Xác nhận mua") and find(screen,"367.520 xu"))
            click("Upgrade2")
            assert(not net.op and find(screen,"Nâng cấp"))
            click("Upgrade1")
            click("TradeAction")
            click("TradeAction")
            assert(net.op=="pack" and net.seq==offer.seq)
        elseif level==4 then
            assert(not net.op and find(screen,"Đã tối đa"))
            click("Weapons")
            frame("arms"..size[1])
            for id=1,4 do
                assert(find(screen,"WeaponIcon"..id).ClassName=="Frame")
                if extra and not noAtlas then
                    assert(find(find(screen,"WeaponIcon"..id),"Art_Gear.weapons["..id.."]"))
                end
                local entry=assert(find(screen,"Upgrade"..id))
                local amount=assert(find(entry,"OfferPrice"))
                assert(find(entry,"PriceWell") and find(entry,"OfferDetail").TextSize>=16)
                assert(amount.TextScaled and amount.TextXAlignment==E.TextXAlignment.Right)
                for _,part in {"OfferTitle","OfferDetail"} do
                    local field=assert(find(entry,part))
                    assert(field.TextScaled and utf8.len(field.Text))
                    assert(field.Position.X.Offset+field.Size.X.Offset<amount.Position.X.Offset)
                end
                local before=clickCount
                click("Upgrade"..id)
                assert(clickCount==before+1,"double click after redrawing equipment list")
                for j=1,4 do
                    assert((find(find(screen,"Upgrade"..j),"SelectedMark")~=nil)==(id==j))
                end
                local view=assert(find(screen,"WeaponPreview"))
                assert(view.ClassName=="ViewportFrame" and view.CurrentCamera.CFrame.Position.Z>0)
                assert(find(view,"Display"..(13+id)).pose and view.Ambient and view.LightDirection)
            end
            click("Upgrade2")
            click("TradeAction")
            assert(not net.op and find(screen,"Đang dùng"))
            click("Upgrade1")
            click("TradeAction")
            click("TradeAction")
            assert(net.op=="weapon" and net.cmd==1)
        end
        state.home=false
    end
end
print("PASS: drag targets, visible captions and control bounds on "..#sizes.." configurations including left and right cutouts and 4 bag levels")

-- After a failed touch pickup, a suggestion must require a second, deliberate tap.
local full=sample()
full.seq=state.seq+1
full.bag={}
for y=1,5 do for x=1,6 do table.insert(full.bag,specimen(49,x,y)) end end
full.bag[23].value=500
full.loot={specimen(49,1,1)}
full.loot[1].order=1
full.total,full.found,full.scan=1,1,nil
local function tapChest()
    full.event="search"
    net.OnClientEvent.fire(full)
    frame()
    local tap={UserInputType=E.UserInputType.Touch,Position=coordinate("loot",1,1,4)}
    input.InputBegan.fire(tap,false)
    input.InputEnded.fire(tap)
    assert(net.cmd.quick and net.cmd.src=="loot" and net.cmd.dst=="bag")
    full.event="notice"
end
tapChest()
net.OnClientEvent.fire(full)
assert(find(screen,"Cất gợi ý") and net.cmd.src=="loot")
click("Cất gợi ý")
assert(net.cmd.src=="bag" and net.cmd.i==23 and net.cmd.dst=="safe" and net.seq==full.seq)
tapChest()
full.seq+=1
net.OnClientEvent.fire(full)
assert(not find(screen,"Cất gợi ý"))
print("PASS: explicit quick-safe suggestion after touch rejection, stale response ignored")

assert(attempts==1 and atlases==(noAtlas and 0 or 1) and line("BagSpace")=="Đầy  30/30")
print("PASS: shared bag icons, wallet and capacity indicators")

key("B")
-- Double-click on a revealed chest item quick-loots on desktop without breaking single click.
setTouch(false)
net.op,net.cmd=nil,nil
local dblState=sample()
dblState.seq=full.seq+1
dblState.loot={specimen(49,1,1)}
dblState.loot[1].order=1
dblState.total,dblState.found,dblState.scan=1,1,nil
dblState.event="search"
notify(dblState)
local clickPos=coordinate("loot",1,1,4)
local click1={UserInputType=E.UserInputType.MouseButton1,Position=clickPos}
input.InputBegan.fire(click1,false)
input.InputEnded.fire(click1)
assert(not net.op)
local click2={UserInputType=E.UserInputType.MouseButton1,Position=clickPos}
input.InputBegan.fire(click2,false)
input.InputEnded.fire(click2)
assert(net.op=="move" and net.cmd.quick and net.cmd.src=="loot" and net.cmd.dst=="bag")
dblState.event="end"
notify(dblState)
print("PASS: mouse double-click quick loot in chest")

local fresh=sample()
fresh.seq=dblState.seq+1
fresh.event=nil
fresh.discovered.LC51=true
notify(fresh)
do
    local mission=table.clone(first)
    mission.test=true
    mission.msg="Bạn đã rời quầy."
    mission.shield=30
    mission.streak=2
    mission.contract={title="Bán đồ kiếm 1.500 xu",progress=1499,goal=1500,reward=1000}
    now=4
    notify(mission)
    -- B opens the safe pocket. Compare rendered bounds after the main UIScale,
    -- including the portrait footer and both columns of the contract row.
    local function checkSafeLabels()
        local labels={"Túi an toàn","4 ô được bảo vệ khi bị hạ. Không chứa pin lõi.",
            "ContractTitle","ContractProgress","ContractReward","Lưu trong phiên  •  Đã giao 0 pin lõi."}
        for i,name in ipairs(labels) do
            local item=assert(find(screen,name),name)
            local p,s=item.AbsolutePosition,item.AbsoluteSize
            assert(s.X>0 and s.Y>0 and p.Y>=0 and p.Y+s.Y<=screen.AbsoluteSize.Y)
            for j=1,i-1 do
                local other=find(screen,labels[j])
                local q,t=other.AbsolutePosition,other.AbsoluteSize
                assert(p.X>=q.X+t.X-.01 or q.X>=p.X+s.X-.01 or p.Y>=q.Y+t.Y-.01 or q.Y>=p.Y+s.Y-.01,
                    string.format("%s overlaps %s at y=%.2f / %.2f",name,labels[j],p.Y,q.Y))
            end
        end
    end
    local oldTop=top
    top=58
    setTouch(false)
    screen.AbsoluteSize=r.Vector2.new(1450,586-top)
    resize.fire()
    key("B")
    frame()
    checkSafeLabels()
    assert(math.abs(find(screen,"Túi an toàn").AbsoluteSize.Y-44.28)<.01)
    key("B")
    top=oldTop
    print("PASS: safe pocket title, description, contract and footer at 1450x586 with 58px inset")
    -- GP-04: passive snapshots must never request, advance or pay a contract.
    do
        local fire=net.FireServer
        local calls=0
        function net:FireServer(op,...)
            calls+=1
            return fire(self,op,...)
        end
        local s=table.clone(mission)
        s.msg=nil
        local oldSize=screen.AbsoluteSize
        local oldTouch=input.TouchEnabled
        local oldLeft,oldRight=notch,rightNotch
        key("B")
        for _,row in ipairs({
            {"open","Mở 3 rương đồ",3,700,"+700 xu"},
            {"grade2","Nhặt 2 món Hạng 2+",2,900,"+900 xu"},
            {"supply","Mở 1 Kiện hàng rơi",1,1200,"+1.200 xu"},
            {"use","Dùng 1 vật phẩm tiêu hao",1,650,"+650 xu"},
            {"sell","Bán đồ kiếm 1.500 xu",1500,1000,"+1.000 xu"},
        }) do
            local kind,title,goal,reward,expected=table.unpack(row)
            s.seq+=1
            s.contract={kind=kind,title=title,progress=0,goal=goal,reward=reward}
            notify(s)
            assert(line("ContractProgress")=="0/"..goal)
            s=table.clone(s)
            s.contract=table.clone(s.contract)
            s.contract.progress=goal-1
            notify(s)
            for _,size in ipairs({{1366,768},{705,338},{874,402,62,0,58},{874,402,0,62,58}}) do
                setTouch(size[1]~=1366)
                notch,rightNotch,top=size[3] or 0,size[4] or 0,size[5] or 0
                screen.AbsoluteSize=r.Vector2.new(size[1]-notch-rightNotch,size[2]-top)
                resize.fire()
                frame()
                checkSafeLabels()
                assert(line("ContractTitle")==title and line("ContractProgress")==(goal-1).."/"..goal)
                assert(line("ContractReward")==expected)
            end
            key("B")
            assert(not find(screen,"MissionCard"))
            key("B")
            notify(s)
            assert(line("ContractReward")==expected and s.cash==mission.cash and s.contract.progress==goal-1)
        end
        s=table.clone(s)
        s.contract=nil
        notify(s)
        assert(not find(screen,"MissionCard") and not find(screen,"ContractReward"))
        key("B")
        assert(calls==0,"passive contract display sent a request")
        -- GP-04 choices: the same inventory seq can carry a new generation.
        local options={
            {kind="open",risk="An toàn",title="Mở 3 rương ngoài",goal=3,reward=700},
            {kind="grade2",risk="Khám phá",title="Nhặt 2 món Hạng 2+",goal=2,reward=900},
            {kind="supply",risk="Tranh chấp",title="Mở 1 Kiện hàng rơi",goal=1,reward=1200},
        }
        local function snapshot(gen,progress,event,index)
            local state=table.clone(s)
            state.event=event
            state.contract=table.clone(options[index or 2])
            local c=state.contract
            c.selected=true
            c.generation=gen
            c.progress=progress
            c.choices=options
            notify(state)
        end
        snapshot(41,0)
        key("B")
        click("Hợp đồng")
        net.OnClientEvent.fire({effect="reward",msg="Hoàn thành hợp đồng"})
        assert(not find(screen,"Chọn"),"must dismiss preview when its text is replaced")
        local function target(label)
            frame()
            local b=assert(find(screen,label),label)
            local size=b.AbsoluteSize
            assert(size.X>=44 and size.Y>=44,label)
            checkTarget(b,{{1,1},{size.X-1,size.Y-1}})
            return b
        end
        for _,size in ipairs({{705,338},{874,402,62,0,58},{874,402,0,62,58},{390,844},{1366,768}}) do
            notch,rightNotch,top=size[3] or 0,size[4] or 0,size[5] or 0
            setTouch(size[1]<900)
            screen.AbsoluteSize=r.Vector2.new(size[1]-notch-rightNotch,size[2]-top)
            resize.fire()
            target("Hợp đồng")
            click("Hợp đồng")
            for i,opt in ipairs(options) do
                if i>1 then click("Tiếp") end
                local hint=line("PackHint")
                assert(hint:find(opt.risk,1,true) and hint:find(opt.title,1,true))
                assert(hint:find(({"700","900","1.200"})[i].." xu",1,true))
                target("Tiếp")
                target("Hủy")
                if i~=2 then target("Chọn") end
                checkSafeLabels()
            end
            click("Hủy")
            assert(calls==0 and line("ContractTitle")==options[2].title)
        end
        click("Hợp đồng")
        local stale=target("Chọn")
        snapshot(42,0)
        stale.Activated.fire({UserInputType=E.UserInputType.Touch})
        assert(calls==0 and not find(screen,"Chọn"))
        click("Hợp đồng")
        local before=clickCount
        click("Chọn",E.UserInputType.Touch)
        stale.Activated.fire({UserInputType=E.UserInputType.Touch})
        assert(clickCount==before+1 and calls==1 and net.op=="chooseContract")
        assert(net.cmd.kind=="open" and net.cmd.generation==42 and net.seq==s.seq)
        for k in net.cmd do assert(k=="kind" or k=="generation") end
        assert(line("ContractTitle")==options[2].title and line("ContractReward")=="+900 xu")
        snapshot(42,0,"notice")
        click("Hợp đồng")
        click("Tiếp")
        click("Tiếp")
        click("Chọn")
        assert(calls==2 and net.cmd.kind=="supply")
        snapshot(43,0,"contract",3)
        assert(line("ContractTitle")==options[3].title and line("ContractReward")=="+1.200 xu")
        click("Hợp đồng")
        click("Tiếp")
        key("B")
        key("B")
        assert(calls==2 and not find(screen,"Chọn"))
        local timeout
        local oldDelay=env.task.delay
        env.task.delay=function(seconds,fn)
            if seconds==2 then timeout=fn end
        end
        click("Hợp đồng")
        click("Tiếp")
        click("Chọn")
        assert(calls==3 and net.cmd.kind=="grade2" and net.cmd.generation==43)
        assert(timeout and not find(screen,"Hợp đồng"))
        timeout()
        assert(calls==3 and find(screen,"Hợp đồng"))
        click("Hợp đồng")
        click("Tiếp")
        local expired=timeout
        click("Chọn")
        expired()
        assert(calls==4 and not find(screen,"Hợp đồng"))
        env.task.delay=oldDelay
        snapshot(44,0,"contract")
        click("Hợp đồng")
        click("Tiếp")
        assert(find(screen,"Đã chọn").Interactable==false)
        click("Đã chọn")
        snapshot(44,1)
        assert(not find(screen,"Hợp đồng") and not find(screen,"Chọn"))
        assert(line("ContractProgress"):find("1/2",1,true) and line("ContractProgress"):find("Khám phá",1,true))
        key("B")
        key("B")
        assert(calls==4 and not find(screen,"Hợp đồng"))
        key("B")
        print("PASS: contract previews, rotation, cancellation, stale generation, one request, rejection and progress lock")
        net.FireServer=fire
        notch,rightNotch,top=oldLeft,oldRight,oldTop
        screen.AbsoluteSize=oldSize
        setTouch(oldTouch)
        resize.fire()
        notify(mission)
        print("PASS: five server contract snapshots, same revision, rotation, reopen and removal without requests")
    end
    local movement=env.require(client.Movement).getState()
    movement.bodycam=true
    -- Studio Galaxy A06 at 705 x 338 leaves 609 x 258 for field controls.
    do
        local savedTop, left, right = top, notch, rightNotch
        top, notch, rightNotch = 58, 48, 48
        setTouch(true)
        screen.AbsoluteSize=r.Vector2.new(609,258)
        resize.fire()
        frame()
        checkHUD(true,false)
        assert(find(screen,"CompassBar").AbsolutePosition.Y==-56)
        assert(find(screen,"Wallet").AbsolutePosition.Y<find(screen,"PackButton").AbsolutePosition.Y)
        assert(find(screen,"HudOptions").AbsolutePosition.Y+44<=170)
        top, notch, rightNotch = savedTop, left, right
    end
    -- Rotate with no new server state or guidance update between sizes.
    for _,case in {
        {609,258,true},{1094,565,false},{390,786,true},{750,344,true},{480,284,true},{568,320,true},
        {444,262,true},{480,262,true},{600,300,true},{640,324,true},{656,449,false},{657,450,false},{759,600,false},
        {760,600,false},{763,450,true},{764,450,true},{800,302,true},{2560,1024,false},
    } do
        local w,h,touch=table.unpack(case)
        setTouch(touch)
        screen.AbsoluteSize=r.Vector2.new(w,h)
        flip.fire()
        services.RunService.RenderStepped.fire(.016)
        frame()
        checkHUD(true,false)
        assert((find(screen,"ZoomButton")~=nil)==touch)
        local mini=assert(find(screen,"Minimap"))
        assert(mini.AbsoluteSize.X>=85)
        if w>=600 and h>=250 then
            assert(mini.AbsolutePosition.X>w*.65,"V4 map on right")
        else
            assert(mini.AbsolutePosition.X<=16)
        end
        if touch then assert(mini.AbsolutePosition.Y+mini.AbsoluteSize.Y<=h-100) end
        assert(not find(screen,"Mission") and not find(screen,"Direction"))
        assert(listEnabled and line("Cells")=="0/2" and line("ShieldTag")=="Giáp +30")
        local nav=find(screen,"CompassBar")
        if top>=26 and w-topLeft>=160 then
            assert(nav.AbsolutePosition.Y==2-top and nav.AbsolutePosition.X>=topLeft,"use available top strip")
        else
            assert(nav.AbsolutePosition.Y==2,"fall back inside the safe viewport")
        end
        if find(screen,"CompassBar") then
            local clip=find(screen,"CompassClip")
            local home=find(clip,"HomeBlip")
            for _,mark in ipairs(clip.children) do
                if mark.Visible then
                    assert(mark.AbsolutePosition.X>=clip.AbsolutePosition.X)
                    assert(mark.AbsolutePosition.X+mark.AbsoluteSize.X<=clip.AbsolutePosition.X+clip.AbsoluteSize.X)
                    if home and mark.Name:sub(1,4)=="Dir_" then
                        assert(mark.AbsolutePosition.Y+mark.AbsoluteSize.Y<=home.AbsolutePosition.Y,"Home covers compass")
                    end
                end
            end
        end
        assert(not find(screen,"ContractCard") and not find(screen,"ContractSummary") and not find(screen,"Luna"))
        assert((find(screen,"StreakBadge")~=nil)==(w>=764 and h>=450))
        key("B")
        frame()
        assert(not find(screen,"Tab1") and not find(screen,"GuideTitle"))
        assert(find(find(screen,"MissionCard"),"ContractReward") and find(screen,"SafeDescription").TextWrapped)
        assert(line("ContractProgress")=="1499/1500" and line("ContractReward")=="+1.000 xu")
        checkSafeLabels()
        key("B")
    end
    setTouch(true)
    screen.AbsoluteSize=r.Vector2.new(750,344)
    resize.fire()
    mission.bag={{name="Túi cứu thương",w=2,h=2}}
    mission.disaster=1
    notify(mission)
    frame()
    checkHUD(true,true)
    assert(find(screen,"Hotbar") and line("Risk"):find("Giáp +30",1,true))
    screen.AbsoluteSize=r.Vector2.new(609,258)
    resize.fire()
    frame()
    checkHUD(true,true)
    assert(find(screen,"Hotbar"))
    screen.AbsoluteSize=r.Vector2.new(750,344)
    resize.fire()
    assert(not find(screen,"Luna") and not find(screen,"ContractSummary"))
    mission.disaster=nil
    mission.bag={{name="Test",w=6,h=5}}
    notify(mission)
    frame()
    checkHUD(true,false)
    assert(line("Capacity"):find("30/30 !") and not find(screen,"ContractSummary"))
    movement.bodycam=false
    now=0
    setTouch(false)
    screen.AbsoluteSize=r.Vector2.new(1096,605)
    resize.fire()
    notify(fresh)
    assert(not find(screen,"ContractCard") and not find(screen,"ContractSummary"))
    assert(ptptWrites==(if noAtlas then 0 else 1),"rotating must not reallocate the toolbar")
    print("PASS: Ptpt horizontal toolbar, wallet, meter layering and three labelled actions")
    print("PASS: reserved player list column, contract, compass, priority messages and live rotation")
end
click("IndexButton")
if not find(screen,"Card_LC51") then click("Bệnh viện") end
assert(find(find(screen,"Card_LC51"),"MỚI") and line("CrystalHint")=="Thêm 4 món mới")
key("J")
click("IndexButton")
assert(not find(screen,"MỚI"))
key("J")
local award=env.require(client.Journal).award
for n,expected in pairs({[0]=0,[1]=1,[7]=1,[8]=2,[15]=2,[16]=3,[31]=3,[32]=4}) do
    assert(award(n)==expected)
end
-- A long CoreGui list can consume clicks over the inventory at any resolution.
-- Check the on/off state across child dialogs, forced closes, and destruction.
assert(listEnabled)
setTouch(false)
notch,rightNotch,top=0,0,58
screen.AbsoluteSize=r.Vector2.new(1096,605)
resize.fire()
for _,enabled in {false,true} do
    listEnabled=enabled
    click("PackButton")
    frame()
    assert(not listEnabled)
    key("J")
    click("CloseIndex")
    assert(not listEnabled and find(screen,"ClosePack"))
    frame()
    local close=find(screen,"ClosePack")
    local w,h=close.AbsoluteSize.X,close.AbsoluteSize.Y
    checkTarget(close,{{w/2,h/4},{w/2,3*h/4}})
    click("ClosePack")
    assert(listEnabled==enabled)
    click("IndexButton")
    assert(not listEnabled)
    click("CloseIndex")
    assert(listEnabled==enabled)
end
local core=sample()
core.seq=fresh.seq+1
core.unit="A"
core.cash=0
core.active=true
core.cells=2
core.baseLv=1
core.autoPack=false
core.canUndo=false
core.delivered=0
local function medkit(x)
    return {name="Túi cứu thương",value=1640,grade=2,w=2,h=2,x=x,y=1,icon=11}
end
core.bag={medkit(1),medkit(4),specimen(73,6,1)}
core.bag[3].locked=true
core.safe={specimen(49,1,1)}
core.key=nil
core.core=true
core.event=nil
notify(core)
click("PackButton")
assert(line("PackHint")=="Đang giữ pin lõi. Về kho để giao.")
core.home=true
core.event="locker"
screen.AbsoluteSize=r.Vector2.new(812,605)
resize.fire()
notify(core)
frame("homeQA")
assert(line("BagSpace")=="10 / 30 ô" and line("BagValue")=="20.560 xu")
assert(line("PackHint")=="Bấm Gửi + pin để giao pin và cất đồ.")
click("Gửi + pin")
assert(net.op=="all" and net.seq==core.seq)
core.event="moved"
core.seq+=1
core.core=false
core.delivered=1
core.vault,core.bag=core.bag,{}
notify(core)
assert(line("BagSpace")=="0 / 30 ô" and find(find(screen,"Grid_vault"),"Locked"))
assert(not line("PackHint"):find("Gửi + pin",1,true))
if extra and not noAtlas then assert(find(find(screen,"Grid_vault"),"Art_Gear.spec[1]")) end
core.event="death"
notify(core)
assert(listEnabled)
click("PackButton")
assert(not listEnabled)
key("B")
assert(listEnabled)
setTouch(true)
fresh.seq=core.seq
print("PASS: player list restored on dismiss and death, correct core handoff before/at/after counter")

fresh.event="market"
fresh.stall="upgrade"
fresh.key=nil
fresh.cash=100
fresh.owned={["1"]=true}
fresh.seq+=1
notify(fresh)
net.op=nil
click("TradeAction")
assert(not net.op and find(screen,"Chưa ghi nhận"))
mockUpgrades(fresh)
do
    local quote=table.clone(fresh)
    quote.cash=8000
    mockUpgrades(quote)
    quote.upgrades.pack.cost=7900
    quote.upgrades.pack.nextSlots=39
    notify(quote)
    assert(find(screen,"7.900 xu") and find(screen,"Cấp 1    •    30  →  39 ô"))
    click("TradeAction")
    assert(not net.op and find(screen,"Xác nhận mua"))
    local changed=table.clone(quote)
    changed.seq+=1
    changed.event=nil
    notify(changed)
    click("TradeAction")
    assert(not net.op and find(screen,"Xác nhận mua"))
    click("TradeAction")
    assert(net.op=="pack" and net.seq==changed.seq)
    net.op=nil
    local refused=table.clone(changed)
    refused.event="notice"
    refused.msg="Giao dịch bị từ chối"
    notify(refused)
    assert(not net.op and line("TradeHint")==refused.msg and not find(screen,"Xác nhận mua"))
    fresh.seq=changed.seq+1
end
notify(fresh)
click("TradeAction")
assert(not net.op and find(screen,"Chưa đủ xu") and find(screen,"6.400 xu"))
click("Weapons")
click("TradeAction")
assert(net.op=="weapon" and net.cmd==1)
local repairState=table.clone(fresh)
repairState.seq+=1
repairState.cash=200
repairState.weapon=4
repairState.owned={["1"]=true,["4"]=true}
repairState.durability={["1"]=20,["4"]=10}
repairState.bag={
    {name="Dây đồng",icon=1,grade=1,value=200,w=1,h=1,x=1,y=1},
    {name="Ốc titan",icon=2,grade=1,value=200,w=1,h=1,x=2,y=1},
}
repairState.vault={}
repairState.event=nil
mockUpgrades(repairState)
notify(repairState)
click("Upgrade4")
net.op,net.cmd=nil,nil
click("TradeAction")
assert(not net.op and find(screen,"Xác nhận sửa"))
click("TradeAction")
assert(net.op=="repair" and net.cmd==4)
-- The next action is enabled only after the server acknowledges dagger repair.
local repaired=table.clone(repairState)
repaired.seq+=1
repaired.cash-=50
repaired.bag={repairState.bag[1]}
repaired.durability={["1"]=20,["4"]=20}
repaired.event="moved"
mockUpgrades(repaired)
notify(repaired)
click("Upgrade1")
net.op,net.cmd=nil,nil
assert(line("RepairWeapon")=="Sửa vũ khí (134 xu + 1 VL)")
click("RepairWeapon")
click("RepairWeapon")
assert(net.op=="repair" and net.cmd==1)
fresh.seq=repaired.seq+1
fresh.stall="sell"
fresh.safe={specimen(49,1,1)}
for i=1,9 do table.insert(fresh.vault,specimen(49,1,1)) end
notify(fresh)
click("Source_vault")
net.op=nil
click("BulkMode")
assert(find(screen,"1.800 xu") and find(screen,"Bán 9 món"))
click("NextPage")
assert(find(screen,"Preview9") and not find(screen,"Preview1"))
click("TradeAction")
assert(find(screen,"Xác nhận bán 9 món") and not net.op)
local refresh=table.clone(fresh)
refresh.seq+=1
refresh.event=nil
notify(refresh)
assert(not find(screen,"Xác nhận bán 9 món"))
click("TradeAction")
click("TradeAction")
assert(net.op=="sellAll" and net.seq==refresh.seq and net.cmd.src=="vault" and net.cmd.below==4)
net.op=nil
click("TradeAction")
assert(not net.op)
refresh.event="moved"
refresh.seq+=1
refresh.vault={}
notify(refresh)
assert(find(screen,"Bán tất cả") and not find(screen,"Below4"))
fresh.seq=refresh.seq+1
notify(fresh)
click("Source_vault")
click("NextPage")
assert(find(screen,"Offer9") and not find(screen,"Offer1"))
click("TradeAction")
local changed=table.clone(fresh)
changed.event=nil
changed.seq+=1
notify(changed)
assert(not find(screen,"Xác nhận bán"))
click("TradeAction")
click("TradeAction")
assert(net.op=="sell" and net.cmd.src=="vault" and net.cmd.i==9)
changed.event="moved"
changed.seq+=1
changed.vault={}
notify(changed)
click("Source_safe")
click("TradeAction")
click("TradeAction")
assert(net.op=="sell" and net.cmd.src=="safe")
local wornSell=table.clone(changed)
wornSell.seq+=1
wornSell.event="market"
wornSell.stall="sell"
local wornGold=specimen(76,1,1)
wornGold.baseValue=104960
wornGold.cond=80
wornGold.value=83968
wornSell.bag={wornGold}
notify(wornSell)
assert(find(screen,"80%") and find(screen,"83.968 xu") and
    find(screen,cfg.grades[wornGold.grade].."  •  "..wornGold.w.."×"..wornGold.h.."  •  80% (gốc 104.960)"))
changed.seq=wornSell.seq+1
changed.event="end"
changed.stall=nil
notify(changed)
assert(not find(screen,"TradingDesk") and find(screen,"PackButton") and listEnabled)
key("B")
key("B")
local Movement=env.require(client.Movement)
for _,pair in {{0,5,25},{825,10,40}} do
    Movement.setFitness({xp=pair[1]})
    local runner=table.clone(Movement.getState())
    runner.sprintHeld=true
    runner.blocked=false
    assert(runner.stamina==pair[2]*20 and runner.maxStamina==runner.stamina)
    for _=1,pair[2]*10-1 do
        assert(Movement.stepState(runner,.1,true)==pair[3] and not runner.exhausted)
    end
    Movement.stepState(runner,.1,true)
    assert(runner.stamina==0 and runner.exhausted)
end
local upgraded=Movement.getState()
upgraded.stamina=1
Movement.applyBoost(6)
assert(upgraded.stamina==200 and upgraded.boostTimer==6)
local boosted=table.clone(upgraded)
boosted.sprintHeld=true
boosted.blocked=false
assert(Movement.stepState(boosted,.1,true)==40 and math.abs(boosted.stamina-199.1)<.001)
upgraded.boostTimer=0
Movement.setFitness({xp=0})
print("PASS: continuous sprint lasts 5s at 25 and 10s at 40 stud/s")
local sim=Movement.createState()
sim.sprintHeld=true
for _=1,10 do assert(Movement.stepState(sim,.1,true)==Movement.sprintSpeed) end
assert(sim.stamina==80 and sim.mode=="sprint")
local slid,kind=Movement.trySlide(sim,true,r.Vector3.new(0,0,-1),r.Vector3.new(0,0,-1))
assert(slid and kind=="slide" and sim.stamina==58 and sim.mode=="slide")
Movement.stepState(sim,0.1,true)
assert(sim.burstSpeed>Movement.sprintSpeed)
Movement.zoom(sim,3)
for _=1,5 do Movement.stepState(sim,0.1,false) end
assert(sim.zoomRatio>1.3)

local live=Movement.getState()
local player=services.Players.LocalPlayer
player.CameraMode=E.CameraMode.Classic
player.CameraMinZoomDistance=.5
player.CameraMaxZoomDistance=400
env.workspace.CurrentCamera.Focus=r.CFrame.new(0,0,-12)
env.workspace.CurrentCamera.FieldOfView=70
input.MouseDeltaSensitivity=.85
input.MouseIconEnabled=true
local testHead={Parent=player.Character,LocalTransparencyModifier=.2,IsA=function(_,kind) return kind=="BasePart" end}
player.Character.GetDescendants=function() return {testHead} end
assert(not live.bodycam and not find(screen,"CenterDot"))
if find(screen,"BodycamBadge") then assert(line("BodycamText")=="BODYCAM OFF") end
setTouch(false)
screen.AbsoluteSize=r.Vector2.new(1200,680)
resize.fire()
Movement.toggleCamera()
assert(live.bodycam and live.reticle and input.MouseIconEnabled==false and input.MouseBehavior==E.MouseBehavior.LockCenter)
testHead.LocalTransparencyModifier=1 -- camera module hides the head before the next render
local fill=assert(find(screen,"StaminaFill"))
assert(fill.Position.X.Offset==0 and fill.Size.X.Offset==164 and line("StaminaText")=="100%")
live.stamina=50
live.zoomRatio=2.2
live.spotted=2
services.RunService.RenderStepped.fire(0.05)
assert(find(screen,"CenterDot") and input.MouseIconEnabled==false)
assert(fill.Position.X.Offset==0 and fill.Size.X.Offset==82 and line("StaminaText")=="50%")
assert(line("BodycamText"):match("^ZOOM 2%.2×"))
key("B")
assert(testHead.LocalTransparencyModifier==.2,"camera exit must restore pre-first-person transparency")
assert(live.blocked and not live.reticle and live.zoomRatio==1 and not live.sprintHeld)
assert(input.MouseIconEnabled==true and input.MouseBehavior==E.MouseBehavior.Default and not find(screen,"CenterDot"))
services.RunService.RenderStepped.fire(.05)
assert(player.CameraMode==E.CameraMode.Classic and input.MouseBehavior==E.MouseBehavior.Default and input.MouseIconEnabled==true)
key("B")
assert(not live.blocked and live.bodycam and live.reticle and input.MouseIconEnabled==false and input.MouseBehavior==E.MouseBehavior.LockCenter and find(screen,"CenterDot"))
Movement.toggleCamera()
assert(not live.bodycam and not live.reticle and input.MouseIconEnabled==true)
assert(input.MouseBehavior==E.MouseBehavior.Default,"V off must release LockCenter before the first Index click")
assert(player.CameraMode==E.CameraMode.Classic and player.CameraMinZoomDistance==12)
-- Classic camera can relock during its first update after V.
input.MouseBehavior=E.MouseBehavior.LockCenter
services.RunService.RenderStepped.fire(.05)
assert(input.MouseBehavior==E.MouseBehavior.Default,"camera relocked before first click")
assert(not find(screen,"CenterDot"))
assert(player.CameraMinZoomDistance==.5 and env.workspace.CurrentCamera.FieldOfView==70)
click("IndexButton")
assert(find(screen,"CollectionJournal"),"first Index click after Bodycam must open journal")
key("B")
print("PASS: Bodycam bag cycle releases cursor and first Index click opens journal")
-- Model the event coordinates, not the intended cursor destination. This
-- harness dispatches Activated explicitly and cannot validate OS focus.
do
    local originalFire,originalHit,originalAttribute=net.FireServer,playerGui.GetGuiObjectsAtPosition,player.GetAttribute
    local attacks=0
    function net:FireServer(op,...)
        if op=="act" then attacks+=1 end
        return originalFire(self,op,...)
    end
    function player:GetAttribute(name)
        if name=="OnTreadmill" then return false end
        if originalAttribute then return originalAttribute(self,name) end
    end
    local function trial(onButton,processed)
        key("V")
        assert(live.bodycam)
        key("V")
        assert(not live.bodycam and input.MouseBehavior==E.MouseBehavior.Default)
        frame()
        local button=assert(find(screen,"IndexButton"))
        local p,s=button.AbsolutePosition,button.AbsoluteSize
        local function hits(x,y)
            return x>=p.X and x<p.X+s.X and y>=p.Y and y<p.Y+s.Y
        end
        function playerGui:GetGuiObjectsAtPosition(x,y)
            return if hits(x,y) then {button} else {}
        end
        local pt=if onButton then p+s/2 else screen.AbsoluteSize/2
        local hit=hits(pt.X,pt.Y)
        assert(hit==onButton)
        local event={Position=r.Vector3.new(pt.X,pt.Y,0),UserInputType=E.UserInputType.MouseButton1}
        local before,prior=attacks,clickCount
        input.InputBegan.fire(event,processed)
        input.InputEnded.fire(event,processed)
        if hit then button.Activated.fire(event) end
        local opened=find(screen,"CollectionJournal")~=nil
        print(string.format("MOCK V exit Default pos=(%.1f,%.1f) hit=%s processed=%s Activated=%s act=%d UIClick=%d",
            pt.X,pt.Y,if hit then "IndexButton" else "world",tostring(processed),tostring(hit),attacks-before,clickCount-prior))
        assert(opened==hit and clickCount-prior==(if hit then 1 else 0))
        assert(attacks-before==(if not hit and not processed then 1 else 0))
        if opened then click("CloseIndex") end
    end
    trial(true,false)
    trial(true,true)
    trial(false,true)
    trial(false,false)
    net.FireServer,playerGui.GetGuiObjectsAtPosition,player.GetAttribute=originalFire,originalHit,originalAttribute
    print("PASS: first Index vs world input after V, with and without gameProcessed")
end
local tired=Movement.createState()
tired.stamina=17
assert(not Movement.trySlide(tired,true,r.Vector3.xAxis))
tired.stamina=21
tired.sprintHeld=true
assert(not Movement.trySlide(tired,true,r.Vector3.xAxis))
local camera={WorldToViewportPoint=function() return r.Vector3.zero,true end}
local target=r.Vector3.new(0,0,-12)
env.workspace.Raycast=function() return nil end
assert(Movement.canSpot(camera,r.Vector3.zero,target,{},{}))
env.workspace.Raycast=function() return {Instance={IsDescendantOf=function()return false end}} end
assert(not Movement.canSpot(camera,r.Vector3.zero,target,{},{}))
env.workspace.Raycast=nil
print("PASS: album badges and ranks, Luna and motion toggles, shop price change, confirmation, stamina right-to-left bar and bodycam zoom")

-- Use the real display gate for both the menu and incoming inspect requests.
do
    local s=sample()
    s.event="sample"
    s.inspect=1
    local gold=specimen(76,1,1)
    s.bag={gold}
    for _,case in {{4,cfg.showcaseMin+1,false},{5,cfg.showcaseMin-1,false},
        {5,cfg.showcaseMin,true},{6,cfg.showcaseMin,true}} do
        s.seq+=1
        gold.grade,gold.baseValue,gold.value=case[1],case[2],1
        notify(s)
        assert((find(screen,"InspectCard")~=nil)==case[3],"3D eligibility changed")
    end
    local bag=sample()
    bag.event="sample"
    bag.seq=s.seq+1
    bag.key=nil
    for _,spec in {{1366,732,0,36},{750,344,62,58}} do
        local w,h,left,bar=table.unpack(spec)
        setTouch(left>0)
        notch,rightNotch,top=left,left,bar
        screen.AbsoluteSize=r.Vector2.new(w,h)
        flip.fire()
        notify(bag)
        frame("personal"..(w+left*2))
        assert(find(screen,"Grid_bag") and not find(screen,"Grid_loot") and not find(screen,"Tab1"))
        assert(not find(screen,"SearchCover") and not find(screen,"Lens"))
    end
    s.seq=bag.seq
    -- Compare normalized runs so different slot sizes cannot hide a duplicate.
    if noAtlas or not place.ReplicatedStorage:FindFirstChild("ExtraItemArt") then
        local pair=sample()
        pair.seq=s.seq+1
        pair.bag={{name="Bộ lọc khí",icon=7,value=1640,grade=2,w=2,h=2,x=1,y=1}}
        pair.loot={{name="Mô-tơ nhỏ",icon=7,value=1080,grade=2,w=2,h=1,x=1,y=1,order=1}}
        pair.found=1
        notify(pair)
        s.seq=pair.seq
        local function shape(grid)
            local pixels=assert(find(find(screen,grid),"ItemArt2D")).children
            local unit=pixels[1].Size.Y.Offset-.25
            local runs={}
            for _,pixel in ipairs(pixels) do
                local delta=pixel.Position-pixels[1].Position
                table.insert(runs,string.format("%.0f,%.0f,%.0f",delta.X.Offset/unit,delta.Y.Offset/unit,
                    (pixel.Size.X.Offset-.25)/unit))
            end
            return table.concat(runs,"/")
        end
        assert(shape("Grid_bag")~=shape("Grid_loot"),"shared icon 7 fallback")
        print("PASS: distinct filter and motor fallback geometry")
    end
    -- Legacy shapes share icon numbers but need different silhouettes.
    s.inspect=nil
    s.seq+=1
    s.bag={{name="Dây đồng",x=1,y=1,w=1,h=1,icon=1,value=200,grade=1},
        {name="Bộ tời cáp",x=2,y=1,w=2,h=2,icon=1,value=1640,grade=2}}
    notify(s)
    if extra and not noAtlas then
        local grid=find(screen,"Grid_bag")
        assert(find(grid,"Art_Gear.items[1][1]") and find(grid,"Art_Gear.spec[2]"))
        local pair=sample()
        pair.seq=s.seq+1
        pair.bag={{name="Bộ lọc khí",icon=7,value=1640,grade=2,w=2,h=2,x=1,y=1}}
        pair.loot={{name="Mô-tơ nhỏ",icon=7,value=1080,grade=2,w=2,h=1,x=1,y=1,order=1}}
        pair.found=1
        notify(pair)
        local filter=assert(find(find(screen,"Grid_bag"),"Art_Gear.items[2][3]"))
        local motor=assert(find(find(screen,"Grid_loot"),"Art_Gear.items[2][4]"))
        assert(filter.ImageContent.hash~=motor.ImageContent.hash)
        local cover=assert(find(screen,"SearchCover"))
        assert(not find(cover,"ItemArt2D") and not find(cover,"Price"))
        print("PASS: distinct icon 7 in chest/bag, vault, island guide and shop PNGs")
    else
        local shapes={}
        for _,tile in ipairs(find(screen,"Grid_bag").children) do
            if not find(tile,"Price") then continue end
            local pixels=assert(find(tile,"ItemArt2D")).children
            local shades={}
            for _,pixel in ipairs(pixels) do shades[pixel.BackgroundColor3:ToHex()]=true end
            local n=0
            for _ in pairs(shades) do n+=1 end
            assert(n>=4,"flat legacy material")
            -- Compare run geometry, normalized to one pixel of each sprite.
            local runs={}
            local unit=pixels[1].Size.Y.Offset-.25
            for _,pixel in ipairs(pixels) do
                local d=pixel.Position-pixels[1].Position
                table.insert(runs,string.format("%.0f,%.0f,%.0f",d.X.Offset/unit,d.Y.Offset/unit,
                    (pixel.Size.X.Offset-.25)/unit))
            end
            table.insert(shapes,table.concat(runs,"/"))
        end
        assert(#shapes==2 and shapes[1]~=shapes[2],"shared salvage silhouette")
    end
    print("PASS: price column, Vietnamese settings, display threshold and shaded salvage")
end
-- Teardown disconnects live device listeners. It must be the last UI case.
assert(not listEnabled and touchChanged.count()==1 and input.LastInputTypeChanged.count()==1)
screen.Destroying.fire()
assert(listEnabled and touchChanged.count()==0 and input.LastInputTypeChanged.count()==0)
print("PASS: teardown restores player list and disconnects hint listeners")
