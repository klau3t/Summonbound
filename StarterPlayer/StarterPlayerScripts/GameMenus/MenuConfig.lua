--[[
	MENU CONFIG  -  ModuleScript  (child of the GameMenus LocalScript)

	Static, non-inventory configuration.

	NOTE: The player's actual inventory (units, items, cosmetics) is
	owned by the server — see ServerStorage/PlayerDataStore. The
	inventory tab names below are just labels the UI uses to organize
	what the server sends. Do NOT add items to Config.Inventory.Tabs[*].Items;
	they will be overwritten on join by the server's InventoryUpdate.

	FORMAT REFERENCE
	----------------------------------------------------------------------------------
	PLAY LEVEL   { Name = "", Difficulty = "", Description = "", Rewards = { "", "" } }
	QUEST        { Id = "unique_id", Description = "", Requirement = "", Reward = "", Goal = 1, Progress = 0 }
	TELEPORT     { Name = "", Part = "PartNameInTeleportFolder" }   or   { Name = "", Position = Vector3.new(0, 10, 0) }
	DAILY        see ReplicatedStorage/DailyConfig

	Rarity names: Common, Uncommon, Rare, Epic, Legendary, Mythical, Uber, Unknown.
	Difficulty is free text (Easy, Hard, ...). Add colors for your own words in DifficultyColors.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local Config = {}

------------------------------------------------------------------
-- GENERAL
------------------------------------------------------------------
Config.MaxPartySize = 4
Config.TeleportFolder = "TeleportPoints"   -- Folder in Workspace holding your teleport Parts

------------------------------------------------------------------
-- CURRENCIES  (HUD, bottom-left)
-- The number shown is read from a Player Attribute with the same Name.
-- The server (PlayerDataStore) writes these attributes. This table only
-- defines the label + color the HUD displays. The Icon comes from
-- ReplicatedStorage/AssetIds (Currencies); the HUD, quest rewards and daily
-- rewards all use it.
------------------------------------------------------------------
Config.Currencies = {
	{ Name = "Tickets", Color = Color3.fromRGB(255, 150, 70), Icon = AssetIds.Currencies.Tickets },
	{ Name = "Coins",   Color = Color3.fromRGB(255, 210, 70), Icon = AssetIds.Currencies.Coins },
	{ Name = "Gems",    Color = Color3.fromRGB(90, 220, 255), Icon = AssetIds.Currencies.Gems },
}

-- Pictures for the HUD nav buttons (keyed by button name), from AssetIds.
Config.NavIcons = AssetIds.MenuIcons

------------------------------------------------------------------
-- MAIN HUD UNIT SLOTS
-- These start EMPTY. The server pushes the equipped units on join
-- via the EquippedSlots table in PlayerDataStore.
------------------------------------------------------------------
Config.MainUnits = {
	-- { Name = "", Rarity = "" },
}

------------------------------------------------------------------
-- PLAY MENU
------------------------------------------------------------------
Config.Play = {
	Tabs = {
		{ Name = "Worlds", Levels = {
			-- { Name = "", Difficulty = "", Description = "", Rewards = { "", "" } },
		} },
		{ Name = "Raids", Levels = {
			-- { Name = "", Difficulty = "", Description = "", Rewards = { "", "" } },
		} },
		{ Name = "Events", Levels = {
			-- { Name = "", Difficulty = "", Description = "", Rewards = { "", "" } },
		} },
	},
}

------------------------------------------------------------------
-- TELEPORT MENU
------------------------------------------------------------------
Config.Teleports = {
	-- { Name = "", Part = "" },
	-- { Name = "", Position = Vector3.new(0, 10, 0) },
}

------------------------------------------------------------------
-- QUEST MENU
-- Progress can be driven by Player Attributes:
--     "QuestProgress_<Id>"  (number)      "QuestClaimed_<Id>"  (boolean)
------------------------------------------------------------------
Config.Quests = {
	Tabs = {
		{ Name = "Daily", Quests = {
			-- { Id = "", Description = "", Requirement = "", Reward = "", Goal = 1, Progress = 0 },
		} },
		{ Name = "Weekly", Quests = {} },
		{ Name = "Event",  Quests = {} },
	},
}

------------------------------------------------------------------
-- DAILY REWARDS (7 days). Cooldown in seconds.
------------------------------------------------------------------
-- Edit the rewards in ReplicatedStorage/DailyConfig: the server reads the same
-- list, so a card always gives what it says.
do
	local module = ReplicatedStorage:WaitForChild("DailyConfig", 10)
	Config.Daily = module and require(module) or { Cooldown = 24 * 60 * 60, Rewards = {} }
end

------------------------------------------------------------------
-- INVENTORY MENU  --  TAB DEFINITIONS ONLY
------------------------------------------------------------------
--[[
	The server owns item contents. These tab definitions just tell the
	UI what categories to display and in what order.

	The "Items" arrays here must stay EMPTY. On join (and after any
	action), the server fires:
	    InventoryUpdate:FireClient(player, "Units",     unitDataArray)
	    InventoryUpdate:FireClient(player, "Items",     itemDataArray)
	    InventoryUpdate:FireClient(player, "Cosmetics", cosmeticDataArray)

	The client's InventoryMenu matches the tab by Name and replaces
	its local list with whatever the server sends.
]]
Config.Inventory = {
	Tabs = {
		{ Name = "Units",     Items = {} },
		{ Name = "Items",     Items = {} },
		{ Name = "Cosmetics", Items = {} },
	},
}

------------------------------------------------------------------
-- RARITY OUTLINES  (inventory cards + HUD slot fallback)
-- CONSTANT gradients, never animated, never change on click.
-- 2 colors  = top -> bottom gradient.
-- 3+ colors = spread evenly on a diagonal.
------------------------------------------------------------------
Config.RarityOutline = {
	Common    = { Color3.fromRGB(200, 200, 210), Color3.fromRGB(105, 105, 120) },
	Uncommon  = { Color3.fromRGB(130, 255, 160), Color3.fromRGB(20, 165, 70) },
	Rare      = { Color3.fromRGB(100, 210, 255), Color3.fromRGB(0, 85, 220) },
	Epic      = { Color3.fromRGB(215, 120, 255), Color3.fromRGB(105, 0, 195) },
	Legendary = { Color3.fromRGB(255, 240, 130), Color3.fromRGB(255, 145, 0) },
	Mythical  = { Color3.fromRGB(255, 120, 140), Color3.fromRGB(185, 0, 30) },
	Mythic    = { Color3.fromRGB(255, 120, 140), Color3.fromRGB(185, 0, 30) },
	Uber = {
		Color3.fromRGB(255, 80, 120),
		Color3.fromRGB(255, 220, 80),
		Color3.fromRGB(80, 255, 170),
		Color3.fromRGB(80, 170, 255),
		Color3.fromRGB(190, 90, 255),
	},
	Unknown = {
		Color3.fromRGB(0, 255, 60),
		Color3.fromRGB(140, 0, 255),
		Color3.fromRGB(15, 15, 15),
	},
}

------------------------------------------------------------------
-- RARITY FRAME IMAGES  (HUD unit slots)
-- The ids live in ReplicatedStorage/AssetIds (RarityFrames). Until a rarity has a
-- real id, its slot uses the gradient outline above as a stand-in.
-- Tip: use a frame image with a transparent middle so the unit name
-- stays readable.
------------------------------------------------------------------
Config.RarityFrames = AssetIds.RarityFrames

------------------------------------------------------------------
-- OPTIONAL STYLE OVERRIDES
------------------------------------------------------------------
-- Rarity entries can be either a Color3 (static) or a function returning
-- a Color3 (animated — recomputed every frame by UI's animator).
-- (Still used by the inspect overlay / details panel text.)
Config.RarityColors = {
	Common    = Color3.fromRGB(152, 152, 152),
	Uncommon  = Color3.fromRGB(42, 255, 92),
	Rare      = Color3.fromRGB(0, 145, 255),
	Epic      = Color3.fromRGB(163, 5, 255),
	Legendary = Color3.fromRGB(255, 204, 0),
	Mythical  = Color3.fromRGB(255, 0, 38),

	Uber = function()
		return Color3.fromHSV((tick() * 0.5) % 1, 1, 1)
	end,

	Unknown = function()
		local palette = {
			Color3.fromRGB(0, 0, 0),
			Color3.fromRGB(0, 255, 60),
			Color3.fromRGB(140, 0, 255),
			Color3.fromRGB(20, 20, 20),
			Color3.fromRGB(0, 180, 40),
			Color3.fromRGB(90, 0, 180),
		}
		if math.random() < 0.15 then
			return palette[math.random(1, 3)]
		end
		return palette[math.random(1, #palette)]
	end,
}

Config.DifficultyColors = {
	Easy      = Color3.fromRGB(0, 255, 0),
	Medium    = Color3.fromRGB(255, 146, 12),
	Hard      = Color3.fromRGB(255, 0, 0),
	Nightmare = Color3.fromRGB(77, 0, 0),
}

return Config
