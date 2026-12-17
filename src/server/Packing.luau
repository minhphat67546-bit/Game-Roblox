--!strict
-- One bit per slot in each six-column row. Build a complete plan first, so a
-- failed attempt cannot rotate or lose any of the player's existing items.
local Packing = {}
type Item = {w:number, h:number, x:number?, y:number?, rotated:boolean?}
type Group = {w:number, h:number, list:{Item}, used:number}
export type Placement = {item:Item, x:number, y:number, w:number, h:number}
local COLS = 6
local LIMIT = 5000

function Packing.plan(items:{Item}, rows:number, incoming:Item?): {Placement}?
    local groups: {Group} = {}
    local area, oldBottom = 0, 0
    local function add(it:Item)
        local w,h = math.max(it.w,it.h),math.min(it.w,it.h)
        area += w*h
        for _,group in groups do
            if group.w==w and group.h==h then
                table.insert(group.list,it)
                return
            end
        end
        table.insert(groups,{w=w,h=h,list={it},used=0})
    end
    for _,it in items do
        add(it)
        oldBottom = math.max(oldBottom,(it.y or 1)+it.h-1)
    end
    if incoming then add(incoming) end
    if area>rows*COLS then return nil end
    if area==0 then return {} end
    table.sort(groups,function(a:Group,b:Group)
        if a.w*a.h==b.w*b.h then return a.w>b.w end
        return a.w*a.h>b.w*b.h
    end)

    local used:{number} = table.create(rows,0)
    local plan:{Placement} = {}
    local function free(x:number,y:number,w:number,h:number,limit:number):number?
        if x+w-1>COLS or y+h-1>limit then return nil end
        local mask=bit32.lshift(2^w-1,x-1)
        for k=y,y+h-1 do
            if bit32.band(used[k],mask)~=0 then return nil end
        end
        return mask
    end

    -- Try larger shapes first at the earliest free cell. Equal-sized items
    -- share a branch. Bound the search even on densely packed inventories.
    local budget=LIMIT
    local preferTall=false
    local function solve(index:number,remaining:number,limit:number):boolean
        if remaining==0 then return true end
        if budget<=0 then return false end
        budget-=1
        while index<limit*COLS do
            local x,y=index%COLS+1,index//COLS+1
            if bit32.band(used[y],2^(x-1))==0 then
                for _,group in groups do
                    if group.used==#group.list then continue end
                    local w,h=group.w,group.h
                    if preferTall then w,h=h,w end
                    for _=1,(if w==h then 1 else 2) do
                        local mask=free(x,y,w,h,limit)
                        if mask then
                            group.used+=1
                            table.insert(plan,{item=group.list[group.used],x=x,y=y,w=w,h=h})
                            for k=y,y+h-1 do used[k]+=mask end
                            if solve(index+1,remaining-w*h,limit) then return true end
                            for k=y,y+h-1 do used[k]-=mask end
                            table.remove(plan)
                            group.used-=1
                            if budget<=0 then return false end
                        end
                        w,h=h,w
                    end
                end
                -- Leave this cell empty only if some slack is available.
                if index+remaining>=limit*COLS then return false end
            end
            index+=1
        end
        return false
    end

    local maximum=if incoming then rows else math.min(rows,oldBottom)
    local minimum=math.ceil(area/COLS)
    -- Reserve attempts for the full height if the tightest layout is impossible.
    for limit=minimum,maximum do
        budget=if limit==maximum then LIMIT else 160
        if solve(0,area,limit) then return plan end
        if limit==maximum then
            -- Rotate long sides first on a second bounded pass. Some exact
            -- fits require a vertical strip early in the layout.
            preferTall=true
            budget=LIMIT
            if solve(0,area,limit) then return plan end
        end
    end
    return nil
end

function Packing.apply(plan:{Placement})
    for _,entry in plan do
        local it=entry.item
        if it.w~=entry.w then it.rotated=not it.rotated end
        it.x,it.y,it.w,it.h=entry.x,entry.y,entry.w,entry.h
    end
end

return Packing
