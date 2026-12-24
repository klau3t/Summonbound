--[[
	PlayerDataStore  -  ModuleScript  (ServerStorage)

	Single source of truth for all persistent player data.
	Server-only.

	Data shape:
		{
			SchemaVersion = 5,
			Currencies = { Gems = 700, Coins = 0, Tickets = 0 },
			Inventory = {
				Units     = { unitData, ... },
				Items     = { itemData, ... },
				Cosmetics = { cosmeticData, ... },
			},
			EquippedSlots = { [1] = unitId, [2] = nil, [3] = nil },
			Meta = { FirstJoin = 1727..., LastSave = 1727... }
		}

	PERSISTENCE NOTES (why units stay between Studio / Team Test sessions)
	  * Studio needs  Game Settings > Security > "Enable Studio Access to API
	    Services"  turned ON, otherwise every DataStore call fails.
	  * A failed LOAD no longer hands out blank data that then overwrites the
	    real save. The player gets temporary data that is never saved.
	  * Loads and saves retry a few times.
	  * Session locks are skipped in Studio and ignored when they belong to
	    this same server, so quick stop/start cycles can't lock you out.
	  * The lock is only ever changed with UpdateAsync (one atomic step), is
	    renewed while the player is in the game, and is only given up by the
	    server that owns it. A server that loses the lock stops saving.
	  * On shutdown (Studio Stop / Team Test closing) every player is saved
	    and the server waits for in-flight saves before it closes.
	  * EquippedSlots is saved with STRING keys ("1","2","3"). A table like
	    {[2]=id} (only slot 2 equipped) is a sparse array, which DataStores
	    refuse to save, so the whole save used to fail silently.
	  * Each player gets attributes the UI reads to show a warning when saving
	    is not working:  DataStatus ("saved" / "temporary"), DataStatusReason,
	    DataUnitCount.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService      = game:GetService("HttpService")
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local ServerStorage    = game:GetService("ServerStorage")

local ItemSchemas = require(ServerStorage:WaitForChild("ItemSchemas"))

local SCHEMA_VERSION = 5
local AUTOSAVE_INTERVAL = 30   -- changed data is written at least this often
local SESSION_LOCK_FORMAT = "session_%d"
local DATA_KEY_FORMAT = "player_%d"

local LOCK_TIMEOUT = 60            -- seconds before another server's lock is considered stale
local LOCK_RENEW = 20              -- seconds between renewals while the player is here
local MAX_ATTEMPTS = 3             -- DataStore retries
local SHUTDOWN_WAIT = 25           -- seconds BindToClose waits for saves

local IS_STUDIO = RunService:IsStudio()
local SKIP_LOCK_IN_STUDIO = true   -- Studio sessions don't need cross-server locks

local mainStore = DataStoreService:GetDataStore("PlayerData_v1")
local lockStore = DataStoreService:GetDataStore("PlayerDataLocks_v1")

local cache     = {}
local locked    = {}
local dirty     = {}
local lockTime  = {}   -- [player] = os.time() when we last confirmed we own the lock
local releasing = {}   -- [userId] = true while that player's last save is being written
local pendingReleases = 0

------------------------------------------------------------------
-- DATASTORE HELPERS
------------------------------------------------------------------
local warnedOnce = {}
local lastFailureReason = "unknown error"

local function warnOnce(key, text)
	if warnedOnce[key] then return end
	warnedOnce[key] = true
	warn("[PlayerDataStore] " .. text)
end

-- Runs fn with retries. Returns ok, result_or_error.
-- lastFailureReason is updated with a human-readable cause on failure.
local function attempt(fn)
	local lastErr
	for i = 1, MAX_ATTEMPTS do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result

		local msg = tostring(result)
		if msg:find("Studio access to APIs is not allowed", 1, true) then
			lastFailureReason = "Studio API access is OFF (Game Settings > Security > Enable Studio Access to API Services)"
			warnOnce("api", "DataStores are blocked in Studio. Turn ON Game Settings > Security > "
				.. "'Enable Studio Access to API Services' or nothing will save.")
			return false, result -- retrying won't help
		elseif msg:lower():find("publish", 1, true) then
			lastFailureReason = "This place is not published. Publish it to Roblox to use DataStores in Studio"
			warnOnce("publish", "This place must be PUBLISHED to Roblox (File > Publish to Roblox) "
				.. "before DataStores work in Studio.")
			return false, result
		end

		lastFailureReason = msg
		if i < MAX_ATTEMPTS then
			task.wait(i) -- 1s, 2s
		end
	end
	return false, lastErr
end

-- UI-facing status (read by GameMenus)
local function setStatus(player, status, reason, unitCount)
	pcall(function()
		player:SetAttribute("DataStatus", status)
		player:SetAttribute("DataStatusReason", reason or "")
		player:SetAttribute("DataUnitCount", unitCount or 0)
	end)
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do
		out[k] = deepCopy(v)
	end
	return out
end

-- Makes any value safe for DataStores: drops functions/Instances/etc, fixes
-- NaN/inf, and turns sparse or mixed tables into string-keyed ones (DataStores
-- reject those and the WHOLE save would silently fail).
local function sanitize(v)
	local t = type(v)
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return 0 end
		return v
	elseif t == "string" or t == "boolean" then
		return v
	elseif t == "table" then
		local count, maxIndex, allInts = 0, 0, true
		for k in pairs(v) do
			count += 1
			if type(k) == "number" and k >= 1 and k % 1 == 0 then
				if k > maxIndex then maxIndex = k end
			else
				allInts = false
			end
		end
		local out = {}
		if allInts and maxIndex == count then
			for i = 1, count do
				local c = sanitize(v[i])
				if c == nil then c = false end
				out[i] = c
			end
		else
			for k, val in pairs(v) do
				local c = sanitize(val)
				if c ~= nil then out[tostring(k)] = c end
			end
		end
		return out
	end
	return nil
end

-- DataStores can't save sparse arrays, and EquippedSlots is often sparse
-- ({[2]=id}). Save it with string keys instead.
local function buildSaveCopy(data)
	local copy = deepCopy(data)
	local slots = {}
	for k, v in pairs(data.EquippedSlots or {}) do
		local n = tonumber(k)
		if n and v ~= nil then
			slots[tostring(math.floor(n))] = v
		end
	end
	copy.EquippedSlots = slots
	return sanitize(copy)
end

-- Accepts either format (old numeric keys or new string keys).
local function decodeSlots(raw)
	local out = {}
	if type(raw) == "table" then
		for k, v in pairs(raw) do
			local n = tonumber(k)
			if n and v ~= nil then
				out[math.floor(n)] = v
			end
		end
	end
	return out
end

------------------------------------------------------------------
-- DEFAULT DATA
------------------------------------------------------------------
local function defaultData(userId)
	return {
		SchemaVersion = SCHEMA_VERSION,
		Currencies = { Gems = 700, Coins = 0, Tickets = 0 },
		Inventory = { Units = {}, Items = {}, Cosmetics = {} },
		EquippedSlots = { [1] = nil, [2] = nil, [3] = nil },
		Meta = { FirstJoin = os.time(), LastSave = 0 },
	}
end

------------------------------------------------------------------
-- SESSION LOCK
------------------------------------------------------------------
local function lockKey(userId)
	return string.format(SESSION_LOCK_FORMAT, userId)
end

-- Runs decide(currentLock) inside one UpdateAsync. decide returns the new lock, or nil
-- to leave it alone. Returns true (written), false (left alone) or nil (DataStore error).
local function updateLock(userId, decide)
	local wrote = false
	local ok = attempt(function()
		lockStore:UpdateAsync(lockKey(userId), function(current)
			local new = decide(type(current) == "table" and current or {})
			wrote = new ~= nil
			return new
		end)
	end)
	if not ok then return nil end
	return wrote
end

local function acquireLock(userId)
	if IS_STUDIO and SKIP_LOCK_IN_STUDIO then
		return true
	end
	return updateLock(userId, function(lock)
		local now = os.time()
		if lock.job and lock.job ~= game.JobId and now - (lock.time or 0) < LOCK_TIMEOUT then
			return nil
		end
		return { time = now, job = game.JobId }
	end) == true
end

-- Only gives up a lock this server owns. No job and time 0 = free for anyone.
local function releaseLock(userId)
	if IS_STUDIO and SKIP_LOCK_IN_STUDIO then
		return
	end
	updateLock(userId, function(lock)
		if lock.job ~= game.JobId then return nil end
		return { time = 0 }
	end)
end

-- True while this server may still write the player's save. Renews the lock when it is
-- due. If another server took it, saving stops so its newer data is never overwritten.
local function keepLock(player)
	if IS_STUDIO and SKIP_LOCK_IN_STUDIO then
		return true
	end
	if os.time() - lockTime[player] < LOCK_RENEW then
		return true
	end
	local startedAt = os.time()
	local renewed = updateLock(player.UserId, function(lock)
		if lock.job ~= game.JobId then return nil end
		return { time = os.time(), job = game.JobId }
	end)
	if not lockTime[player] then
		return false -- they left while we were asking
	end
	if renewed then
		lockTime[player] = startedAt
		return true
	end
	if renewed == nil then
		-- DataStore trouble: nobody can take the lock until it goes stale
		return os.time() - lockTime[player] < LOCK_TIMEOUT
	end
	locked[player] = false
	dirty[player] = false
	setStatus(player, "temporary", "Your save is open on another server. Rejoin to keep playing safely", 0)
	warn("[PlayerDataStore] Lost the save lock for " .. player.Name .. ". Nothing more will be saved this session.")
	return false
end

------------------------------------------------------------------
-- SAVE / LOAD
------------------------------------------------------------------
-- Returns ok, stored.  ok=false means the read FAILED (not "no data").
local function loadFromStore(userId)
	local key = string.format(DATA_KEY_FORMAT, userId)
	local ok, stored = attempt(function() return mainStore:GetAsync(key) end)
	if not ok then
		return false, nil
	end
	if type(stored) ~= "table" then
		return true, nil -- genuinely new player
	end
	return true, stored
end

local function saveToStore(userId, data)
	local key = string.format(DATA_KEY_FORMAT, userId)
	data.Meta.LastSave = os.time()

	local payload = buildSaveCopy(data)
	local encOk, encErr = pcall(function() return HttpService:JSONEncode(payload) end)
	if not encOk then
		lastFailureReason = "data could not be encoded: " .. tostring(encErr)
		warn("[PlayerDataStore] Save for " .. tostring(userId) .. " is not serializable: " .. tostring(encErr))
		return false
	end
	local ok, err = attempt(function()
		mainStore:SetAsync(key, payload)
	end)
	if not ok then
		warn("[PlayerDataStore] Save failed for " .. tostring(userId) .. ": " .. tostring(err))
		return false
	end
	return true
end

------------------------------------------------------------------
-- MIGRATIONS
------------------------------------------------------------------
local function migrate(stored)
	local v = stored.SchemaVersion or 0

	if v < 1 then
		stored.EquippedSlots = stored.EquippedSlots or { [1] = nil, [2] = nil, [3] = nil }
		stored.Meta = stored.Meta or { FirstJoin = os.time(), LastSave = 0 }
		stored.Currencies = stored.Currencies or { Gems = 700, Coins = 0, Tickets = 0 }
		stored.Inventory = stored.Inventory or { Units = {}, Items = {}, Cosmetics = {} }
		v = 1
	end

	if v < 2 then
		for _, list in pairs(stored.Inventory or {}) do
			for _, item in ipairs(list) do
				if item.Class == "Unit" then
					item.Abilities = item.Abilities or {}
					item.Passives = item.Passives or {}
					item.EquippedCosmetics = item.EquippedCosmetics or {}
					item.EvolutionStage = item.EvolutionStage or 0
					item.Locked = item.Locked == true
					item.Tradeable = item.Tradeable ~= false
				end
			end
		end
		v = 2
	end

	if v < 3 then
		for _, list in pairs(stored.Inventory or {}) do
			for _, item in ipairs(list) do
				if item.Class == "Unit" then
					item.Abilities = item.Abilities or {}
					item.Passives = item.Passives or {}
					item.EquippedCosmetics = item.EquippedCosmetics or {}
					item.AbilityIds = nil
					item.PassiveIds = nil
					item.Favorite = item.Favorite == true
				end
			end
		end
		v = 3
	end

	if v < 4 then
		for _, list in pairs(stored.Inventory or {}) do
			for _, item in ipairs(list) do
				if item.Class == "Unit" then
					item.XPToNext = nil
				end
			end
		end
		v = 4
	end

	if v < 5 then
		-- Convert old EvolvesTo/EvolvesAt into the new Evolution table.
		-- Existing saves only ever had level-only evolutions, so the
		-- converted table just carries ToTemplate + Level.
		for _, list in pairs(stored.Inventory or {}) do
			for _, item in ipairs(list) do
				if item.Class == "Unit" then
					if item.EvolvesTo then
						item.Evolution = {
							ToTemplate = item.EvolvesTo,
							Level      = item.EvolvesAt or 1,
						}
					end
					item.EvolvesTo = nil
					item.EvolvesAt = nil
				end
			end
		end
		v = 5
	end

	stored.SchemaVersion = SCHEMA_VERSION
	return stored
end

------------------------------------------------------------------
-- PER-ITEM NORMALIZATION
------------------------------------------------------------------
local function normalizeInventory(data)
	data.Inventory = data.Inventory or { Units = {}, Items = {}, Cosmetics = {} }

	for className, list in pairs(data.Inventory) do
		if type(list) ~= "table" then
			data.Inventory[className] = {}
		else
			for i = #list, 1, -1 do
				local raw = list[i]
				if type(raw) ~= "table" then
					table.remove(list, i)
				else
					local migrated = ItemSchemas.migrate(className, raw)
					if migrated then
						list[i] = migrated
					else
						table.remove(list, i)
					end
				end
			end
		end
	end

	for _, key in ipairs({ "Units", "Items", "Cosmetics" }) do
		if not data.Inventory[key] then
			data.Inventory[key] = {}
		end
	end
end

------------------------------------------------------------------
-- PUBLIC API
------------------------------------------------------------------
local PlayerDataStore = {}

-- Gives the player throw-away data that is NEVER saved. Used whenever we
-- could not safely read their real data, so nothing gets overwritten.
local function useTemporaryData(player, reason)
	warn("[PlayerDataStore] " .. reason .. " for " .. player.Name
		.. ". Using TEMPORARY data. Nothing will be saved this session.")
	cache[player]  = defaultData(player.UserId)
	locked[player] = false
	dirty[player]  = false
	setStatus(player, "temporary", reason, 0)
	return cache[player]
end

function PlayerDataStore.load(player)
	if cache[player] then
		return cache[player] -- already loaded (e.g. the join loop ran twice)
	end

	local userId = player.UserId

	-- Rejoined this same server: let the last session finish saving first.
	while releasing[userId] do
		task.wait(0.1)
	end

	-- Arriving from another place of this experience, the old server may still
	-- be releasing the save. Give it a few seconds before giving up.
	local lockedAt = os.time()
	local gotLock = acquireLock(userId)
	for _ = 1, 6 do
		if gotLock or not player.Parent then break end
		task.wait(2)
		lockedAt = os.time()
		gotLock = acquireLock(userId)
	end
	if not gotLock then
		return useTemporaryData(player, "Another session still holds your save. Wait about a minute and rejoin")
	end

	local ok, stored = loadFromStore(userId)
	if not ok then
		releaseLock(userId)
		return useTemporaryData(player, "Could not read saved data: " .. tostring(lastFailureReason))
	end

	if not stored then
		stored = defaultData(userId)
	else
		stored = migrate(stored)

		stored.Currencies = stored.Currencies or {}
		for _, k in ipairs({ "Gems", "Coins", "Tickets" }) do
			if stored.Currencies[k] == nil then
				stored.Currencies[k] = 0
			end
		end

		normalizeInventory(stored)
	end
	stored.EquippedSlots = decodeSlots(stored.EquippedSlots)

	-- The player may have left while we were waiting on the DataStore.
	if not player.Parent then
		releaseLock(userId)
		return stored
	end

	cache[player]  = stored
	lockTime[player] = lockedAt
	locked[player] = true
	dirty[player]  = false

	local unitCount = #stored.Inventory.Units
	setStatus(player, "saved", "", unitCount)
	print(string.format("[PlayerDataStore] Loaded %s: %d units, %d gems",
		player.Name, unitCount, stored.Currencies.Gems or 0))
	return stored
end

function PlayerDataStore.get(player)
	return cache[player]
end

function PlayerDataStore.waitFor(player)
	while not cache[player] do
		task.wait(0.1)
	end
	return cache[player]
end

function PlayerDataStore.markDirty(player)
	if locked[player] then
		dirty[player] = true
		PlayerDataStore.saveSoon(player, 5)
	end
end

-- Save soon (a few seconds) instead of waiting for the next autosave. Use
-- after big changes (summons, rolls) so a Studio Stop right after still keeps them.
local savePending = {}
function PlayerDataStore.saveSoon(player, delaySeconds)
	if not locked[player] or savePending[player] then return end
	savePending[player] = true
	task.delay(delaySeconds or 3, function()
		savePending[player] = nil
		if player.Parent and locked[player] then
			PlayerDataStore.save(player)
		end
	end)
end

function PlayerDataStore.save(player)
	if not locked[player] then return end
	local data = cache[player]
	if not data then return end
	if not keepLock(player) or not locked[player] then return end
	if saveToStore(player.UserId, data) then
		dirty[player] = false
		setStatus(player, "saved", "", #data.Inventory.Units)
		print(string.format("[PlayerDataStore] Saved %s: %d units", player.Name, #data.Inventory.Units))
	else
		setStatus(player, "temporary", "Saving failed: " .. tostring(lastFailureReason), #data.Inventory.Units)
	end
end

function PlayerDataStore.release(player)
	local userId = player.UserId
	if releasing[userId] then return end
	releasing[userId] = true
	pendingReleases += 1

	if locked[player] then
		PlayerDataStore.save(player)
		releaseLock(userId)
	end
	cache[player]  = nil
	locked[player] = nil
	dirty[player]  = nil
	lockTime[player] = nil

	releasing[userId] = nil
	pendingReleases -= 1
end

------------------------------------------------------------------
-- AUTOSAVE
------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for player, isDirty in pairs(dirty) do
			if isDirty and player.Parent then
				task.spawn(PlayerDataStore.save, player)
			end
		end
	end
end)

------------------------------------------------------------------
-- LOCK RENEWAL  (the lock goes stale after LOCK_TIMEOUT seconds)
------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(LOCK_RENEW)
		for player, isLocked in pairs(locked) do
			if isLocked and player.Parent then
				task.spawn(keepLock, player)
			end
		end
	end
end)

------------------------------------------------------------------
-- SHUTDOWN  (Studio Stop, Team Test closing, server shutdown)
-- Saves everyone still cached, including players whose PlayerRemoving
-- save is still running, and waits for all of it before the server dies.
------------------------------------------------------------------
game:BindToClose(function()
	local remaining = {}
	for player in pairs(cache) do
		table.insert(remaining, player)
	end
	for _, player in ipairs(remaining) do
		task.spawn(PlayerDataStore.release, player)
	end

	local deadline = os.clock() + SHUTDOWN_WAIT
	while pendingReleases > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return PlayerDataStore
