-- Lumi uses the existing repair count for colours, local companion settings and material spending.
-- The caller checks life, boarding, rate, distance and the current search.
local cfg=require(game:GetService("ReplicatedStorage"):WaitForChild("Gear"))
local Loot=require(script.Parent:WaitForChild("Loot"))
local Career=require(script.Parent:WaitForChild("Career"))
local Robot={}

function Robot.init(p)
    p.bot=p.bot or {level=0,name=1,paint=1,mode="follow",power=false}
    if p.baseLit and p.bot.level==0 then p.bot.level=1 end
end

function Robot.view(p,level)
    Robot.init(p)
    local b=table.clone(p.bot)
    b.crystal=p.expeditions["1"]==true
    b.collector=level>=2
    b.rescues=p.repairs
    b.nextAt=p.repairReady
    return b
end

-- Point at the nearest untouched outer chest. No roll or hidden item
-- information is read. The target is usable even before its model streams in.
function Robot.radar(p,lids,shared,slot,position)
    if p.bot.level<2 or p.bot.mode~="follow" or p.search then return end
    local best,dist
    for key,lid in pairs(lids) do
        if not key:match("^Outer_") or not lid:IsDescendantOf(workspace) then continue end
        if p.cells==1 and cfg.field.zone(key)==p.firstZone then continue end
        local box=p.opened[key]
        local red=shared[key]
        if box and box.slot==slot and box.owner then continue end
        if red and red.red and red.slot==slot then continue end
        local d=(position-lid.Position).Magnitude
        if not dist or d<dist then
            best={chest=key,source=cfg.labels[tonumber(key:sub(-2))] or ("Hòm trạm "..(tonumber(key:sub(-2))-16)),position=lid.Position,radar=true}
            dist=d
        end
    end
    return best
end
local function spend(p,cmd,home)
    local key=cmd.recipe
    local def=type(key)=="string" and cfg.recipes[key]
    if not def or p.search then return false,"Đóng rương trước khi dùng vật phẩm." end
    local bot=table.clone(p.bot)
    if key~="bandage" then
        if bot.level==0 then return false,"Bật đèn để đánh thức Lumi." end
        if not home then return false,"Về quầy của bạn để lắp linh kiện." end
        if key=="power" then
            if bot.power then return false,"Trạm đã có điện." end
            bot.power=true
        elseif key=="radar" then
            if bot.level~=1 then return false,"Cần robot cấp 1." end
            bot.level=2
        elseif key=="arm" then
            if bot.level~=2 or not bot.power then return false,"Cần robot cấp 2 và trạm đã có điện." end
            bot.level=3
        end
    end
    local src,i=cfg.ingredient({bag=p.bag,safe=p.safe,vault=p.vault,home=home},key)
    if not src or src~=cmd.src or i~=cmd.i then return false,"Kiểm tra lại món cần dùng và khóa." end
    local it=p[src][i]
    if it.jobId==p.jobId and it.jobId and it.jobDay==p.jobDay and it.jobDay==math.floor(os.time()/86400) then return false,"Hãy nộp nhiệm vụ trước." end
    if key=="bandage" then
        local hum=p.character and p.character:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 or hum.Health>=hum.MaxHealth then return false,"Chưa cần hồi máu." end
        -- Apply immediately without yielding during combat. Health is per life.
        local amount=math.min(25,hum.MaxHealth-hum.Health)
        table.remove(p[src],i)
        p.seq+=1
        p.bagBlocked=nil
        hum.Health+=amount
        if p.persist and not p.writing then task.spawn(Career.save,p,false) end
        return true,"Đã dùng Băng cuộn • +"..math.ceil(amount).." HP","Heal"
    end
    local draft=table.clone(p)
    draft[src]=table.clone(p[src])
    table.remove(draft[src],i)
    draft.bot,draft.seq=bot,p.seq+1
    if not Career.commitDraft(p,draft) then return false,"Chưa xác nhận lưu. Hãy thử lại." end
    p[src],p.bot,p.seq=draft[src],bot,draft.seq
    p.bagBlocked=nil
    if p.held==it then p.held=nil end
    return true,def.effect,if key=="power" then "StationPower" else "Robot"..bot.level
end

function Robot.request(p,cmd,seq,home,t)
    if type(cmd)~="table" or seq~=p.seq then return false,"Trạng thái đã đổi, hãy chọn lại." end
    local bot=p.bot
    local op,v=cmd.action,cmd.value
    if op=="use" then return spend(p,cmd,home) end
    if bot.level==0 or p.search then return false,"Gửi đồ vào kho để đánh thức Lumi." end
    if op=="name" and type(v)=="number" and cfg.botNames[v] then bot.name=v
    elseif op=="paint" and type(v)=="number" and cfg.canPaint({crystal=p.expeditions["1"],rescues=p.repairs,collector=cfg.collectorLevel(p.discovered)>=2},v) then bot.paint=v
    elseif op=="mode" and (v=="follow" or v=="home" or v=="hide") then bot.mode=v
    else return false,"Lựa chọn chưa mở." end
    p.seq+=1
    return true,"Đã cập nhật robot."
end
return Robot
