local cfg = {
    field=require(script.Parent:WaitForChild("Field")),
    grades={"Thường","Tốt","Hiếm","Sử thi","Huyền thoại","Độc bản"},
    colors={"D2DFE6","63E6A5","58B5FF","CE91FF","FFD064","FF515C"},
    chances={Outer={70,25,5,0,0},Inner={20,40,30,9,1},Core={0,0,0,80,20}},
    items={{{"Dây đồng",200,1,1,1},{"Ốc titan",200,1,1,2},{"Tấm hợp kim",270,2,1,3},{"Vải cách nhiệt",270,1,2,4}},
        {{"Mạch nguồn",800,1,1,5},{"Cảm biến",1080,1,2,6},{"Bộ lọc khí",1640,2,2,7},{"Mô-tơ nhỏ",1080,2,1,7},{"Ống tăng lực",950,1,1,26}},
        {{"Pin plasma",4320,1,2,8},{"Máy quét",4320,1,2,9},{"Kính quang học",3200,1,1,6},{"Chip giải mã",3200,1,1,5},{"Lõi giáp tạm",1850,1,2,27}},
        {{"Bộ ổn áp",26240,2,2,7},{"Mắt bão",12800,1,1,10},{"Pin phản vật chất",17280,1,2,8},{"Bản đồ vệ tinh",17280,2,1,3}},
        {{"Tinh thể nhật thực",69120,1,2,10},{"Hạt sao băng",51200,1,1,10},{"Di vật Mặt Trời",104960,2,2,10},{"Trái tim cực quang",104960,2,2,10}}},
    spec={{"Túi cứu thương",1640,2,2,11},{"Bộ tời cáp",1640,2,2,1},{"Hộp hạt giống",1080,2,1,12},{"Ắc quy công nghiệp",2200,3,2,8},{"Can nhiên liệu",2200,2,3,13},{"Vali chống sốc",2200,3,2,3},{"Máy bộ đàm",1360,1,3,9},{"Quạt tản nhiệt",1640,2,2,7},{"Bộ điều áp",6560,2,2,6},{"Ổn định lõi",26240,2,2,8}},
    areas={"Bệnh viện","Cảng hàng","Nhà kính","Nhà máy điện","Trạm xăng","Chung cư","Trạm sóng","Bãi phế liệu","Phòng máy","Lõi năng lượng"},
    labels={"Tủ cấp cứu","Tủ xét nghiệm","Kiện hàng","Hòm vận tải","Tủ hạt giống","Tủ tưới tiêu","Tủ biến áp","Tủ dự phòng","Tủ nhiên liệu","Hòm sửa xe","Tủ đồ cá nhân","Két gia đình","Tủ thu phát","Tủ ăng-ten","Thùng linh kiện","Hòm tái chế"},
    pix={"..OOOO../.OYYYOOB/OY.O.OOB/OY.O.OOB/OY.O.OOB/.OYYYOB./..OOOB../.....OOO",
        "..SSSS../.SWWWWB./.SWWWWB./..BBBB../...SSB../..WWWBB./...SSB../..WWWBB.",
        "......../.SSSSSS./SWWWWWSB/SWSSSWSB/SWSSSWSB/SSSSSSSB/.BBBBBB./........",
        "..SSSS../.SWWWWB./.SWWWSB./.SBBBSB./.SWWWSB./.SWWWSB./.SSSSSB./..BBBB..",".Y.Y.Y../GGGGGGG./GWGGYYGY/GGBBBGG./YGBSBBGY/GGBBBGG./GGGGGGG./.Y.Y.Y..",
        "..SSSS../.SWWWSS./SWCCCBSB/SCCWWCBB/SCWWCCBB/SSCCCBBS/.SBBBBS./..SSSS..","SSSSSSSS/SBBWWBBS/SWBSBBBS/SBSWWBWS/SWBWWBBS/SBBBSBWS/SBBWWBBS/SSSSSSSS",
        "..SSSS../.SBBBBB./.SCCCGG./.SGGGGB./.SCCGGB./.SGGGGB./.SSSSSB./..BBBB..",
        "....SS../....SS../.SSSSSB./.SCWWCB./.SCCCCB./.SBBBBB./.SYOYYB./.SSSSSB.",
        "...WW.../..WCCG../.WCCCGG./WCCCCGGG/.CCCGGG./..CCGG../...CG.../........",
        "..SSSS../.S....S./RRRRRRRR/RRRWWRRB/RWWWWWWB/RRRWWRRB/RRRRRRRB/BBBBBBBB",
        "..G..GG./..GGGG../...GG.../YYYYYYYB/YOWWWOOB/YOWGWOOB/YOWWWOOB/OOOOOOOB",
        "..YYY.RR/.Y..YYSS/.YYYYYYB/.YOYYOYB/.YYOOYYB/.YOOYOYB/.YOYYOYB/.OOOOOOB",
        "......WW/.....WCB/....WCB./...WCB../G.WCB.../.GCB..../.OG...../Y..G....",
        "...CC.../..CWGC../..GWCG../...GC.../..YBBY../...CS.../...CS.../...C....",
        "...YY.../..YWWY../.YY..YY./.O.CC.O./..YCCY../...OO.../..Y..Y../.Y....Y.",
        "......WW/.....WSB/....WCSB/...WCSB./.Y.CSB../..YYB.../.BYY.Y../BB......",
        [26]="..SSSS../..SCCS../..SGGS../..SGGS../..SWGS../..SGGS../..SCCS../..BBBB..",
        [27]="..CCCC../.CWYYWC./.CWWWWC./.CWCWWC./.CWWWWC./..CYYC../...CC.../........"},
    palette={O="D46B31",Y="FFD064",B="374759",W="F2F7F4",S="99B5BC",G="4DB590",C="8CEDE9",R="D34745"},
    lead=0.55,
    scan={0.65,1.15,1.95,3.1,4.6,6.5},
    outerRate=.27,remoteRate=.55,
    packFee={6500,20000,55000},
    baseFee={1800,7000,23000},
    weapons={
        {"Kiếm sao",4500,14,30,400,2,1},
        {"Trượng băng",18000,15,35,1200,2,2},
        {"Cung nhật thực",60000,16,40,3000,3,3},
        {"Dao găm",0,17,20,100,1,0},
    },
    repairMaterials={
        ["Dây đồng"]=true,["Ốc titan"]=true,["Tấm hợp kim"]=true,["Vải cách nhiệt"]=true,
        ["Mạch nguồn"]=true,["Cảm biến"]=true,["Bộ lọc khí"]=true,["Mô-tơ nhỏ"]=true,
    },
    consumableSlots={"Túi cứu thương","Ống tăng lực","Lõi giáp tạm"},
    consumables={
        ["Túi cứu thương"]={slot=1,kind="heal",amount=40,cooldown=2,icon=11,name="Túi cứu thương",short="Hồi HP",desc="Hồi +40 HP"},
        ["Ống tăng lực"]={slot=2,kind="stamina",amount=100,duration=6,cooldown=2,icon=26,name="Ống tăng lực",short="Thể lực",desc="Đầy Stamina & bền 6s"},
        ["Lõi giáp tạm"]={slot=3,kind="shield",amount=30,duration=20,cooldown=2,icon=27,name="Lõi giáp tạm",short="Giáp +30",desc="+30 Giáp trong 20s"},
    }
}

-- Chests 17–32 are paired by workshop. Keep ordinary salvage separate from
-- LC48–79 so existing discovery counts and collector tiers do not change.
cfg.isles={
    {"Đài thiên văn","Tủ quang học","Hộp thị kính","Thấu kính sao",1640,2,2,"B4A6FF",
        "..SSSS../.SWCCCS./SWCCCBCS/SCCBBCBS/SCCBCCBS/SBCCCCBS/.SBBBBS./..SSSS.."},
    {"Xưởng tinh thể","Xe quặng","Hòm thợ mỏ","Thạch anh lam",1080,1,2,"55E7FF",
        "....C.../...CWC../.C.CWC.C/CWCCWCCC/CCCCCSCS/.CSCSCS./..SSSS../...BB..."},
    {"Xưởng tàu","Hộp động cơ","Tủ kỹ thuật","Cụm đẩy ion",2200,3,2,"FFAD61",
        "..SSSS../.SOOOOS./.SYYOOS./SSSSSSSS/BSBBBBSS/.SCCCS../.CWCWC../..C.C..."},
    {"Vườn san hô","Bể ươm","Hộp mẫu vật","Mẫu san hô",1080,2,1,"FF95BF",
        "...R..R./.R.R.RR./.ROR.R../..RRRR.R/R..RR.RR/RRRROR../...RR.../..SSSS.."},
    {"Đài dẫn tàu","Tủ hoa tiêu","Két tín hiệu","Đèn dẫn đường",1360,1,3,"FFDC62",
        "...RR.../..RRRR../.SSSSSS./..SYYB../..SYWB../.SSSSSS./..WRRW../..RRRR.."},
    {"Trạm băng","Thùng lạnh","Kho bảo ôn","Bình siêu lạnh",1640,2,2,"83DEFF",
        "..SSSS../.BBBBBB./.SCCCCB./.SCWCWB./.SCCCCB./.SWCWCB./.BBBBBB./..SSSS.."},
    {"Trạm khí","Hộp tua-bin","Tủ truyền động","Cánh quạt gió",1080,2,1,"80F7B3",
        "....WW../....WG../....GG../.WWSS.../WWGGSS../.....GW./.....GGW/......W."},
    {"Lò nhiệt","Hộp cách nhiệt","Thùng địa chất","Đá dung nham",1640,2,2,"FF835C",
        "...SS.../..SRYS../.BBROBSS/SORYBBOB/BBROYRRB/.BBOYBB./..BRBB../...BB..."},
}
for i,isle in ipairs(cfg.isles) do
    local area=8+i
    local icon=17+i
    local theta=(4*math.floor((i-1)/2)+(i-1)%2+.5)*math.pi/8
    table.insert(cfg.areas,area,isle[1])
    table.insert(cfg.spec,area,{isle[4],isle[5],isle[6],isle[7],icon})
    table.insert(cfg.labels,isle[2])
    table.insert(cfg.labels,isle[3])
    cfg.pix[icon]=isle[9]
    isle.accent=isle[8]
    isle.area=area
    isle.x,isle.z=math.sin(theta),-math.cos(theta)
    isle.first=string.format("Outer_%02d",2*area-1)
    isle.second=string.format("Outer_%02d",2*area)
end
-- General item rolls, in basis points (10,000 = 100%). Special district,
-- collection and exclusive red slots are resolved separately.
cfg.tierWeights = {
    small    = {7800, 1900, 298,   1,    1},
    standard = {7100, 2420, 470,   7,    3},
    premium  = {6200, 3010, 750,  30,   10},
    inner    = {2000, 4000, 3000,900,  100},
    core     = {   0,    0,    0,8000,2000},
}
function cfg.chestTier(key)
    if type(key)~="string" then return nil end
    local kind,digits=key:match("^(%a+)_(%d%d)$")
    local index=tonumber(digits)
    if not index or index<1 then return nil end
    if kind=="Core" and index==1 then return "core" end
    if kind=="Inner" and index<=4 then return "inner" end
    if kind=="Outer" and index<=#cfg.labels then
        local mod=index%4
        return if mod==1 then "small" elseif mod==0 then "premium" else "standard"
    end
    return nil
end

-- Workshop chests can face any aisle. Only interact from inside and in front.
function cfg.atWorkshop(index,pos,relative)
    local shop=cfg.isles[math.ceil(index/2)-8]
    if not shop then return false end
    local along=pos.X*shop.x+pos.Z*shop.z
    local across=pos.Z*shop.x-pos.X*shop.z
    return along>449 and along<484.8 and math.abs(across)<30.7
        and relative.Z>=-.05 and relative.Z<9.7 and math.abs(relative.X)<6.5
end
cfg.innerArea=#cfg.areas-1
cfg.coreArea=#cfg.areas

cfg.drops = {}
cfg.collection = require(script.Parent:WaitForChild("Collection"))
cfg.byIcon = {}
cfg.chapters = {}
local chapters = {}
for _,entry in ipairs(cfg.collection) do
    local index=tonumber(entry.chest:sub(-2))
    local district=if entry.chest=="RedDrop" then "Tín hiệu đỏ"
        elseif entry.chest=="Core_01" then cfg.areas[cfg.coreArea] else cfg.areas[math.ceil(index/2)]
    entry.source=if entry.chest=="RedDrop" then "Rương đỏ • Mỗi 30 phút"
        elseif entry.chest=="Core_01" then "Rương lõi số 1" else cfg.labels[index]
    local chapter=chapters[district]
    if not chapter then
        chapter={title=district,items={}}
        table.insert(cfg.chapters,chapter)
        chapters[district]=chapter
    end
    table.insert(chapter.items,entry)
    cfg.byIcon[entry.row[5]]=entry
    cfg.pix[entry.row[5]] = entry.pix
    if entry.chest=="RedDrop" then
        cfg.red=entry.row
    else
        local pool = cfg.drops[entry.chest] or {}
        table.insert(pool,entry)
        cfg.drops[entry.chest] = pool
    end
end

-- Only this tier is visible at a dock. Ignore codes outside the catalog.
cfg.collectorMilestones={1,8,16,32}
function cfg.collectorLevel(known)
    local count=0
    for _,entry in ipairs(cfg.collection) do
        if known and known[entry.code]==true then count+=1 end
    end
    for i=#cfg.collectorMilestones,1,-1 do
        if count>=cfg.collectorMilestones[i] then return i end
    end
    return 0
end

-- Preview and settlement use the same exclusive upper bound. Never sell
-- the highest tier, locked items or items with unrecognized grades in bulk.
function cfg.salePlan(items,below)
    if type(below)~="number" or below%1~=0 or below<2 or below>6 then return nil end
    local plan={sell={},keep={},total=0,gold=0}
    for _,it in ipairs(items) do
        local g=it.grade
        if not it.locked and type(g)=="number" and g%1==0 and g>=1 and g<below then
            table.insert(plan.sell,it)
            plan.total+=it.value
            if g==5 then plan.gold+=1 end
        else
            table.insert(plan.keep,it)
        end
    end
    return plan
end

cfg.starterWeapon = 4

function cfg.consumableInfo(it)
    return it and cfg.consumables[it.name] or nil
end

local conditionTiers={
    {15,100,"Nguyên vẹn","68F6DF"},
    {28,95,"Còn tốt","9EF3B8"},
    {42,90,"Còn tốt","9EF3B8"},
    {54,85,"Còn tốt","9EF3B8"},
    {67,80,"Hao mòn","FFDA66"},
    {77,75,"Hao mòn","FFDA66"},
    {86,70,"Hao mòn","FFDA66"},
    {93,60,"Hư hại","FF889A"},
    {100,50,"Hư hại","FF889A"},
}

function cfg.rollCondition(rand)
    local r=if rand then rand(1,100) else math.random(1,100)
    for _,tier in ipairs(conditionTiers) do
        if r<=tier[1] then return tier[2] end
    end
    return 100
end

function cfg.conditionInfo(cond)
    local pct=if type(cond)=="number" then math.clamp(math.round(cond),1,100) else 100
    for _,tier in ipairs(conditionTiers) do
        if pct>=tier[2] then return {pct=pct,label=tier[3],color=tier[4]} end
    end
    return {pct=pct,label="Hư hại",color="FF889A"}
end

function cfg.valuedPrice(baseValue,cond)
    local pct=if type(cond)=="number" then math.clamp(math.round(cond),1,100) else 100
    return math.max(1,math.round(baseValue*pct/100))
end

function cfg.repairPlan(weaponId,dur,bag,vault)
    local spec=cfg.weapons[weaponId]
    if not spec then return nil end
    local maxDur,baseCash,maxMats=spec[4],spec[5],spec[6]
    local cur=if type(dur)=="number" then math.clamp(math.floor(dur),0,maxDur) else maxDur
    local missing=maxDur-cur
    local picks={}
    for _,pair in ipairs({{"bag",bag},{"vault",vault}}) do
        local src,arr=pair[1],pair[2]
        if type(arr)=="table" then
            for i,it in ipairs(arr) do
                if not it.locked and cfg.repairMaterials[it.name] then
                    table.insert(picks,{src=src,i=i,name=it.name})
                end
            end
        end
    end
    if missing<=0 then
        return {needed=false,cur=cur,max=maxDur,missing=0,cash=0,mats=0,have=#picks,picks=picks}
    end
    local cash=math.max(20,math.ceil(baseCash*missing/maxDur))
    local mats=math.max(1,math.ceil(maxMats*missing/maxDur))
    return {needed=true,cur=cur,max=maxDur,missing=missing,cash=cash,mats=mats,have=#picks,picks=picks}
end

cfg.showcaseMin = 50000
local legacy = {["Tinh thể nhật thực"]=1, ["Hạt sao băng"]=2, ["Di vật Mặt Trời"]=3, ["Trái tim cực quang"]=4}
function cfg.displayId(it)
    if not it or (it.grade~=5 and it.grade~=6) then return nil end
    -- Older saves predate condition and stored the full price in value.
    local base=it.baseValue or it.value
    if type(base)~="number" or not (base>=cfg.showcaseMin) then return nil end
    local id=it.icon
    return legacy[it.name] or (cfg.byIcon[id] and id>=76 and id<=79 and id or nil)
end
return cfg
