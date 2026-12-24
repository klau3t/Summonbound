--[[
	SummonRotation  -  ModuleScript
	Deterministic hourly rotation, with a different lineup per tab.

	Tab lineups:
		Gems   -> 2 Uncommon, 2 Rare, 1 each of Epic, Legendary, Mythical, Uber, ???  (9 total)
		Coins  -> 6 Common                                  (6 total)
]]

local UnitDatabase = require(script.Parent:WaitForChild("UnitDatabase"))

local SummonRotation = {}

SummonRotation.PeriodSeconds = 60 * 60  -- 1 hour

-- Per-tab lineup composition
SummonRotation.RaritySlots = {
	Gems = {
		"Uncommon", "Uncommon",
		"Rare", "Rare",
		"Epic",
		"Legendary",
		"Mythical",
		"Uber",
		"Unknown",
	},
	Coins = {
		"Common", "Common", "Common",
		"Common", "Common", "Common",
	},
}

function SummonRotation.getRotationIndex(now)
	now = now or os.time()
	return math.floor(now / SummonRotation.PeriodSeconds)
end

function SummonRotation.getSecondsUntilNext(now)
	now = now or os.time()
	local elapsed = now % SummonRotation.PeriodSeconds
	return SummonRotation.PeriodSeconds - elapsed
end

local function makeRng(seed)
	local state = seed % 2147483647
	if state <= 0 then state = state + 2147483646 end
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

local function hashString(s)
	local h = 0
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 2147483647
	end
	return h
end

function SummonRotation.getPoolForIndex(index, tabKey)
	tabKey = tabKey or "Gems"
	local seed = (index * 1000003 + hashString(tabKey)) % 2147483647
	local rng = makeRng(seed)

	local slots = SummonRotation.RaritySlots[tabKey]
		or SummonRotation.RaritySlots.Gems

	-- Pull one candidate per slot, but avoid duplicates within the lineup
	-- by tracking which names we've already picked. If a rarity has fewer
	-- distinct units than the slots ask for, we fall back to reuse.
	local pool = {}
	local usedNames = {}
	for _, rarity in ipairs(slots) do
		local candidates = UnitDatabase.getByRarity(tabKey, rarity)
		if #candidates > 0 then
			local pick
			for _ = 1, 10 do  -- try up to 10 times to find an unused one
				local c = candidates[math.floor(rng() * #candidates) + 1]
				if not usedNames[c.Name] then
					pick = c
					break
				end
			end
			-- if all candidates were used, just pick any
			if not pick then
				pick = candidates[math.floor(rng() * #candidates) + 1]
			end
			usedNames[pick.Name] = true
			table.insert(pool, pick)
		end
	end

	-- Compute percentages from rarity weights
	local totalWeight = 0
	local weights = {}
	for i, u in ipairs(pool) do
		local w = UnitDatabase.RarityWeights[u.Rarity] or 1
		weights[i] = w
		totalWeight += w
	end
	for i, u in ipairs(pool) do
		u._rollPercent = (weights[i] / totalWeight) * 100
	end

	return pool
end

function SummonRotation.getCurrentPool(tabKey)
	local index = SummonRotation.getRotationIndex()
	return SummonRotation.getPoolForIndex(index, tabKey)
end

function SummonRotation.roll(tabKey)
	local pool = SummonRotation.getCurrentPool(tabKey)
	local totalWeight = 0
	local weights = {}
	for i, u in ipairs(pool) do
		local w = UnitDatabase.RarityWeights[u.Rarity] or 1
		weights[i] = w
		totalWeight += w
	end
	local r = math.random() * totalWeight
	local cum = 0
	for i, u in ipairs(pool) do
		cum += weights[i]
		if r <= cum then return u end
	end
	return pool[#pool]
end

return SummonRotation
