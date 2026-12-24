--[[
	UnitStats  -  ModuleScript  (ReplicatedStorage)

	The fight stats of a unit, from its rarity, level and traits:
	    (base x level growth) x traits
	The numbers are in CombatConfig.

	    UnitStats.get(unit) --> { Health, Damage, MoveSpeed, AttackSpeed,
	                              CritChance, CritDamage, CooldownReduction }

	Works on Unit objects and on raw saved units, also old ones with missing fields.
	CritChance, CritDamage and CooldownReduction are percent.
]]

local CombatConfig = require(script.Parent:WaitForChild("CombatConfig"))
local PassiveStats = require(script.Parent:WaitForChild("PassiveStats"))

local UnitStats = {}

function UnitStats.get(unit)
	local base = CombatConfig.BaseStats[unit.Rarity] or CombatConfig.BaseStats.Common
	local level = math.max(0, math.floor(tonumber(unit.Level) or 0))
	local growth = 1 + level * CombatConfig.GrowthPerLevel / 100
	local traits = PassiveStats.getTotals(unit)
	return {
		Health = math.round(base.Health * growth),
		Damage = math.round(base.Damage * growth * (1 + traits.Power / 100)),
		MoveSpeed = CombatConfig.MoveSpeed + traits.MoveSpeed,
		AttackSpeed = CombatConfig.AttackSpeed, -- no trait changes it
		CritChance = math.min(100, CombatConfig.CritChance + traits.CritChance),
		CritDamage = CombatConfig.CritDamage + traits.CritDamage,
		CooldownReduction = math.min(CombatConfig.MaxCooldownReduction, traits.CooldownReduction),
	}
end

return UnitStats
