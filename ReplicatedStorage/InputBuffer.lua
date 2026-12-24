--[[
	InputBuffer  -  ModuleScript  (ReplicatedStorage)

	A press in the last moment of a move still counts: it happens as soon as the move ends.
	The time is CombatConfig.InputBuffer.

	    local buffer = InputBuffer.new()
	    buffer:start(now, seconds)      a move starts and takes this long
	    buffer:press(slot, now)         true: do it now. false: kept for later, or too early
	    buffer:take(now)                the kept slot once the move is over (then it is gone), or nil
]]

local CombatConfig = require(script.Parent:WaitForChild("CombatConfig"))

local InputBuffer = {}
InputBuffer.__index = InputBuffer

local ROUNDING = 1e-6

function InputBuffer.new()
	return setmetatable({ endsAt = 0, kept = nil }, InputBuffer)
end

function InputBuffer:start(now, seconds)
	self.endsAt = now + seconds
	self.kept = nil
end

function InputBuffer:press(slot, now)
	if now >= self.endsAt then
		self.kept = nil
		return true
	end
	if self.endsAt - now <= CombatConfig.InputBuffer + ROUNDING then
		self.kept = slot -- the last press wins
	end
	return false
end

function InputBuffer:take(now)
	if now < self.endsAt then return nil end
	local slot = self.kept
	self.kept = nil
	return slot
end

return InputBuffer
