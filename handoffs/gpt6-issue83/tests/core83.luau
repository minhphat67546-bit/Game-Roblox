-- Lua 5.4-compatible subset, also loadable by Lune via runner wrapper.
local root=arg and arg[1] or "."
local function loadModule(path)
    if loadfile then return assert(loadfile(root.."/"..path))() end
    return require("../"..path:gsub("%.luau$",""))
end
local Core=loadModule("src/client/MeleeFX83CueCore.luau")
local Pool=loadModule("src/client/MeleeFX83Pool.luau")
local mock=loadModule("tests/mock_manifest.luau")
local blocked=loadModule("src/client/MeleeFX83CueManifest.luau")
local checks=0
local function check(condition,label)
    assert(condition,label)
    checks=checks+1
    print("PASS fixture: "..label)
end
local now,epoch=0,"MOCK_scope_1"
local current={}
for i=1,40 do current[i]={id=i} end
local played,cancelled={},{}
local function make(mode,manifest)
    return Core.new({epoch=epoch,clock=function() return now end,mode=mode,manifest=manifest,
        isCurrent=function(id,c) return current[id]==c end,
        sink={play=function(e) table.insert(played,e) end,
              cancel=function(a,c,s) table.insert(cancelled,{a,c,s}) end}})
end
local function event(actor,seq,action,outcome)
    return {epoch=epoch,actor=actor,character=current[actor],seq=seq,action=action,outcome=outcome}
end
local function mark(e,phase,name)
    return {epoch=e.epoch,actor=e.actor,character=e.character,seq=e.seq,phase=phase,marker=name}
end
local function why(ok,reason,expected) return not ok and reason==expected end
local function attempt(c,expected,event)
    local ok,reason=c:accept(event)
    return why(ok,reason,expected)
end
local c=make("live",blocked)
check(attempt(c,"unmapped_action",event(1,1,"TEST_SWORD","hit")),"live empty manifest fail closed")
c=make("live",mock)
check(attempt(c,"unmapped_action",event(1,1,"TEST_SWORD","hit")),"live rejects mock manifest")
c=make("mock",mock)
local e=event(1,1,"TEST_SWORD","hit")
check(not c:cue(mark(e,"swing","TEST_SWING")),"cue before acceptance rejected")
check(c:accept(e),"accepted sword fixture")
check(attempt(c,"duplicate",e),"duplicate acceptance")
check(not c:cue(mark(e,"swing","unmapped")),"unknown marker")
check(c:cue(mark(e,"trail_on","TEST_TRAIL_ON")),"exact trail on")
check(c:cue(mark(e,"swing","TEST_SWING")),"exact swing")
check(not c:cue(mark(e,"swing","TEST_SWING")),"dedup swing")
check(c:cue(mark(e,"outcome","TEST_RESULT")) and played[#played].outcome=="hit","explicit hit")
check(not c:cue(mark(e,"outcome","TEST_RESULT")),"dedup outcome")
check(c:cue(mark(e,"trail_off","TEST_TRAIL_OFF")),"exact trail off")
check(not c:cue(mark(e,"trail_on","TEST_TRAIL_ON")),"no trail replay")
for i,outcome in ipairs({"miss","block","parry","overlap"}) do
    e=event(1,i+1,"TEST_FIST",outcome)
    check(c:accept(e) and c:cue(mark(e,"outcome","TEST_RESULT")) and played[#played].outcome==outcome
        and played[#played].weapon=="fist","explicit fist "..outcome)
end
check(#cancelled==4,"supersession cancels prior sequence")
e=event(1,6,"TEST_HEAVY","hit")
check(c:accept(e) and c:cue(mark(e,"outcome","TEST_RESULT")) and played[#played].heavy,"heavy authored by manifest")
e=event(1,7,"TEST_EQUIP")
check(c:accept(e) and c:cue(mark(e,"equip","TEST_EQUIP")) and played[#played].phase=="equip","equip cue")
e=event(1,8,"TEST_SWORD")
check(c:accept(e) and not c:cue(mark(e,"outcome","TEST_RESULT")),"no authoritative outcome: no play")
e.outcome="hit"
check(not c:resolve(e) and not c:cue(mark(e,"outcome","TEST_RESULT")),"late outcome cannot replay marker")
e=event(1,9,"TEST_SWORD")
check(c:accept(e),"accept pending outcome")
e.outcome="parry"
check(c:resolve(e),"authority result before cue")
e.outcome="hit"
check(not c:resolve(e) and c:cue(mark(e,"outcome","TEST_RESULT")) and played[#played].outcome=="parry","conflicting outcome rejected")
e=event(1,10,"TEST_SWORD","miss")
check(c:accept(e) and c:cue(mark(e,"trail_off","TEST_TRAIL_OFF"))
    and not c:cue(mark(e,"trail_on","TEST_TRAIL_ON")),"reordered stop prevents trail")
check(attempt(c,"duplicate",event(1,9,"TEST_SWORD","hit")),"out-of-order acceptance rejected")
local old=e
current[1]={id=101}
c:step()
check(not c:cue(mark(old,"outcome","TEST_RESULT")),"character swap/death cancels old")
e=event(1,11,"TEST_SWORD","hit")
check(c:accept(e),"new character newer sequence")
c:cancelActor(1,old.character)
check(c:cue(mark(e,"swing","TEST_SWING")),"old character cancellation not cancel new")
c:cancelActor(1,e.character)
check(not c:cue(mark(e,"outcome","TEST_RESULT")),"explicit death/interrupt")
e=event(1,12,"TEST_FIST","hit")
check(c:accept(e),"before timeout")
now=6
c:step()
check(not c:cue(mark(e,"outcome","TEST_RESULT")),"watchdog expiry")
c:reset("MOCK_scope_2")
check(not c:accept(e),"old map scope rejected")
epoch="MOCK_scope_2"
check(c:accept(event(1,1,"TEST_SWORD","hit")),"new scope fresh sequences")
local malformed=event(2,1,"TEST_SWORD","hit"); malformed.actor=0/0
check(not c:accept(malformed),"nonfinite actor rejected")
malformed=event(2,math.huge,"TEST_SWORD","hit")
check(not c:accept(malformed),"nonfinite sequence rejected")
check(not c:accept(event(2,1,"TEST_SWORD","maybe")),"unknown outcome rejected")
c:destroy()
check(not c:accept(event(2,1,"TEST_SWORD","hit")),"destroy disables ingress")

for _,n in ipairs({4,8,16,40}) do
    c=make("mock",mock)
    local clears=0
    local pool=Pool.new(4,function(i) return {i=i} end,function() clears=clears+1 end)
    local accepted=0
    for a=1,n do
        local ev=event(a,1,"TEST_FIST","hit")
        if c:accept(ev) then
            accepted=accepted+1
            assert(c:cue(mark(ev,"outcome","TEST_RESULT")))
            pool:take(a,1,now+.3)
        end
    end
    check(accepted==math.min(n,32) and pool:stats().active==math.min(n,4),
        n.." synthetic actors; admission/pool bounded (NOT FPS)")
    pool:step(now+1)
    check(pool:stats().active==0 and clears==math.min(n,4),"pool expires "..n)
    local a=pool:take(1,2,now+1)
    pool:cancel(1,1)
    check(a.busy,"old lease cancellation safe "..n)
    pool:cancel(1,2)
    check(pool:stats().active==0,"pool cancel/reuse "..n)
    c:destroy()
end
-- Schema of live manifest must require source SHA and integer frame60.
local m={status="APPROVED",issue=82,revision="fixture-only",sourceSHA=string.rep("f",40),actions={
    TEST_INVALID={weapon="sword",heavy=false,clip="fixture",markers={swing={name="TEST_SWING"}}}}}
c=make("live",m)
check(not c:accept(event(1,1,"TEST_INVALID","hit")),"live missing frame metadata rejected")
print("TOTAL fixture assertions: "..checks)
