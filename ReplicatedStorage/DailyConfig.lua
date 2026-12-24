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
	Name is what the card shows. Optional: Rarity = "Epic".
	Leave Name = "" for "Not set" (nothing is given that day).

	PICTURES: never paste an id here. A currency card uses the icon from
	AssetIds.Currencies, an item / unit / cosmetic card uses its own icon from AssetIds,
	and AssetIds.DailyRewards[day] (optional) overrides the picture for that day.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local DailyConfig = {
	Cooldown = 24 * 60 * 60,   -- seconds between claims
	Rewards = {
		[1] = { Name = "100 Coins" },
		[2] = { Name = "25 Gems" },        -- STARTER NUMBER (days 2 to 7)
		[3] = { Name = "2x XP Crystal" },
		[4] = { Name = "500 Coins" },
		[5] = { Name = "2 Tickets" },
		[6] = { Name = "75 Gems" },
		[7] = { Name = "300 Gems" },
	},
}

-- AssetIds.DailyRewards[day] (when set) is that day's picture.
for day, reward in pairs(DailyConfig.Rewards) do
	local art = AssetIds.DailyRewards[day]
	if type(art) == "string" and art ~= "" then
		if type(reward) == "string" then
			DailyConfig.Rewards[day] = { Name = reward, Icon = art }
		elseif type(reward) == "table" then
			reward.Icon = art
		end
	end
end

return DailyConfig
