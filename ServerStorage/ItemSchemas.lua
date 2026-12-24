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

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local ItemSchemas = {}

local CURRENT_ITEM_SCHEMA = 5

-- Icons / previews are never trusted from saved data: they follow
-- ReplicatedStorage/AssetIds by Name, so changing an id there updates items players
-- already own. This is wrapped so a missing or broken AssetIds can never take the
-- save system down: items then just keep the Icon they already have.
local okIds, AssetIds = pcall(function()
	return require(ReplicatedStorage:WaitForChild("AssetIds", 5))
end)
if not okIds or type(AssetIds) ~= "table" then
	warn("[ItemSchemas] ReplicatedStorage/AssetIds unavailable, item icons will not refresh: " .. tostring(AssetIds))
	AssetIds = {}
end

local ICON_GROUP = { Unit = "Units", Item = "Items", Cosmetic = "Cosmetics" }

-- A usable image id, or "" (drops stale text like "rbxassestod://0" or "rbxassetid://0").
local function cleanImage(value)
	if type(value) ~= "string" then return "" end
	local digits = value:match("^rbxassetid://(%d+)$")
	if digits and tonumber(digits) and tonumber(digits) > 0 then
		return value
	end
	return ""
end

------------------------------------------------------------------
-- UTIL
------------------------------------------------------------------
local function uuid()
	return HttpService:GenerateGUID(false) -- never the same twice, also in a x50 summon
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

	-- Icon (and a cosmetic's Preview) come from AssetIds when it has one for this Name.
	local group = AssetIds[ICON_GROUP[class]]
	local central = type(group) == "table" and group[out.Name] or nil
	if type(central) == "string" and central ~= "" then
		out.Icon = central
	else
		out.Icon = cleanImage(out.Icon)
	end
	if class == "Cosmetic" then
		local previews = AssetIds.CosmeticPreviews
		local preview = type(previews) == "table" and previews[out.Name] or nil
		if type(preview) == "string" and preview ~= "" then
			out.Preview = preview
		elseif out.Preview ~= nil then
			out.Preview = cleanImage(out.Preview)
		end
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
