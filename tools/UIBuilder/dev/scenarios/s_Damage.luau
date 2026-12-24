-- The damage formula: each part on its own, together, zero and very big numbers.
local s = SERVER("job")
local calculate = s.module("DamageFormula").calculate
local MAX = s.module("CombatConfig").MaxDamage
local function hit(changes)
	local h = { Power = 100, Damage = 200 }
	for k, v in pairs(changes or {}) do h[k] = v end
	return calculate(h)
end
CHECK(hit() == 200, "100% power is the unit's damage")
CHECK(hit({ Power = 150 }) == 300, "move power")
CHECK(hit({ Damage = 50 }) == 50, "unit damage")
CHECK(hit({ Element = 1.5 }) == 300 and hit({ Element = 0.5 }) == 100, "element")
CHECK(hit({ Crit = true, CritDamage = 50 }) == 300 and hit({ CritDamage = 50 }) == 200, "crit only counts on a crit")
CHECK(hit({ Bonuses = { { Kind = "Buff", Percent = 20 }, { Kind = "Buff", Percent = 30 } } }) == 300, "the same kind adds up")
CHECK(hit({ Bonuses = { { Kind = "Buff", Percent = 50 }, { Kind = "Weakness", Percent = 100 } } }) == 600, "different kinds multiply")
CHECK(hit({ Bonuses = { { Kind = "Shield", Percent = -150 }, { Kind = "Armor", Percent = -150 } } }) == 0, "never below zero")
CHECK(hit({ Power = 120, Element = 2, Crit = true, CritDamage = 100, Bonuses = { { Kind = "Buff", Percent = 25 } } }) == 1200, "all together")

for _, part in ipairs({ "Power", "Damage", "Element" }) do CHECK(hit({ [part] = 0 }) == 0, "zero " .. part) end
CHECK(hit({ Damage = 0.01 }) == 1, "a hit that does something does at least 1")
CHECK(hit({ Damage = 1e300, Power = 1e300 }) == MAX and hit({ Damage = math.huge }) == MAX, "very big numbers stop at the limit")
CHECK(hit({ Damage = math.huge, Power = 0 }) == 0 and hit({ Damage = 0 / 0 }) == 0, "never 'not a number'")
REPORT()
