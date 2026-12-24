-- Feeding: no XP is lost or made up, a stack counts whole, favorites stay, and levels stop
-- at the unit's highest level.
local s = SERVER("job")
s.run("PlayerDataServer")
s.run("InventoryServer")
local p = s.join(1)
PASS_TIME(1)
local data = s.module("PlayerDataStore").get(p)
local XPCurve, Registry = s.module("XPCurve"), s.module("ItemRegistry")
local function unit(id, level, more)
	local u = { Class = "Unit", Id = id, Name = id, Rarity = "Common", Level = level, XP = 0, MaxLevel = 100 }
	for k, v in pairs(more or {}) do u[k] = v end
	return u
end
local function spent(u) -- all the XP that went into a unit
	local total = u.XP
	for l = 0, u.Level - 1 do total += XPCurve.xpForLevel(l) end
	return total
end
local function value(item) return Registry.wrap(item):getXpValue() end
local function feed(target, ids)
	s.fire("FeedUnit", p, target, ids)
	PASS_TIME(0.5)
end

local target = unit("target", 3, { XP = 40 })
local food, rare, loved = unit("food", 5), unit("rare", 0, { Rarity = "Rare" }), unit("loved", 9, { Favorite = true })
local stack = { Class = "Item", Id = "stack", Name = "XP Crystal", Rarity = "Rare", FeedXP = 250, Amount = 4 }
data.Inventory.Units = { target, food, rare, loved }
data.Inventory.Items = { stack }
data.EquippedSlots[2] = "food"
CHECK(value(stack) == 1000, "4 crystals of 250 XP")
local want = spent(target) + value(food) + value(rare) + value(stack)
feed("target", { "food", "food", "rare", "loved", "stack", "target", "no such unit", 5 })
CHECK(spent(target) == want, "exactly the XP of what was used up, each once")
CHECK(target.XP < XPCurve.xpForLevel(target.Level), "it levels as far as the XP goes")
CHECK(#data.Inventory.Units == 2 and data.Inventory.Units[2] == loved and #data.Inventory.Items == 0, "favorites stay, the rest is used up")
CHECK(data.EquippedSlots[2] == nil, "a used up unit leaves the team")

local small = unit("small", 9, { MaxLevel = 10 })
data.Inventory.Units = { small, unit("big", 90, { Rarity = "Uber" }), unit("late", 1) }
feed("small", { "big" })
CHECK(small.Level == 10, "stops at the highest level")
feed("small", { "late" })
CHECK(#data.Inventory.Units == 2, "a unit at its highest level doesn't eat")
REPORT()
