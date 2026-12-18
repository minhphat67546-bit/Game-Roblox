-- Optional outer-ring rescue, local companion settings and material spending.
-- The caller checks life, boarding, rate, distance and the current search.
local cfg=require(game:GetService("ReplicatedStorage"):WaitForChild("Gear"))
local Loot=require(script.Parent:WaitForChild("Loot"))
local Career=require(script.Parent:WaitForChild("Career"))
local Robot={}

function Robot.init(p)
    p.bot=p.bot or {rescues=0,readyAt=0,level=0,name=1,paint=1,mode="follow",power=false}
end
local function personal(p,b)
    return b and b.kind=="Outer" and not b.red and p.opened[b.key]==b
end
function Robot.view(p,level)
    local b=table.clone(p.bot)
    b.collector=level>=2
    b.nextAt=workspace:GetServerTimeNow()+math.max(0,b.readyAt-os.time())
    b.ready=os.time()>=b.readyAt
    b.personal=personal(p,p.search)==true
    p.botAwake=b.ready
    return b
end

-- Point at the nearest untouched outer chest. No roll or hidden item
-- information is read. The target is usable even before its model streams in.
function Robot.radar(p,lids,shared,slot,position)
    if p.bot.level<2 or p.bot.mode~="follow" or p.search then return end
    local best,dist
    for key,lid in pairs(lids) do
        if not key:match("^Outer_") or not lid:IsDescendantOf(workspace) then continue end
        local box=p.opened[key]
        local red=shared[key]
        if box and box.slot==slot and box.owner then continue end
        if red and red.red and red.slot==slot then continue end
        local d=(position-lid.Position).Magnitude
        if not dist or d<dist then
            best={chest=key,source=cfg.labels[tonumber(key:sub(-2))],position=lid.Position,radar=true}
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
    if op=="rescue" then
        local box=Loot.current(p,t)
        if not personal(p,box) or box.key~=cmd.key or box.slot~=cmd.slot or Loot.progress(p,t)<1 then
            return false,"Mở rương ngoài và chờ soi được một món."
        end
        if os.time()<bot.readyAt then return false,"Đã sửa trạm trong lượt này." end
        bot.rescues+=1
        bot.readyAt=os.time()+300
        bot.level=math.max(1,bot.level)
        p.seq+=1
        local msg=if bot.rescues==1 then "Đã cứu Lumi! Ba lô → An toàn → Robot."
            elseif bot.rescues==3 then "Đã mở màu Tím cho robot!"
            elseif bot.rescues==8 then "Đã mở màu Mặt trời cho robot!"
            else "Đã sửa trạm • "..bot.rescues.." lần cứu hộ"
        return true,msg,if bot.rescues==1 then "Rescue" else "Repair"
    end
    if bot.level==0 or p.search then return false,"Hãy cứu Lumi tại một rương ngoài." end
    if op=="name" and type(v)=="number" and cfg.botNames[v] then bot.name=v
    elseif op=="paint" and type(v)=="number" and cfg.canPaint({rescues=bot.rescues,collector=cfg.collectorLevel(p.discovered)>=2},v) then bot.paint=v
    elseif op=="mode" and (v=="follow" or v=="home" or v=="hide") then bot.mode=v
    else return false,"Lựa chọn chưa mở." end
    p.seq+=1
    return true,"Đã cập nhật robot."
end

-- A deliberate tap can move one visible item from a personal chest. Respect
-- the same revision, scan, ownership, rotation and capacity checks as a drag.
function Robot.assist(p,cmd,seq,t)
    local box=Loot.current(p,t)
    if p.bot.level<3 or p.bot.mode~="follow" or type(cmd)~="table" or seq~=p.seq
        or not personal(p,box) or cmd.key~=box.key or cmd.slot~=box.slot then
        return false,"Cần robot cấp 3 đang đi theo và rương ngoài riêng."
    end
    local found=Loot.progress(p,t)
    if type(cmd.found)~="number" or cmd.found%1~=0 or cmd.found<1 or cmd.found>found then
        return false,"Hãy chờ soi xong."
    end
    local options={}
    for i,it in ipairs(box.items) do
        if it.order<=cmd.found then
            table.insert(options,{i=i,score=it.value/(it.w*it.h)})
        end
    end
    table.sort(options,function(a,b) return a.score>b.score or (a.score==b.score and a.i<b.i) end)
    for _,option in ipairs(options) do
        local ok,msg,event,inspect,blocked=Loot.manage(p,"move",
            {src="loot",dst="bag",i=option.i,quick=true,key=box.key,slot=box.slot},false,seq,t)
        if ok or not blocked then return ok,msg,event,inspect end
    end
    return false,"Chưa có món đã soi vừa ba lô.",nil,nil,#options>0
end
return Robot
