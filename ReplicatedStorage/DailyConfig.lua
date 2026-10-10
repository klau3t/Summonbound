--[[
	DailyConfig  -  ModuleScript  (ReplicatedStorage)

	The 7 daily rewards. The SERVER gives exactly what is written here and the
	menu shows the same list, so what the card says is what you get.

	Each day is { Name = "..." } where Name is one of:
	    "100 Coins"  /  "5 Gems"  /  "2 Tickets"     currency (a number then the currency)
	    "3x XP Crystal"  /  "XP Crystal x3"          an item from ItemDatabase
	    "Some Unit Name"                             a unit from UnitDatabase
	    "Some Cosmetic Name"                         a cosmetic from CosmeticDatabase
	Or give several things at once with a Rewards list:
	    { Name = "Starter Pack", Rewards = { "500 Coins", "2x XP Crystal" } }
	Name is what the card shows. Optional: Icon = "rbxassetid://123", Rarity = "Epic".
	Leave Name = "" for "Not set" (nothing is given that day).
]]

return {
	Cooldown = 24 * 60 * 60,   -- seconds between claims
	Rewards = {
		[1] = { Name = "100 Coins" },
		[2] = { Name = "" },
		[3] = { Name = "" },
		[4] = { Name = "" },
		[5] = { Name = "" },
		[6] = { Name = "" },
		[7] = { Name = "" },
	},
}
