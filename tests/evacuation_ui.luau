local UI=require("../evacuation/src/client/EvacuationUI")
local sample=require("./evacuation_fixture")
local now=1000
local sent,notes,receipts={},{},{}
local held=false
local host={
    clock=function() return now end,
    intent=function(p) table.insert(sent,p) end,
    notice=function(s) table.insert(notes,s) end,
    receipt=function(s) table.insert(receipts,s) end,
    blocked=function() return held end,
}
local c=UI.controller(host)
local s=sample(1)
assert(c:update(s) and c:clock()=="06:00")
for i,t in {90,150,180} do
    now=1000+t
    s=sample(i+1)
    s.events={{id=i,kind=({"supply","radiation","extraction"})[i]}}
    if i==3 then s.extraction="B" end
    assert(c:update(s) and not c:update(s))
    assert(c:clock()==({"04:30","03:30","03:00"})[i])
    assert(#notes==i)
end
s.revision=5
assert(c:update(s) and #notes==3)
assert(not c:update(sample(2)) and c:goal()=="Tới điểm tàu B")
s=sample(6)
s.extraction="D"
s.events={{id=4,kind="red",area="Khu thử"},{id=5,kind="vault"}}
assert(c:update(s) and c:goal()==s.objective and #notes==5)
assert(c:open())
for i=1,6 do assert(c:select("c"..i) and c:detail().grade==i) end
s=sample(7)
s.chest.items[6].revealed=false
s.chest.items[6].progress=.65
c:update(s)
assert(c:select("c1") and not c:select("c6") and not c:detail())
assert(not c:act("take") and not c:act("reward"))
assert(c:select("c1") and c:act("move",1,2))
assert(not c:act("move",1,2) and sent[1].revision==7 and sent[1].itemId=="c1")
s=sample(8)
s.chest.items={}
c:update(s)
assert(not c:detail() and not c:act("takeAll"))
for i,state in {"loading","blocked","insufficient","error","empty"} do
    s=sample(i+8)
    s.status=state
    c:update(s)
    assert(not c:act("takeAll"))
end
held=true
c:update(sample(14))
assert(not c:open() and not c:act("sort"))
held=false
assert(c:open() and c:act("takeAll"))
c:update(sample(15))
assert(c:act("sort"))
c:update(sample(16))
assert(c:select("c1") and c:act("take"))
now=1360
assert(c:clock()=="00:00" and not c:open() and not c:act("take"))
for i,result in {"success","failure","empty"} do
    s=sample(16+i,"result")
    s.receipt={id=i,revision=1,outcome=result,insured=if i==3 then {} else {"A"}}
    c:update(s)
    assert(not c:update(s) and #receipts==i)
end
s.revision=20
c:update(s)
assert(#receipts==3 and #sent==4)
assert(not c:update({version="unrecognized"}))
print("PASS raid deadlines, events, rejoin, masking, depletion, intents, receipts")
for spawn,exit in {A="C",C="A",B="D",D="B"} do
    local client=UI.controller(host)
    now=1179
    local before=sample(1)
    before.spawn=spawn
    before.extraction=exit
    assert(client:update(before) and client:goal()==before.objective,"early extraction")
    now=1180
    for i,point in {"A","B","C","D"} do
        local packet=sample(i+1)
        packet.spawn=spawn
        packet.extraction=point
        assert(client:update(packet))
        assert(client:goal()==(point==exit and "Tới điểm tàu "..exit or packet.objective))
    end
    local late=sample(6)
    now=1353
    late.spawn=spawn
    late.extraction=exit
    late.events={{id=9,kind="extraction",notify=false}}
    local count=#notes
    assert(client:update(late) and client:clock()=="00:07" and #notes==count)
    assert(client:goal()=="Tới điểm tàu "..exit)
end
print("PASS early, four opposite exits, wrong points, late join")
do
    now=1180
    local v=UI.controller(host)
    local raw={schemaVersion=2,markerManifestVersion=2,revision=1,raidId="join",startedAt=1000,serverNow=now,
        phase="raid",squad={id="B",members={1,2,3,4}},supply={status="triggered"},
        radiation={status="started"},extraction={announced=true,activeMarkerId="Extraction_D",assignedMarkerId="Extraction_D"}}
    local count=#notes
    assert(v:update(UI.fromV2(raw)) and v:clock()=="03:00" and #notes==count)
    assert(v:goal()=="Tới điểm tàu D" and not v:open())
    raw.revision=2
    raw.squad=nil
    assert(v:update(UI.fromV2(raw)) and v.state.status=="blocked" and not v:open())
    raw.revision=3
    raw.phase="results"
    raw.result={status="pending_resolution"}
    assert(v:update(UI.fromV2(raw)) and #receipts==3)
    assert(not UI.fromV2({schemaVersion=9}))
    print("PASS v2 unknown values, no fabricated rewards, late spectator blocked")
end
do
    local client=UI.controller(host)
    local stations={"shop","upgrade","trade","persistentStorage"}
    now=1100
    for i,phase in {"raid","lobby"} do
        local packet=sample(i,phase)
        for _,key in stations do packet.allowed[key]=true end
        client:update(packet)
        if phase=="raid" then assert(client:open()) end
        for _,key in stations do
            assert(client:can(key)==(phase=="lobby"),phase.."/"..key)
        end
    end
    assert(client:act("shop"))
    client:update(sample(3))
    assert(not client:act("shop"))
    print("PASS lobby-only station allowlist even when raid permissions are malformed")
end
do
    local client=UI.controller(host)
    local raw={schemaVersion=2,markerManifestVersion=2,revision=1,raidId="one",eventId="one:1",
        startedAt=1000,serverNow=1179,phase="raid",squad={id="A",members={1}},
        extraction={announced=true,assignedMarkerId="Extraction_C",activeMarkerId="Extraction_C"}}
    now=1181
    local early=UI.fromV2(raw)
    assert(not early.extraction and client:update(early))
    raw.revision=2
    raw.serverNow=1180
    assert(not client:update(UI.fromV2(raw)),"duplicate event")
    raw.eventId="one:2"
    raw.serverNow=1178
    assert(not client:update(UI.fromV2(raw)),"stale time")
    raw.serverNow=1180
    assert(client:update(UI.fromV2(raw)) and client:goal()=="Tới điểm tàu C")
    local old=UI.fromV2(raw)
    raw.raidId="two"
    raw.revision=0
    raw.eventId="two:0"
    assert(client:update(UI.fromV2(raw)) and not client:update(old))
    raw.markerManifestVersion=1
    assert(not UI.fromV2(raw))
    print("PASS event replay, server time regression, raid rollover, obsolete manifest")
end
