-- Server-authoritative simulated gameplay for Final Evacuation Raid 07.
-- In-memory simulated profiles only (NO live DataStore writes).
-- Reuses FinalEvacuationSettlement and Gear catalog when available.
local RS = game:GetService("ReplicatedStorage")
local Contract = require(RS:WaitForChild("FinalEvacuationContract"))
local Settlement = require(script.Parent:WaitForChild("FinalEvacuationSettlement"))

local gearMod = RS:FindFirstChild("Gear")
local Gear = if gearMod then require(gearMod) else nil

local Gameplay = {}
Gameplay.__index = Gameplay

local COLS = 6
local MAX_PACK_LEVEL = 4
local MAX_STORAGE_ITEMS = 48
local CHEST_COLS = 6
local CHEST_ROWS = 4
local CHEST_RANGE = 12
local MAX_REQUEST_CACHE = 64

local FALLBACK_ITEMS = {
    {name="Dây đồng", value=200, w=1, h=1, icon=1, grade=1},
    {name="Ốc titan", value=200, w=1, h=1, icon=2, grade=1},
    {name="Tấm hợp kim", value=270, w=2, h=1, icon=3, grade=1},
    {name="Mạch nguồn", value=800, w=1, h=1, icon=5, grade=2},
    {name="Cảm biến", value=1080, w=1, h=2, icon=6, grade=2},
    {name="Bộ lọc khí", value=1640, w=2, h=2, icon=7, grade=2},
    {name="Pin plasma", value=4320, w=1, h=2, icon=8, grade=3},
    {name="Chip giải mã", value=3200, w=1, h=1, icon=5, grade=3},
    {name="Mắt bão", value=12800, w=1, h=1, icon=10, grade=4},
    {name="Bản đồ vệ tinh", value=17280, w=2, h=1, icon=3, grade=4},
}
local FALLBACK_SCAN = {0.5, 0.8, 1.2, 1.8, 2.5, 3.2}
local FALLBACK_PACK_FEE = {6500, 20000, 55000}

-- Simulated per-process profile store (in-memory only, never persisted to DataStore).
local PROFILES = {}

function Gameplay.resetProfiles()
    table.clear(PROFILES)
end

local function cloneItem(it)
    return {
        id = it.id,
        instanceId = it.instanceId,
        ownerId = it.ownerId,
        name = it.name,
        grade = it.grade,
        w = it.w,
        h = it.h,
        x = it.x,
        y = it.y,
        value = it.value,
        icon = it.icon,
        use = it.use,
        rotated = it.rotated == true,
        locked = it.locked == true,
        revealed = it.revealed == true,
        progress = it.progress,
        quantity = it.quantity or 1,
    }
end

local function getProfile(userId)
    local p = PROFILES[userId]
    if not p then
        p = {
            userId = userId,
            balance = 0,
            packLevel = 1,
            storage = {},
            bag = {},
            discovered = {},
            lastReceipt = nil,
            extractedCount = 0,
            requestOrder = {},
            requestCache = {},
        }
        PROFILES[userId] = p
    end
    return p
end

function Gameplay.getProfile(userId)
    return getProfile(userId)
end

local function bagRows(packLevel)
    return 4 + math.clamp(packLevel or 1, 1, MAX_PACK_LEVEL)
end

local function overlaps(items, x, y, w, h, ignoreId)
    for _, it in ipairs(items) do
        if it.id ~= ignoreId then
            if x < it.x + it.w and x + w > it.x and y < it.y + it.h and y + h > it.y then
                return true
            end
        end
    end
    return false
end

local function findPlacement(items, cols, rows, w, h, ignoreId)
    local orientations = if w == h then {{w, h, false}} else {{w, h, false}, {h, w, true}}
    for _, o in ipairs(orientations) do
        local ow, oh, rot = o[1], o[2], o[3]
        for y = 1, rows - oh + 1 do
            for x = 1, cols - ow + 1 do
                if not overlaps(items, x, y, ow, oh, ignoreId) then
                    return x, y, ow, oh, rot
                end
            end
        end
    end
    return nil
end

local function repackGrid(items, cols, rows)
    local ordered = table.clone(items)
    table.sort(ordered, function(a, b)
        local aa, ba = a.w * a.h, b.w * b.h
        if aa ~= ba then return aa > ba end
        if (a.value or 0) ~= (b.value or 0) then return (a.value or 0) > (b.value or 0) end
        return tostring(a.id) < tostring(b.id)
    end)
    local placed = {}
    for _, it in ipairs(ordered) do
        local x, y, ow, oh, rot = findPlacement(placed, cols, rows, it.w, it.h, nil)
        if not x then return false end
        local copy = cloneItem(it)
        copy.x, copy.y, copy.w, copy.h = x, y, ow, oh
        if rot then copy.rotated = not copy.rotated end
        table.insert(placed, copy)
    end
    table.clear(items)
    for _, it in ipairs(placed) do
        table.insert(items, it)
    end
    return true
end

local function hashSeed(str)
    local h = 2166136261
    for i = 1, #str do
        h = bit32.bxor(h, string.byte(str, i))
        h = (h * 16777619) % 4294967296
    end
    return h
end

local function nextRand(state)
    state.v = (state.v * 1664525 + 1013904223) % 4294967296
    return state.v
end

local function catalogPool(chestId)
    local highTier = chestId == "Loot_Vault_01" or chestId == "Loot_Hospital_01" or chestId == "Loot_Depot_01"
    if Gear and type(Gear.items) == "table" then
        local pool = {}
        local minG = if highTier then 2 else 1
        local maxG = if chestId == "Loot_Vault_01" then 5 else 4
        for g = minG, math.min(maxG, #Gear.items) do
            for _, row in ipairs(Gear.items[g]) do
                table.insert(pool, {
                    name = row[1],
                    value = row[2],
                    w = row[3],
                    h = row[4],
                    icon = row[5],
                    grade = g,
                })
            end
        end
        if #pool > 0 then return pool end
    end
    return FALLBACK_ITEMS
end

local function scanDuration(grade)
    if Gear and type(Gear.scan) == "table" and type(Gear.scan[grade]) == "number" then
        return math.clamp(Gear.scan[grade] * 0.45, 0.3, 2.2)
    end
    return FALLBACK_SCAN[grade] or 0.8
end

local function packFees()
    if Gear and type(Gear.packFee) == "table" then return Gear.packFee end
    return FALLBACK_PACK_FEE
end

local function buildChest(raidId, chestId, markerPart)
    local rng = {v = hashSeed(raidId .. ":" .. chestId)}
    local pool = catalogPool(chestId)
    local count = if chestId == "Loot_Vault_01" then 5 else (3 + (nextRand(rng) % 2))
    local items = {}
    for idx = 1, count do
        local pick = pool[(nextRand(rng) % #pool) + 1]
        local x, y, ow, oh, rot = findPlacement(items, CHEST_COLS, CHEST_ROWS, pick.w, pick.h, nil)
        if x then
            local iid = raidId .. ":" .. chestId .. ":" .. idx
            table.insert(items, {
                id = iid,
                instanceId = iid,
                ownerId = nil,
                name = pick.name,
                grade = pick.grade,
                w = ow,
                h = oh,
                x = x,
                y = y,
                value = pick.value,
                icon = pick.icon,
                use = "Thu hồi / bán ở Chợ",
                rotated = rot,
                locked = false,
                revealed = false,
                progress = 0,
                scanTime = scanDuration(pick.grade),
                quantity = 1,
            })
        end
    end
    return {
        id = chestId,
        marker = markerPart,
        cols = CHEST_COLS,
        rows = CHEST_ROWS,
        items = items,
        lockedBy = nil,
        scanIndex = 1,
        scanStartedAt = nil,
    }
end

local function makeAck(requestId, op, ok, errorCode, message, station)
    return {
        requestId = requestId,
        op = op,
        ok = ok == true,
        errorCode = errorCode,
        message = message,
        station = station,
    }
end

local function cacheAck(profile, requestId, ack)
    if type(requestId) ~= "string" or requestId == "" or #requestId > 96 then return end
    if not profile.requestCache[requestId] then
        table.insert(profile.requestOrder, requestId)
        if #profile.requestOrder > MAX_REQUEST_CACHE then
            local old = table.remove(profile.requestOrder, 1)
            profile.requestCache[old] = nil
        end
    end
    profile.requestCache[requestId] = ack
end

function Gameplay.new(place, raid, registry)
    local self = setmetatable({
        place = place,
        raid = raid,
        registry = registry,
        chests = {},
        openByUser = {},
        lastAck = {},
        settlement = Settlement.new(),
        settled = {},
        dirty = false,
    }, Gameplay)
    if place == "Raid" and registry and registry.byId then
        for id, entry in pairs(registry.byId) do
            if entry.kind == "LootSpawn" then
                self.chests[id] = buildChest(raid.raidId, id, entry.instance)
            end
        end
    end
    return self
end

function Gameplay:_characterRoot(player)
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return nil, "not_alive" end
    return root, nil
end

function Gameplay:_inChestRange(player, chest)
    local root, err = self:_characterRoot(player)
    if not root then return false, err end
    if chest.marker and chest.marker.CFrame then
        local dist = (root.Position - chest.marker.CFrame.Position).Magnitude
        if dist > CHEST_RANGE then return false, "out_of_range" end
    end
    return true, nil
end

function Gameplay:_releaseChest(userId)
    local cid = self.openByUser[userId]
    if not cid then return false end
    self.openByUser[userId] = nil
    local chest = self.chests[cid]
    if chest and chest.lockedBy == userId then
        chest.lockedBy = nil
        chest.scanStartedAt = nil
    end
    return true
end

function Gameplay:onDepart(userId)
    self:_releaseChest(userId)
    self.lastAck[userId] = nil
end

function Gameplay:_advanceScan(chest, now)
    local changed = false
    while chest.scanIndex <= #chest.items do
        local it = chest.items[chest.scanIndex]
        if it.revealed then
            chest.scanIndex += 1
            chest.scanStartedAt = now
        else
            if not chest.scanStartedAt then
                chest.scanStartedAt = now
            end
            local dur = it.scanTime or 0.8
            local prog = math.clamp((now - chest.scanStartedAt) / dur, 0, 1)
            local stepProg = math.floor(prog * 4) / 4
            if prog >= 1 then
                it.progress = 1
                it.revealed = true
                chest.scanIndex += 1
                chest.scanStartedAt = chest.scanStartedAt + dur
                changed = true
            else
                if stepProg ~= (it.progress or 0) then
                    it.progress = stepProg
                    changed = true
                end
                break
            end
        end
    end
    return changed
end

function Gameplay:step(now, roster)
    if self.place ~= "Raid" or self.raid.phase ~= "raid" then return false end
    local changed = false
    for userId, cid in pairs(self.openByUser) do
        local chest = self.chests[cid]
        local ownerPlayer
        if roster then
            for p, uid in pairs(roster) do
                if uid == userId then ownerPlayer = p break end
            end
        end
        if not chest or chest.lockedBy ~= userId then
            self.openByUser[userId] = nil
            changed = true
        elseif ownerPlayer then
            local ok = self:_inChestRange(ownerPlayer, chest)
            if not ok then
                self:_releaseChest(userId)
                changed = true
            elseif self:_advanceScan(chest, now) then
                changed = true
            end
        else
            if self:_advanceScan(chest, now) then
                changed = true
            end
        end
    end
    return changed
end

function Gameplay:_recordAck(userId, profile, requestId, op, ok, errorCode, message, station)
    local ack = makeAck(requestId, op, ok, errorCode, message, station)
    self.lastAck[userId] = ack
    cacheAck(profile, requestId, ack)
    return ok, ack
end

function Gameplay:_ensureReceipt(userId)
    local receipt = self.raid:getReceipt(userId)
    if not receipt then
        receipt = {
            raidId = self.raid.raidId,
            userId = userId,
            status = "pending_resolution",
            receiptId = self.raid.raidId .. ":" .. userId,
        }
        self.raid.resultReceipts[userId] = receipt
        local member = self.raid.players[userId]
        if member then member.result = receipt end
    end
    return receipt
end

-- Settle once per (raidId, userId). Coverage is explicitly empty while insurance
-- policy remains policy_pending. No live DataStore writes.
function Gameplay:settle(userId, outcome, txOverride)
    if self.place ~= "Raid" then return nil, "wrong_place" end
    if outcome ~= "success" and outcome ~= "failure" then return nil, "decision_pending" end
    local existing = self.settled[userId]
    local tx = txOverride or (self.raid.raidId .. ":" .. userId .. ":" .. outcome)
    if existing then
        if existing.transactionId == tx and existing.outcome == outcome then
            return existing, nil
        end
        return nil, "receipt_conflict"
    end

    self:_releaseChest(userId)
    local profile = getProfile(userId)
    local receipt = self:_ensureReceipt(userId)

    local storageIn = {}
    for _, it in ipairs(profile.storage) do
        local c = cloneItem(it)
        c.ownerId = userId
        table.insert(storageIn, c)
    end
    local carriedIn = {}
    for _, it in ipairs(profile.bag) do
        local c = cloneItem(it)
        c.ownerId = userId
        table.insert(carriedIn, c)
    end

    if not self.settlement:pending(receipt) then
        local staged, stageErr = self.settlement:stage(receipt, storageIn, carriedIn, {})
        if not staged then return nil, stageErr end
    end

    local resolved, resErr = self.settlement:resolve(receipt, tx, outcome, MAX_STORAGE_ITEMS)
    if not resolved then return nil, resErr end

    -- Commit in-memory simulated storage & clear raid bag.
    local keptList = {}
    local lostList = {}
    local estimated = 0
    if outcome == "success" then
        for _, it in ipairs(carriedIn) do
            table.insert(keptList, cloneItem(it))
            estimated += (it.value or 0)
        end
        profile.extractedCount += 1
    else
        for _, it in ipairs(resolved.lost) do
            table.insert(lostList, cloneItem(it))
        end
    end

    profile.storage = {}
    for _, it in ipairs(resolved.storage) do
        table.insert(profile.storage, cloneItem(it))
    end
    profile.bag = {}

    local uiReceipt = {
        id = resolved.receiptId,
        receiptId = resolved.receiptId,
        raidId = resolved.raidId,
        revision = self.raid.revision + 1,
        transactionId = resolved.transactionId,
        outcome = resolved.outcome,
        kept = keptList,
        lost = lostList,
        insured = {},
        estimated = estimated,
        credited = 0,
        balance = profile.balance,
    }
    profile.lastReceipt = uiReceipt
    self.settled[userId] = uiReceipt
    return uiReceipt, nil
end

function Gameplay:handle(player, msg, now, stationCheck)
    local userId = player.UserId
    local profile = getProfile(userId)
    local op = msg.op
    local reqId = if type(msg.requestId) == "string" and #msg.requestId <= 96 then msg.requestId else nil
    local station = if type(msg.station) == "string" then msg.station else nil

    if reqId and profile.requestCache[reqId] then
        local cached = profile.requestCache[reqId]
        self.lastAck[userId] = cached
        return cached.ok, cached
    end

    -- Raid-only loot & backpack operations
    if op == "openChest" or op == "closeChest" or op == "take" or op == "takeAll"
        or op == "move" or op == "sort" or op == "lock" then
        if self.place ~= "Raid" or self.raid.phase ~= "raid" then
            return self:_recordAck(userId, profile, reqId, op, false, "wrong_phase", "Chỉ dùng được trong trận.")
        end
        local member = self.raid.players[userId]
        if not member or not member.connected then
            return self:_recordAck(userId, profile, reqId, op, false, "not_a_participant", "Không thuộc đội hình trận.")
        end
        local _, aliveErr = self:_characterRoot(player)
        if aliveErr then
            return self:_recordAck(userId, profile, reqId, op, false, aliveErr, "Nhân vật không còn sống.")
        end

        if op == "closeChest" then
            self:_releaseChest(userId)
            return self:_recordAck(userId, profile, reqId, op, true, nil, nil)
        end

        if op == "sort" then
            repackGrid(profile.bag, COLS, bagRows(profile.packLevel))
            return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã xếp gọn ba lô.")
        end

        if op == "lock" then
            local sel = msg.selection
            local idx = type(sel) == "table" and sel.i
            local it = type(idx) == "number" and profile.bag[idx]
            if not it then
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_item", "Không tìm thấy vật phẩm.")
            end
            it.locked = not it.locked
            return self:_recordAck(userId, profile, reqId, op, true, nil, nil)
        end

        if op == "openChest" then
            local cid = msg.chestId
            local chest = type(cid) == "string" and self.chests[cid]
            if not chest then
                return self:_recordAck(userId, profile, reqId, op, false, "unknown_chest", "Rương không tồn tại.")
            end
            local inRange, rangeErr = self:_inChestRange(player, chest)
            if not inRange then
                return self:_recordAck(userId, profile, reqId, op, false, rangeErr, "Đứng quá xa rương.")
            end
            if chest.lockedBy and chest.lockedBy ~= userId then
                return self:_recordAck(userId, profile, reqId, op, false, "chest_busy", "Rương đang có người khác mở.")
            end
            if self.openByUser[userId] and self.openByUser[userId] ~= cid then
                self:_releaseChest(userId)
            end
            chest.lockedBy = userId
            self.openByUser[userId] = cid
            if not chest.scanStartedAt then chest.scanStartedAt = now end
            self:_advanceScan(chest, now)
            return self:_recordAck(userId, profile, reqId, op, true, nil, nil)
        end

        if op == "move" and type(msg.selection) == "table" then
            local sel = msg.selection
            if sel.src == "vault" or sel.dst == "vault" then
                return self:_recordAck(userId, profile, reqId, op, false, "lobby_only_or_unapproved", "Kho chỉ mở tại Sảnh.")
            end
            local idx = sel.i
            local it = type(idx) == "number" and profile.bag[idx]
            if not it then
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_item", "Không tìm thấy vật phẩm.")
            end
            local nx, ny = sel.x, sel.y
            local nw, nh = it.w, it.h
            if sel.rot then nw, nh = nh, nw end
            local rows = bagRows(profile.packLevel)
            if type(nx) ~= "number" or type(ny) ~= "number" or nx % 1 ~= 0 or ny % 1 ~= 0
                or nx < 1 or ny < 1 or nx + nw - 1 > COLS or ny + nh - 1 > rows then
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_slot", "Vị trí ô không hợp lệ.")
            end
            if overlaps(profile.bag, nx, ny, nw, nh, it.id) then
                return self:_recordAck(userId, profile, reqId, op, false, "slot_occupied", "Ô ba lô đã có vật phẩm.")
            end
            it.x, it.y, it.w, it.h = nx, ny, nw, nh
            if sel.rot then it.rotated = not it.rotated end
            return self:_recordAck(userId, profile, reqId, op, true, nil, nil)
        end

        -- Chest -> Bag ops: take, takeAll, move (from chestId + itemId + x, y)
        local cid = msg.chestId or self.openByUser[userId]
        local chest = type(cid) == "string" and self.chests[cid]
        if not chest or chest.lockedBy ~= userId or self.openByUser[userId] ~= cid then
            return self:_recordAck(userId, profile, reqId, op, false, "chest_not_open", "Chưa mở rương này.")
        end
        local inRange, rangeErr = self:_inChestRange(player, chest)
        if not inRange then
            self:_releaseChest(userId)
            return self:_recordAck(userId, profile, reqId, op, false, rangeErr, "Đứng quá xa rương.")
        end
        self:_advanceScan(chest, now)
        local rows = bagRows(profile.packLevel)

        if op == "take" or op == "move" then
            local targetId = msg.itemId
            local foundIdx
            for i, it in ipairs(chest.items) do
                if it.id == targetId then foundIdx = i break end
            end
            if not foundIdx then
                return self:_recordAck(userId, profile, reqId, op, false, "item_already_taken", "Vật phẩm không còn trong rương.")
            end
            local it = chest.items[foundIdx]
            if not it.revealed then
                return self:_recordAck(userId, profile, reqId, op, false, "item_not_revealed", "Vật phẩm chưa soi xong.")
            end
            local x, y, ow, oh, rot
            if op == "move" then
                x, y = msg.x, msg.y
                ow, oh, rot = it.w, it.h, false
                if type(x) ~= "number" or type(y) ~= "number" or x % 1 ~= 0 or y % 1 ~= 0
                    or x < 1 or y < 1 or x + ow - 1 > COLS or y + oh - 1 > rows then
                    return self:_recordAck(userId, profile, reqId, op, false, "invalid_slot", "Vị trí ô không hợp lệ.")
                end
                if overlaps(profile.bag, x, y, ow, oh, nil) then
                    return self:_recordAck(userId, profile, reqId, op, false, "bag_full", "Ô ba lô không đủ chỗ.")
                end
            else
                x, y, ow, oh, rot = findPlacement(profile.bag, COLS, rows, it.w, it.h, nil)
                if not x then
                    return self:_recordAck(userId, profile, reqId, op, false, "bag_full", "Ba lô không đủ chỗ.")
                end
            end
            table.remove(chest.items, foundIdx)
            if foundIdx < chest.scanIndex then chest.scanIndex -= 1 end
            local taken = cloneItem(it)
            taken.ownerId = userId
            taken.x, taken.y, taken.w, taken.h = x, y, ow, oh
            if rot then taken.rotated = not taken.rotated end
            taken.revealed = true
            table.insert(profile.bag, taken)
            profile.discovered[taken.name] = true
            return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã nhặt " .. taken.name)
        elseif op == "takeAll" then
            local took = 0
            local remaining = {}
            local anyRevealed = false
            for _, it in ipairs(chest.items) do
                if it.revealed then
                    anyRevealed = true
                    local x, y, ow, oh, rot = findPlacement(profile.bag, COLS, rows, it.w, it.h, nil)
                    if x then
                        local taken = cloneItem(it)
                        taken.ownerId = userId
                        taken.x, taken.y, taken.w, taken.h = x, y, ow, oh
                        if rot then taken.rotated = not taken.rotated end
                        taken.revealed = true
                        table.insert(profile.bag, taken)
                        profile.discovered[taken.name] = true
                        took += 1
                    else
                        table.insert(remaining, it)
                    end
                else
                    table.insert(remaining, it)
                end
            end
            chest.items = remaining
            chest.scanIndex = 1
            if took == 0 then
                local code = if anyRevealed then "bag_full" else "item_not_revealed"
                local text = if anyRevealed then "Ba lô không đủ chỗ." else "Chưa có vật phẩm nào soi xong."
                return self:_recordAck(userId, profile, reqId, op, false, code, text)
            end
            return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã nhặt " .. took .. " vật phẩm.")
        end
    end

    -- Lobby-only station operations: trade (Interact_Market), upgrade (Interact_Workshop), persistentStorage (Interact_Storage)
    if op == "trade" or op == "upgrade" or op == "persistentStorage" then
        if self.place ~= "Lobby" or self.raid.phase ~= "lobby" then
            return self:_recordAck(userId, profile, reqId, op, false, "lobby_only_or_unapproved", "Thao tác này chỉ dùng tại Sảnh.", station)
        end
        local expectedStation = ({
            trade = "Interact_Market",
            upgrade = "Interact_Workshop",
            persistentStorage = "Interact_Storage",
        })[op]
        if station ~= expectedStation then
            return self:_recordAck(userId, profile, reqId, op, false, "wrong_station", "Sai trạm giao dịch.", station)
        end
        if stationCheck then
            local ok, err = stationCheck(player, station)
            if not ok then
                return self:_recordAck(userId, profile, reqId, op, false, err, "Hãy đứng trong khu vực trạm.", station)
            end
        end

        if op == "trade" then
            local targetId = msg.itemId
            if type(targetId) ~= "string" then
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_item", "Chưa chọn vật phẩm để bán.", station)
            end
            local bucket, idx
            for i, it in ipairs(profile.storage) do
                if it.instanceId == targetId or it.id == targetId then bucket, idx = profile.storage, i break end
            end
            if not bucket then
                for i, it in ipairs(profile.bag) do
                    if it.instanceId == targetId or it.id == targetId then bucket, idx = profile.bag, i break end
                end
            end
            if not bucket then
                return self:_recordAck(userId, profile, reqId, op, false, "item_not_found", "Vật phẩm không còn để bán.", station)
            end
            local sold = table.remove(bucket, idx)
            local payout = math.max(0, math.floor(sold.value or 0))
            profile.balance += payout
            return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã bán " .. sold.name .. " (+" .. payout .. " xu).", station)

        elseif op == "upgrade" then
            local fees = packFees()
            if profile.packLevel >= MAX_PACK_LEVEL then
                return self:_recordAck(userId, profile, reqId, op, false, "max_level", "Ba lô đã đạt cấp tối đa.", station)
            end
            local expectedId = "pack_lv_" .. (profile.packLevel + 1)
            if msg.itemId ~= expectedId then
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_upgrade", "Mức nâng cấp không khớp.", station)
            end
            local fee = fees[profile.packLevel] or 6500
            if profile.balance < fee then
                return self:_recordAck(userId, profile, reqId, op, false, "insufficient_funds", "Không đủ xu để nâng cấp.", station)
            end
            profile.balance -= fee
            profile.packLevel += 1
            return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã nâng cấp ba lô lên cấp " .. profile.packLevel .. ".", station)

        elseif op == "persistentStorage" then
            local rawId = msg.itemId
            if type(rawId) ~= "string" then
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_item", "Chưa chọn vật phẩm.", station)
            end
            local dir, iid = rawId:match("^(to_[a-z]+):(.+)$")
            if dir == "to_bag" then
                local idx
                for i, it in ipairs(profile.storage) do
                    if it.instanceId == iid or it.id == iid then idx = i break end
                end
                if not idx then
                    return self:_recordAck(userId, profile, reqId, op, false, "item_not_found", "Vật phẩm không còn trong kho.", station)
                end
                local it = profile.storage[idx]
                local x, y, ow, oh, rot = findPlacement(profile.bag, COLS, bagRows(profile.packLevel), it.w, it.h, nil)
                if not x then
                    return self:_recordAck(userId, profile, reqId, op, false, "bag_full", "Ba lô không đủ chỗ.", station)
                end
                table.remove(profile.storage, idx)
                local moved = cloneItem(it)
                moved.x, moved.y, moved.w, moved.h = x, y, ow, oh
                if rot then moved.rotated = not moved.rotated end
                table.insert(profile.bag, moved)
                return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã chuyển " .. moved.name .. " vào ba lô.", station)

            elseif dir == "to_storage" then
                local idx
                for i, it in ipairs(profile.bag) do
                    if it.instanceId == iid or it.id == iid then idx = i break end
                end
                if not idx then
                    return self:_recordAck(userId, profile, reqId, op, false, "item_not_found", "Vật phẩm không còn trong ba lô.", station)
                end
                if #profile.storage >= MAX_STORAGE_ITEMS then
                    return self:_recordAck(userId, profile, reqId, op, false, "storage_full", "Kho đã đầy.", station)
                end
                local moved = table.remove(profile.bag, idx)
                table.insert(profile.storage, cloneItem(moved))
                return self:_recordAck(userId, profile, reqId, op, true, nil, "Đã cất " .. moved.name .. " vào kho.", station)
            else
                return self:_recordAck(userId, profile, reqId, op, false, "invalid_request", "Yêu cầu kho không hợp lệ.", station)
            end
        end
    end

    return false, nil
end

function Gameplay:_serializeChest(chest)
    local out = {}
    for _, it in ipairs(chest.items) do
        if it.revealed then
            table.insert(out, {
                id = it.id,
                x = it.x,
                y = it.y,
                w = it.w,
                h = it.h,
                revealed = true,
                progress = 1,
                name = it.name,
                grade = it.grade,
                value = it.value,
                icon = it.icon,
                use = it.use,
                rotated = it.rotated,
            })
        else
            -- Never leak unrevealed item identity to client before scan completes.
            table.insert(out, {
                id = it.id,
                x = it.x,
                y = it.y,
                w = it.w,
                h = it.h,
                revealed = false,
                progress = it.progress or 0,
            })
        end
    end
    return {
        id = chest.id,
        cols = chest.cols,
        rows = chest.rows,
        items = out,
        status = if #out == 0 then "empty" else nil,
    }
end

function Gameplay:_lobbyStations(profile)
    local marketRows = {}
    for _, it in ipairs(profile.storage) do
        table.insert(marketRows, {
            id = it.instanceId,
            title = it.name,
            detail = string.format("%s · %d×%d · Trong kho\nGiá bán mô phỏng: %d xu", it.name, it.w, it.h, it.value or 0),
            price = it.value or 0,
            enabled = true,
        })
    end
    for _, it in ipairs(profile.bag) do
        table.insert(marketRows, {
            id = it.instanceId,
            title = it.name .. " (Ba lô)",
            detail = string.format("%s · %d×%d · Trong ba lô\nGiá bán mô phỏng: %d xu", it.name, it.w, it.h, it.value or 0),
            price = it.value or 0,
            enabled = true,
        })
    end

    local storageRows = {}
    for _, it in ipairs(profile.storage) do
        table.insert(storageRows, {
            id = "to_bag:" .. it.instanceId,
            title = "[Kho → Ba lô] " .. it.name,
            detail = string.format("%s (%d×%d · %d xu)\nChuyển từ kho an toàn sang ba lô.", it.name, it.w, it.h, it.value or 0),
            enabled = true,
        })
    end
    for _, it in ipairs(profile.bag) do
        table.insert(storageRows, {
            id = "to_storage:" .. it.instanceId,
            title = "[Ba lô → Kho] " .. it.name,
            detail = string.format("%s (%d×%d · %d xu)\nCất vào kho an toàn (không mất khi vào trận).", it.name, it.w, it.h, it.value or 0),
            enabled = #profile.storage < MAX_STORAGE_ITEMS,
            reason = if #profile.storage >= MAX_STORAGE_ITEMS then "Kho đầy" else nil,
        })
    end

    local workshopRows = {}
    local fees = packFees()
    if profile.packLevel < MAX_PACK_LEVEL then
        local nextLv = profile.packLevel + 1
        local fee = fees[profile.packLevel] or 6500
        local canAfford = profile.balance >= fee
        table.insert(workshopRows, {
            id = "pack_lv_" .. nextLv,
            title = "Ba lô cấp " .. nextLv .. " (" .. (COLS * bagRows(nextLv)) .. " ô)",
            detail = string.format("Mở rộng ba lô từ %d ô lên %d ô (dữ liệu mô phỏng).", COLS * bagRows(profile.packLevel), COLS * bagRows(nextLv)),
            price = fee,
            enabled = canAfford,
            reason = if not canAfford then "Cần " .. fee .. " xu" else nil,
        })
    end

    local boardRows = {}
    for uid, p in pairs(PROFILES) do
        table.insert(boardRows, {
            id = "u:" .. uid,
            title = string.format("#%d · %d xu · %d rút", uid, p.balance, p.extractedCount),
            detail = "Bảng tạm trong phiên (không ghi DataStore thật).",
            enabled = false,
        })
    end
    table.sort(boardRows, function(a, b) return a.title < b.title end)

    return {
        Interact_Market = {
            rows = marketRows,
            empty = "Chưa có vật phẩm để bán.\nThu hồi vật phẩm từ Vành phố rồi quay lại Chợ.",
            description = "Bán vật phẩm mô phỏng lấy xu (chỉ hoạt động tại Sảnh).",
        },
        Interact_Storage = {
            rows = storageRows,
            empty = "Kho trống (" .. #profile.storage .. "/" .. MAX_STORAGE_ITEMS .. ").",
            description = "Kho an toàn mô phỏng (" .. #profile.storage .. "/" .. MAX_STORAGE_ITEMS .. " món). Không ghi DataStore thật.",
        },
        Interact_Workshop = {
            rows = workshopRows,
            empty = if profile.packLevel >= MAX_PACK_LEVEL then "Ba lô đã đạt cấp tối đa (" .. profile.packLevel .. ")." else "Không có nâng cấp.",
            description = "Nâng cấp sức chứa ba lô (dữ liệu mô phỏng).",
        },
        Interact_Leaderboard = {
            rows = boardRows,
            empty = "Chưa có thống kê phiên.",
            description = "Thống kê tạm trong phiên (mô phỏng).",
        },
        Interact_Return = {
            empty = "Chưa có biên nhận trận gần nhất.",
            description = "Biên nhận quyết toán gần nhất từ máy chủ.",
        },
    }
end

function Gameplay:describe(player, state, baseExtension)
    local userId = player.UserId
    local profile = getProfile(userId)
    local ext = if baseExtension then table.clone(baseExtension) else {revision = state.revision, raidId = state.raidId}
    ext.revision = state.revision
    ext.raidId = state.raidId

    local allowed = if ext.allowed then table.clone(ext.allowed) else {}
    local inRaid = self.place == "Raid" and state.phase == "raid" and state.squad ~= nil
    local inLobby = self.place == "Lobby" and state.phase == "lobby"

    local activeChestId = self.openByUser[userId]
    local activeChest = if inRaid and activeChestId then self.chests[activeChestId] else nil
    if activeChest and activeChest.lockedBy ~= userId then activeChest = nil end

    if inRaid then
        allowed.inspect = activeChest ~= nil
        allowed.take = activeChest ~= nil
        allowed.takeAll = activeChest ~= nil
        allowed.move = true
        allowed.sort = true
        allowed.lock = true
        allowed.trade = false
        allowed.upgrade = false
        allowed.persistentStorage = false
    elseif inLobby then
        allowed.trade = true
        allowed.upgrade = true
        allowed.persistentStorage = true
        allowed.inspect = false
        allowed.take = false
        allowed.takeAll = false
        allowed.move = false
        allowed.sort = false
    end
    ext.allowed = allowed

    local bagItems = {}
    for _, it in ipairs(profile.bag) do
        table.insert(bagItems, cloneItem(it))
    end
    ext.balance = profile.balance
    ext.inventory = {
        level = profile.packLevel,
        items = bagItems,
        insured = {},
        autoPack = false,
        note = "Hành trang mô phỏng · Bảo hiểm chờ duyệt",
    }
    ext.discovered = table.clone(profile.discovered)
    if activeChest then
        ext.chest = self:_serializeChest(activeChest)
    end
    if profile.lastReceipt then
        ext.receipt = profile.lastReceipt
    end
    if self.lastAck[userId] then
        ext.ack = self.lastAck[userId]
    end

    local stations = if ext.stations then table.clone(ext.stations) else {}
    if inLobby then
        for k, v in pairs(self:_lobbyStations(profile)) do
            if not stations[k] then stations[k] = v end
        end
    end
    ext.stations = stations
    return ext
end

return Gameplay
