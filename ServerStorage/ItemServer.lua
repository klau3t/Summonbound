--[[
	ItemServer  -  ModuleScript  (ServerStorage)

	Shared helpers for granting units, items, and cosmetics to a player.
	Handles schema migration and triggers a DataPusher push.

	Public API:
		ItemServer.grantItem(player, name, amount?)      -- returns the new itemData or nil
		ItemServer.grantCosmetic(player, name)            -- returns the new cosmeticData or nil
		ItemServer.grantUnit(player, template)            -- returns the new unitData or nil
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local PlayerDataStore   = require(ServerStorage:WaitForChild("PlayerDataStore"))
local DataPusher        = require(ServerStorage:WaitForChild("DataPusher"))
local ItemSchemas       = require(ServerStorage:WaitForChild("ItemSchemas"))

local ItemDatabase      = require(ReplicatedStorage:WaitForChild("ItemDatabase"))
local CosmeticDatabase  = require(ReplicatedStorage:WaitForChild("CosmeticDatabase"))

local ItemServer = {}

------------------------------------------------------------------
-- INTERNAL
------------------------------------------------------------------
local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do
		out[k] = deepCopy(v)
	end
	return out
end

local function push(player)
	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end

------------------------------------------------------------------
-- GRANT ITEM
------------------------------------------------------------------
function ItemServer.grantItem(player, name, amount)
	local data = PlayerDataStore.get(player)
	if not data then return nil end

	local template = ItemDatabase.getByName(name)
	if not template then
		warn("[ItemServer] Unknown item: " .. tostring(name))
		return nil
	end

	local raw = {
		Class       = "Item",
		Name        = template.Name,
		Rarity      = template.Rarity,
		Description = template.Description,
		Icon        = template.Icon,
		Amount      = amount or template.Amount or 1,
		Consumable  = template.Consumable,
		Uses        = template.Uses,
		Effect      = template.Effect,
		FeedXP      = template.FeedXP,
	}
	local migrated = ItemSchemas.migrate("Item", raw)
	table.insert(data.Inventory.Items, migrated)
	push(player)
	return migrated
end

------------------------------------------------------------------
-- GRANT COSMETIC
------------------------------------------------------------------
function ItemServer.grantCosmetic(player, name)
	local data = PlayerDataStore.get(player)
	if not data then return nil end

	local template = CosmeticDatabase.getByName(name)
	if not template then
		warn("[ItemServer] Unknown cosmetic: " .. tostring(name))
		return nil
	end

	local raw = {
		Class       = "Cosmetic",
		Name        = template.Name,
		Rarity      = template.Rarity,
		Description = template.Description,
		Icon        = template.Icon,
		Slot        = template.Slot,
		Equipped    = false,
		Color       = template.Color,
		Preview     = template.Preview,
		Model       = template.Model,
	}
	local migrated = ItemSchemas.migrate("Cosmetic", raw)
	table.insert(data.Inventory.Cosmetics, migrated)
	push(player)
	return migrated
end

------------------------------------------------------------------
-- GRANT UNIT
------------------------------------------------------------------
-- `template` is a unit template from UnitDatabase (the same table
-- SummonServer.buildUnitFromTemplate uses).
function ItemServer.grantUnit(player, template)
	local data = PlayerDataStore.get(player)
	if not data then return nil end
	if type(template) ~= "table" then return nil end

	local raw = {
		Class         = "Unit",
		Name          = template.Name,
		Rarity        = template.Rarity,
		Description   = template.Description,
		Icon          = template.Icon,
		Element       = template.Element or "Neutral",
		BasePower     = template.BasePower,
		PowerPerLevel = template.PowerPerLevel,
		MaxLevel      = template.MaxLevel,
		Level         = 0,
		XP            = 0,
		Amount        = 1,

		Abilities     = deepCopy(template.Abilities) or {},
		Passives      = deepCopy(template.Passives) or {},
		CosmeticSlots = deepCopy(template.CosmeticSlots),

		EquippedCosmetics = {},
		EvolutionStage    = 0,
		Evolution         = deepCopy(template.Evolution),

		Locked = false,
		Tradeable = true,
		Favorite = false,
	}
	local migrated = ItemSchemas.migrate("Unit", raw)
	table.insert(data.Inventory.Units, migrated)
	push(player)
	return migrated
end

return ItemServer
