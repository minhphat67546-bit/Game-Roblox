-- One queue per Lobby. Only server state chooses a route and issues a ticket.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Admission=require(script.Parent.FinalEvacuationAdmission)
local Queue=require(script.Parent.FinalEvacuationQueue)
local Transport=require(script.Parent.FinalEvacuationTransport)
local Ledger=require(script.Parent.FinalEvacuationLedger)
local cfg=require(script.Parent.FinalEvacuationConfig)
local Travel={}

local function now() return workspace:GetServerTimeNow() end
local function guid() return Http:GenerateGUID(false) end

function Travel.run(session,preview)
    local lobby=session.place=="Lobby"
    local localTest=preview~=nil
    local online=not Run:IsStudio() and cfg.approved and game.PlaceId==(if lobby then cfg.lobbyPlaceId else cfg.raidPlaceId)
    local wire,ledger
    if localTest then
        assert(Run:IsStudio() and game.PlaceId==0 and game.GameId==0)
    elseif online then
        ledger=Ledger.new(game:GetService("MemoryStoreService"):GetHashMap("FinalEvacuation.trip.v1"),now,guid)
        wire=assert(Transport.new(cfg,ledger))
    end

    local ui,notes,pending={},{},{}
    local active=true
    local queue=Queue.new()
    local function condition(p)
        return active and p.Parent==Players
    end
    function ui.awaitPresence(p)
        while condition(p) and p.Presence~=Enum.PlayerPresence.Connected do task.wait(.2) end
    end
    function ui.reject(p)
        if condition(p) then p:Kick("Vé trận không hợp lệ hoặc đã hết hạn. Hãy vào lại sảnh.") end
    end
    function ui.describe(p,state)
        local queued=table.find(queue.line,p)~=nil
        local available=(localTest or wire~=nil) and not pending[p]
        local info=if localTest then "Studio · 1 người, 11 ghế mô phỏng. Sau 5 giây, đi theo bản đồ tới trạm rút, rồi bấm Lên tàu."
            elseif not wire then "Chưa cấu hình chuyển place. Mở bản Studio Loop để chơi thử."
            elseif queued then "Đang chờ đủ 12 người. Bấm Rời hàng để hủy."
            else "Vành phố · 4 đội × 3 người. Cùng xuất phát khi đủ 12 người."
        local dep={ready=available,queued=queued,description=notes[p] or info,
            empty=if localTest then "Vành phố\nChơi thử trong Studio\n4 đội × 3 người" else "Vành phố\n"..#queue.line.."/12 người chờ\n4 đội × 3 người"}
        return {revision=state.revision,raidId=state.raidId,studioLoop=localTest,
            allowed={deploy=lobby and available,board=not lobby and available},
            travelNote=notes[p],stations={Interact_Deploy=dep}}
    end
    function ui.depart(p)
        if wire then wire:forget(p) end
        notes[p],pending[p]=nil,nil
        if queue:remove(p) then session.refresh() end
    end
    function ui.arrived(p)
        if lobby and wire then
            local id=wire:receive(p)
            if id and condition(p) then notes[p]="Đã trở về sảnh. Có thể tham gia trận mới." session.refresh() end
        end
    end
    function ui.loadCharacter(p)
        if not localTest and condition(p) and not p.Character then
            task.spawn(function()
                while condition(p) and not pending[p] and session.raid.phase=="raid" do
                    if not pcall(p.LoadCharacterAsync,p) then ui.reject(p) return end
                    local character=p.Character
                    local hum=character and character:FindFirstChildOfClass("Humanoid")
                    if not hum then return end
                    while condition(p) and p.Character==character and hum.Health>0
                        and session.raid.phase=="raid" do task.wait(.5) end
                    task.wait(Players.RespawnTime)
                end
            end)
        end
    end

    -- Retry explicit failures only. Silent submissions stay locked until removal.
    local function failure(p)
        if not condition(p) then return end
        wire:forget(p)
        pending[p]=nil
        notes[p]="Chuyển thất bại. Hãy thử lại."
        session.refresh()
        if not lobby and (session.raid.phase=="results" or session.status=="prestart_expired") then
            p:Kick("Chưa chuyển được về sảnh. Hãy vào lại.")
        end
    end
    local function transfer(p,id)
        if not condition(p) then return end
        wire:send(p,id)
        local delay=1
        while condition(p) and pending[p] do
            local status=wire:status(p)
            if status=="failed" then
                task.wait(delay)
                delay*=2
                if condition(p) then wire:retry(p,id) end
            elseif status=="submitted" then
                task.wait(.75)
            else
                failure(p)
                return
            end
        end
    end
    local function dispatch(batch)
        local tickets={}
        local ok=pcall(function()
            local rid,serverId,deadline=guid(),guid(),now()+cfg.admissionSeconds
            local manifest=assert(Admission.issue(rid,Queue.seats(batch),deadline))
            ledger:reserve(serverId,manifest)
            for _,p in batch do
                assert(condition(p))
                tickets[p]=ledger:issue(p.UserId,rid,cfg.lobbyPlaceId,cfg.raidPlaceId,serverId,deadline,"deploy")
            end
            for _,p in batch do assert(condition(p)) end
        end)
        -- Issue all 12 before the first teleport. Unused tickets expire.
        for _,p in batch do
            if ok then task.spawn(transfer,p,tickets[p]) else failure(p) end
        end
    end
    local function home(p,reason)
        if pending[p] or not condition(p) then return end
        pending[p]=true
        if not lobby and session.settle then
            if reason=="extracted" then
                session.settle(p,"success")
            elseif reason=="expired" then
                session.settle(p,"failure")
            end
        end
        notes[p]="Đang về sảnh…"
        if localTest then
            task.defer(preview.swap,"Lobby",p)
            return
        end
        task.spawn(function()
            local ok,id=pcall(ledger.issue,ledger,p.UserId,session.raid.raidId,cfg.raidPlaceId,
                cfg.lobbyPlaceId,game.PrivateServerId,now()+cfg.returnSeconds,reason)
            if ok then transfer(p,id) else failure(p) end
        end)
    end
    function ui.action(p,op)
        if pending[p] or not (localTest or wire) then return end
        if localTest and #Players:GetPlayers()~=1 then
            notes[p]="Bản thử này cần một người trong Studio." session.refresh() return
        end
        if lobby and op=="deploy" then
            notes[p]=nil
            if localTest then
                pending[p]=true
                task.defer(preview.swap,"Raid",p)
                return
            end
            local batch=queue:toggle(p)
            if batch then
                for _,member in batch do
                    pending[member]=true
                    notes[member]="Đã đủ 12 người. Đang chuyển tới Vành phố…"
                end
                task.defer(dispatch,batch)
            end
        elseif not lobby and op=="board" then
            home(p,"extracted")
        end
        session.refresh()
    end
    local finished=false
    function ui.finish(reason,players)
        if finished then return end
        finished=true
        for p in players do home(p,reason) end
    end
    local admission
    if not lobby then
        if localTest then
            admission=preview.admission(ui)
        elseif wire then
            assert(game.PrivateServerId~="" and game.PrivateServerOwnerId==0,"Reserved Raid only")
            local record=assert(ledger:manifest(game.PrivateServerId),"No reserved roster")
            admission={manifest=record,receive=function(p) return wire:receive(p) end}
        else
            return nil,"unconfigured_raid"
        end
    end
    local started,reason=session.start(admission,ui)
    if not started then if wire then wire:close() end return nil,reason end
    return function()
        active=false
        session.stop()
        if wire then wire:close() end
    end
end
return Travel
