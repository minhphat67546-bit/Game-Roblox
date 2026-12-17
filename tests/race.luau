--!strict
local Race = require("../src/server/Race")

local a = Race.new(3)
local b = Race.new(3)
assert(not Race.reach(a, 1, 10))
assert(Race.start(a, 10))
assert(not Race.start(a, 15) and a.started == 10)
assert(not Race.reach(a, 1, 9))
assert(not Race.reach(a, 2, 15))
assert(Race.reach(a, 1, 16))
assert(not Race.reach(a, 1, 17))
assert(not Race.replay(a) and a.checkpoint == 1)
assert(b.checkpoint == 0 and not b.started)
assert(Race.reach(a, 2, 22) and not a.finished)
assert(Race.reach(a, 3, 32.5))
assert(a.finished == 22.5 and a.best == 22.5)
assert(not Race.reach(a, 4, 40))
print("PASS: start, ordering, player isolation and finish")

for _, duration in { 30, 20, 25 } do
	local previous = a.best
	assert(Race.replay(a))
	assert(not a.started and a.checkpoint == 0 and not a.finished and previous == a.best)
	assert(Race.start(a, 50))
	for gate = 1, 3 do
		assert(Race.reach(a, gate, 50 + duration * gate / 3))
	end
	assert(a.finished == duration and a.best == math.min(previous :: number, duration))
end
print("PASS: replay and personal best")
