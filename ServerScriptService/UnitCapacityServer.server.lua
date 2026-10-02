--[[
	UnitCapacityServer  -  Script  (ServerScriptService)

	Client -> server:  UpgradeUnitCapacity()
	Spends Gems to add unit storage slots (see ReplicatedStorage/InventoryConfig).
	The new totals reach the client through DataPusher (player attributes
	UnitCount / UnitCapacity / UnitCapacityUpgrades).
]]

print("[UnitCapacityServer] loading...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local MenuRemotes   = ReplicatedStorage:WaitForChild("MenuRemotes")
local upgradeRemote = MenuRemotes:WaitForChild("UpgradeUnitCapacity")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))
local InventoryConfig = require(ReplicatedStorage:WaitForChild("InventoryConfig"))

print("[UnitCapacityServer] ready")

upgradeRemote.OnServerEvent:Connect(function(player)
	if not RateLimiter.hit(player, "UpgradeUnitCapacity", 0.5) then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local upgrades = math.max(0, math.floor(tonumber(data.UnitCapacityUpgrades) or 0))
	local cost = InventoryConfig.getUpgradeCost(upgrades)
	if not cost then return end -- already maxed

	data.Currencies = data.Currencies or {}
	local currency = InventoryConfig.Currency
	local have = data.Currencies[currency] or 0
	if have < cost then return end

	data.Currencies[currency] = have - cost
	data.UnitCapacityUpgrades = upgrades + 1

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end)
