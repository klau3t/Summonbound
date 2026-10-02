--[[
	RateLimiter  -  ModuleScript  (ServerStorage)
	Simple token-bucket rate limiter, keyed by (player, action).

	Usage:
		local ok = RateLimiter.hit(player, "SummonUnit", 0.5)
		if not ok then return end
]]

local RateLimiter = {}

local buckets = {}    -- [player] = { [action] = lastHitTime }

function RateLimiter.hit(player, action, minInterval)
	minInterval = minInterval or 0.25
	local pb = buckets[player]
	if not pb then
		pb = {}
		buckets[player] = pb
	end
	local now = os.clock()
	local last = pb[action]
	if last and (now - last) < minInterval then
		return false
	end
	pb[action] = now
	return true
end

function RateLimiter.clear(player)
	buckets[player] = nil
end

return RateLimiter
