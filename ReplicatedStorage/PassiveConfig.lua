--[[
	PassiveConfig  -  ModuleScript  (ReplicatedStorage/PassiveConfig)

	Shared by the server (rolling) and the client (display).

	Units of Legendary rarity and above have passive slots. Each slot holds
	one ROLLED passive. A rolled passive is stored as just:
		{ Id = "brutality", Grade = "S" }
	Everything else (name, rarity, stat, value) is looked up from this file,
	so balance changes here apply to units that already rolled.

	PASSIVES
	  Every passive is UNIQUE: it has its own rarity and dictates one stat.
	  No two passives share a rarity.

	GRADES
	  Each roll also gets a letter grade D, C, B, A or S. The grade decides
	  how strong that passive's stat bonus is (see each passive's Values).

	Stats are either a percentage (Flat = false) or a flat amount (Flat = true).
]]

local PassiveConfig = {}

------------------------------------------------------------------
-- LOCATION
------------------------------------------------------------------
PassiveConfig.PadName        = "PassivePad"  -- Part in Workspace
PassiveConfig.MaxPadDistance = 45            -- studs; server rejects rolls from farther away

------------------------------------------------------------------
-- COST
------------------------------------------------------------------
PassiveConfig.Currency        = "Gems"
PassiveConfig.RollCostPerSlot = 75           -- gems per slot rolled

-- Keeping (locking) traits also costs COINS, and every extra lock costs more:
-- the Nth locked trait costs LockCoinBase * LockCoinGrowth^(N-1).
-- With 500 and 2: 1 lock = 500, 2 locks = 1,500 total, 3 locks = 3,500, 4 locks = 7,500.
PassiveConfig.LockCurrency   = "Coins"
PassiveConfig.LockCoinBase   = 500
PassiveConfig.LockCoinGrowth = 2

------------------------------------------------------------------
-- SLOTS PER UNIT RARITY  (anything not listed has 0 slots)
------------------------------------------------------------------
PassiveConfig.SlotsByRarity = {
	Legendary = 1,
	Mythical  = 2,
	Mythic    = 2,
	Uber      = 3,
	Unknown   = 4,
}

------------------------------------------------------------------
-- STATS
-- Flat = true  -> added as a flat amount   (shown "+2 Move Speed")
-- Flat = false -> a percentage             (shown "+12% Power")
------------------------------------------------------------------
PassiveConfig.Stats = {
	{ Id = "Power",             Label = "Power",       Flat = false },
	{ Id = "CritChance",        Label = "Crit Chance", Flat = false },
	{ Id = "CritDamage",        Label = "Crit Damage", Flat = false },
	{ Id = "CooldownReduction", Label = "Cooldown",    Flat = false },
	{ Id = "MoveSpeed",         Label = "Move Speed",  Flat = true  }, -- studs/sec added to WalkSpeed
	{ Id = "XPBoost",           Label = "XP Gain",     Flat = false },
}

------------------------------------------------------------------
-- GRADES  (low -> high). Weight = relative chance of rolling it.
------------------------------------------------------------------
PassiveConfig.Grades = {
	{ Name = "D", Weight = 40, Color = Color3.fromRGB(160, 160, 170) },
	{ Name = "C", Weight = 30, Color = Color3.fromRGB(110, 240, 140) },
	{ Name = "B", Weight = 18, Color = Color3.fromRGB(90, 170, 255) },
	{ Name = "A", Weight = 9,  Color = Color3.fromRGB(200, 120, 255) },
	{ Name = "S", Weight = 3,  Color = Color3.fromRGB(255, 215, 90) },
}

------------------------------------------------------------------
-- PASSIVES  (one per rarity, each dictating one stat)
-- Weight = relative chance of rolling this passive.
-- Values = the stat bonus for each letter grade.
------------------------------------------------------------------
PassiveConfig.Passives = {
	{ Id = "scholar",   Name = "Scholar",   Rarity = "Common",    Weight = 45,  Stat = "XPBoost",
	  Values = { D = 3,   C = 5,   B = 8,   A = 12, S = 16 } },

	{ Id = "swift",     Name = "Swift",     Rarity = "Uncommon",  Weight = 28,  Stat = "MoveSpeed",
	  Values = { D = 1,   C = 1.5, B = 2,   A = 3,  S = 4 } },

	{ Id = "haste",     Name = "Haste",     Rarity = "Rare",      Weight = 15,  Stat = "CooldownReduction",
	  Values = { D = 2,   C = 4,   B = 6,   A = 9,  S = 12 } },

	{ Id = "precision", Name = "Precision", Rarity = "Epic",      Weight = 8,   Stat = "CritChance",
	  Values = { D = 2,   C = 4,   B = 6,   A = 9,  S = 12 } },

	{ Id = "ruthless",  Name = "Ruthless",  Rarity = "Legendary", Weight = 3.5, Stat = "CritDamage",
	  Values = { D = 6,   C = 10,  B = 15,  A = 22, S = 30 } },

	{ Id = "brutality", Name = "Brutality", Rarity = "Mythical",  Weight = 0.5, Stat = "Power",
	  Values = { D = 4,   C = 7,   B = 11,  A = 16, S = 22 } },
}

------------------------------------------------------------------
-- LOOKUPS
------------------------------------------------------------------
PassiveConfig.StatById = {}
for _, stat in ipairs(PassiveConfig.Stats) do
	PassiveConfig.StatById[stat.Id] = stat
end

PassiveConfig.GradeByName = {}
for _, grade in ipairs(PassiveConfig.Grades) do
	PassiveConfig.GradeByName[grade.Name] = grade
end

PassiveConfig.PassiveById = {}
PassiveConfig.RarityOrder = {}   -- rarity names in catalog order (low -> high)
for _, passive in ipairs(PassiveConfig.Passives) do
	PassiveConfig.PassiveById[passive.Id] = passive
	table.insert(PassiveConfig.RarityOrder, passive.Rarity)
end

------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------
function PassiveConfig.getSlots(rarity)
	return PassiveConfig.SlotsByRarity[rarity] or 0
end

function PassiveConfig.getRollCost(slotsRolled)
	return PassiveConfig.RollCostPerSlot * math.max(0, slotsRolled or 0)
end

-- Total coins to roll while keeping `lockedCount` traits locked.
function PassiveConfig.getLockCost(lockedCount)
	local total = 0
	for n = 1, math.max(0, lockedCount or 0) do
		total += PassiveConfig.LockCoinBase * (PassiveConfig.LockCoinGrowth ^ (n - 1))
	end
	return math.floor(total + 0.5)
end

-- Stat bonus for a passive at a letter grade, or nil if either is unknown.
function PassiveConfig.getValue(passiveId, grade)
	local def = PassiveConfig.PassiveById[passiveId]
	if not def then return nil end
	return def.Values[grade]
end

function PassiveConfig.getGradeColor(grade)
	local g = PassiveConfig.GradeByName[grade]
	return g and g.Color or Color3.fromRGB(200, 200, 200)
end

return PassiveConfig
