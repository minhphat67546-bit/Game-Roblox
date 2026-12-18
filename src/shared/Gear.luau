local cfg = {
    field=require(script.Parent:WaitForChild("Field")),
    grades={"Thường","Tốt","Hiếm","Sử thi","Huyền thoại","Độc bản"},
    colors={"D2DFE6","63E6A5","58B5FF","CE91FF","FFD064","FF515C"},
    chances={Outer={70,25,5,0,0},Inner={20,40,30,9,1},Core={0,0,0,80,20}},
    items={{{"Dây đồng",100,1,1,1},{"Ốc titan",100,1,1,2},{"Tấm hợp kim",135,2,1,3},{"Vải cách nhiệt",135,1,2,4}},
        {{"Mạch nguồn",400,1,1,5},{"Cảm biến",540,1,2,6},{"Bộ lọc khí",820,2,2,7},{"Mô-tơ nhỏ",540,2,1,7}},
        {{"Pin plasma",2160,1,2,8},{"Máy quét",2160,1,2,9},{"Kính quang học",1600,1,1,6},{"Chip giải mã",1600,1,1,5}},
        {{"Bộ ổn áp",13120,2,2,7},{"Mắt bão",6400,1,1,10},{"Pin phản vật chất",8640,1,2,8},{"Bản đồ vệ tinh",8640,2,1,3}},
        {{"Tinh thể nhật thực",34560,1,2,10},{"Hạt sao băng",25600,1,1,10},{"Di vật Mặt Trời",52480,2,2,10},{"Trái tim cực quang",52480,2,2,10}}},
    spec={{"Túi cứu thương",820,2,2,11},{"Bộ tời cáp",820,2,2,1},{"Hộp hạt giống",540,2,1,12},{"Ắc quy công nghiệp",1100,3,2,8},{"Can nhiên liệu",1100,2,3,13},{"Vali chống sốc",1100,3,2,3},{"Máy bộ đàm",680,1,3,9},{"Quạt tản nhiệt",820,2,2,7},{"Bộ điều áp",3280,2,2,6},{"Ổn định lõi",13120,2,2,8}},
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
        "...YY.../..YWWY../.YY..YY./.O.CC.O./..YCCY../...OO.../..Y..Y../.Y....Y."},
    palette={O="D46B31",Y="FFD064",B="374759",W="F2F7F4",S="99B5BC",G="4DB590",C="8CEDE9",R="D34745"},
    lead=0.55,
    scan={0.65,1.15,1.95,3.1,4.6,6.5},
    packFee={6500,20000,55000},
    baseFee={1800,7000,23000},
    weapons={{"Kiếm sao",4500,14},{"Trượng băng",18000,15},{"Cung nhật thực",60000,16}}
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

-- District IDs follow the map clockwise. Resolve rewards from the same rows
-- used by the shop, never from a client-supplied item or amount.
cfg.jobs={}
local function job(id,title,chest,bonus,icon)
    local row=if icon then cfg.byIcon[icon].row else cfg.spec[id]
    cfg.jobs[id]={id=id,name=title,area=cfg.areas[id],chest=string.format("Outer_%02d",chest),
        source=cfg.labels[chest],item=row[1],icon=row[5],reward=row[2]+bonus,bonus=bonus}
end
job(1,"Cứu thương",1,150,49)
job(2,"Kéo hàng lên bờ",3,200)
job(3,"Ươm vườn mới",5,180)
job(4,"Khôi phục điện",7,250,68)
job(5,"Tiếp nhiên liệu",9,180,55)
job(6,"Chuyển đồ cứu hộ",11,280)
job(7,"Nối lại tín hiệu",14,440,66)
job(8,"Làm mát máy",15,220)

-- Stored robot preferences are small IDs. Coin prices never enter a recipe.
cfg.botNames={"Lumi","Mây","Bắp","Sao","Mít","Bơ"}
cfg.paint={
    {"Ngọc","72F5D0",1},{"Đào","FF947C",1},{"Lam","66B7FF",1},
    {"Tím","BD96FF",3},{"Mặt trời","FFD558",8},{"Cực quang","FF89D0",0},
}
cfg.recipes={
    bandage={item="Băng cuộn",icon=49,effect="Hồi tối đa 25 HP"},
    power={item="Cầu dao",icon=68,effect="Cấp điện cho trạm robot"},
    radar={item="Pin plasma",icon=8,effect="Cấp 2 • Dò rương ngoài"},
    arm={item="Cảm biến",icon=6,effect="Cấp 3 • Hỗ trợ nhặt đồ"},
}
function cfg.collectorLevel(known)
    local n=0
    for _,entry in ipairs(cfg.collection) do
        if known[entry.code]==true then n+=1 end
    end
    return if n>=32 then 4 elseif n>=16 then 3 elseif n>=8 then 2 elseif n>=1 then 1 else 0
end
function cfg.canPaint(bot,id)
    local paint=cfg.paint[id]
    if not paint then return false end
    if paint[3]==0 then return bot.collector==true end
    return bot.rescues>=paint[3]
end
-- Select a single unlocked item. Prefer the bag, then the safe, then the
-- counter. A marked item is only used after the preview names its purpose.
function cfg.ingredient(s,recipe)
    local def=cfg.recipes[recipe]
    if not def then return end
    local marked
    for _,src in {"bag","safe","vault"} do
        if src=="vault" and not s.home then break end
        for i,it in ipairs(s[src]) do
            if it.icon==def.icon and it.name==def.item and not it.locked then
                if not it.jobId then return src,i end
                marked=marked or {src,i}
            end
        end
    end
    if marked then return marked[1],marked[2] end
    return nil,nil
end

function cfg.pilot(delivered)
    if delivered>=15 then return "Hoa tiêu",nil end
    if delivered>=5 then return "Người giữ lõi",15 end
    if delivered>=1 then return "Người vận chuyển",5 end
    return "Tân binh",1
end

-- New drops carry their sale price. Existing inventory keeps its saved value.
-- Keep the same set of gold and red items eligible for inspection.
cfg.showcaseMin = 25000
local legacy = {["Tinh thể nhật thực"]=1, ["Hạt sao băng"]=2, ["Di vật Mặt Trời"]=3, ["Trái tim cực quang"]=4}
function cfg.displayId(it)
    if not it or (it.grade~=5 and it.grade~=6) or it.value<cfg.showcaseMin then return nil end
    return legacy[it.name] or (it.icon>=76 and it.icon<=79 and it.icon or nil)
end
return cfg
