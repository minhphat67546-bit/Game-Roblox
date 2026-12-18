-- Chủ động tách bản thử Studio khỏi dữ liệu của người chơi thật.
local M={}
local online=not game:GetService("RunService"):IsStudio() and (game.PlaceId or 0)>0
-- P3 is a playtest branch. Main stores weapon durability and other fields
-- that are absent from this snapshot. Never read or write the live slot.
local playtestStore="LastCore_Playtest_P3_01"
local db
local keys={"discovered","autoPack","cash","weapon","owned","packLv","baseLv","vault","safe","bag","delivered","firstDay","returnedD1","returnedD7","baseLit","jobId","jobDay","jobsDone","flights","bot"}
local function snapshot(p)
    local d={version=1}
    for _,k in ipairs(keys) do
        if type(p[k])=="table" then
            d[k]={}
            for a,b in pairs(p[k]) do
                if type(b)=="table" then
                    local row={}
                    for c,v in pairs(b) do row[c]=v end
                    d[k][a]=row
                else d[k][a]=b end
            end
        else d[k]=p[k] end
    end
    return d
end
local function change(p,load,release)
    -- UpdateAsync can yield while the player loses more items. Only confirm
    -- the revision in this snapshot, never the live revision on return.
    local seq=p.seq
    local alreadyReleased=false
    local copy=not load and snapshot(p) or nil
    local ok,d=pcall(function()
        db=db or game:GetService("DataStoreService"):GetDataStore(playtestStore)
        return db:UpdateAsync("p."..p.uid,function(old)
            if old and old.version~=1 then return nil end
            if load then
                if old and old.lock and old.lock~=p.lock and old.untilTime>os.time() then return nil end
            elseif not old or old.lock~=p.lock then
                -- The previous attempt may have committed but lost its reply.
                -- Cancel this write even if a different session has since joined.
                alreadyReleased=release and old and old.lastRelease==p.lock
                return nil
            end
            local data=copy or old or snapshot(p)
            if load then
                -- Only profiles created after instrumentation enter the D1 cohort.
                local day=math.floor(os.time()/86400)
                p.fresh=old==nil
                if p.fresh then
                    data.firstDay=day
                    data.autoPack=true
                end
                p.d1=data.firstDay==day-1 and not data.returnedD1
                if p.d1 then data.returnedD1=true end
                p.d7=data.firstDay==day-7 and not data.returnedD7
                if p.d7 then data.returnedD7=true end
            end
            if release then
                data.lastRelease=p.lock
                data.lock=nil
                data.untilTime=nil
            else data.lock=p.lock data.untilTime=os.time()+150 end
            return data
        end)
    end)
    if not ok then warn("LastCore: "..tostring(d)) return false end
    if not d and not alreadyReleased then return false end
    if load then for _,k in ipairs(keys) do if d[k]~=nil then p[k]=d[k] end end end
    p.savedSeq=seq
    p.saved=os.time()
    return true
end
function M.enter(p)
    if not online then p.autoPack=true return true end
    p.lock=game.JobId.."_"..tostring(p.uid).."_"..tostring(os.clock())
    for i=1,4 do
        if change(p,true,false) then p.persist=true return true end
        if i<4 then task.wait(2) end
    end
    return false
end
function M.commitDraft(p,draft)
    if p.writing or p.exiting or p.released then return false end
    if not p.persist then return true end
    p.writing,p.redeeming=true,true
    local ok=false
    for attempt=1,3 do
        ok=change(draft,false,false)
        if ok then break end
        if attempt<3 then task.wait(1.5) end
    end
    if ok then p.savedSeq,p.saved=draft.savedSeq,draft.saved end
    p.redeeming,p.writing=nil,false
    return ok
end
function M.save(p,release)
    if not p.persist then return true end
    while p.writing do task.wait(.08) end
    if p.released or (p.exiting and not release) then return true end
    p.writing=true
    local ok=false
    -- A departing player has no later autosave. Allow transient outages
    -- to recover within the server's 25-second shutdown window.
    local attempts=release and 6 or 3
    for i=1,attempts do
        ok=change(p,false,release)
        if ok or (p.exiting and not release) then break end
        if i<attempts then task.wait(math.clamp((i-1)*1.5,1.5,6)) end
    end
    p.writing=false
    if ok and release then p.released=true end
    return ok
end
return M
