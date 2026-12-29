-- Fixed-capacity lease pool. No dynamic allocation and no eviction of live FX.
local Pool={}
function Pool.new(cap,create,reset)
    assert(cap>=0 and cap%1==0)
    local slots,active,peak={},0,0
    for i=1,cap do slots[i]={object=create(i),busy=false} end
    local pool={}
    function pool:take(owner,seq,deadline)
        for _,slot in ipairs(slots) do
            if not slot.busy then
                slot.busy,slot.owner,slot.seq,slot.deadline=true,owner,seq,deadline
                active=active+1
                peak=math.max(peak,active)
                return slot
            end
        end
        return nil
    end
    function pool:release(slot)
        if not slot or not slot.busy then return end
        reset(slot.object)
        slot.busy,slot.owner,slot.seq,slot.deadline=false,nil,nil,nil
        active=active-1
    end
    function pool:cancel(owner,seq)
        for _,slot in ipairs(slots) do
            if slot.busy and slot.owner==owner and (seq==nil or slot.seq==seq) then self:release(slot) end
        end
    end
    function pool:step(now,update)
        for _,slot in ipairs(slots) do
            if slot.busy and (now>=slot.deadline or (update and update(slot)==false)) then self:release(slot) end
        end
    end
    function pool:clear()
        for _,slot in ipairs(slots) do self:release(slot) end
    end
    function pool:stats() return {capacity=cap,active=active,peak=peak} end
    return pool
end
return Pool
