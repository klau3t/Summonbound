--[[
	ItemDatabase  -  ModuleScript  (ReplicatedStorage)

	Catalog of every non-unit item that exists in the game. Referenced
	by name when granting items (from quests, drops, evolution rewards,
	etc.) and when matching evolution requirements.

	Each entry:
		Name         string (unique, referenced by evolution configs)
		Rarity       string (matches MenuConfig.RarityColors)
		Description  string
		Icon         (filled in from AssetIds.Items[Name], see below)
		Amount       number  (default stack size when granted)
		Consumable   boolean (true = gone after one use)
		Uses         number
		Effect       string  (display only; gameplay logic reads it separately)
		FeedXP       number  (XP granted when used as feed fodder)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local ItemDatabase = {}

ItemDatabase.Items = {
	{
		Name = "XP Crystal",
		Rarity = "Rare",
		Description = "Feed to a unit to grant XP.",
		Amount = 1,
		Consumable = true,
		Uses = 1,
		Effect = "+250 XP",
		FeedXP = 250,
	},
	{
		Name = "XP Shard",
		Rarity = "Common",
		Description = "A small amount of XP.",
		Amount = 1,
		Consumable = true,
		Uses = 1,
		Effect = "+60 XP",
		FeedXP = 60,
	},
	{
		Name = "XP Core",
		Rarity = "Epic",
		Description = "A dense core of pure experience.",
		Amount = 1,
		Consumable = true,
		Uses = 1,
		Effect = "+10000 XP",
		FeedXP = 10000,
	},
}

-- Fill in every item's Icon from ReplicatedStorage/AssetIds (Items["<exact Name>"]).
for _, item in ipairs(ItemDatabase.Items) do
	local central = AssetIds.Items[item.Name]
	if type(central) == "string" and central ~= "" then
		item.Icon = central
	else
		item.Icon = item.Icon or ""
	end
end

-- Look up an item template by exact Name. Returns the template table,
-- or nil if not found.
function ItemDatabase.getByName(name)
	if type(name) ~= "string" then return nil end
	for _, item in ipairs(ItemDatabase.Items) do
		if item.Name == name then
			return item
		end
	end
	return nil
end

-- Return all items with the given rarity.
function ItemDatabase.getByRarity(rarity)
	local out = {}
	for _, item in ipairs(ItemDatabase.Items) do
		if item.Rarity == rarity then
			table.insert(out, item)
		end
	end
	return out
end

return ItemDatabase
