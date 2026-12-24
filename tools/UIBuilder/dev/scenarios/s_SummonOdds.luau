-- 1,000,000 real gem rolls against the chances the menu shows (10,000 coin rolls: those are
-- all Common). A rarity passes
-- when it is within 5 standard deviations, which a fair roll misses once in a million times.
local s = SERVER("job")
local Rotation = s.module("SummonRotation")
math.randomseed(20260101)
for tab, ROLLS in pairs({ Gems = 1000000, Coins = 10000 }) do
	local pool = Rotation.getCurrentPool(tab)
	local shown, sum, count = {}, 0, {}
	for _, unit in ipairs(pool) do
		shown[unit.Rarity] = (shown[unit.Rarity] or 0) + unit._rollPercent
		sum += unit._rollPercent
	end
	CHECK(math.abs(sum - 100) < 1e-6, tab .. ": the chances add up to 100%")
	for _ = 1, ROLLS do
		local rarity = Rotation.roll(tab).Rarity
		count[rarity] = (count[rarity] or 0) + 1
	end
	for rarity, percent in pairs(shown) do
		local want = ROLLS * percent / 100
		local got = count[rarity] or 0
		CHECK(math.abs(got - want) <= 5 * math.sqrt(want * (1 - percent / 100)) + 1,
			string.format("%s %s: %d rolls, expected about %d", tab, rarity, got, want))
	end
	for rarity in pairs(count) do CHECK(shown[rarity], tab .. " never gives a rarity it doesn't show: " .. rarity) end
end
REPORT()
