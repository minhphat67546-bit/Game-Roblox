-- FIFO, local to one Lobby server. Nothing here yields.
local Queue={}
Queue.__index=Queue
function Queue.new()
    return setmetatable({line={}},Queue)
end
function Queue:remove(player)
    local i=table.find(self.line,player)
    if not i then return false end
    table.remove(self.line,i)
    return true
end
function Queue:toggle(player)
    if self:remove(player) then return nil end
    table.insert(self.line,player)
    if #self.line<12 then return nil end
    local batch=self.line
    self.line={}
    return batch
end
function Queue.seats(batch)
    if #batch~=12 then return nil end
    local rows={A={},B={},C={},D={}}
    for i,p in ipairs(batch) do
        local team=({"A","B","C","D"})[math.ceil(i/3)]
        table.insert(rows[team],p.UserId)
    end
    return rows
end
return Queue
