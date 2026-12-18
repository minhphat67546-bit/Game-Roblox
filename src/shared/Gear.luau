local cfg = {
    field=require(script.Parent:WaitForChild("Field")),
    grades={"Thường","Tốt","Hiếm","Sử thi","Huyền thoại","Độc bản"},
    colors={"D2DFE6","63E6A5","58B5FF","CE91FF","FFD064","FF515C"},
    chances={Outer={70,25,5,0,0},Inner={20,40,30,9,1},Core={0,0,0,80,20}},
    items={{{"Dây đồng",200,1,1,1},{"Ốc titan",200,1,1,2},{"Tấm hợp kim",270,2,1,3},{"Vải cách nhiệt",270,1,2,4}},
        {{"Mạch nguồn",800,1,1,5},{"Cảm biến",1080,1,2,6},{"Bộ lọc khí",1640,2,2,7},{"Mô-tơ nhỏ",1080,2,1,7}},
        {{"Pin plasma",4320,1,2,8},{"Máy quét",4320,1,2,9},{"Kính quang học",3200,1,1,6},{"Chip giải mã",3200,1,1,5}},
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
        "...SS.../..S..S../.OO..OO./.OY..YO./.OO..OO./.OB..BO./.BB..BB./........",
        "......GG/.....GYG/....BSB./...BSB../..BSB.../.BSB..../GYG...../GG......",
        "..SSSS../.SWSSWS./.SSOOSS./.SSSSSS./..BBBB../...BB.../..YBBY../...BB...",
        "......CC/.....WCC/....SWC./...BSB../..BSB.../.BSB..../BSB...../B.......",
        ".......W/......WS/.....WS./....WS../..YWS.../..YY..../.RR...../B.......",
        ".RR..RR./RSWSSWSR/RSWBBWSR/.R.BB.R./...BB.../...BB.../...YY.../...BB..."},
    palette={O="D46B31",Y="FFD064",B="374759",W="F2F7F4",S="99B5BC",G="4DB590",C="8CEDE9",R="D34745"},
    lead=0.55,
    scan={0.65,1.15,1.95,3.1,4.6,6.5},
    packFee={2000,8000,24500},
    baseFee={1800,7000,23000},
    weapons={
        {"Kiếm sao",1400,14,30,400,2,1},
        {"Trượng băng",8100,15,35,1200,2,2},
        {"Cung nhật thực",32000,16,40,3000,3,3},
        {"Dao găm",0,17,20,100,1,0},
        {"Côn nhị khúc",650,18,26,180,1,0,{{"Dây đồng",1},{"Tấm hợp kim",1}}},
        {"Gậy chiến",1100,19,32,280,1,1,{{"Tấm hợp kim",2},{"Vải cách nhiệt",1}}},
        {"Chùy titan",2400,20,34,520,2,1,{{"Ốc titan",2},{"Mô-tơ nhỏ",1}}},
        {"Giáo năng lượng",4200,21,32,750,2,1,{{"Mạch nguồn",1},{"Pin plasma",1}}},
        {"Katana",11500,22,36,1400,2,2,{{"Tấm hợp kim",2},{"Chip giải mã",1}}},
        {"Đại rìu lõi",18000,23,38,2000,3,2,{{"Bộ lọc khí",1},{"Bộ ổn áp",1}}},
    },
    repairMaterials={
        ["Dây đồng"]=true,["Ốc titan"]=true,["Tấm hợp kim"]=true,["Vải cách nhiệt"]=true,
        ["Mạch nguồn"]=true,["Cảm biến"]=true,["Bộ lọc khí"]=true,["Mô-tơ nhỏ"]=true,
    }
}

cfg.drops = {}
cfg.collection = require(script.Parent:WaitForChild("Collection"))
cfg.byIcon = {}
cfg.chapters = {}
local chapters = {}
for _,entry in ipairs(cfg.collection) do
    local index=tonumber(entry.chest:sub(-2))
    local district=if entry.chest=="RedDrop" then "Tín hiệu đỏ"
        elseif entry.chest=="Core_01" then cfg.areas[10] else cfg.areas[math.ceil(index/2)]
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

function cfg.craftPlan(weaponId,bag,vault)
    local spec=cfg.weapons[weaponId]
    if not spec then return nil end
    local recipe=spec[8]
    if not recipe then
        return {cash=spec[2],reqs={},missing=0,canCraft=true,picks={}}
    end
    local counts,pools={},{}
    for _,req in ipairs(recipe) do
        counts[req[1]]=0
        pools[req[1]]={}
    end
    for _,pair in ipairs({{"bag",bag},{"vault",vault}}) do
        local src,arr=pair[1],pair[2]
        if type(arr)=="table" then
            for i,it in ipairs(arr) do
                if not it.locked and pools[it.name] then
                    counts[it.name]+=1
                    table.insert(pools[it.name],{src=src,i=i,name=it.name})
                end
            end
        end
    end
    local reqs,picks={},{}
    local missing=0
    for _,req in ipairs(recipe) do
        local name,need=req[1],req[2]
        local have=counts[name] or 0
        table.insert(reqs,{name=name,need=need,have=have})
        if have<need then
            missing+=(need-have)
        else
            for n=1,need do table.insert(picks,pools[name][n]) end
        end
    end
    return {cash=spec[2],reqs=reqs,missing=missing,canCraft=missing==0,picks=picks}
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
    if not it or (it.grade~=5 and it.grade~=6) or it.value<cfg.showcaseMin then return nil end
    return legacy[it.name] or (it.icon>=76 and it.icon<=79 and it.icon or nil)
end
return cfg
