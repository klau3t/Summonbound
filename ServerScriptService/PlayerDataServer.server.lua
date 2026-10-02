--[[
	PlayerDataServer  -  Script  (ServerScriptService)

	Loads each player's data when they join and saves it when they leave.

	Changes:
	  * Also handles players who were already in the game when this script
	    started (this happens in Studio / Team Test and would otherwise
	    leave them with no data loaded).
	  * Shutdown saving is handled inside PlayerDataStore itself.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))

local function onPlayerAdded(player)
	PlayerDataStore.load(player)
	if player.Parent then
		DataPusher.push(player)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)

-- Players that joined before this script connected
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	RateLimiter.clear(player)
	PlayerDataStore.release(player)
end)
