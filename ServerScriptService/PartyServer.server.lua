--[[
	PartyServer  -  Script  (ServerScriptService)

	Client -> server (all validated here, see ServerStorage/PartyService):
	    PartyInvite(userId)            invite a player (leader / solo only)
	    PartyRespond(inviterId, bool)  accept or decline an invite
	    PartyKick(userId)              leader removes a member
	    PartyLeave()                   leave your party
	    PartyReady(bool)               set your ready state
	    PlayLevel(tabName, levelId)    start a level from ReplicatedStorage/StageConfig that
	                                   the player has unlocked (leader; everyone else ready)

	Starting a level fires the BindableEvent  ServerStorage/PartyLevelStart  with
	    (leader, members, tabName, levelId)
	Connect to it from whatever teleports players into your levels.
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local PartyService = require(ServerStorage:WaitForChild("PartyService"))
local RateLimiter  = require(ServerStorage:WaitForChild("RateLimiter"))
local StageConfig  = require(ReplicatedStorage:WaitForChild("StageConfig"))

local MenuRemotes = ReplicatedStorage:WaitForChild("MenuRemotes")

local function need(name)
	local r = MenuRemotes:WaitForChild(name, 10)
	if not (r and r:IsA("RemoteEvent")) then
		error(string.format("[PartyServer] RemoteEvent '%s' is missing in ReplicatedStorage/MenuRemotes", name), 0)
	end
	return r
end

local inviteRemote  = need("PartyInvite")
local respondRemote = need("PartyRespond")
local kickRemote    = need("PartyKick")
local leaveRemote   = need("PartyLeave")
local readyRemote   = need("PartyReady")
local playRemote    = need("PlayLevel")
local partyUpdate   = need("PartyUpdate")

-- other server scripts connect to this to actually start a level
local levelStart = ServerStorage:FindFirstChild("PartyLevelStart")
if not levelStart then
	levelStart = Instance.new("BindableEvent")
	levelStart.Name = "PartyLevelStart"
	levelStart.Parent = ServerStorage
end

inviteRemote.OnServerEvent:Connect(function(player, userId)
	if not RateLimiter.hit(player, "PartyInvite", 0.5) then return end
	if type(userId) ~= "number" then return end
	PartyService.invite(player, userId)
end)

respondRemote.OnServerEvent:Connect(function(player, inviterId, accept)
	if not RateLimiter.hit(player, "PartyRespond", 0.3) then return end
	if type(inviterId) ~= "number" or type(accept) ~= "boolean" then return end
	PartyService.respond(player, inviterId, accept)
end)

kickRemote.OnServerEvent:Connect(function(player, userId)
	if not RateLimiter.hit(player, "PartyKick", 0.5) then return end
	if type(userId) ~= "number" then return end
	PartyService.kick(player, userId)
end)

leaveRemote.OnServerEvent:Connect(function(player)
	if not RateLimiter.hit(player, "PartyLeave", 0.5) then return end
	PartyService.leave(player)
end)

readyRemote.OnServerEvent:Connect(function(player, value)
	if not RateLimiter.hit(player, "PartyReady", 0.3) then return end
	if type(value) ~= "boolean" then return end
	PartyService.setReady(player, value)
end)

playRemote.OnServerEvent:Connect(function(player, tabName, levelId)
	if not RateLimiter.hit(player, "PlayLevel", 1) then return end
	if type(tabName) ~= "string" or type(levelId) ~= "string" then return end

	local level, world = StageConfig.find(tabName, levelId)
	if not level then
		partyUpdate:FireClient(player, "notice", "That level doesn't exist")
		return
	end
	if not StageConfig.isUnlocked(player, level) then
		partyUpdate:FireClient(player, "notice", "Beat the level before it first")
		return
	end

	local ok, message = PartyService.requestStart(player)
	if not ok then
		partyUpdate:FireClient(player, "notice", message)
		return
	end

	local members = PartyService.getMembers(player)
	for _, m in ipairs(members) do
		partyUpdate:FireClient(m, "notice", "Starting " .. world.Name .. ", " .. level.Name .. "...")
	end
	PartyService.clearReady(player)
	levelStart:Fire(player, members, tabName, levelId)
end)
