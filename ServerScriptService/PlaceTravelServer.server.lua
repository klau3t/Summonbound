--[[
	PlaceTravelServer  -  Script  (ServerScriptService)

	Sends players to other places of this experience (see PlaceConfig).
	Each Part in Workspace/PlaceDoors named like a key in PlaceConfig.Places
	gets a ProximityPrompt. The server does the teleport; the player's data
	is saved first so it is up to date in the other place.

	Teleports only work in the published game, not in Studio Play.
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")
local RunService        = game:GetService("RunService")
local TeleportService   = game:GetService("TeleportService")
local Workspace         = game:GetService("Workspace")

local Config          = require(ReplicatedStorage:WaitForChild("PlaceConfig"))
local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))

local traveling = {}

local function travel(player, key)
	local place = Config.Places[key]
	if not place or type(place.PlaceId) ~= "number" or place.PlaceId <= 0 then
		warn("[PlaceTravel] '" .. tostring(key) .. "' has no valid PlaceId in PlaceConfig")
		return
	end
	if traveling[player] then return end
	traveling[player] = true

	-- save first so the other place loads fresh data
	pcall(PlayerDataStore.save, player)

	local ok, err = pcall(function()
		local options = Instance.new("TeleportOptions")
		TeleportService:TeleportAsync(place.PlaceId, { player }, options)
	end)
	if not ok then
		if RunService:IsStudio() then
			warn("[PlaceTravel] Teleport failed for " .. player.Name .. " (" .. tostring(err) .. "). "
				.. "You are running in STUDIO, which can't teleport between places. "
				.. "Publish the game and join it from the Roblox app/website to test travel.")
		else
			warn("[PlaceTravel] Teleport failed for " .. player.Name .. " (" .. tostring(err) .. "). "
				.. "Check the PlaceId in PlaceConfig is a place of THIS experience and that the place is published.")
		end
	end
	task.delay(8, function() traveling[player] = nil end)
end

local function hook(door)
	if not door:IsA("BasePart") then return end
	local place = Config.Places[door.Name]
	if not place then return end
	if door:FindFirstChildOfClass("ProximityPrompt") then return end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = place.Prompt or "Travel"
	prompt.ObjectText = place.Hint or door.Name
	prompt.MaxActivationDistance = Config.MaxDistance or 12
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.4
	prompt.Parent = door
	prompt.Triggered:Connect(function(player)
		travel(player, door.Name)
	end)
end

local folder = Workspace:WaitForChild(Config.DoorFolder or "PlaceDoors", 30)
if folder then
	for _, d in ipairs(folder:GetChildren()) do hook(d) end
	folder.ChildAdded:Connect(hook)
else
	warn("[PlaceTravel] No Folder '" .. tostring(Config.DoorFolder) .. "' in Workspace; no travel doors")
end

Players.PlayerRemoving:Connect(function(p) traveling[p] = nil end)
