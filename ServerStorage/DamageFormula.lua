--[[
	DamageFormula  -  ModuleScript  (ServerStorage)

	The one place that works out how much damage a hit does:

	    move power x unit damage x element x crit x bonuses

	    DamageFormula.calculate({
	        Power      = 120,   -- the move's power in percent of the unit's damage
	        Damage     = 80,    -- the unit's Damage (UnitStats)
	        Element    = 1,     -- multiplier for strong / weak, 1 when left out
	        Crit       = true,  -- did it crit?
	        CritDamage = 50,    -- extra percent on a crit (UnitStats)
	        Bonuses    = { { Kind = "Buff", Percent = 20 }, ... },
	    })  -->  a whole number, 0 or more

	Bonuses of the same Kind add up, different Kinds multiply: two Buffs of 20% and a 10%
	Weakness give 1.4 x 1.1. A negative Percent lowers the damage, down to nothing.
	Percent traits are already in the unit's own stats, so don't pass them again.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))

local DamageFormula = {}

function DamageFormula.calculate(hit)
	local damage = hit.Power / 100 * hit.Damage * (hit.Element or 1)
	if hit.Crit then damage *= 1 + (hit.CritDamage or 0) / 100 end

	local kinds = {}
	for _, bonus in ipairs(hit.Bonuses or {}) do
		kinds[bonus.Kind] = (kinds[bonus.Kind] or 0) + bonus.Percent
	end
	for _, percent in pairs(kinds) do
		damage *= math.max(0, 1 + percent / 100)
	end

	if not (damage > 0) then return 0 end -- also catches "not a number"
	return math.clamp(math.round(damage), 1, CombatConfig.MaxDamage)
end

return DamageFormula
