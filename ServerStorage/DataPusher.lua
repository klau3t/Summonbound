--[[
	DataPusher  -  ModuleScript  (ServerStorage)

	The single place that sends server-authoritative player state to the
	client. Any server script can require this and call it.

	Public API:
		DataPusher.push(player)            -- push everything
		DataPusher.pushInventory(player)   -- push the inventory tabs only
		DataPusher.pushEquipped(player)    -- push the equipped-slot map only (also to the party)

	pushInventory also sets player attributes for each storage cap
	(see InventoryConfig.Storage):
		UnitCount, UnitCapacity, UnitCapacityUpgrades   (and Item..., Cosmetic...)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local PartyService    = require(ServerStorage:WaitForChild("PartyService"))
local InventoryConfig = require(ReplicatedStorage:WaitForChild("InventoryConfig"))

local MenuRemotes = ReplicatedStorage:WaitForChild("MenuRemotes")
local inventoryUpdate     = MenuRemotes:WaitForChild("InventoryUpdate")
local equippedSlotsUpdate = MenuRemotes:WaitForChild("EquippedSlotsUpdate")

local DataPusher = {}

local function findById(container, id)
	for _, item in ipairs(container) do
		if item.Id == id then return item end
	end
	return nil
end

function DataPusher.pushInventory(player)
	local data = PlayerDataStore.get(player)
	if not data then return end

	for kind, s in pairs(InventoryConfig.Storage) do
		local upgrades = math.max(0, math.floor(tonumber(data[s.Prefix .. "CapacityUpgrades"]) or 0))
		player:SetAttribute(s.Prefix .. "Count", #data.Inventory[kind])
		player:SetAttribute(s.Prefix .. "CapacityUpgrades", upgrades)
		player:SetAttribute(s.Prefix .. "Capacity", InventoryConfig.getCapacity(upgrades, kind))
	end

	inventoryUpdate:FireClient(player, "Units",     data.Inventory.Units)
	inventoryUpdate:FireClient(player, "Items",     data.Inventory.Items)
	inventoryUpdate:FireClient(player, "Cosmetics", data.Inventory.Cosmetics)
end

function DataPusher.pushEquipped(player)
	local data = PlayerDataStore.get(player)
	if not data then return end

	local payload = {}
	for slotIndex = 1, 3 do
		local unitId = data.EquippedSlots[slotIndex]
		if unitId then
			local unit = findById(data.Inventory.Units, unitId)
			if unit then
				payload[slotIndex] = unit
			end
		end
	end
	equippedSlotsUpdate:FireClient(player, payload)
	PartyService.refresh(player)
end

function DataPusher.push(player)
	local data = PlayerDataStore.get(player)
	if not data then return end

	-- currencies -> attributes (HUD reads these)
	for name, value in pairs(data.Currencies) do
		player:SetAttribute(name, value)
	end

	DataPusher.pushInventory(player)
	DataPusher.pushEquipped(player)
end

return DataPusher
