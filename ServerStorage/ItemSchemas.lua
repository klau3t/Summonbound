--[[
	ItemSchemas  -  ModuleScript  (ServerStorage)

	Canonical shape of each item class and validation helpers.

	Unit schema version 5 introduces the `Evolution` table:
		Evolution = {
			ToTemplate = string,
			Level      = number,
			Coins      = number?,    -- optional
			Gems       = number?,    -- optional
			Units      = { { Name = string, Count = number }, ... }?,  -- optional
			Items      = { { Name = string, Count = number }, ... }?,  -- optional
		}

	Units also carry `RolledPassives` (dense array, see PassiveConfig):
		{ { Stat = "Power", Name = "Brutality", Rarity = "Epic", Value = 12.5 }, ... }
	It needs no schema bump: existing units are filled with {} on load.
]]

local ItemSchemas = {}

local CURRENT_ITEM_SCHEMA = 5

------------------------------------------------------------------
-- UTIL
------------------------------------------------------------------
local function uuid()
	return string.format("%d-%d",
		os.time(),
		math.random(100000, 999999))
end

local function deepCopy(t)
	local out = {}
	for k, v in pairs(t) do
		if type(v) == "table" then
			out[k] = deepCopy(v)
		else
			out[k] = v
		end
	end
	return out
end

------------------------------------------------------------------
-- SCHEMAS
------------------------------------------------------------------
ItemSchemas.Schemas = {
	Unit = {
		Fields = {
			Class = "Unit",
			Schema = CURRENT_ITEM_SCHEMA,
			Id = nil,
			Name = "Unnamed Unit",
			Rarity = "Common",
			Description = "",
			Icon = "",
			Element = "Neutral",
			BasePower = 100,
			PowerPerLevel = 15,
			MaxLevel = 100,
			Level = 0,
			XP = 0,
			Amount = 1,
			EquippedSlot = nil,

			Abilities = {},
			Passives = {},
			RolledPassives = {},   -- stat passives rolled at the altar
			CosmeticSlots = nil,
			EquippedCosmetics = {},

			EvolutionStage = 0,
			Evolution = nil,      -- nil = not evolvable

			Locked = false,
			Tradeable = true,
			OwnerUserId = nil,
			Favorite = false,
		},
		Required = { "Name", "Rarity" },
	},
	Item = {
		Fields = {
			Class = "Item",
			Schema = CURRENT_ITEM_SCHEMA,
			Id = nil,
			Name = "Unnamed Item",
			Rarity = "Common",
			Description = "",
			Icon = "",
			Amount = 1,
			Consumable = true,
			Uses = 1,
			Effect = nil,
			FeedXP = 0,
		},
		Required = { "Name", "Rarity" },
	},
	Cosmetic = {
		Fields = {
			Class = "Cosmetic",
			Schema = CURRENT_ITEM_SCHEMA,
			Id = nil,
			Name = "Unnamed Cosmetic",
			Rarity = "Common",
			Description = "",
			Icon = "",
			Slot = "Accessory",
			Equipped = false,
			Color = nil,
		},
		Required = { "Name", "Rarity" },
	},
}

------------------------------------------------------------------
-- PUBLIC API
------------------------------------------------------------------
function ItemSchemas.getClassSchema(class)
	return ItemSchemas.Schemas[class]
end

function ItemSchemas.migrate(class, raw)
	local schema = ItemSchemas.Schemas[class]
	if not schema then return nil end

	local out = deepCopy(raw) or {}
	out.Class = class

	for k, default in pairs(schema.Fields) do
		if out[k] == nil then
			-- Copy table defaults so units never share the same table.
			-- (Otherwise every unit missing RolledPassives would point at
			-- the one default table and share rolls.)
			if type(default) == "table" then
				out[k] = deepCopy(default)
			else
				out[k] = default
			end
		end
	end

	-- Drop the legacy evolution fields if they survived.
	if class == "Unit" then
		out.XPToNext  = nil
		out.EvolvesTo = nil
		out.EvolvesAt = nil
	end

	if out.Id == nil or out.Id == "" then
		out.Id = uuid()
	end

	out.Schema = CURRENT_ITEM_SCHEMA
	return out
end

function ItemSchemas.validate(class, raw)
	local schema = ItemSchemas.Schemas[class]
	if not schema then
		return false, "unknown class " .. tostring(class)
	end
	if type(raw) ~= "table" then
		return false, "item is not a table"
	end
	for _, field in ipairs(schema.Required) do
		if raw[field] == nil then
			return false, "missing required field: " .. field
		end
	end
	return true
end

function ItemSchemas.newId()
	return uuid()
end

return ItemSchemas
