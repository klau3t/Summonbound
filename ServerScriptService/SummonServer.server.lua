--[[
	SummonServer  -  Script  (ServerScriptService)
	Authoritative summon handling. Mutations flow through PlayerDataStore.

	Change: summons are refused when they would put the player over their
	unit storage cap (ReplicatedStorage/InventoryConfig). Nothing is charged.
	The same goes for players who may not buy random rolls (ServerStorage/RollPolicy).

	Server -> client:  SummonResult(templates)  or  SummonResult(nil, reason)
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local MenuRemotes = ReplicatedStorage:WaitForChild("MenuRemotes")
local summonUnit   = MenuRemotes:WaitForChild("SummonUnit")
local summonResult = MenuRemotes:WaitForChild("SummonResult")

local UnitDatabase    = require(ReplicatedStorage:WaitForChild("UnitDatabase"))
local SummonRotation  = require(ReplicatedStorage:WaitForChild("SummonRotation"))
local SummonConfig    = require(ReplicatedStorage:WaitForChild("SummonConfig"))
local InventoryConfig = require(ReplicatedStorage:WaitForChild("InventoryConfig"))
local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))
local ItemSchemas     = require(ServerStorage:WaitForChild("ItemSchemas"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))
local RollPolicy      = require(ServerStorage:WaitForChild("RollPolicy"))
local QuestService = (function()
	local mod = ServerStorage:WaitForChild("QuestService", 5)
	local ok, res = false, nil
	if mod then ok, res = pcall(require, mod) end
	if ok and res then return res end
	warn("[SummonServer] QuestService unavailable, quest tracking disabled: " .. tostring(res))
	return { report = function() end }
end)()

------------------------------------------------------------------
-- UTIL
------------------------------------------------------------------
local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do
		out[k] = deepCopy(v)
	end
	return out
end

local function buildUnitFromTemplate(template)
	local raw = {
		Class = "Unit",
		Name = template.Name,
		Rarity = template.Rarity,
		Description = template.Description,
		Icon = template.Icon,
		Element = template.Element or "Neutral",
		BasePower = template.BasePower,
		PowerPerLevel = template.PowerPerLevel,
		MaxLevel = template.MaxLevel,
		Level = 0,
		XP = 0,
		Amount = 1,

		Abilities     = deepCopy(template.Abilities) or {},
		Passives      = deepCopy(template.Passives) or {},
		CosmeticSlots = deepCopy(template.CosmeticSlots),

		EquippedCosmetics = {},
		EvolutionStage = 0,
		Evolution = deepCopy(template.Evolution),  -- nil if not evolvable

		Locked = false,
		Tradeable = true,
		OwnerUserId = nil,
		Favorite = false,
	}
	return ItemSchemas.migrate("Unit", raw)
end

------------------------------------------------------------------
-- SUMMON
------------------------------------------------------------------
summonUnit.OnServerEvent:Connect(function(player, tabKey, rolls)
	if not RateLimiter.hit(player, "SummonUnit", 0.5) then return end
	if type(tabKey) ~= "string" then return end
	if tabKey ~= "Gems" and tabKey ~= "Coins" then return end
	if type(rolls) ~= "number" then return end
	rolls = math.floor(rolls)
	if rolls ~= 1 and rolls ~= 10 and rolls ~= 50 then return end

	local allowed, reason = RollPolicy.check(player) -- yields: keep it before the money
	if not allowed then
		summonResult:FireClient(player, nil, reason)
		return
	end

	local data = PlayerDataStore.get(player)
	if not data then return end

	-- Unit storage cap
	local capacity = InventoryConfig.getCapacity(data.UnitCapacityUpgrades)
	if #data.Inventory.Units + rolls > capacity then return end

	local tab = SummonConfig.Tabs[tabKey]
	if not tab then return end
	local option
	for _, o in ipairs(tab.Options) do
		if o.Rolls == rolls then option = o; break end
	end
	if not option then return end

	local currency = option.Cost.Currency
	local amount   = option.Cost.Amount
	local have     = data.Currencies[currency] or 0
	if have < amount then return end

	data.Currencies[currency] = have - amount

	local templates = {}
	for _ = 1, rolls do
		local t = SummonRotation.roll(tabKey)
		if t then table.insert(templates, t) end
	end
	if #templates == 0 then
		data.Currencies[currency] = have  -- refund
		return
	end

	for _, t in ipairs(templates) do
		table.insert(data.Inventory.Units, buildUnitFromTemplate(t))
	end

	PlayerDataStore.markDirty(player)

	summonResult:FireClient(player, templates)
	DataPusher.push(player)

	QuestService.report(player, "Summon", #templates, { Tab = tabKey })
	for _, t in ipairs(templates) do
		QuestService.report(player, "Obtain", 1, { Name = t.Name, Rarity = t.Rarity, Element = t.Element })
	end
end)
