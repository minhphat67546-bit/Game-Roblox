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

return Grid
