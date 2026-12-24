--[[
	StarRating  -  ModuleScript  (ReplicatedStorage)

	Stars for beating a level fast. A level's StarTimes (StageConfig) are the slowest times in
	seconds for 1, 2 and 3 stars, like { 300, 240, 180 }. An empty list gives no stars.

	    StarRating.getStars(seconds, starTimes)   --> 0 to 3
	    StarRating.getNew(stars, best)            --> the stars to pay now, like { 2, 3 }
	        best: the most stars this player had on this level before (0 at first)

	Each star pays once per level. Save the higher of stars and best before paying.
]]

local StarRating = {}

StarRating.Max = 3

function StarRating.getStars(seconds, starTimes)
	local stars = 0
	for n = 1, StarRating.Max do
		-- also false for a time that is "not a number"
		if not (starTimes[n] and seconds > 0 and seconds <= starTimes[n]) then break end
		stars = n
	end
	return stars
end

function StarRating.getNew(stars, best)
	local new = {}
	for n = (best or 0) + 1, stars do table.insert(new, n) end
	return new
end

return StarRating
