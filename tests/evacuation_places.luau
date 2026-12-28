-- Reuse tests/ui.luau's GUI harness. Read markers from the copied place.
local fixture=require("./evacuation_fixture")
local r=require("@lune/roblox")
return function(place,env,services,screen,find,click,key,resize,clock,touch)
    local scripts=place.StarterPlayer.StarterPlayerScripts
    local bridge=env.require(scripts.FinalEvacuationUI.EvacuationBridge)
    assert(not scripts:FindFirstChild("RaidRouteDemo"))
    local markers=place.Workspace.Map.GameplayMarkers
    local lobby=markers.InteractPoints:FindFirstChild("Interact_Deploy")~=nil
    local root={Position=r.Vector3.zero,CFrame=r.CFrame.identity}
    local actor={FindFirstChild=function(_,key) if key=="HumanoidRootPart" then return root end end,
        FindFirstChildOfClass=function()return nil end}
    services.Players.LocalPlayer.Character=actor
    local raidId
    local revision=0
    local sent={}
    bridge.Requested:Connect(function(req) table.insert(sent,req) end)
    local function tick() services.RunService.RenderStepped.fire(.15) end
    local function packet(t,phase,exit,squad)
        revision+=1
        clock(1000+t)
        local raw={schemaVersion=2,markerManifestVersion=2,phase=phase,raidId=raidId,revision=revision,
            eventId="p/"..revision,serverNow=1000+t,startedAt=1000,squad=if squad=="none" then nil else {id=squad or "A",members={1,2,3,4}},
            extraction={announced=t>=180,assignedMarkerId="Extraction_C",activeMarkerId=exit}}
        local f=fixture(revision)
        f.chest.items[6].revealed=false
        f.chest.items[6].progress=.43
        local data={raidId=raidId,revision=revision,allowed=f.allowed,inventory={level=1,items={}},
            chest=f.chest,stations={Interact_Deploy={ready=true}}}
        f.allowed.trade=true
        f.allowed.persistentStorage=true
        data.stations.Interact_Market={rows={{title="Dây đồng",id="a",price=200,enabled=true}}}
        data.stations.Interact_Storage={rows={{title="Mạch nguồn",id="b",enabled=true}}}
        data.stations.Interact_Workshop={rows={{title="Túi",id="c",price=300,enabled=false,reason="Thiếu xu"}}}
        assert(bridge.push(raw,data,false))
        assert(not bridge.push(raw,data,false),"replayed packet")
        tick()
    end
    for _,size in {{1366,768},{705,338},{874,402}} do
        raidId="probe-"..size[1]
        local mobile=size[1]<1000
        touch(mobile)
        local safe=r.Vector2.new(size[1]-(mobile and 96 or 48),size[2]-(mobile and 80 or 64))
        screen.AbsoluteSize=safe
        for _,id in {"EvacuationOverlay","EvacuationStations"} do
            screen:FindFirstChild(id).AbsoluteSize=safe
        end
        resize.fire()
        services.UserInputService.LastInputTypeChanged.fire(r.Enum.UserInputType.Touch)
        assert(not find(screen,"FieldAction"),"legacy action leaked into evacuation")
        if lobby then assert(not find(screen,"CellGoal") and not find(screen,"Risk"),"empty lobby HUD") end
        if lobby then
            packet(0,"lobby")
            for _,station in markers.InteractPoints:GetChildren() do
                root.Position=station.CFrame.Position
                tick()
                click("StationPrompt")
                assert(find(screen,station.Name))
                if station.Name=="Interact_Deploy" then
                    local before=#sent
                    click("StationAction")
                    assert(#sent==before)
                    click("StationAction")
                    assert(#sent==before+1 and sent[#sent].op=="deploy")
                elseif station.Name=="Interact_Market" or station.Name=="Interact_Storage" then
                    local before=#sent
                    click("Row1")
                    click("StationAction")
                    assert(#sent==before)
                    packet(0,"lobby")
                    assert(not find(screen,"StationAction").Active)
                    click("Row1")
                    click("StationAction")
                    click("StationAction")
                    assert(#sent==before+1 and sent[#sent].itemId and not sent[#sent].price)
                elseif station.Name=="Interact_Workshop" then
                    click("Row1")
                    assert(not find(screen,"StationAction").Active)
                end
                click("Dismiss")
            end
        else
            packet(179,"raid","Extraction_C")
            assert(not find(screen,"MapPin"))
            packet(180,"raid","Extraction_B")
            assert(not find(screen,"MapPin"))
            packet(180,"raid","Extraction_C")
            assert(find(screen,"MapPin") and find(screen,"Tới điểm tàu C"))
            assert(not find(screen,"StationPrompt"))
            packet(181,"raid","Extraction_C","none")
            assert(not find(screen,"MapPin") and not find(screen,"Inspect"))
            packet(182,"raid","Extraction_C","X")
            assert(not find(screen,"MapPin") and not find(screen,"Inspect"))
            packet(183,"raid","Extraction_C")
            assert(find(screen,"MapPin"))
            click("Inspect")
            assert(find(screen,"Grid_bag") and find(screen,"43%"))
            click("Close")
            click("PackButton")
            assert(find(screen,"Grid_bag"))
            key("B")
            click("IndexButton")
            assert(find(screen,"CollectionJournal"))
            key("B")
            clock(1360)
            tick()
            assert(not find(screen,"MapPin") and not find(screen,"Inspect"))
            local toast=screen:FindFirstChild("FieldNotice",true)
            toast.Visible=true
            packet(360,"results","Extraction_C")
            assert(not toast.Visible,"field notice covers results")
            assert(find(screen,"Interact_Return"))
            click("Dismiss")
            packet(361,"results","Extraction_C")
            assert(not find(screen,"Interact_Return"),"duplicate result")
        end
        print("PASS place UI mock",lobby and "Lobby" or "Raid",size[1],size[2])
    end
end
