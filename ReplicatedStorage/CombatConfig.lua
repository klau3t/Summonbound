--[[
	CombatConfig  -  ModuleScript  (ReplicatedStorage)

	Every number of the fight system. Nothing uses it in the live game yet.
]]

local CombatConfig = {}

-- DamageFormula: no single hit does more than this
CombatConfig.MaxDamage = 1e12

------------------------------------------------------------------
-- UNIT STATS (UnitStats)
------------------------------------------------------------------
-- Health and Damage of a level 0 unit, by rarity. All are STARTER NUMBERS.
CombatConfig.BaseStats = {
	Common    = { Health = 500,  Damage = 50 },
	Uncommon  = { Health = 650,  Damage = 65 },
	Rare      = { Health = 850,  Damage = 85 },
	Epic      = { Health = 1100, Damage = 110 },
	Legendary = { Health = 1450, Damage = 145 },
	Mythical  = { Health = 1900, Damage = 190 },
	Uber      = { Health = 2500, Damage = 250 },
	Unknown   = { Health = 3200, Damage = 320 },
}
CombatConfig.BaseStats.Mythic = CombatConfig.BaseStats.Mythical -- the older name

CombatConfig.GrowthPerLevel = 5     -- percent of the base per level. STARTER NUMBER
CombatConfig.MoveSpeed   = 16       -- studs per second, Roblox's normal speed
CombatConfig.AttackSpeed = 1        -- basic attacks: 1 is normal speed, 2 is twice as fast. STARTER NUMBER
CombatConfig.CritChance  = 5        -- percent. STARTER NUMBER
CombatConfig.CritDamage  = 50       -- extra percent on a crit. STARTER NUMBER
CombatConfig.MaxCooldownReduction = 50 -- percent, however many traits. STARTER NUMBER

------------------------------------------------------------------
-- ABILITY SLOTS (AbilitySlots)
------------------------------------------------------------------
-- key (Enum.KeyCode name) -> slot. 5 is the ultimate.
CombatConfig.Keys = {
	One = 1, Two = 2, Three = 3, Four = 4, Five = 5,
	Q = "Dash", F = "Block", Z = "Assist1", X = "Assist2",
}
-- moves every unit has, with their cooldown in seconds. STARTER NUMBERS
CombatConfig.CommonMoves = { Dash = 2, Block = 1, Assist1 = 20, Assist2 = 20 }

-- InputBuffer: a press this many seconds before a move ends still counts
CombatConfig.InputBuffer = 0.15

return CombatConfig
