--[[
	TempCurrencyPad  -  Script  (ServerScriptService)
	TEMPORARY. Delete before going live.

	Touch the Part named "CurrencyPad" in Workspace to receive free
	gems and coins. Uses PlayerDataStore so the values persist across
	the session and reach the HUD correctly.

	Setup:
		1. Create a Part in Workspace.
		2. Rename it to "CurrencyPad".
		3. Anchor it. CanCollide = true is more reliable.
		4. Size it big enough to walk on, e.g. 10 x 1 x 10.
]]

local Players        = game:GetService("Players")
local ServerStorage  = game:GetService("ServerStorage")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))

local PART_NAME       = "CurrencyPad"
local GEM_AMOUNT      = 10000
local COIN_AMOUNT     = 10000
local TOUCH_COOLDOWN  = 1.5

local lastTouched = {}

local pad = workspace:WaitForChild(PART_NAME, 30)
if not pad or not pad:IsA("BasePart") then
	warn("[TempCurrencyPad] No BasePart named '" .. PART_NAME .. "' in Workspace.")
	return
end

print("[TempCurrencyPad] found pad at", pad.Position)

-- Wait for a player's data to be ready, up to `timeout` seconds.
local function waitForData(player, timeout)
	local start = os.clock()
	timeout = timeout or 10
	while os.clock() - start < timeout do
		local d = PlayerDataStore.get(player)
		if d then return d end
		task.wait(0.1)
	end
	return nil
end

pad.Touched:Connect(function(hit)
	local character = hit and hit.Parent
	if not character then return end

	local player = Players:GetPlayerFromCharacter(character)
	if not player then return end

	local now = os.clock()
	if lastTouched[player] and (now - lastTouched[player]) < TOUCH_COOLDOWN then
		return
	end

	local data = waitForData(player, 5)
	if not data then
		warn("[TempCurrencyPad] PlayerDataStore.get(" .. player.Name .. ") returned nil")
		return
	end

	lastTouched[player] = now

	data.Currencies = data.Currencies or {}
	data.Currencies.Gems  = (data.Currencies.Gems  or 0) + GEM_AMOUNT
	data.Currencies.Coins = (data.Currencies.Coins or 0) + COIN_AMOUNT

	PlayerDataStore.markDirty(player)
	DataPusher.push(player)

	print("[TempCurrencyPad] awarded", GEM_AMOUNT, "gems and", COIN_AMOUNT,
		"coins to", player.Name, "| totals:",
		data.Currencies.Gems, "/", data.Currencies.Coins)
end)

Players.PlayerRemoving:Connect(function(player)
	lastTouched[player] = nil
end)

print("[TempCurrencyPad] active — touch '" .. PART_NAME .. "' to receive "
	.. GEM_AMOUNT .. " gems and " .. COIN_AMOUNT .. " coins.")
