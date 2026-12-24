-- Unit stats go up with level and rarity, traits count, and old saved units work.
local s = SERVER("job")
local get = s.module("UnitStats").get
local Config = s.module("CombatConfig")
local order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Uber", "Unknown" }
for i, rarity in ipairs(order) do
	local low, high = get({ Rarity = rarity, Level = 1 }), get({ Rarity = rarity, Level = 100 })
	CHECK(high.Health > low.Health and high.Damage > low.Damage, rarity .. " grows with level")
	if i > 1 then
		local before = get({ Rarity = order[i - 1], Level = 1 })
		CHECK(low.Health > before.Health and low.Damage > before.Damage, rarity .. " beats " .. order[i - 1])
	end
end
CHECK(get({ Rarity = "Common", Level = 20 }).Damage == 100, "20 levels of 5% doubles the damage")

-- every unit template has a rarity with stats
for _, pool in pairs(s.module("UnitDatabase")) do
	for _, unit in ipairs(type(pool) == "table" and pool or {}) do
		CHECK(Config.BaseStats[unit.Rarity], tostring(unit.Name) .. " has base stats")
	end
end

local plain = get({ Rarity = "Unknown", Level = 0 })
local traits = get({ Rarity = "Unknown", Level = 0, RolledPassives = {
	{ Id = "brutality", Grade = "S" }, { Id = "swift", Grade = "S" }, { Id = "precision", Grade = "S" },
	{ Id = "ruthless", Grade = "S" }, { Id = "haste", Grade = "S" },
} })
CHECK(traits.Damage == math.round(plain.Damage * 1.22) and traits.Health == plain.Health, "the Power trait raises damage")
CHECK(traits.MoveSpeed == 20 and traits.CritChance == 17 and traits.CritDamage == 80 and traits.CooldownReduction == 12, "the other traits")
local haste = {}
for i = 1, 5 do haste[i] = { Id = "haste", Grade = "S" } end
CHECK(get({ Rarity = "Unknown", RolledPassives = haste }).CooldownReduction == Config.MaxCooldownReduction, "cooldown traits have a limit")

-- old saves: no level, old trait format, old rarity name, or nothing at all
local old = get({ Name = "Old", Rarity = "Mythic", RolledPassives = { { Stat = "Power", Value = 12.5 } } })
CHECK(old.Damage == Config.BaseStats.Mythical.Damage and old.Health == Config.BaseStats.Mythical.Health, "an old saved unit works")
CHECK(get({}).Health == Config.BaseStats.Common.Health and get({ Level = "7" }).Health > get({}).Health, "missing fields work")
CHECK(get({ Level = -5 }).Health == Config.BaseStats.Common.Health, "a bad level counts as 0")
REPORT()
