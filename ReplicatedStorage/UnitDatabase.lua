--[[
	UnitDatabase  -  ModuleScript  (ReplicatedStorage)

	Every unit template that exists in the game. Each entry is fully
	self-contained: abilities, passives, cosmetic slots, and (optionally)
	an Evolution table.

	ICONS: not written here. Each unit's Icon is filled in below from
	ReplicatedStorage/AssetIds (Units["<exact Name>"]). To give a unit a picture,
	paste its image id next to its name in AssetIds.

	EVOLUTION SHAPE:
		Evolution = {
			ToTemplate = "Name of the target unit in this file",
			Level      = 60,               -- level requirement on the source
			Coins      = 5000,             -- optional coin cost
			Gems       = 100,              -- optional gem cost
			Units      = {                 -- optional unit materials
				{ Name = "Ember Rookie", Count = 3 },
			},
			Items      = {                 -- optional item materials
				{ Name = "XP Crystal", Count = 5 },
			},
		}
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local UnitDatabase = {}

UnitDatabase.GemPool = {
	{
		Name = "Flame Ronin",
		Rarity = "Legendary",
		Description = "A wandering swordsman wreathed in ember.",
		Element = "Fire",
		BasePower = 620,
		PowerPerLevel = 70,
		MaxLevel = 120,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura" },
		ModelPath = "FR15",

		Evolution = {
			ToTemplate = "Flame Shogun",
			Level      = 60,
			Coins      = 5000,
			Units      = {
				{ Name = "Ember Rookie", Count = 3 },
			},
		},

		Abilities = {
			{
				Id = "ember_slash",
				Name = "Ember Slash",
				Description = "A quick diagonal slash wreathed in flame.",
				Cooldown = 6,
				Keybind = "One",
				Power = 120,
				Element = "Fire",
			},
			{
				Id = "thunder_step",
				Name = "Thunder Step",
				Description = "Teleports a short distance, striking everything in the path.",
				Cooldown = 10,
				Keybind = "Two",
				Power = 180,
				Element = "Lightning",
			},
		},

		Passives = {
			{
				Id = "flame_aura",
				Name = "Flame Aura",
				Description = "Nearby enemies take small fire damage each second.",
				Hook = "OnTick",
				Values = { Damage = 20, Radius = 12, Element = "Fire" },
			},
			{
				Id = "critical_edge",
				Name = "Critical Edge",
				Description = "Chance to critically strike for bonus damage.",
				Hook = "OnHit",
				Values = { CritChance = 0.2, CritMultiplier = 1.8 },
			},
		},
	},

	{
		Name = "Flame Ninja",
		Rarity = "Rare",
		Description = "A proficient warrior with a keen eye for strategy.",
		Element = "Fire",
		BasePower = 100,
		PowerPerLevel = 10,
		MaxLevel = 60,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura" },
	},

	{
		Name = "noob",
		Rarity = "Uncommon",
		Description = "A proficient warrior with a keen eye for strategy.",
		Element = "Fire",
		BasePower = 50,
		PowerPerLevel = 5,
		MaxLevel = 60,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura" },
	},

	{
		Name = "epic dude",
		Rarity = "Epic",
		Description = "A proficient warrior with a keen eye for strategy.",
		Element = "Fire",
		BasePower = 50,
		PowerPerLevel = 5,
		MaxLevel = 60,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura" },
	},

	{
		Name = "Uber dude",
		Rarity = "Uber",
		Description = "A proficient warrior with a keen eye for strategy.",
		Element = "Fire",
		BasePower = 50,
		PowerPerLevel = 5,
		MaxLevel = 60,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura" },
	},

	{
		Name = "???",
		Rarity = "Unknown",
		Description = "A proficient warrior with a keen eye for strategy.",
		Element = "Fire",
		BasePower = 50,
		PowerPerLevel = 5,
		MaxLevel = 60,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura" },
	},

	{
		Name = "Flame Shogun",
		Rarity = "Mythical",
		Description = "A ronin ascended. Their blade cuts through flame itself.",
		Element = "Fire",
		BasePower = 1100,
		PowerPerLevel = 120,
		MaxLevel = 150,
		CosmeticSlots = { "Hat", "Back", "Trail", "Aura", "WeaponSkin" },

		-- No further evolution.

		Abilities = {
			{
				Id = "ember_slash",
				Name = "Ember Slash",
				Description = "A quick diagonal slash wreathed in flame.",
				Cooldown = 6,
				Keybind = "One",
				Power = 240,
				Element = "Fire",
			},
			{
				Id = "thunder_step",
				Name = "Thunder Step",
				Description = "Teleports a short distance, striking everything in the path.",
				Cooldown = 8,
				Keybind = "Two",
				Power = 320,
				Element = "Lightning",
			},
			{
				Id = "void_collapse",
				Name = "Void Collapse",
				Description = "Ultimate: tears a hole in reality.",
				Cooldown = 60,
				Keybind = "Five",
				Power = 800,
				Element = "Void",
			},
		},

		Passives = {
			{
				Id = "flame_aura",
				Name = "Inferno Aura",
				Description = "Nearby enemies burn for heavy fire damage each second.",
				Hook = "OnTick",
				Values = { Damage = 60, Radius = 16, Element = "Fire" },
			},
			{
				Id = "critical_edge",
				Name = "Assassin's Edge",
				Description = "Higher crit chance and multiplier.",
				Hook = "OnHit",
				Values = { CritChance = 0.35, CritMultiplier = 2.2 },
			},
			{
				Id = "vampiric_touch",
				Name = "Vampiric Touch",
				Description = "Heals for a portion of damage dealt.",
				Hook = "OnHit",
				Values = { HealPercent = 0.15 },
			},
		},
	},

	-- More units below (unchanged from previous versions).
	{
		Name = "Ember Rookie",
		Rarity = "Common",
		Description = "A fresh swordsman with a spark of fire.",
		Element = "Fire",
		BasePower = 55,
		PowerPerLevel = 7,

		Abilities = {
			{
				Id = "rookie_slash",
				Name = "Rookie Slash",
				Description = "A basic diagonal slash.",
				Cooldown = 5,
				Keybind = "One",
				Power = 40,
			},
		},


	},
}

UnitDatabase.CoinPool = {
	-- Add coin-pool units here. None are required for evolution to work.

	{
		Name = "Ember Rookie",
		Rarity = "Common",
		Description = "A fresh swordsman with a spark of fire.",
		Element = "Fire",
		BasePower = 55,
		PowerPerLevel = 7,

		Abilities = {
			{
				Id = "rookie_slash",
				Name = "Rookie Slash",
				Description = "A basic diagonal slash.",
				Cooldown = 5,
				Keybind = "One",
				Power = 40,
			},
		},
	},
}

-- Fill in every template's Icon from AssetIds (by exact Name). AssetIds wins when it has an
-- id; otherwise an Icon written on the entry itself is kept, else "".
for _, pool in ipairs({ UnitDatabase.GemPool, UnitDatabase.CoinPool }) do
	for _, template in ipairs(pool) do
		local central = AssetIds.Units[template.Name]
		if type(central) == "string" and central ~= "" then
			template.Icon = central
		else
			template.Icon = template.Icon or ""
		end
	end
end

UnitDatabase.RarityWeights = {
	Common    = 60,
	-- Gem summon chances in percent, adding up to 100. Uncommon and Rare fill two slots
	-- each in SummonRotation.RaritySlots, so their total is split in half per slot.
	Uncommon  = 59.949 / 2,
	Rare      = 30 / 2,
	Epic      = 8,
	Legendary = 1.5,
	Mythical  = 0.5,
	Uber      = 0.05,
	Unknown   = 0.001,
}

function UnitDatabase.getPool(tabKey)
	if tabKey == "Coins" then return UnitDatabase.CoinPool end
	return UnitDatabase.GemPool
end

function UnitDatabase.getByRarity(tabKey, rarity)
	local out = {}
	for _, u in ipairs(UnitDatabase.getPool(tabKey)) do
		if u.Rarity == rarity then table.insert(out, u) end
	end
	return out
end

-- Look up a template by Name across both pools. Useful for evolution.
function UnitDatabase.getTemplateByName(name)
	for _, u in ipairs(UnitDatabase.GemPool) do
		if u.Name == name then return u end
	end
	for _, u in ipairs(UnitDatabase.CoinPool) do
		if u.Name == name then return u end
	end
	return nil
end

return UnitDatabase
