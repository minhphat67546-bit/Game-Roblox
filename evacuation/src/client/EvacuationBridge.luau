-- Loaded only by the FinalEvacuationUI copy. No remote, Team lookup or local grant.
local folder=script.Parent
local UI=require(folder:WaitForChild("EvacuationUI"))
local Map=require(folder:WaitForChild("EvacuationMap"))
local Stations=require(folder:WaitForChild("EvacuationStations"))
local Run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local Bridge={captured=false,balance="—",inventoryNote="Chờ đồng bộ hành trang"}
local requests=Instance.new("BindableEvent")
Bridge.Requested=requests.Event
local opened=Instance.new("BindableEvent")
Bridge.StationOpened=opened.Event
local receive,queued
function Bridge.push(raw,extension,live)
    if receive then return receive(raw,extension,live) end
    queued={raw,extension}
    return false
end
local inventoryOps={sort=true,move=true,lock=true,auto=true,undo=true}
local current
local reqSeq=0
local function withReq(msg)
    if type(msg)=="table" and not msg.requestId then
        reqSeq+=1
        msg=table.clone(msg)
        msg.requestId="req-"..reqSeq
    end
    return msg
end
function Bridge:FireServer(op,value,revision)
    -- Compatibility with the V4 UI callbacks. No legacy endpoint is used.
    if not current or not inventoryOps[op] or current.revision~=revision
        or not current.allowed[op] or current.phase~="raid" then return end
    if op=="move" and (type(value)~="table" or value.src=="vault" or value.dst=="vault") then return end
    requests:Fire(withReq({op=op,raidId=current.raidId,revision=revision,selection=value}))
end
function Bridge.start(host)
    local markers=workspace:WaitForChild("Map"):WaitForChild("GameplayMarkers")
    local lobby=folder:FindFirstChild("OrbitLobby")~=nil
    local function layer(name)
        local f=host.el(host.screen,0,0,0,0,nil)
        f.Name=name
        f.Size=UDim2.fromScale(1,1)
        f.ZIndex=24
        return f
    end
    local ui=table.clone(host)
    ui.root=layer("EvacuationOverlay")
    ui.stationMode=true
    ui.lobby=lobby
    ui.step=Run.RenderStepped
    ui.clock=function() return workspace:GetServerTimeNow() end
    ui.intent=function(request) requests:Fire(withReq(request)) end
    ui.receipt=function() end -- Result panel below consumes the same accepted snapshot.
    ui.mapWaiting="Chờ điểm tàu"
    local holding={}
    local function capture(owner,on)
        holding[owner]=on or nil
        Bridge.captured=next(holding)~=nil
        host.capture(Bridge.captured)
    end
    ui.capture=function(on) capture("chest",on) end
    local stationUI=table.clone(ui)
    stationUI.stationOpened=function(id,action) opened:Fire(id,action) end
    stationUI.capture=function(on) capture("station",on) end
    local rail=layer("EvacuationStations")
    local stations=Stations.new(stationUI,Map,rail)
    local hud=host.flight.root
    local map=hud:WaitForChild("Minimap")
    local pin=map:FindFirstChild("MapPin",true)
    local dot=map:FindFirstChild("MapPlayer",true)
    local distance=map:FindFirstChild("MapDistance")
    local wallet=hud:WaitForChild("Wallet")
    local function clear()
        map.Visible=false
        pin.Visible=false
        dot.Visible=false
        distance.Text=""
    end
    clear()
    local function locate(s,root)
        local target=Map.target(markers,s,ui.clock())
        if not target or not root then clear() return false end
        local p=target.CFrame.Position
        local x,y=Map.project(markers,p)
        local u,v=Map.project(markers,root.Position)
        if not x or not u then clear() return false end
        pin.Position=UDim2.fromScale(x,y)
        dot.Position=UDim2.fromScale(u,v)
        local facing=root.CFrame.LookVector
        dot.Rotation=math.deg(math.atan2(facing.X,-facing.Z))
        distance.Text="Tàu "..s.extraction.." · "..math.round((p-root.Position).Magnitude).." stud"
        dot.Visible=true
        pin.Visible=true
        map.Visible=true
        return true
    end
    local function characterRoot()
        return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    end
    ui.raidMap=function(_,_,s) return locate(s,characterRoot()) end
    local model={}
    local goal=hud:WaitForChild("CellGoal")
    local risk=hud:WaitForChild("Risk")
    function Bridge.afterResize()
        goal.Visible=not lobby and current~=nil and current.phase=="raid" and current.spawn~=nil
        risk.Visible=goal.Visible and risk.Text~=""
        if not goal.Visible then clear() end
    end
    local function sync(s)
        local pack=model.inventory
        Bridge.balance=s.balance or "—"
        Bridge.inventoryNote=pack and (pack.note or "Hành trang") or "Chờ đồng bộ hành trang"
        local state={seq=s.revision,packLv=pack and pack.level or 1,baseLv=1,
            bag=pack and pack.items or {},safe=pack and pack.insured or {},vault={},
            discovered=model.discovered or {},cash=model.balance or 0,autoPack=pack and pack.autoPack or false,
            unit=s.spawn or "—",delivered=0,cells=0,home=false}
        host.sync(state)
        wallet:WaitForChild("Coins").Text=Bridge.balance
        wallet:WaitForChild("Capacity").Text=s.capacity
        wallet:WaitForChild("Home").Text=lobby and "Sảnh" or (s.spawn and "Đội "..s.spawn or "—")
        Bridge.afterResize()
    end
    local lastResult,lastAckId,activeChest,lastChestRaid,chestRetryAt
    ui.accepted=function(s)
        if lastChestRaid~=s.raidId or s.phase~="raid" then
            activeChest=nil
            chestRetryAt=nil
            lastChestRaid=s.raidId
        end
        current=s
        sync(s)
        stations:update(s,model)
        if model.travelNote and host.notice then host.notice(model.travelNote) end
        if model.ack and model.ack.message and host.notice then
            local ak=model.ack.requestId or (tostring(s.revision)..":"..tostring(model.ack.op))
            if ak~=lastAckId then lastAckId=ak host.notice(model.ack.message) end
        end
        if s.phase=="result" then
            local key=s.raidId.."/"..tostring(model.receipt and model.receipt.id or "pending")
            if lastResult~=key then lastResult=key stations:result() end
        elseif lastResult then lastResult=nil stations:at(nil) end
    end
    local view=UI.mount(ui)
    receive=function(raw,extra,live)
        local state=UI.fromV2(raw,live)
        if state and extra and extra.studioLoop and Run:IsStudio() and game.PlaceId==0 then
            lobby=state.phase=="lobby"
            ui.lobby=lobby
        end
        if not state or (lobby and state.phase=="raid") or (not lobby and state.phase=="lobby") then return false end
        if state.phase=="raid" and (type(state.spawn)~="string" or not state.spawn:match("^[ABCD]$")) then
            state.status="blocked"
            state.spawn=nil
            extra=nil
        end
        local prior=model
        model=extra or {}
        if model.revision~=raw.revision or model.raidId~=raw.raidId then model={} end
        state.allowed=model.allowed or {}
        state.balance=if type(model.balance)=="number" then tostring(model.balance).." xu" else nil
        if not model.receipt then model=table.clone(model) model.receipt=raw.result end
        if state.phase~="lobby" and model.receipt and model.receipt.raidId and model.receipt.raidId~=raw.raidId then
            model=table.clone(model)
            model.receipt=nil
        end
        local bag=model.inventory
        if bag and bag.level and bag.items then
            state.bag={items=bag.items,cols=6,rows=4+bag.level}
            local used=0
            for _,it in bag.items do used+=it.w*it.h end
            state.capacity=used.."/"..(state.bag.rows*6)
            if state.phase=="raid" and state.spawn then state.chest=model.chest end
        end
        if state.chest and state.chest.status then state.status=state.chest.status end
        if not state.spawn and state.phase=="raid" then state.allowed={} end
        if not view:update(state) then model=prior return false end
        if lobby then clear() end
        return true
    end
    sync({phase="loading",capacity="—",revision=-1})

    if queued then receive(queued[1],queued[2],false) queued=nil end
    local elapsed=1
    local mapElapsed=1
    local frame=Run.RenderStepped:Connect(function(dt)
        local rp=characterRoot()
        local mapRoot=workspace:FindFirstChild("Map")
        if not mapRoot then return end
        markers=mapRoot:FindFirstChild("GameplayMarkers")
        if not markers then return end
        host.frame(dt,player.Character,rp)
        if not lobby and current and not host.blocked() and not Bridge.captured then
            mapElapsed+=dt
            if current.phase~="raid" or not current.spawn or ui.clock()>=current.endsAt then
                if map.Visible or pin.Visible then clear() end
            elseif mapElapsed>=.05 then
                mapElapsed=0
                locate(current,rp)
            end
        end
        if not lobby and current and current.phase=="raid" then
            elapsed+=dt
            if elapsed>=.1 then
                elapsed=0
                local anchor=rp and not host.blocked() and current.allowed.board and Map.target(markers,current,ui.clock())
                local near=false
                if anchor then
                    local d=anchor.CFrame:PointToObjectSpace(rp.Position)
                    local h=anchor.Size*.5
                    near=math.abs(d.X)<=h.X and math.abs(d.Z)<=h.Z and math.abs(d.Y)<=h.Y+2
                end
                stations:at(near and "ReturnShip" or nil)
                local lootFolder=markers:FindFirstChild("LootSpawns")
                local nearChest
                if rp and lootFolder and not host.blocked() and current.spawn then
                    local bestDist=10
                    for _,part in lootFolder:GetChildren() do
                        if part:IsA("BasePart") then
                            local dist=(part.CFrame.Position-rp.Position).Magnitude
                            if dist<=bestDist then bestDist=dist nearChest=part.Name end
                        end
                    end
                end
                local nowT=ui.clock()
                local serverChestId=current.chest and current.chest.id or nil
                if nearChest~=activeChest then
                    if activeChest then
                        requests:Fire(withReq({op="closeChest",chestId=activeChest,raidId=current.raidId,revision=current.revision}))
                    end
                    activeChest=nearChest
                    chestRetryAt=nil
                    if nearChest then
                        chestRetryAt=nowT+0.6
                        requests:Fire(withReq({op="openChest",chestId=nearChest,raidId=current.raidId,revision=current.revision}))
                    end
                elseif nearChest and serverChestId~=nearChest and (not chestRetryAt or nowT>=chestRetryAt) then
                    chestRetryAt=nowT+0.6
                    requests:Fire(withReq({op="openChest",chestId=nearChest,raidId=current.raidId,revision=current.revision}))
                end
            end
        elseif lobby then
            elapsed+=dt
            if elapsed>=.1 then
                elapsed=0
                local id=rp and not host.blocked() and Map.nearest(markers,rp.Position) or nil
                if not current or current.phase~="result" then stations:at(id) end
            end
        end
    end)
    local resize=rail:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        stations:resize()
        if lobby then hud:WaitForChild("CellGoal").Visible=false hud:WaitForChild("Risk").Visible=false clear() end
    end)
    host.screen.Destroying:Connect(function()
        frame:Disconnect()
        resize:Disconnect()
        Bridge.afterResize=nil
        receive=nil
        current=nil
        view:destroy()
    end)
    local fixture=folder:FindFirstChild("StudioPreview")
    if fixture and Run:IsStudio() then require(fixture)(Bridge,lobby) end
end
return Bridge
