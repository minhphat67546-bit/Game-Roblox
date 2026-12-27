-- Lõi cuối cùng • toạ độ lưới bắt đầu từ 1, góc trên bên trái.
local cfg=require(game:GetService("ReplicatedStorage"):WaitForChild("Gear"))
local Packing=require(script.Parent:WaitForChild("Packing"))
local M={period=300,interval=1800,lifetime=120,outerRespawn=150,chances=cfg.chances}
local outerGeneration=0
local sizes={bag={6,5},safe={2,2},vault={6,10},loot={6,4}}
local function integer(v) return type(v)=="number" and v>=1 and v<=1000 and v%1==0 end
function M.rows(p,k)
    return (p and k=="bag" and p.packLv+4) or (p and k=="vault" and (p.baseLv+1)*5) or sizes[k][2]
end
function M.fits(arr,k,x,y,w,h,skip,p)
    local sz=sizes[k]
    if not sz or not integer(x) or not integer(y) or x+w-1>sz[1] or y+h-1>M.rows(p,k) then return false end
    if k=="vault" and math.floor((y-1)/5)~=math.floor((y+h-2)/5) then return false end
    for _,a in ipairs(arr) do
        if a~=skip and x<a.x+a.w and x+w>a.x and y<a.y+a.h and y+h>a.y then return false end
    end
    return true
end
-- Only the incoming item moves. Try rotation after checking the current orientation.
local function findSlot(arr,k,it,autoTurn,p)
    local w,h=it.w,it.h
    for pass=1,(autoTurn and w~=h) and 2 or 1 do
        for y=1,M.rows(p,k)-h+1 do
            for x=1,sizes[k][1]-w+1 do
                if M.fits(arr,k,x,y,w,h,nil,p) then return x,y,pass==2 end
            end
        end
        w,h=h,w
    end
end
local function put(arr,k,it,autoTurn,p)
    if k=="bag" and p and p.autoPack then
        local plan=Packing.plan(arr,M.rows(p,k),it)
        if plan then
            Packing.apply(plan)
            table.insert(arr,it)
            return true
        end
    end
    local x,y,turn=findSlot(arr,k,it,autoTurn,p)
    if not x then return false end
    if turn then
        it.rotated=not it.rotated
        it.w,it.h=it.h,it.w
    end
    it.x,it.y=x,y
    table.insert(arr,it)
    return true
end
function M.new()
    local starter=cfg.starterWeapon
    local key=tostring(starter)
    return {cash=0,discovered={},autoPack=false,packLv=1,baseLv=1,owned={[key]=true},weapon=starter,durability={[key]=cfg.weapons[starter][4]},scans={},bag={},safe={},vault={},opened={},seq=0,cells=0,delivered=0,core=false}
end
function M.ensureWeapons(p)
    p.owned=p.owned or {}
    p.durability=p.durability or {}
    local starter=cfg.starterWeapon
    local starterKey=tostring(starter)
    local hadOther=next(p.owned)~=nil or (p.weapon and p.weapon~=0)
    p.owned[starterKey]=true
    if not hadOther then p.weapon=starter end
    for id,spec in ipairs(cfg.weapons) do
        local k=tostring(id)
        if p.owned[k] or p.weapon==id then
            local cur=p.durability[k]
            p.durability[k]=if type(cur)=="number" then math.clamp(math.floor(cur),0,spec[4]) else spec[4]
        end
    end
end
function M.weaponDurability(p,id)
    local spec=cfg.weapons[id]
    if not spec then return 0,0 end
    local maxDur=spec[4]
    local cur=p and p.durability and p.durability[tostring(id)]
    if type(cur)~="number" then return maxDur,maxDur end
    return math.clamp(math.floor(cur),0,maxDur),maxDur
end
function M.activeWeapon(p)
    if not p or not p.weapon or p.weapon==0 then return 0 end
    local cur=M.weaponDurability(p,p.weapon)
    return cur>0 and p.weapon or 0
end
function M.wearWeapon(p)
    local id=M.activeWeapon(p)
    if id==0 then return 0,0,false end
    local spec=cfg.weapons[id]
    local k=tostring(id)
    p.durability=p.durability or {}
    local cur=M.weaponDurability(p,id)
    local nextDur=math.max(0,cur-1)
    p.durability[k]=nextDur
    p.seq=p.seq+1
    return nextDur,spec[4],nextDur==0
end
-- Only verified acquisitions and existing inventory grant journal entries.
-- Keys are stable LC codes so this also works with DataStore dictionaries.
local function record(p,it)
    local entry=cfg.byIcon[it.icon]
    if not entry or entry.row[1]~=it.name or p.discovered[entry.code] then return false end
    p.discovered[entry.code]=true
    return true
end
function M.restoreJournal(p)
    for _,items in ipairs({p.bag,p.safe,p.vault}) do
        for _,it in ipairs(items) do record(p,it) end
    end
end
function M.clock(t)
    local slot=math.floor(math.max(0,t)/300)
    return slot,slot>0 and slot%6==0,(slot+1)*300,(math.floor(slot/6)+1)*1800
end
local function item(row,grade,risk,rand)
    local baseValue=row[2]
    local cond=if rand then cfg.rollCondition(rand) else 100
    return {name=row[1],value=cfg.valuedPrice(baseValue,cond),baseValue=baseValue,cond=cond,w=row[3],h=row[4],icon=row[5],grade=grade,risk=risk}
end
-- Only called from the solo Studio branch. No profile is persisted there.
function M.sample(p)
    local id=p.nextSample or 76
    local row=cfg.red
    if id~=79 then
        for _,entry in ipairs(cfg.drops.Core_01) do
            if entry.row[5]==id then row=entry.row break end
        end
    end
    local it=item(row,id==79 and 6 or 5,false)
    if not put(p.bag,"bag",it,true,p) then return nil,"Balo không đủ chỗ cho "..it.name end
    p.nextSample=id==79 and 76 or id+1
    p.seq=p.seq+1
    return #p.bag,"Thử trong Studio  •  "..it.name
end
function M.draw(kind,rand,key)
    local tier=key and cfg.chestTier(key)
    local weights=tier and cfg.tierWeights[tier] or M.chances[kind]
    local r=rand(1,tier and 10000 or 100)
    for g,p in ipairs(weights) do
        r=r-p
        if r<=0 then
            local options=cfg.items[g]
            return item(options[rand(1,#options)],g,kind~="Outer",rand)
        end
    end
end
-- One 1..10000 roll per chest. The remaining 25% uses the original pool.
function M.collection(key,kind,rand)
    local entries=cfg.drops[key]
    if not entries then return end
    local roll=rand(1,10000)
    for _,entry in ipairs(entries) do
        roll=roll-entry.weight
        if roll<=0 then return item(entry.row,entry.grade,kind~="Outer",rand) end
    end
end
function M.redDrop(world,slot,rand)
    if slot<=0 or slot%6~=0 then return end
    local index=rand(1,#cfg.labels)
    local key=string.format("Outer_%02d",index)
    if world[key] then world[key].retired=true end
    local it=item(cfg.red,6,false,rand)
    it.order,it.x,it.y=1,1,1
    local area=cfg.areas[math.ceil(index/2)]
    world[key]={key=key,kind="Outer",slot=slot,items={it},total=1,red=true,
        label=area.."  /  "..cfg.labels[index],ends={cfg.lead+cfg.scan[6]}}
    return area
end
local function liveBox(b,t)
    if not b or b.retired then return false end
    if b.kind=="Outer" and not b.red then
        -- A depleted chest gets the full cooldown, even across a world tick.
        return t<(b.resetAt or ((b.cycle+1)*M.period))
    end
    return b.isDrop or b.slot==M.clock(t)
end

-- Public availability contains no item identities or scan results.
function M.chestState(world,key,t)
    local b=world[key]
    local available=liveBox(b,t)
    local depleted=available and #b.items==0 or false
    local resetAt=depleted and (b.resetAt or (b.slot+1)*M.period) or nil
    return {depleted=depleted,remaining=depleted and 0 or (available and #b.items or nil),
        resetAt=resetAt,remainingSeconds=resetAt and math.max(0,math.ceil(resetAt-t)) or 0}
end
local function create(key,kind,slot,rand,powerCut)
    local index=tonumber(key:sub(-2))
    local district=kind=="Outer" and math.ceil(index/2) or (kind=="Inner" and cfg.innerArea or cfg.coreArea)
    local n=rand(3,5)
    local features=kind=="Core" and 4 or kind=="Inner" and 3 or 2
    local box={key=key,kind=kind,slot=slot,items={},total=n,
        label=cfg.areas[district].."  /  "..(kind=="Outer" and cfg.labels[index] or "Rương "..index)}
    if kind=="Outer" then
        outerGeneration+=1
        box.cycle,box.slot=slot,-outerGeneration
    end
    local extra=M.collection(key,kind,rand)
    local special=extra and 2 or rand(1,2)
    for i=1,n do
        local it
        if i==1 and extra then it=extra
        elseif i==special then it=item(cfg.spec[district],features,kind~="Outer",rand)
        else
            it=M.draw(kind,rand,key)
            if powerCut and i==n then
                local bonus=M.draw(kind,rand,key)
                if bonus.grade>it.grade then it=bonus end
            end
        end
        it.order=i
        if not put(box.items,"loot",it,true) then
            local short=item(cfg.items[it.grade][2],it.grade,it.risk,rand)
            if short.w*short.h>1 then short=item(cfg.items[1][1],1,it.risk,rand) end
            short.order=i
            assert(put(box.items,"loot",short,true))
        end
    end
    local total=0
    box.ends={}
    for i,it in ipairs(box.items) do
        -- PR #15. The remote tier maps to Ark City's eight walk-in shops.
        -- Apply once after any compact substitution. Never reprice saved items.
        if kind=="Outer" then
            it.baseValue=math.round(it.baseValue*(index>16 and cfg.remoteRate or cfg.outerRate))
            it.value=cfg.valuedPrice(it.baseValue,it.cond)
        end
        total=total+cfg.lead+cfg.scan[it.grade]
        box.ends[i]=total
    end
    return box
end
function M.progress(p,t)
    local b=p.search
    if not b then return end
    local a=if b.isDrop then p.dropScan else p.scans[b.key]
    if not a or a.slot~=b.slot then return end
    if t then a.spent=math.min(b.ends[b.total],a.spent+math.max(0,t-a.at)) a.at=t end
    local k=0
    for order=1,b.total do
        -- A competing viewer may already have removed this rectangle.
        if (b.isDrop and b.claimed[order]) or (b.taken and b.taken[order]) then
            a.spent=math.max(a.spent,b.ends[order])
        elseif a.spent<b.ends[order] then
            break
        end
        k=order
    end
    local start=(b.ends[k] or 0)+cfg.lead
    return k,k<b.total and a.spent>=start,math.max(0,start-a.spent),k<b.total and b.ends[k+1]-a.spent or 0
end
function M.close(p)
    if p.search then
        p.search=nil
        p.dropScan=nil
        p.seq=p.seq+1
    end
end
function M.open(p,world,key,kind,t,rand,powerCut)
    local slot,on=M.clock(t)
    if kind=="Core" and not on then return false,"Chưa tới đợt mở lõi." end
    if kind~="Outer" and p.cells<2 then return false,"Cần 2 mảnh pin. Mỗi rương ngoài cho 1 mảnh mỗi đợt." end
    if kind=="Core" and p.core and (not world[key] or world[key].owner~=p.uid or world[key].slot~=slot) then
        return false,"Hãy giao pin lõi trước."
    end
    local b=world[key]
    if not liveBox(b,t) then
        if b then b.retired=true end
        b=create(key,kind,slot,rand,powerCut)
        world[key]=b
    end
    if #b.items==0 then
        local state=M.chestState(world,key,t)
        return false,"Rương trống • Hồi sau "..state.remainingSeconds.." giây."
    end
    if b.owner and b.owner~=p.uid then return false,"Rương đã có người lấy." end
    if p.search~=b then
        M.progress(p,t)
        local a=p.scans[key]
        if not a or a.slot~=b.slot then
            a={slot=b.slot,spent=0}
            p.scans[key]=a
        end
        a.at=t
        p.dropScan=nil
        p.search=b
        p.searchRevision=b.revision or 0
        p.seq=p.seq+1
    end
    return true
end
function M.openDrop(p,drop,key,t)
    local slot=M.clock(t)
    local b=drop.box
    if not b then
        local title=if drop.orbital then "Kiện quỹ đạo (100%)" else "Tiếp tế (100%)"
        b={key=key,kind="Drop",isDrop=true,claimed={},slot=slot,items={},total=0,ends={},
            label=(drop.area or "Quỹ đạo").."  /  "..title}
        for i,it in ipairs(drop.items) do
            assert(put(b.items,"loot",it,true),"supply items must fit the loot grid")
            it.order=i
            b.ends[i]=(b.ends[i-1] or 0)+cfg.lead+cfg.scan[it.grade]
        end
        b.total=#b.items
        drop.items=b.items
        drop.box=b
    end
    if #b.items==0 then return false,"Kiện hàng đã hết vật phẩm." end
    if p.search~=b then
        M.progress(p,t)
        p.dropScan={slot=b.slot,spent=0,at=t}
        p.search=b
        p.searchRevision=b.revision or 0
        p.seq=p.seq+1
    end
    return true,"Đã mở "..b.label
end
function M.current(p,t)
    local b=p.search
    return b and liveBox(b,t) and (not b.owner or b.owner==p.uid) and b or nil
end
local function transfer(p,cmd,home,t)
    local src,dst=cmd.src,cmd.dst
    if not sizes[src] or not sizes[dst] or dst=="loot" then return false,"Không thể chuyển." end
    if (src=="vault" or dst=="vault") and not home then return false,"Cần ở quầy kho của bạn." end
    local b=src=="loot" and M.current(p,t) or nil
    if src=="loot" and (not b or cmd.key~=b.key or cmd.slot~=b.slot or dst~="bag") then
        return false,"Rương không còn khả dụng."
    end
    if b and p.searchRevision~=(b.revision or 0) then return false,"Rương vừa thay đổi, hãy chọn lại." end
    local arr=b and b.items or p[src]
    if not integer(cmd.i) or not arr[cmd.i] then return false,"Chọn lại vật phẩm." end
    local it=arr[cmd.i]
    if b and it.order>M.progress(p,t) then return false,"Đang tìm món này." end
    -- A ground pickup may have supplied a core since open. Check before
    -- either placement path mutates the item, the bag or the chest.
    local first=b and not b.claimed and not b.owner
    local outerReward=b and b.kind=="Outer" and not p.scans[b.key].awarded
    if first and b.kind=="Core" and p.core then return false,"Hãy giao pin lõi trước." end
    -- Quick pickups may compact the bag if explicitly enabled. A manual drop
    -- always commits the exact coordinates shown in the preview.
    if cmd.quick==true then
        if src=="bag" and dst=="safe" then
            if it.w>2 or it.h>2 then return false,"Món này quá lớn cho túi an toàn 2 × 2." end
            if not put(p.safe,"safe",it,true,p) then return false,"Túi an toàn không còn chỗ vừa món này." end
        elseif dst=="bag" and (src=="safe" or b) then
            if not put(p.bag,"bag",it,true,p) then
                return false,b and "Balo chưa đủ chỗ. Món đồ vẫn ở trong rương." or "Balo chưa đủ chỗ. Món đồ vẫn ở túi an toàn."
            end
        else
            return false,"Chỉ có thể chuyển nhanh giữa balo và túi an toàn."
        end
    else
        local w,h=it.w,it.h
        if cmd.turn==true then w,h=h,w end
        if not M.fits(p[dst],dst,cmd.x,cmd.y,w,h,it,p) then return false,"Không vừa. Xoay hoặc đổi vị trí." end
        if cmd.turn==true then it.rotated=not it.rotated end
        it.x,it.y,it.w,it.h=cmd.x,cmd.y,w,h
        table.insert(p[dst],it)
    end
    table.remove(arr,cmd.i)
    if src=="bag" and dst=="vault" then p.tripComplete=true end
    if b then
        if b.isDrop then b.claimed[it.order]=true
        elseif b.kind=="Outer" then
            b.taken=b.taken or {}
            b.taken[it.order]=true
        end
        b.revision=(b.revision or 0)+1
        p.searchRevision=b.revision
        if b.kind=="Outer" and not b.red and #b.items==0 then b.resetAt=t+M.outerRespawn end
    end
    -- Only new loot earns a deposit bonus. Withdrawals cannot renew it.
    if b then it.freshLoot=true elseif dst=="vault" then it.freshLoot=nil end
    if first and not b.isDrop then
        b.claimed=true
        if b.kind~="Outer" then b.owner=p.uid end
        if b.kind=="Core" then p.core=true end
    end
    if outerReward then p.scans[b.key].awarded=true p.cells+=1 end
    p.seq=p.seq+1
    local msg=if b and record(p,it) then "Mới trong sổ  •  "..it.name else it.name
    if cmd.quick and not b then
        msg=(dst=="safe" and "Đã cất an toàn  •  " or "Đã chuyển về balo  •  ")..it.name
    end
    if outerReward then msg=msg.."  +  1 mảnh pin" end
    if first and b.kind=="Core" then msg=msg.."  +  Pin lõi" end
    local event=first and (b.red and "red" or (b.kind~="Outer" and b.kind~="Drop") and b.kind) or nil
    return true,msg,event,b and cfg.displayId(it) and #p.bag or nil
end
-- Freeze the revealed prefix at request time. Each successful quick move
-- removes its own slot, so only advance the index when an item stays behind.
-- No yields or client-supplied item data between validation and completion.
local function lootAll(p,cmd,home,t)
    local box=M.current(p,t)
    if not box or cmd.key~=box.key or cmd.slot~=box.slot then
        return false,"Rương không còn khả dụng."
    end
    if p.searchRevision~=(box.revision or 0) then
        return false,"Rương vừa thay đổi, hãy chọn lại."
    end
    if box.kind=="Core" and not box.claimed and p.core then
        return false,"Hãy giao pin lõi trước."
    end
    local found=M.progress(p,t)
    local taken,remaining={},0
    local event,inspect
    local move={src="loot",dst="bag",quick=true,key=box.key,slot=box.slot,i=1}
    while move.i<=#box.items do
        local item=box.items[move.i]
        if item.order>found then break end
        local ok,_,effect,preview=transfer(p,move,home,t)
        if ok then
            table.insert(taken,item)
            event=event or effect
            inspect=preview or inspect
        else
            remaining+=1
            move.i+=1
        end
    end
    if #taken+remaining==0 then return false,"Chưa có món đã soi để nhặt." end
    local msg="Đã nhặt "..#taken.." món."
    if remaining>0 then msg=msg.." Ba lô không đủ chỗ cho "..remaining.." món đã soi." end
    return #taken>0,msg,event,inspect,taken
end

function M.sortBag(p)
    if #p.bag==0 then return false,"Balo đang trống." end
    local plan=Packing.plan(p.bag,M.rows(p,"bag"))
    if not plan then return false,"Không tìm thấy cách xếp tốt hơn. Balo giữ nguyên." end
    local before={}
    local changed=false
    for _,entry in ipairs(plan) do
        local it=entry.item
        if it.x~=entry.x or it.y~=entry.y or it.w~=entry.w then changed=true end
        table.insert(before,{item=it,x=it.x,y=it.y,w=it.w,h=it.h})
    end
    if not changed then return false,"Balo đã được xếp gọn." end
    Packing.apply(plan)
    p.seq+=1
    p.previousLayout={seq=p.seq,plan=before}
    return true,"Đã xếp món lớn trước. Có thể hoàn tác."
end

local function personalItem(p,cmd)
    if type(cmd)~="table" or not integer(cmd.i) then return nil end
    if cmd.src=="bag" or cmd.src=="safe" or cmd.src=="vault" then return p[cmd.src][cmd.i] end
    return nil
end

function M.manage(p,op,cmd,home,seq,t)
    if seq~=p.seq then return false,"Đồ đã thay đổi, hãy chọn lại." end
    if op=="sort" then return M.sortBag(p) end
    if op=="undo" then
        local old=p.previousLayout
        if not old or old.seq~=p.seq then return false,"Balo đã thay đổi." end
        Packing.apply(old.plan)
        p.previousLayout=nil
        p.seq+=1
        return true,"Đã khôi phục cách xếp trước."
    end
    if op=="auto" then
        p.autoPack=not p.autoPack
        p.seq+=1
        return true,p.autoPack and "Nhặt nhanh sẽ tự xếp balo." or "Nhặt nhanh sẽ giữ nguyên đồ cũ."
    end
    if op=="lock" then
        local it=personalItem(p,cmd)
        if not it or (cmd.src=="vault" and not home) then return false,"Chọn lại món thuộc túi hoặc kho của bạn." end
        it.locked=not it.locked
        p.seq+=1
        return true,it.locked and "Đã khóa bán và bỏ. Đồ trong balo vẫn có thể rơi." or "Đã mở khóa."
    end
    if op=="hold" and type(cmd)=="table" then
        local it=(cmd.src=="bag" or cmd.src=="safe") and integer(cmd.i) and p[cmd.src][cmd.i]
        if not it or not cfg.displayId(it) then return false,"Không thể cầm vật phẩm này." end
        if p.held==it then p.held=nil else p.held=it end
        return true,p.held and "Đang cầm "..it.name or "Đã cất vật phẩm."
    end
    if op=="lootAll" and type(cmd)=="table" then return lootAll(p,cmd,home,t) end
    if op=="move" and type(cmd)=="table" then return transfer(p,cmd,home,t) end
    if home and op=="sellAll" and type(cmd)=="table" then
        local k=cmd.src
        if k~="bag" and k~="vault" and k~="safe" then return false,"Chọn lại ngăn." end
        local plan=cfg.salePlan(p[k],cmd.below)
        if not plan or #plan.sell==0 then return false,"Không có món phù hợp." end
        -- Commit the entire filtered sale at the checked inventory revision.
        p[k]=plan.keep
        p.tripComplete=true
        p.cash+=plan.total
        p.seq+=1
        return true,"Đã bán "..#plan.sell.." món   •   +"..plan.total.." xu."
    end
    if home and op=="sell" and type(cmd)=="table" then
        local k=cmd.src
        if (k~="vault" and k~="bag" and k~="safe") or not integer(cmd.i) or not p[k][cmd.i] then
            return false,"Chọn lại vật phẩm."
        end
        if p[k][cmd.i].locked then return false,"Mở khóa trước khi bán." end
        local it=table.remove(p[k],cmd.i)
        p.tripComplete=true
        p.cash=p.cash+it.value
        p.seq=p.seq+1
        return true,"Đã bán "..it.name.."   •   +"..it.value.." xu."
    end
    if home and (op=="pack" or op=="base") then
        local key=op.."Lv"
        local fee=cfg[op.."Fee"][p[key]]
        if not fee then return false,"Đã đạt cấp tối đa." end
        if p.cash<fee then return false,"Còn thiếu "..(fee-p.cash).." xu." end
        p.cash=p.cash-fee
        p[key]=p[key]+1
        p.seq=p.seq+1
        local size=6*M.rows(p,op=="base" and "vault" or "bag")
        return true,(op=="pack" and "Balo" or "Căn cứ").." lên cấp "..p[key].."   •   "..size.." ô."
    end
    if home and op=="weapon" and integer(cmd) and cfg.weapons[cmd] then
        local data=cfg.weapons[cmd]
        local key=tostring(cmd)
        if p.weapon==cmd then return false,"Đã trang bị." end
        if not p.owned[key] then
            if p.cash<data[2] then return false,"Còn thiếu "..(data[2]-p.cash).." xu." end
            p.cash=p.cash-data[2]
            p.owned[key]=true
            p.durability=p.durability or {}
            p.durability[key]=data[4]
        end
        p.weapon=cmd
        p.seq=p.seq+1
        local cur,maxDur=M.weaponDurability(p,cmd)
        local keepCount=data[7] or 0
        if cur<=0 then
            return true,"Đã trang bị "..data[1].." (Đang hỏng 0/"..maxDur..", hãy sửa để dùng)."
        end
        local extra=keepCount>0 and ("Giữ thêm "..keepCount.." món đắt nhất khi bị hạ.") or "Vũ khí khởi đầu gọn nhẹ."
        return true,"Đã trang bị "..data[1]..". "..extra
    end
    if home and op=="repair" and integer(cmd) and cfg.weapons[cmd] then
        local data=cfg.weapons[cmd]
        local key=tostring(cmd)
        if not p.owned[key] and p.weapon~=cmd then return false,"Bạn chưa sở hữu vũ khí này." end
        local plan=cfg.repairPlan(cmd,M.weaponDurability(p,cmd),p.bag,p.vault)
        if not plan or not plan.needed then return false,"Vũ khí đang ở độ bền tối đa." end
        if p.cash<plan.cash then return false,"Còn thiếu "..(plan.cash-p.cash).." xu." end
        if plan.have<plan.mats then return false,"Cần "..plan.mats.." vật liệu chưa khóa trong Ba lô hoặc Kho." end
        local byContainer={bag={},vault={}}
        for n=1,plan.mats do
            local pick=plan.picks[n]
            table.insert(byContainer[pick.src],pick.i)
        end
        for src,indices in pairs(byContainer) do
            table.sort(indices,function(a,b) return a>b end)
            for _,idx in ipairs(indices) do table.remove(p[src],idx) end
        end
        p.cash=p.cash-plan.cash
        p.durability=p.durability or {}
        p.durability[key]=plan.max
        p.seq=p.seq+1
        return true,"Đã sửa "..data[1].." ("..plan.max.."/"..plan.max..")  •  −"..plan.cash.." xu, −"..plan.mats.." vật liệu."
    end
    if op=="use" and type(cmd)=="table" then
        local src,idx,it
        if integer(cmd.slot) and cfg.consumableSlots[cmd.slot] then
            local want=cfg.consumableSlots[cmd.slot]
            for _,k in ipairs({"bag","safe"}) do
                for j,row in ipairs(p[k]) do
                    if not row.locked and row.name==want then src,idx,it=k,j,row break end
                end
                if it then break end
            end
            if not it then return false,"Không có "..want.." chưa khóa trong túi." end
        elseif (cmd.src=="bag" or cmd.src=="safe") and integer(cmd.i) and p[cmd.src][cmd.i] then
            src,idx,it=cmd.src,cmd.i,p[cmd.src][cmd.i]
            if it.locked then return false,"Mở khóa trước khi dùng." end
        else
            return false,"Chọn lại vật phẩm tiêu hao."
        end
        local info=cfg.consumableInfo(it)
        if not info then return false,"Vật phẩm này không thể sử dụng trực tiếp." end
        table.remove(p[src],idx)
        p.seq+=1
        return true,"Đã dùng "..it.name.."  •  "..info.desc,"used",info
    end
    if op=="discard" and integer(cmd) and p.bag[cmd] then
        if p.bag[cmd].locked then return false,"Mở khóa trước khi bỏ." end
        local it=table.remove(p.bag,cmd)
        p.seq=p.seq+1
        return true,"Đã bỏ "..it.name
    end
    if op=="all" and home then
        local n,valSum,pristine=0,0,0
        local keep={}
        for _,it in ipairs(p.bag) do
            if put(p.vault,"vault",it,true,p) then
                n=n+1
                if it.freshLoot then
                    valSum+=it.value or 0
                    it.freshLoot=nil
                end
                if (it.cond or 100)>=100 then pristine=pristine+1 end
            else table.insert(keep,it) end
        end
        p.bag=keep
        if n>0 then p.tripComplete=true end
        local pin=p.core
        if pin then p.core=false p.delivered=p.delivered+1 end
        local bonus=0
        if valSum>0 or pin then
            p.streak=math.min(5,(p.streak or 0)+1)
            bonus=math.floor(valSum*0.05*p.streak)+(pin and 500 or 0)
            if bonus>0 then p.cash=(p.cash or 0)+bonus end
        end
        p.seq=p.seq+1
        local summary=(pin and "Đã giao pin! " or "").."Gửi "..n.." món"
            ..(pristine>0 and (" ("..pristine.." nguyên bản)") or "")
            ..(bonus>0 and ("  •  Chuỗi ×"..(p.streak or 1).." +"..bonus.." xu") or "")
            ..(#keep>0 and (". Còn "..#keep.." món trong balo.") or ".")
        return true,summary,pin and "delivered" or (bonus>0 and "extracted" or nil)
    end
    return false,"Không thể thực hiện."
end
-- Compare scaled values to avoid rounding the mean. Break a tie in the
-- owner's favor. This does not invoke the death rules or touch the core.
function M.jostle(p,now)
    if now<(p.protectedUntil or 0) then return nil,"Đối thủ đang được bảo vệ." end
    local count=#p.bag
    if count==0 then return nil,"Balo đối thủ trống." end
    local total=0
    for _,it in ipairs(p.bag) do total+=it.value end
    local closest,distance=1,math.huge
    for index,it in ipairs(p.bag) do
        local diff=math.abs(it.value*count-total)
        if diff<distance or (diff==distance and it.value<p.bag[closest].value) then
            closest,distance=index,diff
        end
    end
    local it=table.remove(p.bag,closest)
    if p.held==it then p.held=nil end
    p.seq+=1
    p.protectedUntil=now+cfg.field.protection
    return {items={it},core=false}
end

-- Every twelfth five-minute cycle, three different districts receive supplies.
-- Supply drop items always arrive at 100% pristine condition.
function M.disaster(slot,rand)
    if slot<=0 or slot%12~=0 then return nil end
    local kind=rand(1,#cfg.field.events)
    local wave={kind=kind,slot=slot,sites={}}
    local choices={}
    for area=1,#cfg.labels/2 do table.insert(choices,area) end
    for _=1,3 do
        local district=table.remove(choices,rand(1,#choices))
        local blue=cfg.items[3]
        local items={item(blue[rand(1,#blue)],3,false)}
        local grade=if rand(1,100)<=20 then 5 else rand(3,4)
        local pool=cfg.items[grade]
        table.insert(items,item(pool[rand(1,#pool)],grade,false))
        local angle=(2*district-1)*math.pi/8
        local isle=cfg.isles[district-8]
        -- Land supplies on the clear crossing, away from either search bay.
        local x,z=188*math.sin(angle),-188*math.cos(angle)
        if isle then x,z=433*isle.x,433*isle.z end
        table.insert(wave.sites,{district=district, x=x, z=z,
            drop={items=items,core=false,slot=slot,kind=kind,area=cfg.areas[district]}})
    end
    return wave
end

-- Periodic orbital supply pod: every item inside is guaranteed 100% pristine.
function M.supplyDrop(slot,rand)
    local district=rand(1,cfg.innerArea-1)
    local grade=if rand(1,100)<=25 then 5 else rand(3,4)
    local pool=cfg.items[grade]
    local blue=cfg.items[3]
    local items={
        item(pool[rand(1,#pool)],grade,false),
        item(blue[#blue],3,false),
        item(blue[rand(1,#blue)],3,false),
    }
    local angle=(2*district-1)*math.pi/8
    local isle=cfg.isles[district-8]
    local x,z=188*math.sin(angle),-188*math.cos(angle)
    if isle then x,z=433*isle.x,433*isle.z end
    return {district=district,x=x,z=z,
        drop={items=items,core=false,slot=slot,orbital=true,area=cfg.areas[district]}}
end

function M.loss(p,inside)
    M.close(p)
    p.held=nil
    p.streak=0
    p.shield,p.shieldUntil,p.nextUse=nil,nil,nil
    local d={items={},core=p.core}
    local keep={}
    for _,it in ipairs(p.bag) do
        if inside and it.risk then table.insert(d.items,it) else table.insert(keep,it) end
    end
    if #d.items==0 and not d.core then return nil end
    table.sort(d.items,function(a,b) return a.value>b.value end)
    local keepCount=cfg.weapons[p.weapon] and cfg.weapons[p.weapon][7] or 0
    for i=1,math.min(#d.items,keepCount) do table.insert(keep,table.remove(d.items,1)) end
    -- With every risky item protected, keep indices stable for cached tiles.
    if #d.items==0 and not d.core then return nil end
    p.bag=keep
    p.core=false
    p.seq=p.seq+1
    return d
end
function M.pickup(p,d)
    local n,new=0,0
    local keep={}
    for _,it in ipairs(d.items) do
        if put(p.bag,"bag",it,true,p) then
            n+=1
            if record(p,it) then new+=1 end
        else table.insert(keep,it) end
    end
    d.items=keep
    local pin=d.core and not p.core
    if pin then d.core=false p.core=true end
    if not pin and n==0 then return false,"Không có chỗ vừa món đồ." end
    p.seq=p.seq+1
    return true,"Nhặt lại "..n.." món"..(pin and " và pin lõi" or "")..(new>0 and "  •  +"..new.." mục mới" or "")
end
function M.heldId(p)
    if p.held and not table.find(p.bag,p.held) and not table.find(p.safe,p.held) then
        p.held=nil
    end
    return cfg.displayId(p.held)
end
local contractPool={
    {kind="open",title="Mở 3 rương đồ",goal=3,reward=700},
    {kind="grade2",title="Nhặt 2 món Hạng 2+",goal=2,reward=900},
    {kind="supply",title="Mở 1 Kiện hàng rơi",goal=1,reward=1200},
    {kind="use",title="Dùng 1 vật phẩm tiêu hao",goal=1,reward=650},
    {kind="sell",title="Bán đồ kiếm 1.500 xu",goal=1500,reward=1000},
}
-- Only these three templates are selectable. Rewards and goals always come
-- from the same pool as the automatic contracts.
local risks={open="An toàn",grade2="Khám phá",supply="Tranh chấp"}
local options={}
for _,spec in ipairs(contractPool) do
    if risks[spec.kind] then
        table.insert(options,{kind=spec.kind,risk=risks[spec.kind],goal=spec.goal,reward=spec.reward,
            title=if spec.kind=="open" then "Mở 3 rương ngoài" else spec.title})
    end
end
local contractGeneration=0
local function activate(p,spec,selected)
    contractGeneration+=1
    p.contract={kind=spec.kind,title=spec.title,goal=spec.goal,progress=0,reward=spec.reward,
        generation=contractGeneration,selected=selected,risk=spec.risk,choices=options}
    return p.contract
end

function M.chooseContract(p,cmd,seq)
    local c=p.contract
    if type(cmd)~="table" or not c or seq~=p.seq or cmd.generation~=c.generation then
        return false,"Hợp đồng đã thay đổi."
    end
    if c.progress>0 then return false,"Hãy hoàn thành hợp đồng đang làm." end
    for _,option in ipairs(options) do
        if option.kind==cmd.kind then
            if c.selected and c.kind==cmd.kind then return false,"Đã chọn hợp đồng này." end
            activate(p,option,true)
            return true,option.title
        end
    end
    return false,"Lựa chọn không hợp lệ."
end

function M.contractEnsure(p,rand,avoidKind)
    if p.contract then return p.contract end
    local r=rand or math.random
    local choices={}
    for _,spec in ipairs(contractPool) do
        if spec.kind~=avoidKind then table.insert(choices,spec) end
    end
    local pick=choices[r(1,#choices)]
    return activate(p,pick,false)
end
function M.contractProgress(p,kind,amount,rand)
    local c=M.contractEnsure(p,rand)
    if c.kind~=kind then return nil end
    c.progress=math.min(c.goal,(c.progress or 0)+(amount or 1))
    if c.progress<c.goal then return nil end
    local doneTitle,reward=c.title,c.reward
    p.cash=(p.cash or 0)+reward
    p.contract=nil
    M.contractEnsure(p,rand,kind)
    return "Hoàn thành hợp đồng: "..doneTitle.."  •  +"..reward.." xu!",reward
end

function M.view(p,world,t,serverTime)
    local slot,on,reset,coreNext=M.clock(t)
    local b=M.current(p,t)
    -- A new shared array must never be advertised under the old selection
    -- sequence, regardless of which path requested this snapshot.
    if b and p.searchRevision~=(b.revision or 0) then
        p.searchRevision=b.revision or 0
        p.seq+=1
    end
    if p.previousLayout and p.previousLayout.seq~=p.seq then p.previousLayout=nil end
    local shield=if p.shield and p.shield>0 and (p.shieldUntil or 0)>(serverTime or t) then p.shield else 0
    local s={discovered=p.discovered,autoPack=p.autoPack,canUndo=p.previousLayout~=nil,cash=p.cash,packLv=p.packLv,baseLv=p.baseLv,weapon=p.weapon,owned=p.owned,durability=p.durability,shield=shield,streak=p.streak or 0,contract=p.contract,bag=p.bag,safe=p.safe,vault=p.vault,seq=p.seq,core=p.core,cells=p.cells,delivered=p.delivered,
        active=on,reset=reset,coreNext=coreNext,claimed={},chests={}}
    s.tripComplete=p.tripComplete==true or (p.delivered or 0)>0
    for index=1,#cfg.labels do
        local key=string.format("Outer_%02d",index)
        s.chests[key]=M.chestState(world,key,t)
        if p.openedContract and p.openedContract[key]==slot then s.chests[key].opened=true end
    end
    for key,b in pairs(world) do
        if liveBox(b,t) then
            if b.red and #b.items>0 and not b.owner then
                s.redArea=cfg.areas[math.ceil(tonumber(key:sub(-2))/2)]
            end
            if #b.items==0 or (b.owner and b.owner~=p.uid) then s.claimed[key]=true end
        end
    end
    if M.heldId(p) then
        s.heldBag=table.find(p.bag,p.held)
        s.heldSafe=table.find(p.safe,p.held)
    end
    if b then
        local k,glass,lead,remaining=M.progress(p,t)
        s.shapes={}
        s.key=b.key
        s.slot=b.slot
        s.label=b.label
        s.loot={}
        s.total=b.total
        s.found=k
        -- Unidentified items expose only their occupied rectangle and scan order.
        s.shapes={}
        for _,it in ipairs(b.items) do
            if it.order<=k then
                table.insert(s.loot,it)
            else
                table.insert(s.shapes,{x=it.x,y=it.y,w=it.w,h=it.h,order=it.order})
                if it.order==k+1 then
                    s.scan={glass=glass,remaining=glass and remaining or nil,duration=glass and cfg.scan[it.grade] or nil}
                end
            end
        end
    end
    return s
end
return M
