-- Saved units, items and cosmetics are still there after leaving and joining again,
-- and very old saves still load (ServerStorage/PlayerDataStore).
DATASTORES.data.PlayerData_v1 = {
	-- schema 0 save: no version, old evolution fields, number slot keys
	player_2 = { Currencies = { Gems = 5 }, EquippedSlots = { [2] = "old" }, Inventory = { Units = {
		{ Class = "Unit", Id = "old", Name = "Flame Ronin", Rarity = "Legendary", Level = 9, EvolvesTo = "Flame Shogun", EvolvesAt = 60 },
		"broken",
	} } },
}
local a, b = SERVER("job-a"), SERVER("job-b")
a.run("PlayerDataServer")
b.run("PlayerDataServer")

local p = a.join(1)
PASS_TIME(1)
local Items = a.module("ItemServer")
Items.grantUnit(p, a.module("UnitDatabase").getTemplateByName("Flame Ronin"))
Items.grantItem(p, "XP Crystal", 3)
Items.grantCosmetic(p, a.module("CosmeticDatabase").Cosmetics[1].Name)
local before = a.module("PlayerDataStore").get(p)
before.Inventory.Units[1].Level = 12
before.EquippedSlots[3] = before.Inventory.Units[1].Id
local unitId = before.Inventory.Units[1].Id
a.leave(p)
PASS_TIME(2)

local p2 = b.join(1)
PASS_TIME(1)
local d = b.module("PlayerDataStore").get(p2)
CHECK(#d.Inventory.Units == 1 and d.Inventory.Units[1].Id == unitId and d.Inventory.Units[1].Level == 12, "the unit is still there")
CHECK(#d.Inventory.Items == 1 and d.Inventory.Items[1].Amount == 3, "the item stack is still there")
CHECK(#d.Inventory.Cosmetics == 1, "the cosmetic is still there")
CHECK(d.EquippedSlots[3] == unitId, "it is still equipped")
CHECK(d.Currencies.Gems == 700, "currency is still there")

local old = b.module("PlayerDataStore").get((function() local q = b.join(2) PASS_TIME(1) return q end)())
CHECK(#old.Inventory.Units == 1, "the old unit loads, the broken entry is dropped")
CHECK(old.Inventory.Units[1].Level == 9 and old.Inventory.Units[1].Evolution.ToTemplate == "Flame Shogun", "old evolution fields are converted")
CHECK(old.EquippedSlots[2] == "old" and old.Currencies.Gems == 5 and old.Currencies.Coins == 0, "slots and currencies load")
CHECK(#old.Inventory.Items == 0 and #old.Inventory.Cosmetics == 0, "missing tabs are created")
REPORT()
