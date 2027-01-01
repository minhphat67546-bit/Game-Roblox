-- Local views. Rows, costs, directions and availability come from the host.
local Stations={}
local function money(v)
    return if type(v)=="number" then tostring(v).." xu" else "—"
end

function Stations.summary(receipt)
    if not receipt or receipt.status=="pending_resolution" then
        return "Chờ máy chủ xác nhận", "Chưa có kết quả cuối cùng."
    end
    local title=({success="Đã sơ tán",failure="Không kịp sơ tán"})[receipt.outcome]
    if not title then return "Chờ kết quả","Chưa có biên nhận." end
    local function list(key)
        local items=receipt[key]
        if not items then return "—" end
        local names={}
        for _,item in items do table.insert(names,item.name or tostring(item)) end
        return #names>0 and table.concat(names,", ") or "Không có"
    end
    return title,table.concat({"Mang về · "..list("kept"),"Đã mất · "..list("lost"),
        "Bảo hiểm · "..list("insured"),"Ước tính · "..money(receipt.estimated),
        "Thực nhận · "..money(receipt.credited),"Số dư · "..money(receipt.balance)},"\n")
end

function Stations.new(ui,map,root)
    local t=ui.theme
    local station,opened,selected,confirm,packet,model
    local pending,pendingReq={},{}
    local reqCounter=0
    -- Travel is a toggle or a transfer, never an automatically retried purchase.
    -- Keep taps across redraws apart beyond the server's 0.4 s travel limit.
    local travelUntil
    local function canBoard()
        return packet and packet.phase=="raid" and packet.allowed and packet.allowed.board==true
            and packet.extraction and packet.endsAt and ui.clock()<packet.endsAt
    end
    local lastRaid,lastRevision
    local list
    local resumeResult=false
    local generation=0
    local draw
    local function button(parent,id,text,x,y,w,fn,tone)
        local born=generation
        local b=ui.btn(parent,text,x,y,w,46,t.card,t.white,function()
            if born==generation and fn and not ui.blocked() then fn() end
        end)
        b.Name=id
        b.Active=fn~=nil
        b.Interactable=b.Active
        ui.style.button(b,fn and (tone or "teal") or "card",10,16,true)
        return b
    end
    local function label(parent,id,text,x,y,w,h,size,color)
        local b=ui.text(parent,text,x,y,w,h,size,color or t.white,true)
        b.TextWrapped=true
        b.Name=id
        return b
    end
    local function close()
        opened,selected,confirm,resumeResult=false,nil,false,false
        ui.capture(false)
        draw()
    end
    draw=function()
        generation+=1
        local scrollY=list and list.CanvasPosition.Y or 0
        list=nil
        root:ClearAllChildren()
        if not station then return end
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        if ui.blocked() or w<530 or h<226 then
            -- A hidden panel must never consume input during rotation.
            if opened then
                resumeResult=station=="Interact_Return" and packet and packet.phase=="result"
                opened,selected,confirm=false,nil,false
                ui.capture(false)
            end
            return
        end
        if resumeResult and packet and packet.phase=="result" then
            resumeResult,opened=false,true
            ui.capture(true)
        end
        if station=="ReturnShip" then
            if not canBoard() then return end
            local width=math.clamp(w-462,120,192)
            local function board()
                if travelUntil or not canBoard() then return end
                travelUntil=ui.clock()+0.6
                local request={op="board",station="Extraction_"..packet.extraction.."_Interact",
                    raidId=packet.raidId,revision=packet.revision}
                draw()
                ui.intent(request)
            end
            local caption=if travelUntil then "Đang gửi…" else "Lên tàu "..packet.extraction
            button(root,"BoardShip",caption,(w-width)/2,h-58,width,if travelUntil then nil else board,"orange")
            return
        end
        local spec=map.stations[station]
        if not opened then
            local width=math.clamp(w-462,120,192)
            button(root,"StationPrompt",spec[1],(w-width)/2,h-58,width,function()
                opened=true
                ui.capture(true)
                draw()
                if ui.stationOpened then ui.stationOpened(station,map.action[station]) end
            end)
            return
        end
        local width,height=math.min(700,w-18),math.min(392,h-14)
        local pane=ui.el(root,(w-width)/2,(h-height)/2,width,height,t.deep)
        pane.Name=station
        pane.Active=true
        ui.style.surface(pane,"card",14,5)
        local x=math.floor(width*.48)
        local room=width-x-24
        local top=label(pane,"StationTitle",spec[1],10,4,width-78,44,21,t.accent)
        ui.style.letter(top,2)
        button(pane,"Dismiss","×",width-54,5,46,close,"coral").Modal=true
        local data=model and model.stations and model.stations[station] or {}
        local rows=data.rows or {}
        local scroll=Instance.new("ScrollingFrame")
        scroll.Name="StationList"
        scroll.Position=UDim2.fromOffset(10,56)
        scroll.Size=UDim2.fromOffset(x-12,height-68)
        scroll.BackgroundTransparency=1
        scroll.BorderSizePixel=0
        scroll.ScrollBarThickness=4
        scroll.CanvasSize=UDim2.fromOffset(0,#rows*54)
        scroll.Parent=pane
        list=scroll
        scroll.CanvasPosition=Vector2.new(0,math.clamp(scrollY,0,math.max(0,#rows*54-(height-68))))
        for i,row in rows do
            local choose=if spec[2]=="trade" or spec[2]=="upgrade" or spec[2]=="persistentStorage" then
                function() selected=i confirm=false draw() end else nil
            local b=button(scroll,"Row"..i,row.title,1,(i-1)*54,x-22,choose,selected==i and "teal" or "blue")
            if selected==i then ui.style.check(b) end
        end
        if #rows==0 then
            local empty=data.empty or "Chưa có dữ liệu"
            if station=="Interact_Deploy" and not data.empty and packet and packet.squad then
                empty="Đội "..(packet.spawn or "—").."  ·  "..#packet.squad.."/3\n4 đội  ·  6 phút"
            elseif station=="Interact_Gallery" then empty="Bộ sưu tập của bạn"
            elseif station=="Interact_Return" then empty=Stations.summary(model and model.receipt) end
            label(scroll,"StationEmpty",empty,4,2,x-26,height-78,16,t.dim)
        end
        local row=rows[selected]
        local description=data.description or "Đang chờ dữ liệu từ máy chủ."
        local op=spec[2]
        local verb=if op=="deploy" and data.queued then "Rời hàng" else spec[3]
        if station=="Interact_Return" then
            local _,summary=Stations.summary(model and model.receipt)
            description=summary
        elseif op=="index" then description="Tra cứu các vật phẩm đã khám phá."
        elseif row then description=row.detail or row.title end
        local price=row and row.price
        local amount=if price~=nil then money(price) else ""
        local body=label(pane,"StationDetails",description,x+8,54,room,height-115,15,t.white)
        body.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint",body)
        limit.MinTextSize=12
        limit.MaxTextSize=17
        if not op then return end
        local permitted=op=="index" or (packet and packet.phase=="lobby" and packet.allowed[op]==true
            and ((op=="deploy" and data.ready==true) or (row and row.id and row.enabled==true
                and (op=="persistentStorage" or type(price)=="number"))))
        -- Reopening the same station does not acknowledge a request.
        local busy=pending[station] or (op=="deploy" and travelUntil~=nil)
        local function submit()
            if op=="index" then close() ui.journal() return end
            if not confirm then confirm=true draw() return end
            local reqId
            if op=="deploy" then
                travelUntil=ui.clock()+0.6
                confirm=false
            else
                reqCounter+=1
                reqId="st-"..reqCounter
                pending[station]=true
                pendingReq[station]=reqId
            end
            draw()
            ui.intent({op=op,station=station,itemId=row and row.id,raidId=packet.raidId,revision=packet.revision,requestId=reqId})
        end
        local text=if busy then "Đang chờ…" elseif not permitted then (row and row.reason or "Chưa khả dụng")
            else (confirm and "Xác nhận" or verb).."  "..amount
        button(pane,"StationAction",text,x+8,height-56,room,permitted and not busy and submit or nil,confirm and "orange" or "teal")
    end
    local self={}
    function self:at(id)
        -- The bridge polls proximity every 100 ms. No delayed callback outlives the UI.
        local expired=travelUntil and ui.clock()>=travelUntil
        if expired then travelUntil=nil end
        if id=="ReturnShip" then
            if not canBoard() then id=nil end
        elseif id and (not packet or packet.phase~="lobby") then return end
        if id==station then
            if expired and (id=="ReturnShip" or id=="Interact_Deploy") then draw() end
            return
        end
        station=id
        close()
    end
    function self:update(state,data)
        if lastRaid==state.raidId and lastRevision and state.revision<=lastRevision then return end
        -- A plain sync cannot unblock a sale; only a matching server ack unlocks it.
        if lastRaid~=state.raidId then table.clear(pending) table.clear(pendingReq) end
        local ack=data and data.ack
        if type(ack)=="table" and type(ack.station)=="string" and pending[ack.station] then
            if not ack.requestId or ack.requestId==pendingReq[ack.station] then
                pending[ack.station]=nil
                pendingReq[ack.station]=nil
            end
        end
        local reset=lastRaid~=state.raidId or (packet and packet.phase~=state.phase)
        lastRaid,lastRevision=state.raidId,state.revision
        packet,model=table.clone(state),data
        if reset then travelUntil=nil station=nil close() return end
        if state.phase~="result" then resumeResult=false end
        selected,confirm=nil,false
        draw()
    end
    function self:result()
        if not packet or packet.phase~="result" then return end
        station="Interact_Return"
        opened=true
        ui.capture(true)
        draw()
    end
    function self:resize() confirm=false draw() end
    return self
end
return Stations
