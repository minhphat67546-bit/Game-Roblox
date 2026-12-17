-- Enumerate every multiset of the six current footprints for each bag level.
-- On rejection, an independent, unbounded rectangle tiler checks feasibility.
local Packing=require("../src/server/Packing")
local shapes={{3,3},{3,2},{2,2},{3,1},{2,1},{1,1}}
local tried,impossible,slowest=0,0,0
local memo={}
local function possible(board,counts)
    board=board:gsub("^X+","")
    if board=="" then return true end
    local key=board..":"..table.concat(counts,"/")
    if memo[key]~=nil then return memo[key] end
    local width=(#board-1)%6+1
    for i,count in ipairs(counts) do
        if count==0 then continue end
        local w,h=table.unpack(shapes[i])
        for _=1,if w==h then 1 else 2 do
            if w<=width and 6*(h-1)+w<=#board then
                local nextBoard=board
                for y=0,h-1 do
                    local start=y*6
                    if board:sub(start+1,start+w):find("X") then nextBoard=nil break end
                    nextBoard=nextBoard:sub(1,start)..string.rep("X",w)..nextBoard:sub(start+w+1)
                end
                if nextBoard then
                    counts[i]-=1
                    local ok=possible(nextBoard,counts)
                    counts[i]+=1
                    if ok then memo[key]=true return true end
                end
            end
            w,h=h,w
        end
    end
    memo[key]=false
    return false
end
local function test(bag,rows,area,counts)
    local start=os.clock()
    local plan=Packing.plan(bag,rows)
    slowest=math.max(slowest,os.clock()-start)
    tried+=1
    if not plan then
        local withGaps=table.clone(counts)
        withGaps[6]+=rows*6-area
        assert(not possible(string.rep(".",6*rows),withGaps),rows.." rows, "..table.concat(counts,"/"))
        impossible+=1
        return
    end
    local seen,cells={},{}
    for _,v in ipairs(plan) do
        assert(not seen[v.item])
        seen[v.item]=true
        assert((v.w==v.item.w and v.h==v.item.h) or (v.w==v.item.h and v.h==v.item.w))
        for y=v.y,v.y+v.h-1 do
            for x=v.x,v.x+v.w-1 do
                local k=(y-1)*6+x
                assert(not cells[k] and x>=1 and x<=6 and y>=1 and y<=rows)
                cells[k]=true
            end
        end
    end
    for _,it in ipairs(bag) do assert(seen[it]) end
end
local function enumerate(k,rows,area,bag,counts)
    if k>#shapes then test(bag,rows,area,counts) return end
    local w,h=table.unpack(shapes[k])
    local base=#bag
    for count=0,(rows*6-area)//(w*h) do
        counts[k]=count
        if count>0 then table.insert(bag,{x=1,y=rows-h+1,w=w,h=h}) end
        enumerate(k+1,rows,area+count*w*h,bag,counts)
    end
    for i=#bag,base+1,-1 do bag[i]=nil end
end
for rows=5,8 do enumerate(1,rows,0,{},{}) end
print(string.format("PASS: %d shape sets across all levels, %d impossible, peak %.2f ms",tried,impossible,slowest*1000))
