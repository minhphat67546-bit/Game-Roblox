-- Daily, optional work at the player's own counter. A pickup stamp belongs
-- to an actual chest item, so depositing it before hand-in is safe.
local cfg=require(game:GetService("ReplicatedStorage"):WaitForChild("Gear"))
local Contracts={}
local function find(p,id,day)
    local def=cfg.jobs[id]
    local locked=false
    for _,src in {"bag","safe","vault"} do
        for i,it in ipairs(p[src]) do
            if it.jobDay==day and it.jobId==id and it.icon==def.icon and it.name==def.item then
                if not it.locked then return src,i end
                locked=true
            end
        end
    end
    return nil,nil,locked
end

function Contracts.view(p,day,lids,slot)
    local done,count={},0
    for i in ipairs(cfg.jobs) do
        if p.jobsDone[tostring(i)]==day then done[tostring(i)]=true count+=1 end
    end
    -- Only show a missing item after a complete scan. An unopened or
    -- partly scanned chest never discloses the outcome of its random roll.
    local unavailable={}
    for i,def in ipairs(cfg.jobs) do
        local b=p.opened[def.chest]
        local scan=p.scans[def.chest]
        if b and b.slot==slot and scan and scan.slot==slot and scan.spent>=b.ends[b.total] then
            local missing=true
            for _,it in ipairs(b.items) do
                if it.icon==def.icon and it.name==def.item then missing=false break end
            end
            if missing then unavailable[tostring(i)]=true end
        end
    end
    local s={day=day,done=done,count=count,unavailable=unavailable}
    local id=p.jobDay==day and p.jobId
    if id and cfg.jobs[id] and not done[tostring(id)] then
        local src,_,locked=find(p,id,day)
        local lid=lids[cfg.jobs[id].chest]
        s.id,s.source,s.locked=id,src,locked
        s.position=lid and lid.Position
        s.waiting=not src and not locked and unavailable[tostring(id)]
    end
    return s
end

function Contracts.request(p,op,cmd,seq,home,career)
    local day=math.floor(os.time()/86400)
    if not home or p.search then return false,"Về quầy nhà mình để nhận hoặc nộp nhiệm vụ." end
    if type(cmd)~="table" or cmd.day~=day or seq~=p.seq then return false,"Hãy mở lại bảng nhiệm vụ." end
    local id=cmd.id
    local def=type(id)=="number" and cfg.jobs[id]
    if not def or p.jobsDone[tostring(id)]==day then return false,"Nhiệm vụ này không còn khả dụng." end
    if op=="acceptJob" then
        p.jobId,p.jobDay=id,day
        p.seq+=1
        return true,"Đã ghim "..def.source.." • Tìm "..def.item
    end
    if op~="finishJob" or p.jobId~=id or p.jobDay~=day then return false,"Hãy chọn đúng nhiệm vụ." end
    local src,i,locked=find(p,id,day)
    if not src then
        return false,if locked then "Mở khóa món cần nộp trước." else "Nhặt "..def.item.." từ "..def.source.." sau khi nhận việc."
    end
    -- The live inventory remains untouched until the complete profile has
    -- been acknowledged. Retries write the same snapshot, never a second delta.
    local draft=table.clone(p)
    draft[src]=table.clone(p[src])
    local used=table.remove(draft[src],i)
    draft.cash+=def.reward
    draft.jobsDone=table.clone(p.jobsDone)
    draft.jobsDone[tostring(id)]=day
    draft.jobId,draft.jobDay=nil,nil
    draft.seq+=1
    if not career.commitDraft(p,draft) then return false,"Chưa xác nhận lưu. Hãy thử nộp lại." end
    p[src],p.jobsDone,p.cash,p.seq=draft[src],draft.jobsDone,draft.cash,draft.seq
    p.jobId,p.jobDay,p.bagBlocked=nil,nil,nil
    if used==p.held then p.held=nil end
    return true,def.area.." • Đã nộp "..def.item.."  +"..def.reward.." xu"
end
return Contracts
