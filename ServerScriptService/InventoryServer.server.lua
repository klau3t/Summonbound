--[[
	InventoryServer  -  Script  (ServerScriptService)

	Authoritative inventory actions: equip, unequip, feed, sell, favorite,
	evolve, use, discard.

	EvolveUnit fires EvolveResult(success, reason, detail) so the client
	can show a specific message.
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local MenuRemotes = ReplicatedStorage:WaitForChild("MenuRemotes")
local equipRemote       = MenuRemotes:WaitForChild("EquipUnitToSlot")
local unequipRemote     = MenuRemotes:WaitForChild("UnequipUnit")
local feedRemote        = MenuRemotes:WaitForChild("FeedUnit")
local sellRemote        = MenuRemotes:WaitForChild("SellUnit")
local favoriteRemote    = MenuRemotes:WaitForChild("ToggleFavorite")
local evolveRemote      = MenuRemotes:WaitForChild("EvolveUnit")
local evolveResult      = MenuRemotes:WaitForChild("EvolveResult")
local inventoryAction   = MenuRemotes:WaitForChild("InventoryAction")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))
local QuestService = (function()
	local mod = ServerStorage:WaitForChild("QuestService", 5)
	local ok, res = false, nil
	if mod then ok, res = pcall(require, mod) end
	if ok and res then return res end
	warn("[InventoryServer] QuestService unavailable, quest tracking disabled: " .. tostring(res))
	return { report = function() end }
end)()

local XPCurve         = require(ReplicatedStorage:WaitForChild("XPCurve"))
local ItemRegistry    = require(ReplicatedStorage:WaitForChild("ItemRegistry"))
local UnitDatabase    = require(ReplicatedStorage:WaitForChild("UnitDatabase"))

------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------
local function findById(container, id)
	for i, item in ipairs(container) do
		if item.Id == id then
			return item, i
		end
	end
	return nil, nil
end

local function computeSellPrice(unit)
	local SELL_BASE = {
		Common = 50, Uncommon = 150, Rare = 400, Epic = 1200,
		Legendary = 4000, Mythical = 12000, Mythic = 12000,
		Uber = 25000, Unknown = 25000,
	}
	local SELL_LEVEL_VALUE = 25
	local SELL_FALLBACK = 25
	local base = SELL_BASE[unit.Rarity] or SELL_FALLBACK
	return base + (unit.Level or 0) * SELL_LEVEL_VALUE
end

local function findAnywhere(data, id)
	for _, name in ipairs({ "Units", "Items", "Cosmetics" }) do
		local container = data.Inventory[name]
		local item, idx = findById(container, id)
		if item then
			return item, container, idx
		end
	end
	return nil, nil, nil
end

local function findUnitTemplateByName(name)
	if type(name) ~= "string" then return nil end
	local function scan(pool)
		for _, t in ipairs(pool or {}) do
			if t.Name == name then return t end
		end
		return nil
	end
	return scan(UnitDatabase.GemPool) or scan(UnitDatabase.CoinPool)
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do
		out[k] = deepCopy(v)
	end
	return out
end

------------------------------------------------------------------
-- EQUIP
------------------------------------------------------------------
equipRemote.OnServerEvent:Connect(function(player, slotIndex, unitId)
	if not RateLimiter.hit(player, "EquipUnitToSlot", 0.2) then return end
	if type(slotIndex) ~= "number" then return end
	slotIndex = math.floor(slotIndex)
	if slotIndex < 1 or slotIndex > 3 then return end
	if type(unitId) ~= "string" then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local unit = findById(data.Inventory.Units, unitId)
	if not unit then return end

	data.EquippedSlots[slotIndex] = nil
	for _, u in ipairs(data.Inventory.Units) do
		if u.EquippedSlot == slotIndex then
			u.EquippedSlot = nil
		end
	end

	unit.EquippedSlot = slotIndex
	data.EquippedSlots[slotIndex] = unitId

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end)

------------------------------------------------------------------
-- UNEQUIP
------------------------------------------------------------------
unequipRemote.OnServerEvent:Connect(function(player, slotIndex)
	if not RateLimiter.hit(player, "UnequipUnit", 0.2) then return end
	if type(slotIndex) ~= "number" then return end
	slotIndex = math.floor(slotIndex)
	if slotIndex < 1 or slotIndex > 3 then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local unitId = data.EquippedSlots[slotIndex]
	data.EquippedSlots[slotIndex] = nil
	if unitId then
		local unit = findById(data.Inventory.Units, unitId)
		if unit then unit.EquippedSlot = nil end
	end

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end)

------------------------------------------------------------------
-- FEED  (limit raised to 500)
------------------------------------------------------------------
feedRemote.OnServerEvent:Connect(function(player, targetId, fodderIds)
	if not RateLimiter.hit(player, "FeedUnit", 0.3) then return end
	if type(targetId) ~= "string" then return end
	if type(fodderIds) ~= "table" then return end
	if #fodderIds == 0 then return end
	if #fodderIds > 500 then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local target = findById(data.Inventory.Units, targetId)
	if not target then return end
	local maxLevel = target.MaxLevel or 100
	if (target.Level or 0) >= maxLevel then return end

	local toRemove = {}
	local seen = {}

	for _, fodderId in ipairs(fodderIds) do
		if type(fodderId) == "string"
			and fodderId ~= targetId
			and not seen[fodderId]
		then
			seen[fodderId] = true
			local fodder, container, idx = findAnywhere(data, fodderId)
			if fodder and container and idx then
				if (fodder.Class == "Unit" and fodder.Favorite ~= true) or fodder.Class == "Item" then
					table.insert(toRemove, {
						container = container,
						index = idx,
						item = fodder,
					})
				end
			end
		end
	end

	if #toRemove == 0 then return end

	local totalXp = 0
	for _, entry in ipairs(toRemove) do
		totalXp += ItemRegistry.wrap(entry.item):getXpValue()
	end

	target.Level, target.XP = XPCurve.add(target.Level or 0, target.XP or 0, maxLevel, totalXp)

	table.sort(toRemove, function(a, b)
		if a.container == b.container then
			return a.index > b.index
		end
		return tostring(a.container) > tostring(b.container)
	end)

	for _, entry in ipairs(toRemove) do
		if entry.container[entry.index] == entry.item then
			table.remove(entry.container, entry.index)
		end
	end
	for slotIndex, id in pairs(data.EquippedSlots) do
		if seen[id] and not findById(data.Inventory.Units, id) then
			data.EquippedSlots[slotIndex] = nil
		end
	end

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
	QuestService.report(player, "Feed", #toRemove)
end)

------------------------------------------------------------------
-- SELL
------------------------------------------------------------------
sellRemote.OnServerEvent:Connect(function(player, unitId)
	if not RateLimiter.hit(player, "SellUnit", 0.3) then return end
	if type(unitId) ~= "string" then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local unit, idx = findById(data.Inventory.Units, unitId)
	if not unit then return end

	if unit.Favorite == true then return end

	local price = computeSellPrice(unit)
	local soldName, soldRarity = unit.Name, unit.Rarity

	table.remove(data.Inventory.Units, idx)

	for slotIndex, id in pairs(data.EquippedSlots) do
		if id == unitId then
			data.EquippedSlots[slotIndex] = nil
		end
	end

	data.Currencies = data.Currencies or {}
	data.Currencies.Coins = (data.Currencies.Coins or 0) + price

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
	QuestService.report(player, "Sell", 1, { Name = soldName, Rarity = soldRarity })
end)

------------------------------------------------------------------
-- TOGGLE FAVORITE
------------------------------------------------------------------
favoriteRemote.OnServerEvent:Connect(function(player, unitId)
	if not RateLimiter.hit(player, "ToggleFavorite", 0.2) then return end
	if type(unitId) ~= "string" then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local unit = findById(data.Inventory.Units, unitId)
	if not unit then return end

	unit.Favorite = not (unit.Favorite == true)

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end)

------------------------------------------------------------------
-- EVOLVE
------------------------------------------------------------------
evolveRemote.OnServerEvent:Connect(function(player, unitId)
	if not RateLimiter.hit(player, "EvolveUnit", 1.0) then
		evolveResult:FireClient(player, false, "cooldown", nil)
		return
	end
	if type(unitId) ~= "string" then
		evolveResult:FireClient(player, false, "not_found", nil)
		return
	end

	local data = PlayerDataStore.get(player)
	if not data then
		evolveResult:FireClient(player, false, "not_found", nil)
		return
	end

	local unit = findById(data.Inventory.Units, unitId)
	if not unit then
		evolveResult:FireClient(player, false, "not_found", nil)
		return
	end

	local evo = unit.Evolution
	if type(evo) ~= "table" then
		evolveResult:FireClient(player, false, "no_evolution", nil)
		return
	end
	local targetName = evo.ToTemplate
	if type(targetName) ~= "string" or targetName == "" then
		evolveResult:FireClient(player, false, "no_evolution", nil)
		return
	end

	local cost = {
		Level = math.max(0, math.floor(evo.Level or 0)),
		Coins = math.max(0, math.floor(evo.Coins or 0)),
		Gems  = math.max(0, math.floor(evo.Gems  or 0)),
		Units = type(evo.Units) == "table" and evo.Units or {},
		Items = type(evo.Items) == "table" and evo.Items or {},
	}

	if (unit.Level or 0) < cost.Level then
		evolveResult:FireClient(player, false, "level", cost.Level)
		return
	end

	local currencies = data.Currencies or {}
	if (currencies.Coins or 0) < cost.Coins then
		evolveResult:FireClient(player, false, "coins", cost.Coins)
		return
	end
	if (currencies.Gems or 0) < cost.Gems then
		evolveResult:FireClient(player, false, "gems", cost.Gems)
		return
	end

	local targetTemplate = findUnitTemplateByName(targetName)
	if not targetTemplate then
		warn("[InventoryServer] Evolve target template not found: " .. targetName)
		evolveResult:FireClient(player, false, "template_missing", targetName)
		return
	end

	local unitsToRemove = {}
	local itemsToRemove = {}
	local seenIds = {}

	-- favorites and team units are never used up (EvolveMenu counts the same way)
	for _, entry in ipairs(cost.Units) do
		local name = entry.Name
		local count = math.max(1, math.floor(entry.Count or 1))
		local found = 0
		for i, u in ipairs(data.Inventory.Units) do
			if u.Name == name and u.Id ~= unit.Id and not seenIds[u.Id]
				and u.Favorite ~= true and not u.EquippedSlot then
				table.insert(unitsToRemove, {
					container = data.Inventory.Units,
					index = i,
					item = u,
				})
				seenIds[u.Id] = true
				found += 1
				if found >= count then break end
			end
		end
		if found < count then
			evolveResult:FireClient(player, false, "units", name)
			return
		end
	end

	for _, entry in ipairs(cost.Items) do
		local name = entry.Name
		local count = math.max(1, math.floor(entry.Count or 1))
		local found = 0
		for i, it in ipairs(data.Inventory.Items) do
			if it.Name == name and not seenIds[it.Id] then
				-- a stack can hold more than what is needed
				local take = math.min(it.Amount or 1, count - found)
				table.insert(itemsToRemove, {
					container = data.Inventory.Items,
					index = i,
					item = it,
					take = take,
				})
				seenIds[it.Id] = true
				found += take
				if found >= count then break end
			end
		end
		if found < count then
			evolveResult:FireClient(player, false, "items", name)
			return
		end
	end

	-- Consume
	currencies.Coins = (currencies.Coins or 0) - cost.Coins
	currencies.Gems  = (currencies.Gems  or 0) - cost.Gems

	table.sort(unitsToRemove, function(a, b) return a.index > b.index end)
	for _, entry in ipairs(unitsToRemove) do
		if entry.container[entry.index] == entry.item then
			table.remove(entry.container, entry.index)
		end
	end

	table.sort(itemsToRemove, function(a, b) return a.index > b.index end)
	for _, entry in ipairs(itemsToRemove) do
		if entry.take < (entry.item.Amount or 1) then
			entry.item.Amount -= entry.take
		elseif entry.container[entry.index] == entry.item then
			table.remove(entry.container, entry.index)
		end
	end

	-- Upgrade in place. Id is preserved so the client can re-point.
	unit.Name          = targetTemplate.Name          or unit.Name
	unit.Rarity        = targetTemplate.Rarity        or unit.Rarity
	unit.Description   = targetTemplate.Description   or unit.Description
	unit.Icon          = targetTemplate.Icon          or unit.Icon
	unit.Element       = targetTemplate.Element       or unit.Element
	unit.BasePower     = targetTemplate.BasePower     or unit.BasePower
	unit.PowerPerLevel = targetTemplate.PowerPerLevel or unit.PowerPerLevel
	unit.MaxLevel      = targetTemplate.MaxLevel      or unit.MaxLevel

	if targetTemplate.Abilities then
		unit.Abilities = deepCopy(targetTemplate.Abilities)
	end
	if targetTemplate.Passives then
		unit.Passives = deepCopy(targetTemplate.Passives)
	end
	if targetTemplate.CosmeticSlots then
		unit.CosmeticSlots = deepCopy(targetTemplate.CosmeticSlots)
	end

	unit.Evolution = deepCopy(targetTemplate.Evolution)
	unit.EvolutionStage = (unit.EvolutionStage or 0) + 1

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)

	evolveResult:FireClient(player, true, "ok", unit.Name)
	QuestService.report(player, "Evolve", 1, { Name = unit.Name, Rarity = unit.Rarity })
end)

------------------------------------------------------------------
-- GENERIC INVENTORY ACTION
------------------------------------------------------------------
inventoryAction.OnServerEvent:Connect(function(player, tabName, itemId, action)
	if not RateLimiter.hit(player, "InventoryAction", 0.3) then return end
	if type(tabName) ~= "string" then return end
	if type(itemId) ~= "string" then return end
	if type(action) ~= "string" then return end

	local data = PlayerDataStore.get(player)
	if not data then return end

	local container = data.Inventory[tabName]
	if not container then return end

	local item, idx = findById(container, itemId)
	if not item then return end

	action = string.lower(action)

	if action == "use" then
		if item.Amount and item.Amount > 1 then
			item.Amount -= 1
		else
			table.remove(container, idx)
		end
	elseif action == "discard" then
		table.remove(container, idx)
	elseif action == "equip" or action == "wear" then
		item.Equipped = true
	elseif action == "unequip" or action == "remove" then
		item.Equipped = false
	end

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)
end)
