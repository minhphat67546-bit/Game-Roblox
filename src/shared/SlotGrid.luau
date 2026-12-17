--!strict
-- InputObject.Position and GuiObject.AbsolutePosition share the same origin.
-- Slots are one-based. "off" is only the vault's page offset.
local Grid = { step = 59 }

function Grid.cell(px: number, py: number, left: number, top: number, width: number, height: number,
	cols: number, rows: number, off: number): (number?, number?)
	local x, y = px - left, py - top
	if x < 0 or y < 0 or x >= width or y >= height then
		return nil, nil
	end
	return math.floor(x * cols / width) + 1, math.floor(y * rows / height) + 1 + off
end

-- Tiles and the drag preview are siblings in the same scaled grid.
function Grid.rect(x: number, y: number, w: number, h: number, off: number): (number, number, number, number)
	local step = Grid.step
	return (x - 1) * step + 1, (y - off - 1) * step + 1, w * step - 3, h * step - 3
end

-- Display only. Sale values always remain the original item price.
function Grid.unitValue(it:{value:number, w:number, h:number}):number
    return math.floor(it.value/(it.w*it.h)+0.5)
end

type Tile = {x:number,y:number,w:number,h:number,value:number}

-- Returns zero if clear, the index if exactly one item is in the way,
-- or nil when the rectangle touches multiple items.
local function blocker(items:{Tile},x:number,y:number,w:number,h:number):number?
    local hit=0
    for i,it in ipairs(items) do
        if x<it.x+it.w and x+w>it.x and y<it.y+it.h and y+h>it.y then
            if hit~=0 then return nil end
            hit=i
        end
    end
    return hit
end

local function canProtect(safe:{Tile},it:Tile):boolean
    local w,h=it.w,it.h
    if w>2 or h>2 then return false end
    for _=1,if w==h then 1 else 2 do
        for y=1,3-h do
            for x=1,3-w do
                if blocker(safe,x,y,w,h)==0 then return true end
            end
        end
        w,h=h,w
    end
    return false
end

-- Highlight one move that creates enough contiguous space. Prefer protecting
-- the most valuable item, and never suggest a sale or a discard.
function Grid.suggest(bag:{Tile},rows:number,safe:{Tile},incoming:Tile):number?
    local best:number?=nil
    local w,h=incoming.w,incoming.h
    for _=1,if w==h then 1 else 2 do
        for y=1,rows-h+1 do
            for x=1,7-w do
                local index=blocker(bag,x,y,w,h)
                if index==0 then return nil end
                if index and (not best or bag[index].value>bag[best].value) and canProtect(safe,bag[index]) then
                    best=index
                end
            end
        end
        w,h=h,w
    end
    return best
end

return Grid
