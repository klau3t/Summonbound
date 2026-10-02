--[[
	CosmeticDatabase  -  ModuleScript  (ReplicatedStorage)

	Catalog of every cosmetic that exists in the game. Referenced by
	name when granting cosmetics and when a player equips a cosmetic
	onto a unit.

	Each entry:
		Name         string (unique)
		Rarity       string (matches MenuConfig.RarityColors)
		Description  string
		Icon         rbxassetid://...
		Slot         string ("Hat" | "Face" | "Back" | "Shoulder" |
		                     "Trail" | "Aura" | "WeaponSkin")
		Color        Color3?      (optional tint)
		Preview      rbxassetid://...?  (optional inventory preview image)
		Model        string?      (optional: name of a Model in
		                           ReplicatedStorage/CosmeticModels
		                           that gets cloned when equipped)
]]

local CosmeticDatabase = {}

CosmeticDatabase.Cosmetics = {
	-- === HATS ===
	{
		Name = "Neon Visor",
		Rarity = "Rare",
		Description = "Cool sunglasses for your avatar.",
		Icon = "rbxassetid://0",
		Slot = "Hat",
		Color = Color3.fromRGB(80, 220, 255),
	},
	{
		Name = "Crimson Halo",
		Rarity = "Mythical",
		Description = "A burning ring of light.",
		Icon = "rbxassetid://0",
		Slot = "Hat",
		Color = Color3.fromRGB(255, 80, 80),
	},

	-- === FACES ===
	{
		Name = "Glitch Mask",
		Rarity = "Epic",
		Description = "A mask that flickers between faces.",
		Icon = "rbxassetid://0",
		Slot = "Face",
	},

	-- === BACK / CAPES ===
	{
		Name = "Void Cape",
		Rarity = "Legendary",
		Description = "A cape woven from a collapsing star.",
		Icon = "rbxassetid://0",
		Slot = "Back",
		Color = Color3.fromRGB(140, 0, 255),
	},

	-- === TRAILS ===
	{
		Name = "Ember Trail",
		Rarity = "Epic",
		Description = "Leaves a wake of embers wherever you move.",
		Icon = "rbxassetid://0",
		Slot = "Trail",
		Color = Color3.fromRGB(255, 140, 60),
	},
	{
		Name = "Frost Trail",
		Rarity = "Epic",
		Description = "A cold mist that follows your steps.",
		Icon = "rbxassetid://0",
		Slot = "Trail",
		Color = Color3.fromRGB(120, 220, 255),
	},

	-- === AURAS ===
	{
		Name = "Storm Aura",
		Rarity = "Mythical",
		Description = "Crackling electricity surrounds you.",
		Icon = "rbxassetid://0",
		Slot = "Aura",
		Color = Color3.fromRGB(200, 220, 255),
	},

	-- === WEAPON SKINS ===
	{
		Name = "Obsidian Blade",
		Rarity = "Legendary",
		Description = "A blade forged from volcanic glass.",
		Icon = "rbxassetid://0",
		Slot = "WeaponSkin",
		Color = Color3.fromRGB(30, 20, 40),
	},
}

------------------------------------------------------------------
-- LOOKUPS
------------------------------------------------------------------
function CosmeticDatabase.getByName(name)
	if type(name) ~= "string" then return nil end
	for _, c in ipairs(CosmeticDatabase.Cosmetics) do
		if c.Name == name then
			return c
		end
	end
	return nil
end

function CosmeticDatabase.getByRarity(rarity)
	local out = {}
	for _, c in ipairs(CosmeticDatabase.Cosmetics) do
		if c.Rarity == rarity then
			table.insert(out, c)
		end
	end
	return out
end

function CosmeticDatabase.getBySlot(slot)
	local out = {}
	for _, c in ipairs(CosmeticDatabase.Cosmetics) do
		if c.Slot == slot then
			table.insert(out, c)
		end
	end
	return out
end

-- Returns a unique list of every slot used by any cosmetic.
function CosmeticDatabase.getAllSlots()
	local seen = {}
	local out = {}
	for _, c in ipairs(CosmeticDatabase.Cosmetics) do
		if c.Slot and not seen[c.Slot] then
			seen[c.Slot] = true
			table.insert(out, c.Slot)
		end
	end
	return out
end

return CosmeticDatabase
