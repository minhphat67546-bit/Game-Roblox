-- #83; engine-independent Luau (also Lua 5.4 compatible).
-- Boundary: only the reviewed client adapter may call accept/resolve/cue.
-- No remotes, animation scheduling, gameplay or hit inference.
local Core = {}
local phases = {trail_on=true, trail_off=true, swing=true, outcome=true, equip=true}
local outcomes = {hit=true, miss=true, block=true, parry=true, overlap=true}
local weapons = {sword=true, fist=true}
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function stringOK(s) return type(s)=="string" and #s>0 and #s<=128 end
local function approved(manifest, mode)
    if type(manifest)~="table" or type(manifest.actions)~="table" then return false end
    if mode=="mock" then
        return manifest.status=="MOCK_ONLY"
    end
    return mode=="live" and manifest.status=="APPROVED" and manifest.issue==82
        and type(manifest.sourceSHA)=="string" and #manifest.sourceSHA==40
        and manifest.sourceSHA:match("^%x+$")~=nil
        and stringOK(manifest.revision)
end
local function copyActions(manifest,mode)
    local result={}
    if not approved(manifest,mode) then return result end
    for key,a in pairs(manifest.actions) do
        if stringOK(key) and type(a)=="table" and weapons[a.weapon]
            and type(a.heavy)=="boolean" and type(a.markers)=="table"
            and (mode=="mock" or stringOK(a.clip)) then
            local markers,valid={},true
            for phase,m in pairs(a.markers) do
                if not phases[phase] or type(m)~="table" or not stringOK(m.name)
                    or (mode=="live" and (not finite(m.frame60) or m.frame60<0
                        or m.frame60%1~=0)) then
                    valid=false
                else
                    markers[phase]=m.name
                end
            end
            if valid and next(markers) then result[key]={weapon=a.weapon,heavy=a.heavy,markers=markers} end
        end
    end
    return result
end
function Core.new(cfg)
    assert(type(cfg)=="table" and type(cfg.clock)=="function" and type(cfg.isCurrent)=="function")
    assert(type(cfg.sink)=="table" and type(cfg.sink.play)=="function" and type(cfg.sink.cancel)=="function")
    assert(cfg.epoch~=nil, "initial scope required")
    local mode=cfg.mode or "live"
    local actions=copyActions(cfg.manifest,mode)
    local epoch,actors,count=cfg.epoch,{},0
    local disabled=false
    local metrics={accepted=0,played=0,duplicate=0,rejected=0,capacity=0,cancelled=0}
    local self={}
    local CAP=32
    local MAX_AGE=5 -- retention/watchdog only; NEVER animation timing
    local function reject(reason)
        metrics.rejected=metrics.rejected+1
        if reason=="duplicate" then metrics.duplicate=metrics.duplicate+1 end
        if reason=="capacity" then metrics.capacity=metrics.capacity+1 end
        return false,reason
    end
    local function cancel(actor,r)
        if r and r.active then
            r.active=false
            cfg.sink.cancel(actor,r.character,r.seq)
            metrics.cancelled=metrics.cancelled+1
        end
    end
    local function validEvent(e)
        return type(e)=="table" and e.epoch==epoch and finite(e.actor)
            and e.actor%1==0 and (e.actor>0 or (mode=="mock" and e.actor<0)) and finite(e.seq) and e.character~=nil
    end
    local function current(e)
        if disabled or not validEvent(e) then return nil,"scope_or_payload" end
        local r=actors[e.actor]
        if not r or r.seq~=e.seq or r.character~=e.character then return nil,"unknown_attack" end
        if not r.active then return nil,"inactive" end
        if not cfg.isCurrent(e.actor,e.character) or cfg.clock()-r.started>MAX_AGE then
            cancel(e.actor,r)
            return nil,"stale"
        end
        return r
    end
    -- seq MUST be monotonic per actor in this scope, assigned by authoritative
    -- event (existing ready may qualify ONLY after owner verifies semantics).
    function self:accept(e)
        if disabled or not validEvent(e) or not stringOK(e.action) then return reject("scope_or_payload") end
        local action=actions[e.action]
        if not action then return reject("unmapped_action") end
        if e.outcome~=nil and not outcomes[e.outcome] then return reject("invalid_outcome") end
        if not cfg.isCurrent(e.actor,e.character) then return reject("stale_character") end
        local prior=actors[e.actor]
        if prior and e.seq<=prior.seq then return reject("duplicate") end
        if not prior and count>=CAP then return reject("capacity") end
        if prior then cancel(e.actor,prior) else count=count+1 end
        actors[e.actor]={seq=e.seq,character=e.character,action=action,started=cfg.clock(),
            outcome=e.outcome,seen={},active=true}
        metrics.accepted=metrics.accepted+1
        return true
    end
    -- Optional authoritative outcome arriving BEFORE the marker. First value
    -- immutable; never derive one from proximity, animation, data.weapon, etc.
    function self:resolve(e)
        local r,why=current(e)
        if not r then return reject(why) end
        if not outcomes[e.outcome] then return reject("invalid_outcome") end
        if r.seen.outcome then return reject("outcome_marker_passed") end
        if r.outcome then return reject(r.outcome==e.outcome and "duplicate" or "conflict") end
        r.outcome=e.outcome
        return true
    end
    function self:cue(e)
        local r,why=current(e)
        if not r then return reject(why) end
        if type(e.phase)~="string" or not r.action.markers[e.phase]
            or r.action.markers[e.phase]~=e.marker then return reject("unmapped_marker") end
        if r.seen[e.phase] then return reject("duplicate") end
        -- Do not start a trail after a stop, including reordered delivery.
        if e.phase=="trail_on" and r.seen.trail_off then return reject("trail_closed") end
        r.seen[e.phase]=true
        if e.phase=="outcome" and not r.outcome then return reject("no_authoritative_outcome") end
        -- No event timing guessed here; sink is invoked synchronously at cue.
        cfg.sink.play({actor=e.actor,character=e.character,seq=e.seq,phase=e.phase,
            weapon=r.action.weapon,heavy=r.action.heavy,outcome=r.outcome,context=e.context})
        metrics.played=metrics.played+1
        return true
    end
    function self:cancelActor(actor,character)
        local r=actors[actor]
        if r and (character==nil or r.character==character) then cancel(actor,r) end
    end
    function self:step()
        for actor,r in pairs(actors) do
            if r.active and (not cfg.isCurrent(actor,r.character) or cfg.clock()-r.started>MAX_AGE) then cancel(actor,r) end
        end
    end
    function self:reset(newEpoch)
        assert(newEpoch~=nil and newEpoch~=epoch,"new scope token required")
        for actor,r in pairs(actors) do cancel(actor,r) end
        epoch,actors,count=newEpoch,{},0
    end
    function self:destroy()
        if disabled then return end
        disabled=true
        for actor,r in pairs(actors) do cancel(actor,r) end
        actors,count={},0
    end
    function self:stats()
        local result={actors=count,mode=mode,mapped=next(actions)~=nil}
        for k,v in pairs(metrics) do result[k]=v end
        return result
    end
    return self
end
return Core
