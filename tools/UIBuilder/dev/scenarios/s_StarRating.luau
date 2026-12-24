-- Star rating: the time decides the stars, and each star pays once per level.
local s = SERVER("job")
local Stars = s.module("StarRating")
local times = { 300, 240, 180 }
for seconds, stars in pairs({ [301] = 0, [300] = 1, [241] = 1, [240] = 2, [181] = 2, [180] = 3, [1] = 3 }) do
	CHECK(Stars.getStars(seconds, times) == stars, seconds .. " seconds is " .. stars .. " stars")
end
CHECK(Stars.getStars(0, times) == 0 and Stars.getStars(-5, times) == 0 and Stars.getStars(0 / 0, times) == 0, "an impossible time gets nothing")
CHECK(Stars.getStars(10, {}) == 0, "no star times, no stars")

-- play a level many times, like a match would
local best, paid = 0, {}
local function play(seconds)
	local stars = Stars.getStars(seconds, times)
	local new = Stars.getNew(stars, best)
	best = math.max(best, stars)
	for _, n in ipairs(new) do paid[n] = (paid[n] or 0) + 1 end
	return table.concat(new, ",")
end
CHECK(play(290) == "1", "the first star")
CHECK(play(290) == "" and play(400) == "", "a replay pays nothing")
CHECK(play(170) == "2,3", "a better time pays only the new stars")
CHECK(play(100) == "" and play(290) == "" and play(200) == "", "nothing left to pay")
for n = 1, 3 do CHECK(paid[n] == 1, "star " .. n .. " paid once") end
CHECK(#Stars.getNew(3, nil) == 3, "a player without a saved best")

for _, tab in ipairs(s.module("StageConfig").Tabs) do
	for _, world in ipairs(tab.Worlds) do
		for _, level in ipairs(world.Levels) do
			CHECK(type(level.StarTimes) == "table" and Stars.getStars(60, level.StarTimes) == 0, level.Id .. " has empty star times")
		end
	end
end
REPORT()
