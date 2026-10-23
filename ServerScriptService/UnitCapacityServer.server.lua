--[[
	UnitCapacityServer  -  Script  (ServerScriptService)

	Client -> server:  UpgradeUnitCapacity(kind)   kind: "Units" (default), "Items", "Cosmetics"
	Spends Gems to add storage slots to that tab (see ReplicatedStorage/InventoryConfig).
	The new totals reach the client through DataPusher (player attributes
	<Prefix>Count / <Prefix>Capacity / <Prefix>CapacityUpgrades).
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

upgradeRemote.OnServerEvent:Connect(function(player, kind)
	if not RateLimiter.hit(player, "UpgradeUnitCapacity", 0.5) then return end
	if kind == nil then kind = "Units" end
	local storage = type(kind) == "string" and InventoryConfig.Storage[kind]
	if not storage then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local key = storage.Prefix .. "CapacityUpgrades"
	local upgrades = math.max(0, math.floor(tonumber(data[key]) or 0))
	local cost = InventoryConfig.getUpgradeCost(upgrades, kind)
	if not cost then return end -- already maxed

	data.Currencies = data.Currencies or {}
	local currency = InventoryConfig.Currency
	local have = data.Currencies[currency] or 0
	if have < cost then return end

	data.Currencies[currency] = have - cost
	data[key] = upgrades + 1

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end)
