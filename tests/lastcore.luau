-- Exercise scripts as shipped inside the actual Studio place.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local xml = fs.readFile("LastCore.rbxlx")
local game = roblox.deserializePlace(xml)
assert(game.StarterGui.ScreenOrientation == roblox.Enum.ScreenOrientation.LandscapeSensor)
assert(game.StarterPlayer.CameraMode == roblox.Enum.CameraMode.Classic)
print("PASS: the packaged place accepts both landscape orientations on mobile")
local rs = game.ReplicatedStorage
local client = game.StarterPlayer.StarterPlayerScripts
local modules = {}
local function run(module)
    if not modules[module] then
        local env = {
            script={Parent={WaitForChild=function(_,name) return module.Parent[name] end}},
            game={GetService=function(_,service)
                assert(service=="ReplicatedStorage")
                return {WaitForChild=function(_,name) return rs[name] end}
            end},
            require=run,
        }
        modules[module]=luau.load(module.Source,{environment=env,debugName=module.Name})()
    end
    return modules[module]
end
local Grid = run(rs.SlotGrid)
local cfg = run(rs.Gear)
local Loot = run(game.ServerScriptService.Loot)
local count = 0
for _,obj in game:GetDescendants() do
    if obj:IsA("LuaSourceContainer") then
        luau.compile(obj.Source)
        count+=1
    end
end
assert(count==29 and client.WeaponFrames and client.WeaponMotion and game.ServerScriptService.BaseAppearance and game.ServerScriptService.Training and client.Canopy and client.Movement and client.Swords and client.TradeUI and client.PackStyle and client.FlightHUD and client.Outposts and client.Orbit and client.PackMenu and client.Journal and client.Inspection and client.PackLayout and client.LootFeedback
    and game.ServerScriptService.Packing and client.LootHUD and client.ItemModels and client.FieldView and rs.Field and game.ServerScriptService.Encounter)
local map=game.Workspace.LastCore
local docks=map["02_Outposts"]
assert(#docks:GetChildren()==12 and #map["08_Workshops"]:GetChildren()==32)
local original=0
for i=1,7 do
    for _,group in map:GetChildren() do
        if group.Name:sub(1,2)==string.format("%02d",i) then original+=1+#group:GetDescendants() end
    end
end
for _,dock in docks:GetChildren() do
    if dock.Name:match("^Base_[I-L]$") then original-=1+#dock:GetDescendants() end
end
-- 228 old crown blocks were replaced by the shared tree builder.
assert(original==6069-228)
local trees,interiors,prompts=0,0,0
local bays={}
for _,o in map:GetDescendants() do
    if o:IsA("BasePart") and (o.Name=="Rootstock" or o.Name=="Bough" or o.Name=="Ramp") then
        local cf=o.CFrame
        assert(math.abs(cf.XVector:Cross(cf.YVector):Dot(cf.ZVector)-1)<.0001)
        if o.Name=="Rootstock" then assert(cf.XVector.Y>.98) end
    end
    if o.Name=="TreeAnchor" then
        assert(o.Transparency==1 and not o.CanCollide)
        trees+=1
    elseif o.Name=="OpenChest" then
        assert(o.ObjectText=="" and not o.Parent:FindFirstChild("LocationTag"))
        prompts+=1
    elseif o.Name:match("^Outer_%d%d$") and tonumber(o.Name:sub(-2))>16 then
        local shop=o.Parent
        local at=shop.Deck.CFrame:PointToObjectSpace(o.Lid.CFrame.Position)
        assert(shop.Ceiling.CanCollide and shop.Rear.CanCollide and not shop:FindFirstChild("Partition"))
        assert(at.Z<=-12 and at.Z>=-42 and math.abs(at.X)<=27)
        local key=math.round(at.X).."/"..math.round(at.Z)
        assert(not bays[key],"Repeated workshop hiding place "..key)
        bays[key]=true
        interiors+=1
    elseif o:IsA("TextLabel") then
        assert(not o.Text:match("RƯƠNG%s*%d+"))
    end
end
assert(trees==88 and interiors==16 and prompts==37)
local city=map["09_ArkCity"]
assert(city.Saucer.CityDeck.CanCollide and city.Saucer.CityDeck.Size.Y==1004)
assert(city.Helios.SolarHeart and city.EvacExpress)
assert(not map["01_Habitat"]:FindFirstChild("Sea"))
local stations=0
for _,block in city:GetChildren() do
    if block:FindFirstChild("Platform") then
        assert(block.Ramp.CanCollide and block.Platform.CanCollide)
        stations+=1
    end
end
assert(stations==4)
print("PASS: one continuous city deck, solar spire, train and four elevated stations")
assert(#map.TradeStations:GetChildren()==12)
for _,booth in map.TradeStations:GetChildren() do
    local unit=booth.Name:match("^Market_([A-L])$")
    local base=map["02_Outposts"]["Base_"..unit]
    local store=base.Shelter.Store
    for side,z in {Sell=8.15,Upgrade=19.45} do
        local counter=booth["Counter"..side]
        local pos=store.CFrame:PointToObjectSpace(counter.CFrame.Position)
        assert(math.abs(pos.X-20.15)<.01 and math.abs(pos.Z-19-z)<.01)
        assert(counter.Anchored and counter.CanCollide and counter["Trade"..side].MaxActivationDistance==6)
        local facing=store.CFrame:VectorToObjectSpace(counter.CFrame.ZVector)
        assert(facing.X<-.99)
    end
    assert(store.Locker.ActionText=="Mở kho và giao pin")
end
assert(#rs.ItemArt:GetChildren()==36)
print("PASS: place, map, modules and packed assets")

local points=0
for _,inset in {0,36,58,81} do
    for _,scale in {.3,.6,.83,1,1.23} do
        for _,layout in {{6,5,0},{6,6,0},{6,7,0},{6,8,0},{2,2,0},{6,5,5},{6,5,15}} do
            local cols,rows,off=table.unpack(layout)
            local left,top=119.5,231-inset
            local width,height=math.round(scale*59*cols),math.round(scale*59*rows)
            local function at(x,y)
                return Grid.cell(x,y,left,top,width,height,cols,rows,off)
            end
            for x=1,cols do
                for y=1,rows do
                    for _,f in {.02,.5,.98} do
                        local a,b=at(left+(x-1+f)*width/cols,top+(y-1+f)*height/rows)
                        assert(a==x and b==y+off)
                        local l,t=Grid.rect(a,b,1,1,off)
                        assert(l==(x-1)*59+1 and t==(y-1)*59+1)
                        points+=1
                    end
                end
            end
            assert(not at(left,top-1) and not at(left+width,top) and not at(left,top+height))
        end
    end
end
print("PASS:",points,"pointer/preview coordinates, including scaled and paged grids")

local function profile(uid)
    local p=Loot.new()
    p.uid=uid or 1
    p.cells=2
    return p
end
local function minRoll(lo) return lo end
local function move(p,cmd,t)
    return Loot.manage(p,"move",cmd,false,p.seq,t)
end
local function take(p,i)
    return {src="loot",dst="bag",i=i or 1,quick=true,key=p.search.key,slot=p.search.slot}
end

local total=0
for key,entries in cfg.drops do
    local kind=key:match("^(%a+)")
    local weight=0
    for _,entry in entries do
        local p=profile()
        local start=if kind=="Outer" then 0 else 1800
        local function draw(lo,hi)
            if hi==10000 then return weight+1 end
            return lo
        end
        local world={}
        assert(Loot.open(p,world,key,kind,start,draw))
        local first=p.search.items[1]
        assert(first.name==entry.row[1] and first.grade==entry.grade)
        local rate=if kind~="Outer" then 1 elseif tonumber(key:sub(-2))>16 then .55 else .27
        assert(first.icon==entry.row[5] and first.value==math.round(entry.row[2]*rate))
        assert(p.search.ends[1]==cfg.lead+cfg.scan[first.grade])
        local view=Loot.view(p,world,start)
        assert(view.found==0 and view.total==p.search.total and #view.loot==0 and #view.shapes==view.total)
        assert(view.scan.glass==false and not view.scan.duration)
        assert(not move(p,take(p),start+.1))
        local finish=start+p.search.ends[1]
        local before=Loot.view(p,world,finish-.01)
        assert(before.found==0 and #before.loot==0 and #before.shapes==view.total)
        assert(before.scan.glass and before.scan.duration==cfg.scan[first.grade] and before.scan.remaining>0)
        for i,rect in before.shapes do
            local original=p.search.items[i]
            assert(rect.order==original.order and rect.x==original.x and rect.y==original.y)
            assert(rect.w==original.w and rect.h==original.h)
            for key in rect do
                assert(key=="order" or key=="x" or key=="y" or key=="w" or key=="h",key)
            end
        end
        for field in before.scan do
            assert(field=="glass" or field=="duration" or field=="remaining",field)
        end
        assert(not move(p,take(p),finish-.01))
        local after=Loot.view(p,world,finish+.01)
        assert(after.found==1 and #after.loot==1 and after.loot[1].icon==entry.row[5])
        assert(#after.shapes==after.total-1 and after.scan and not after.scan.glass)
        local cmd=take(p)
        cmd.quick=false cmd.x=7-first.w cmd.y=6-first.h
        local ok,_,_,inspect=move(p,cmd,start+12)
        assert(ok and p.bag[1].x==cmd.x and p.bag[1].y==cmd.y)
        assert((inspect~=nil)==(entry.grade==5))
        assert(#rs.ItemArt[entry.code].Value>30000)
        if entry.grade==5 then assert(#rs.ItemArt[entry.code.."Mesh"].Value>10000) end
        weight+=entry.weight
        total+=1
    end
    assert(weight==7500)
    assert(Loot.collection(key,kind,function() return 7501 end)==nil)
end
assert(total==31)
print("PASS:",total,"collection items, drops, scan duration, visibility and lower-right placement")

local p=profile()
assert(Loot.open(p,{},"Outer_01","Outer",0,minRoll))
p.bag={{w=6,h=4,x=1,y=1},{w=3,h=1,x=1,y=5}}
local cmd=take(p)
assert(move(p,cmd,20))
assert(p.bag[3].w==3 and p.bag[3].h==1 and p.bag[3].x==4 and p.bag[3].y==5)
assert(p.bag[2].x==1 and p.bag[2].y==5)
local old=p.search.items[1]
assert(not move(p,take(p),21) and p.search.items[1]==old)
assert(not move(p,{src="bag",i=3,dst="safe",x=1,y=1},22))
assert(not Loot.manage(p,"hold",{src="bag",i=3},false,p.seq,22))
assert(not Loot.fits({},"vault",1,5,1,2,nil,p))
assert(Loot.fits({},"vault",1,6,1,2,nil,p))
print("PASS: auto rotation, full bag, safe size, vault page boundary")

local world={}
assert(not Loot.redDrop(world,5,minRoll))
assert(Loot.redDrop(world,6,minRoll))
local a,b=profile(1),profile(2)
assert(Loot.open(a,world,"Outer_01","Outer",1800,minRoll))
assert(Loot.open(b,world,"Outer_01","Outer",1800,minRoll))
local other=take(b)
assert(not move(a,take(a),1807))
local hiddenRed=Loot.view(a,world,1807)
assert(#hiddenRed.shapes==1 and not hiddenRed.shapes[1].icon and #hiddenRed.loot==0 and hiddenRed.scan.glass)
local ok,_,event,index=move(a,take(a),1808)
assert(ok and event=="red" and index==1)
assert(not move(b,other,1808) and #b.bag==0)
assert(Loot.manage(a,"hold",{src="bag",i=1},false,a.seq,1809))
assert(Loot.heldId(a)==79)
assert(Loot.manage(a,"sell",{src="bag",i=1},true,a.seq,1810))
assert(not Loot.heldId(a) and a.cash==cfg.red[2])
assert(Loot.open(b,world,"Outer_01","Outer",2100,minRoll))
assert(b.search.items[1].grade~=6)
print("PASS: timed shared red chest, ownership, sale, expiry")

local solo=profile()
for id=76,79 do
    local index=assert(Loot.sample(solo))
    assert(solo.bag[index].icon==id and cfg.displayId(solo.bag[index])==id)
    assert(Loot.manage(solo,"hold",{src="bag",i=index},false,solo.seq,1))
    assert(Loot.heldId(solo)==id)
end
assert(Loot.manage(solo,"all",0,true,solo.seq,2))
assert(not Loot.heldId(solo) and #solo.vault==4)
print("PASS: Studio sample cycle, display and release when stored")

local wornGold=Loot.collection("Core_01","Core",function(lo,hi)
    if hi==10000 then return 6200 end
    return 60
end)
assert(wornGold and wornGold.icon==76 and wornGold.cond==80 and wornGold.baseValue==104960 and wornGold.value==83968)
assert(cfg.displayId(wornGold)==76)
local damaged=Loot.draw("Outer",function(lo,hi) return hi end)
assert(damaged and damaged.cond==50 and damaged.value==math.round(damaged.baseValue*0.5))
local pod=Loot.supplyDrop(2,function(lo,hi) return hi end)
assert(pod and pod.drop.orbital and #pod.drop.items==3)
for _,it in ipairs(pod.drop.items) do
    assert(it.cond==100 and it.value==it.baseValue)
end
local dropLooter=profile()
local openDropOk=Loot.openDrop(dropLooter,pod.drop,"Drop_1",10)
assert(openDropOk and dropLooter.search and #dropLooter.search.items==3 and Loot.progress(dropLooter,10)==0)
local takeDropOk=Loot.manage(dropLooter,"move",{src="loot",dst="bag",i=1,key="Drop_1",slot=dropLooter.search.slot,quick=true},false,dropLooter.seq,10+dropLooter.search.ends[1]+.001)
assert(takeDropOk and #dropLooter.bag==1 and #dropLooter.search.items==2 and dropLooter.bag[1].cond==100)
local consumer=profile()
consumer.bag={
    {name="Túi cứu thương",value=1640,baseValue=1640,cond=100,w=2,h=2,x=1,y=1,icon=11,grade=2,locked=true},
    {name="Ống tăng lực",value=950,baseValue=950,cond=100,w=1,h=1,x=3,y=1,icon=26,grade=2},
}
assert(not Loot.manage(consumer,"use",{slot=1},false,consumer.seq,10))
local usedOk,_,_,usedInfo=Loot.manage(consumer,"use",{slot=2},false,consumer.seq,10)
assert(usedOk and usedInfo.kind=="stamina" and #consumer.bag==1)
-- Field contracts & extraction streak bonus
local contractP=profile()
contractP.contract={kind="open",title="Mở 3 rương đồ",goal=3,progress=0,reward=700}
assert(not Loot.contractProgress(contractP,"open",2,function(lo) return lo end))
local doneMsg,doneReward=Loot.contractProgress(contractP,"open",1,function(lo) return lo end)
assert(doneMsg and doneReward==700 and contractP.cash==700 and contractP.contract and contractP.contract.kind~="open")
contractP.bag={{name="Vàng thử",freshLoot=true,value=2000,baseValue=2000,cond=100,w=1,h=1,x=1,y=1,icon=1,grade=2}}
local extOk,extMsg,extEv=Loot.manage(contractP,"all",nil,true,contractP.seq,10)
assert(extOk and extEv=="extracted" and contractP.streak==1 and contractP.cash==800)
print("PASS: item condition percentage, 100% pristine orbital supply drops, consumables, contracts and extraction streak")

-- Blackout uses the same server clock as the packaged place.
do
    local sim=require("./server")(true)
    local grid=sim.grid
    assert(grid.Phase=="Normal" and grid.Until>=900 and grid.Until<=1200)
    sim:step(grid.Until)
    assert(grid.Phase=="Warning")
    sim:step(grid.Until)
    assert(grid.Phase=="Dark" and #grid.children==8)
    sim:step(grid.Until)
    assert(grid.Phase=="Restored" and #grid.children==0)
    sim:step(grid.Until)
    assert(grid.Phase=="Normal")
    print("PASS: Blackout warning, generators, listeners, timeout and cleanup")
end
