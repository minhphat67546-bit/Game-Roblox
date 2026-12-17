--!strict
-- One race per player. All timestamps are supplied by the server.
local Race = {}

export type State = {
	total: number,
	checkpoint: number,
	started: number?,
	finished: number?,
	best: number?,
}

function Race.new(total: number): State
	assert(total >= 1 and total % 1 == 0, "Expected a positive gate count")
	return { total = total, checkpoint = 0, started = nil, finished = nil, best = nil }
end

function Race.start(state: State, now: number): boolean
	if state.started then
		return false
	end
	state.started = now
	return true
end

function Race.reach(state: State, gate: number, now: number): boolean
	local start = state.started
	if not start or state.finished or gate ~= state.checkpoint + 1 or now < start then
		return false
	end
	state.checkpoint = gate
	if gate == state.total then
		local duration = now - start
		state.finished = duration
		state.best = math.min(state.best or duration, duration)
	end
	return true
end

function Race.replay(state: State): boolean
	if not state.finished then
		return false
	end
	state.started = nil
	state.finished = nil
	state.checkpoint = 0
	return true
end

return Race
