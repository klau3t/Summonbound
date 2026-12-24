--[[
	PartyService  -  ModuleScript  (ServerStorage)

	Server-authoritative parties. The client only requests; this module validates.

	  * A party is created when someone ACCEPTS an invite (so inviting never leaves
	    empty parties behind). The inviter becomes the leader.
	  * Only the leader can invite and kick. Invites expire after InviteSeconds.
	  * Non-leader members READY up; the leader doesn't need to.
	  * Starting a level (requestStart) only works for the leader and only when every
	    other member is ready. Otherwise the leader gets "Party members not readied".
	  * If the leader leaves, the next member becomes leader. A party of one is disbanded.

	Server -> client messages all go through the PartyUpdate remote:
	    PartyUpdate(kind, data)
	      "state"  data = { id, leader = userId, maxSize, members = { {userId, name, ready, leader, units} } }
	                      units = the member's equipped units, in slot order
	                      or nil when the player is not in a party
	      "notice" data = text to show as a notification
	      "invite" data = { userId, name, seconds }  (you were invited)

	Other server code can use PartyService.getParty(player) / getMembers(player).
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))

local MenuRemotes  = ReplicatedStorage:WaitForChild("MenuRemotes")
local partyUpdate  = MenuRemotes:WaitForChild("PartyUpdate", 10)
assert(partyUpdate, "[PartyService] RemoteEvent 'PartyUpdate' is missing in ReplicatedStorage/MenuRemotes")

local PartyService = {}
PartyService.MaxSize = 4
PartyService.InviteSeconds = 30

local parties = {}   -- [id] = { id, leader = Player, members = { Player }, ready = { [userId] = true } }
local partyOf = {}   -- [Player] = party
local invites = {}   -- [invitee Player] = { from = Player, expires = os.clock() time }
local nextId = 0

------------------------------------------------------------------
-- SENDING
------------------------------------------------------------------
local function notice(player, message)
	if player and player.Parent then
		partyUpdate:FireClient(player, "notice", message)
	end
end

local function equippedUnits(player)
	local data = PlayerDataStore.get(player)
	local units = {}
	if not data then return units end
	for slot = 1, 3 do
		for _, unit in ipairs(data.Inventory.Units) do
			if unit.Id == data.EquippedSlots[slot] then
				table.insert(units, unit)
				break
			end
		end
	end
	return units
end

local function stateFor(party)
	local members = {}
	for _, m in ipairs(party.members) do
		table.insert(members, {
			userId = m.UserId,
			name = m.DisplayName,
			ready = party.ready[m.UserId] == true,
			leader = (m == party.leader),
			units = equippedUnits(m),
		})
	end
	return { id = party.id, leader = party.leader.UserId, members = members, maxSize = PartyService.MaxSize }
end

local function push(party)
	local state = stateFor(party)
	for _, m in ipairs(party.members) do
		partyUpdate:FireClient(m, "state", state)
	end
end

local function pushNone(player)
	if player.Parent then
		partyUpdate:FireClient(player, "state", nil)
	end
end

------------------------------------------------------------------
-- MEMBERSHIP
------------------------------------------------------------------
local function removeFrom(party, player)
	local idx = table.find(party.members, player)
	if idx then table.remove(party.members, idx) end
	partyOf[player] = nil
	party.ready[player.UserId] = nil
	pushNone(player)

	if #party.members <= 1 then
		for _, m in ipairs(party.members) do
			partyOf[m] = nil
			pushNone(m)
			notice(m, "Party disbanded")
		end
		parties[party.id] = nil
		return
	end

	if party.leader == player then
		party.leader = party.members[1]
		for _, m in ipairs(party.members) do
			notice(m, party.leader.DisplayName .. " is now the party leader")
		end
	end
	push(party)
end

------------------------------------------------------------------
-- PUBLIC: QUERIES
------------------------------------------------------------------
function PartyService.getParty(player)
	return partyOf[player]
end

-- A member's equipped units changed: show the rest of the party.
function PartyService.refresh(player)
	local party = partyOf[player]
	if party then push(party) end
end

-- Everyone who should go together when `player` starts a level (just the player if solo).
function PartyService.getMembers(player)
	local party = partyOf[player]
	if not party then return { player } end
	return table.clone(party.members)
end

------------------------------------------------------------------
-- PUBLIC: ACTIONS
------------------------------------------------------------------
function PartyService.invite(inviter, targetUserId)
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == inviter then return end

	local party = partyOf[inviter]
	if party and party.leader ~= inviter then
		return notice(inviter, "Only the party leader can invite players")
	end
	if party and #party.members >= PartyService.MaxSize then
		return notice(inviter, "Your party is full")
	end
	if partyOf[target] then
		return notice(inviter, target.DisplayName .. " is already in a party")
	end

	local open = invites[target]
	if open and open.expires > os.clock() then
		return notice(inviter, target.DisplayName .. " already has an invite open")
	end

	invites[target] = { from = inviter, expires = os.clock() + PartyService.InviteSeconds }
	partyUpdate:FireClient(target, "invite", {
		userId = inviter.UserId,
		name = inviter.DisplayName,
		seconds = PartyService.InviteSeconds,
	})
	notice(inviter, "Invited " .. target.DisplayName)
end

function PartyService.respond(player, inviterUserId, accept)
	local inv = invites[player]
	if not inv or inv.from.UserId ~= inviterUserId then return end
	invites[player] = nil

	local inviter = inv.from
	if os.clock() > inv.expires or not inviter.Parent then
		return notice(player, "That invite has expired")
	end
	if not accept then
		return notice(inviter, player.DisplayName .. " declined your invite")
	end

	if partyOf[player] then return notice(player, "You are already in a party") end

	local party = partyOf[inviter]
	if party and party.leader ~= inviter then
		return notice(player, "That party's leader changed")
	end
	if party and #party.members >= PartyService.MaxSize then
		return notice(player, "That party is full")
	end

	if not party then
		nextId += 1
		party = { id = nextId, leader = inviter, members = { inviter }, ready = {} }
		parties[party.id] = party
		partyOf[inviter] = party
	end

	table.insert(party.members, player)
	partyOf[player] = party
	party.ready[player.UserId] = false

	for _, m in ipairs(party.members) do
		if m ~= player then notice(m, player.DisplayName .. " joined the party") end
	end
	push(party)
end

function PartyService.kick(leader, targetUserId)
	local party = partyOf[leader]
	if not party or party.leader ~= leader then return end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == leader or partyOf[target] ~= party then return end

	notice(target, "You were removed from the party")
	removeFrom(party, target)
	if parties[party.id] then
		notice(leader, target.DisplayName .. " was removed")
	end
end

function PartyService.leave(player)
	local party = partyOf[player]
	if party then removeFrom(party, player) end
end

function PartyService.setReady(player, value)
	local party = partyOf[player]
	if not party then return end
	if party.leader == player then
		return notice(player, "The leader doesn't need to ready up")
	end
	party.ready[player.UserId] = (value == true)
	push(party)
end

-- Returns ok, message. On ok the caller should go ahead and start the level.
function PartyService.requestStart(player)
	local party = partyOf[player]
	if not party then return true end

	if party.leader ~= player then
		return false, "Only the party leader can start a level"
	end
	for _, m in ipairs(party.members) do
		if m ~= player and party.ready[m.UserId] ~= true then
			return false, "Party members not readied"
		end
	end
	return true
end

-- After a level starts, members have to ready up again.
function PartyService.clearReady(player)
	local party = partyOf[player]
	if not party then return end
	for _, m in ipairs(party.members) do
		party.ready[m.UserId] = false
	end
	push(party)
end

------------------------------------------------------------------
-- CLEANUP
------------------------------------------------------------------
Players.PlayerRemoving:Connect(function(player)
	invites[player] = nil
	for invitee, inv in pairs(invites) do
		if inv.from == player then invites[invitee] = nil end
	end
	PartyService.leave(player)
end)

return PartyService
