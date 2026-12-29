-- OPTIONAL: install ONLY in a throwaway local test place, StarterPlayerScripts.
-- Sibling ModuleScripts: all five MeleeFX83* modules, MockManifest
-- with contents from tests/mock_manifest.luau. Never include this in game.
-- Spacing below is demonstration pacing, NOT animation timing or #82 marker data.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local char=player.Character or player.CharacterAdded:Wait()
local hand=char:WaitForChild("RightHand",5) or char:FindFirstChild("Right Arm")
assert(hand and hand:IsA("BasePart"),"mock rig hand required")
local map=Instance.new("Folder"); map.Name="Mock83Scope"; map.Parent=workspace
local aa=Instance.new("Attachment"); aa.Position=Vector3.new(0,-.3,0); aa.Parent=hand
local ab=Instance.new("Attachment"); ab.Position=Vector3.new(0,.6,0); ab.Parent=hand
local Client=require(script.Parent:WaitForChild("MeleeFX83"))
local manifest=require(script.Parent:WaitForChild("MockManifest"))
local fx=Client.new({epoch="MOCK",mapRoot=map,mode="mock",manifest=manifest,ownTrail=true,sound=false,shake=false})
local sequence=0
local function run(action,outcome)
    sequence=sequence+1
    local e={epoch="MOCK",actor=player.UserId,character=char,seq=sequence,action=action,outcome=outcome}
    assert(fx:accept(e))
    local function signal(phase,marker,context)
        local cue={epoch=e.epoch,actor=e.actor,character=e.character,seq=e.seq,phase=phase,marker=marker,context=context}
        assert(fx:cue(cue))
        assert(not fx:cue(cue),"mock duplicate escaped")
    end
    if action=="TEST_EQUIP" then signal("equip","TEST_EQUIP") else
        signal("trail_on","TEST_TRAIL_ON",{attachment0=aa,attachment1=ab})
        signal("swing","TEST_SWING")
        task.wait(.20)
        signal("outcome","TEST_RESULT",{position=hand.Position+Vector3.new(0,.3,-1.5)})
        signal("trail_off","TEST_TRAIL_OFF")
    end
    print("MOCK only",action,outcome,fx:stats())
    task.wait(.7)
end
local ok,err=pcall(function()
    run("TEST_EQUIP")
    for _,outcome in ipairs({"hit","miss","block","parry","overlap"}) do run("TEST_SWORD",outcome) end
    run("TEST_HEAVY","hit")
    run("TEST_FIST","hit")
    fx:setOptions({reduced=true})
    run("TEST_FIST","hit")
end)
fx:destroy(); aa:Destroy(); ab:Destroy(); map:Destroy()
if not ok then error(err) end
print("Mock playback completed; not a live/Studio QA verdict")
