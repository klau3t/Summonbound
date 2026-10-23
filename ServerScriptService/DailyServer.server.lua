--[[
	DailyServer  -  Script  (ServerScriptService)

	Authoritative daily rewards.

	Client -> server:  ClaimDaily(day)
	The server decides everything:
	  * the player's day (1-7) and next claim time live in their saved data
	    (data.Daily = { Day = 1, NextTime = 0 }) and are mirrored to the player
	    attributes DailyDay / DailyNextTime, which the menu displays;
	  * a claim only works once NextTime has passed, and only for the
	    player's current day (the number sent by the client is just a check);
	  * the reward is read from ReplicatedStorage/DailyConfig, the same list
	    the menu shows, and given for real (currency, items, units, cosmetics).
]]

print("[DailyServer] loading...")

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local MenuRemotes = ReplicatedStorage:WaitForChild("MenuRemotes")
local claimRemote = MenuRemotes:WaitForChild("ClaimDaily")

local Config          = require(ReplicatedStorage:WaitForChild("DailyConfig"))
local UnitDatabase    = require(ReplicatedStorage:WaitForChild("UnitDatabase"))
local ItemDatabase    = require(ReplicatedStorage:WaitForChild("ItemDatabase"))
local CosmeticDatabase = require(ReplicatedStorage:WaitForChild("CosmeticDatabase"))
local InventoryConfig = require(ReplicatedStorage:WaitForChild("InventoryConfig"))

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))
local ItemServer      = require(ServerStorage:WaitForChild("ItemServer"))

local DAYS = 7
local CURRENCIES = { gems = "Gems", coins = "Coins", tickets = "Tickets" }

------------------------------------------------------------------
-- STATE
------------------------------------------------------------------
local function state(data)
	if type(data.Daily) ~= "table" then
		data.Daily = { Day = 1, NextTime = 0 }
	end
	local d = data.Daily
	d.Day = math.clamp(math.floor(tonumber(d.Day) or 1), 1, DAYS)
	d.NextTime = tonumber(d.NextTime) or 0
	return d
end

local function mirror(player, d)
	player:SetAttribute("DailyDay", d.Day)
	player:SetAttribute("DailyNextTime", d.NextTime)
end

------------------------------------------------------------------
-- REWARD PARSING
------------------------------------------------------------------
-- "5x XP Crystal" / "XP Crystal x5" / "100 Coins" -> base name, count
local function splitCount(text)
	text = text:gsub("^%s+", ""):gsub("%s+$", "")
	local lead, rest = text:match("^(%d[%d,]*)%s*[xX]?%s*(.+)$")
	if lead then
		return rest, tonumber((lead:gsub(",", ""))) or 1
	end
	local base, trail = text:match("^(.-)%s*[xX]%s*(%d+)$")
	if base and base ~= "" then
		return base, tonumber(trail) or 1
	end
	return text, 1
end

-- Turns one reward string into a list of grants {kind, name, count}
local function parseReward(text)
	if type(text) ~= "string" or text:gsub("%s", "") == "" then
		return nil
	end
	local base, count = splitCount(text)

	local currency = CURRENCIES[base:lower()]
	if currency then
		return { kind = "Currency", name = currency, count = count }
	end
	if ItemDatabase.getByName(base) then
		return { kind = "Item", name = base, count = count }
	end
	if ItemDatabase.getByName(text) then
		return { kind = "Item", name = text, count = 1 }
	end
	if UnitDatabase.getTemplateByName(text) then
		return { kind = "Unit", name = text, count = 1 }
	end
	if UnitDatabase.getTemplateByName(base) then
		return { kind = "Unit", name = base, count = 1 }
	end
	if CosmeticDatabase.getByName(text) then
		return { kind = "Cosmetic", name = text, count = 1 }
	end
	return nil
end

local function rewardGrants(day)
	local entry = Config.Rewards[day]
	local texts = {}
	if type(entry) == "string" then
		texts = { entry }
	elseif type(entry) == "table" then
		if type(entry.Rewards) == "table" then
			texts = entry.Rewards
		elseif entry.Name then
			texts = { tostring(entry.Name) }
		end
	end

	local grants, problems = {}, {}
	for _, t in ipairs(texts) do
		local g = parseReward(t)
		if g then
			table.insert(grants, g)
		elseif type(t) == "string" and t:gsub("%s", "") ~= "" then
			table.insert(problems, t)
		end
	end
	return grants, problems
end

local function give(player, data, grants)
	data.Currencies = data.Currencies or {}
	for _, g in ipairs(grants) do
		if g.kind == "Currency" then
			data.Currencies[g.name] = (data.Currencies[g.name] or 0) + g.count
		elseif g.kind == "Item" then
			ItemServer.grantItem(player, g.name, g.count)
		elseif g.kind == "Unit" then
			ItemServer.grantUnit(player, UnitDatabase.getTemplateByName(g.name))
		elseif g.kind == "Cosmetic" then
			ItemServer.grantCosmetic(player, g.name)
		end
	end
end

------------------------------------------------------------------
-- CLAIM
------------------------------------------------------------------
claimRemote.OnServerEvent:Connect(function(player, day)
	if not RateLimiter.hit(player, "ClaimDaily", 0.5) then return end

	local data = PlayerDataStore.get(player)
	if not data then return end
	local d = state(data)

	if os.time() < d.NextTime then
		mirror(player, d) -- client was ahead of the server: put it back
		return
	end
	if day ~= nil and day ~= d.Day then
		mirror(player, d)
		return
	end

	local claimed = d.Day
	local grants, problems = rewardGrants(claimed)
	for _, bad in ipairs(problems) do
		warn(string.format("[DailyServer] Day %d reward '%s' is not a currency, item, unit or cosmetic, so it can't be given. Check ReplicatedStorage/DailyConfig.", claimed, bad))
	end

	-- every unit / item / cosmetic grant takes one storage slot; no room = no claim
	local needs = { Units = 0, Items = 0, Cosmetics = 0 }
	for _, g in ipairs(grants) do
		local kind = g.kind .. "s"
		if needs[kind] then needs[kind] += 1 end
	end
	if InventoryConfig.roomFor(data, needs) then
		mirror(player, d) -- the menu checks this first; just keep it in sync
		return
	end

	give(player, data, grants)

	d.Day = (claimed >= DAYS) and 1 or (claimed + 1)
	d.NextTime = os.time() + (tonumber(Config.Cooldown) or 24 * 60 * 60)
	mirror(player, d)

	PlayerDataStore.markDirty(player)
	PlayerDataStore.saveSoon(player, 1)
	DataPusher.push(player)

	local parts = {}
	for _, g in ipairs(grants) do
		table.insert(parts, string.format("%s x%d", g.name, g.count))
	end
	print(string.format("[DailyServer] %s claimed day %d: %s", player.Name, claimed,
		#parts > 0 and table.concat(parts, ", ") or "(nothing set)"))
end)

------------------------------------------------------------------
-- JOIN
------------------------------------------------------------------
local function setup(player)
	local data = PlayerDataStore.get(player)
	while not data and player.Parent do
		task.wait(0.2)
		data = PlayerDataStore.get(player)
	end
	if data then mirror(player, state(data)) end
end

Players.PlayerAdded:Connect(function(p) task.spawn(setup, p) end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(setup, p) end

print("[DailyServer] ready")
