-- Optional, packaged ONLY with --studio-fixture, and activated only in Studio.
-- No network or mutations. Switch scenarios via StudioPreview attributes in Play.
return function(bridge,lobby)
    local items=require(script.Parent.StudioItems)
    local revision=0
    local function refresh()
        revision+=1
        local elapsed=script:GetAttribute("Elapsed") or 0
        local team=script:GetAttribute("Squad") or "A"
        local now=workspace:GetServerTimeNow()
        local exit=({A="C",B="D",C="A",D="B"})[team]
        local assigned=exit and "Extraction_"..exit
        local phase=if lobby then "lobby" elseif elapsed>=360 then "results" else "raid"
        local raw={schemaVersion=2,markerManifestVersion=2,phase=phase,startedAt=now-elapsed,serverNow=now,
            raidId="studio-preview",revision=revision,eventId="preview/"..revision,
            squad=exit and {id=team,members={1,2,3,4}},extraction={assignedMarkerId=assigned,
                announced=elapsed>=180,activeMarkerId=elapsed>=180 and assigned or nil},
            supply={status=elapsed>=90 and "triggered" or "pending"},
            radiation={status=elapsed>=150 and "started" or "pending"}}
        local f=items(revision)
        local last=f.chest.items[6]
        last.revealed=script:GetAttribute("Revealed")==true
        last.progress=.65
        local demo={raidId=raw.raidId,revision=revision,inventory={level=1,items={},note="MẪU · Studio"},
            allowed=f.allowed,chest=f.chest,balance=0,stations={
                Interact_Deploy={ready=true,description="MẪU · Kiểm tra đội và trang bị"},
                Interact_Market={rows={{title="Dây đồng",id="demo",price=200,detail="MẪU · Giá bán",enabled=true}}},
                Interact_Storage={rows={{title="Mạch nguồn",id="demo",detail="MẪU · Kho → Ba lô",enabled=true}}},
                Interact_Workshop={rows={{title="Ba lô",id="demo",detail="MẪU · 30 → 36 ô",enabled=false,reason="Thiếu xu"}}},
                Interact_Leaderboard={rows={{title="01 · Mẫu Studio"}},description="Dữ liệu mô phỏng"},
            }}
        demo.allowed.trade=true
        demo.allowed.persistentStorage=true
        if lobby or phase=="results" then
            demo.receipt={id="demo",outcome=script:GetAttribute("Outcome") or "success",
                kept={},lost={},insured={},estimated=0,credited=0,balance=0}
        end
        bridge.push(raw,demo,true)
    end
    script.AttributeChanged:Connect(refresh)
    bridge.Requested:Connect(function(request)
        print("STUDIO FIXTURE · intent only",request.op)
        task.defer(refresh)
    end)
    refresh()
end
