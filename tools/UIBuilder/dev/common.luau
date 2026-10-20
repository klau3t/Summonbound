local function unit(id, name, rarity, level)
	return { Class = "Unit", Schema = 1, Id = id, Name = name, Rarity = rarity, Level = level, XP = 120,
		BasePower = 120, PowerPerLevel = 15, MaxLevel = 100, Element = "Fire", Amount = 1,
		Abilities = {}, Passives = {}, RolledPassives = {}, EquippedCosmetics = {}, EvolutionStage = 0,
		Locked = false, Tradeable = true, Favorite = false, Icon = "", Description = "A test unit." }
end
UNITS = {
	unit("u1", "Flame Ronin", "Legendary", 42), unit("u2", "Flame Shogun", "Mythical", 60),
	unit("u3", "Uber dude", "Uber", 15), unit("u4", "epic dude", "Epic", 33), unit("u5", "Flame Ninja", "Rare", 27),
	unit("u6", "???", "Unknown", 1), unit("u7", "noob", "Uncommon", 8), unit("u8", "Ember Rookie", "Common", 3),
	unit("u9", "Ember Rookie", "Common", 1), unit("u10", "Flame Ninja", "Rare", 12),
	unit("u11", "noob", "Uncommon", 2), unit("u12", "epic dude", "Epic", 9),
}
ITEMS = {
	{ Class = "Item", Schema = 1, Id = "i1", Name = "XP Crystal", Rarity = "Rare", Amount = 5, FeedXP = 100, Consumable = true, Uses = 1, Icon = "", Description = "" },
	{ Class = "Item", Schema = 1, Id = "i2", Name = "XP Shard", Rarity = "Common", Amount = 12, FeedXP = 25, Consumable = true, Uses = 1, Icon = "", Description = "" },
}
COSMETICS = {
	{ Class = "Cosmetic", Schema = 1, Id = "c1", Name = "Neon Visor", Rarity = "Epic", Slot = "Accessory", Equipped = false, Icon = "", Description = "" },
}
function BOOT()
	RUN_SCRIPT("StarterPlayer/StarterPlayerScripts/GameMenus/init.client.lua", MOCK.gameMenus)
	FRAMES(5)
	FIRE_REMOTE("InventoryUpdate", "Units", UNITS)
	FIRE_REMOTE("InventoryUpdate", "Items", ITEMS)
	FIRE_REMOTE("InventoryUpdate", "Cosmetics", COSMETICS)
	FIRE_REMOTE("EquippedSlotsUpdate", { UNITS[1], UNITS[4] })
	FRAMES(30)
end
