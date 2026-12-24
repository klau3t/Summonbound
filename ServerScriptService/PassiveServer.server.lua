--[[
	PassiveServer  -  Script  (ServerScriptService)

	Authoritative passive rolling.

	Client -> server:  RollPassives(unitId, lockedSlotList)
	Server -> client:  PassiveRollResult(success, reason, detail)

	Rules (all validated here, the client is only a view):
	  * Player must be standing near the PassivePad.
	  * Unit must exist and have passive slots (Legendary and above).
	  * Locked slots must already hold a valid passive; at least one slot must roll.
	  * Cost = RollCostPerSlot * number of slots actually rolled.
	  * Each rolled slot gets a passive (weighted by its rarity) and a letter
	    grade D..S (weighted). It replaces the old passive in that slot.
	  * Stored as { Id = "brutality", Grade = "S" }.

	The "are you sure?" popup for safeguarded rarities is a client-side
	convenience only. The server just does what a valid request asks.

	Failure reasons: restricted and policy_error (see ServerStorage/RollPolicy), cooldown, not_found, too_far, no_slots, all_locked,
	gems (detail = cost), lock_coins (detail = coin cost of keeping the locked traits). Success: reason "ok", detail = list of
	{ Slot = n, Id = "...", Grade = "S" } for every slot that was rolled.
]]

print("[PassiveServer] loading...")

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")
local Workspace         = game:GetService("Workspace")

local MenuRemotes  = ReplicatedStorage:WaitForChild("MenuRemotes")
local rollRemote   = MenuRemotes:WaitForChild("RollPassives")
local resultRemote = MenuRemotes:WaitForChild("PassiveRollResult")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))
local UnitMorphServer = require(ServerStorage:WaitForChild("UnitMorphServer"))
local RollPolicy      = require(ServerStorage:WaitForChild("RollPolicy"))
local QuestService = (function()
	local mod = ServerStorage:WaitForChild("QuestService", 5)
	local ok, res = false, nil
	if mod then ok, res = pcall(require, mod) end
	if ok and res then return res end
	warn("[PassiveServer] QuestService unavailable, quest tracking disabled: " .. tostring(res))
	return { report = function() end }
end)()

local PassiveConfig   = require(ReplicatedStorage:WaitForChild("PassiveConfig"))
local PassiveStats    = require(ReplicatedStorage:WaitForChild("PassiveStats"))

print("[PassiveServer] ready")

local rng = Random.new()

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

-- Works for any list of { Weight = number, ... }
local function pickWeighted(list)
	local total = 0
	for _, entry in ipairs(list) do
		total += entry.Weight
	end
	local r = rng:NextNumber() * total
	for _, entry in ipairs(list) do
		r -= entry.Weight
		if r <= 0 then
			return entry
		end
	end
	return list[1]
end

local function rollOne()
	local passive = pickWeighted(PassiveConfig.Passives)
	local grade   = pickWeighted(PassiveConfig.Grades)
	return { Id = passive.Id, Grade = grade.Name }
end

local function isNearPad(player)
	local pad = Workspace:FindFirstChild(PassiveConfig.PadName, true)
	if not pad or not pad:IsA("PVInstance") then
		return false
	end

	local character = player.Character
	local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
	if not root then
		return false
	end

	return (root.Position - pad:GetPivot().Position).Magnitude <= PassiveConfig.MaxPadDistance
end

------------------------------------------------------------------
-- ROLL
------------------------------------------------------------------
rollRemote.OnServerEvent:Connect(function(player, unitId, lockedList)
	local function fail(reason, detail)
		resultRemote:FireClient(player, false, reason, detail)
	end

	if not RateLimiter.hit(player, "RollPassives", 0.6) then
		return fail("cooldown")
	end
	if type(unitId) ~= "string" then
		return fail("not_found")
	end

	local allowed, policyReason = RollPolicy.check(player) -- yields: keep it before the money
	if not allowed then
		return fail(policyReason)
	end

	local data = PlayerDataStore.get(player)
	if not data then
		return fail("not_found")
	end

	if not isNearPad(player) then
		return fail("too_far")
	end

	local unit = findById(data.Inventory.Units, unitId)
	if not unit then
		return fail("not_found")
	end

	local slotCount = PassiveConfig.getSlots(unit.Rarity)
	if slotCount <= 0 then
		return fail("no_slots")
	end

	if type(unit.RolledPassives) ~= "table" then
		unit.RolledPassives = {}
	end
	local current = unit.RolledPassives

	-- Validate locks: only real slots that already hold a VALID passive.
	local locked = {}
	if type(lockedList) == "table" then
		for _, index in ipairs(lockedList) do
			if type(index) == "number" then
				index = math.floor(index)
				if index >= 1 and index <= slotCount and PassiveStats.resolve(current[index]) then
					locked[index] = true
				end
			end
		end
	end

	local toRoll = {}
	for i = 1, slotCount do
		if not locked[i] then
			table.insert(toRoll, i)
		end
	end
	if #toRoll == 0 then
		return fail("all_locked")
	end

	-- Pay: gems for every slot rolled, plus coins for every trait kept (scales with locks)
	local cost = PassiveConfig.getRollCost(#toRoll)
	local lockedCount = 0
	for _ in pairs(locked) do lockedCount += 1 end
	local lockCost = PassiveConfig.getLockCost(lockedCount)

	local currencies = data.Currencies or {}
	local currency = PassiveConfig.Currency
	local lockCurrency = PassiveConfig.LockCurrency
	if (currencies[currency] or 0) < cost then
		return fail("gems", cost)
	end
	if lockCost > 0 and (currencies[lockCurrency] or 0) < lockCost then
		return fail("lock_coins", lockCost)
	end
	currencies[currency] = (currencies[currency] or 0) - cost
	if lockCost > 0 then
		currencies[lockCurrency] = (currencies[lockCurrency] or 0) - lockCost
	end
	data.Currencies = currencies

	-- Roll. Every unlocked slot gets filled, so the array stays dense.
	for _, index in ipairs(toRoll) do
		current[index] = rollOne()
	end
	for i = #current, slotCount + 1, -1 do
		current[i] = nil
	end

	-- Live stat effect for the active morph slot
	if unit.EquippedSlot == 1 then
		UnitMorphServer.applyPassiveStats(player, unit)
	end

	PlayerDataStore.markDirty(player)

	local summary = {}
	for _, index in ipairs(toRoll) do
		local entry = current[index]
		table.insert(summary, string.format("slot %d = %s %s", index, entry.Id, entry.Grade))
	end
	print(string.format("[PassiveServer] %s rolled %s: %s",
		player.Name, tostring(unit.Name), table.concat(summary, ", ")))

	-- Result first so the client can start its slot-machine animation (it
	-- needs the final passives to land on), then the data.
	local results = {}
	for _, index in ipairs(toRoll) do
		local entry = current[index]
		table.insert(results, { Slot = index, Id = entry.Id, Grade = entry.Grade })
	end
	resultRemote:FireClient(player, true, "ok", results)
	DataPusher.push(player)
	QuestService.report(player, "RollTraits", #toRoll)
end)
