--[[
	PartyMenu  -  ModuleScript  (GameMenus/Menus)

	The LOBBY: your party, the picked player's units, and the level you're about to start.
	Buttons only send requests; the party itself comes from PartyUpdate
	(ServerStorage/PartyService).

	Host:    KICK, "+ Invite a player" (always under the last player), CHANGE LEVEL, START
	Others:  READY / UNREADY in the place of START. The host picks the level.

	Shared with other menus: ctx.partyState (nil when solo), ctx.pickedLevel (set by PlayMenu).

	LAYOUT (StarterGui > GameMenus)
	  PartyMenu/Content/Players       Count, FriendsOnly, List (Templates/MemberRow, InviteRow)
	  PartyMenu/Content/Units         Heading, Unit1..3 (hold Templates/ItemCard copies), Empty
	  PartyMenu/Content/InvitePanel   Search, Back, List (Templates/PlayerRow), Empty
	  PartyMenu/Content/Level         World, LevelName, Change, Leave, Start
	  PartyMenu/World, Rewards        side panels, not on phones
	  PartyInvitePopup/Box            Face, Message, Accept, Decline
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemRegistry = require(ReplicatedStorage:WaitForChild("ItemRegistry"))

local PartyMenu = {}

local INVITE_SECONDS = 30

function PartyMenu.build(ctx)
	local UI = ctx.ui
	local player = ctx.player
	local content = ctx.manager.bind(UI, "Party")

	local memberList  = UI.get("Players/List", content)
	local count       = UI.get("Players/Count", content)
	local friendBtn   = UI.get("Players/FriendsOnly", content)
	local units       = UI.get("Units", content)
	local invitePanel = UI.get("InvitePanel", content)
	local inviteList  = UI.get("List", invitePanel)
	local search      = UI.get("Search", invitePanel)
	local level       = UI.get("Level", content)
	local changeBtn   = UI.get("Change", level)
	local leaveBtn    = UI.get("Leave", level)
	local startBtn    = UI.get("Start", level)
	local world       = UI.get("PartyMenu/World")
	local rewards     = UI.get("PartyMenu/Rewards")
	UI.fitGrid(memberList, { 1, 92 / 512 }, { 1, 54 / 294 })
	UI.fitGrid(inviteList, { 1, 72 / 714 }, { 1, 54 / 370 })

	local party = nil        -- latest state from the server, or nil
	local viewed = player.UserId
	local inviting = false
	local friendsOnly = false
	local isFriend = {}      -- [userId] = true / false
	local sentInvites = {}   -- [userId] = os.clock() when it expires

	------------------------------------------------------------------
	-- HELPERS
	------------------------------------------------------------------
	local thumbs = {}
	local function setFace(img, userId)
		img.Image = thumbs[userId] or ""
		if thumbs[userId] then return end
		task.spawn(function()
			local ok, url = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if ok and url then
				thumbs[userId] = url
				if img.Parent then img.Image = url end
			end
		end)
	end

	local function members()
		return party and party.members
			or { { userId = player.UserId, name = player.DisplayName, leader = true, ready = false } }
	end

	local function findMember(userId)
		for _, m in ipairs(members()) do
			if m.userId == userId then return m end
		end
		return nil
	end

	local function amHost()
		return party == nil or party.leader == player.UserId
	end

	local function isFull()
		return #members() >= (party and party.maxSize or ctx.maxPartySize)
	end

	------------------------------------------------------------------
	-- INVITE A PLAYER
	------------------------------------------------------------------
	local function renderInvites()
		UI.clearList(inviteList)
		local q = search.Text:lower()
		local others = Players:GetPlayers()
		table.sort(others, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
		local shown = 0
		for _, p in ipairs(others) do
			local id = p.UserId
			if p ~= player and not findMember(id) and (not friendsOnly or isFriend[id])
				and p.DisplayName:lower():find(q, 1, true) then
				shown += 1
				local row = UI.clone("PlayerRow", inviteList, { LayoutOrder = shown })
				setFace(row.Face, id)
				row.PlayerName.Text = p.DisplayName .. (isFriend[id] and " (friend)" or "")
				local waiting = (sentInvites[id] or 0) > os.clock()
				UI.setText(row.Action, waiting and "INVITED" or "INVITE")
				UI.setLook(row.Action, waiting and "Off" or nil)
				row.Action.Activated:Connect(function()
					if waiting then return end
					ctx.fireRemote("PartyInvite", id)
					sentInvites[id] = os.clock() + INVITE_SECONDS
					task.delay(INVITE_SECONDS + 0.2, renderInvites)
					renderInvites()
				end)
			end
		end
		UI.get("Empty", invitePanel).Visible = shown == 0
	end

	local function setInviting(on)
		inviting = on and amHost() and not isFull()
		invitePanel.Visible = inviting
		units.Visible = not inviting
		level.Visible = not (inviting and UI.isPhone) -- the panel covers it there
		if inviting then renderInvites() end
	end

	------------------------------------------------------------------
	-- UNITS of the picked player
	------------------------------------------------------------------
	local function renderUnits()
		local member = findMember(viewed) or members()[1]
		local mine = member.userId == player.UserId
		UI.get("Heading", units).Text = mine and "YOUR UNITS" or string.upper(member.name) .. "'S UNITS"
		local any = false
		for i = 1, 3 do
			local holder = UI.get("Unit" .. i, units)
			UI.clearList(holder)
			local unit
			if mine then
				unit = ctx.unitSlots.get(i)
			elseif member.units and member.units[i] then
				unit = ItemRegistry.wrap(member.units[i])
			end
			if unit then
				any = true
				local card = unit:renderCard(ctx, holder, i, false)
				card.Equipped.Visible = false -- all of them are
				card.Size = UDim2.fromScale(1, 1)
			end
		end
		UI.get("Empty", units).Visible = not any
	end

	------------------------------------------------------------------
	-- LEVEL + START
	------------------------------------------------------------------
	local function everyoneReady()
		for _, m in ipairs(members()) do
			if not m.leader and not m.ready then return false end
		end
		return true
	end

	local function renderLevel()
		local picked = amHost() and ctx.pickedLevel or nil
		UI.get("World", level).Text = picked and picked.world.Name or amHost() and "No level picked" or "Waiting for the host"
		UI.get("LevelName", level).Text = picked and picked.level.Name or amHost() and "Press CHANGE LEVEL" or "The host picks the level"
		changeBtn.Visible = amHost()
		leaveBtn.Visible = party ~= nil

		if amHost() then
			local ready = picked ~= nil and everyoneReady()
			UI.setText(startBtn, everyoneReady() and "START" or "WAITING...")
			UI.setLook(startBtn, not ready and "Wait" or nil)
		else
			local ready = findMember(player.UserId).ready
			UI.setText(startBtn, ready and "UNREADY" or "READY")
			UI.setLook(startBtn, ready and "Unready" or nil)
		end

		world.Visible = picked ~= nil and not UI.isPhone
		rewards.Visible = world.Visible
		if not picked then return end
		UI.get("Band/WorldName", world).Text = picked.world.Name
		UI.get("Band/Info", world).Text = string.format("%s · %d waves", picked.level.Name, picked.level.Waves)
		for kind, label in pairs({ Coins = "Coins", Gems = "Gems", Tickets = "Tickets", UnitXP = "Unit XP" }) do
			local amount = picked.level.Rewards[kind]
			local box = UI.get(kind, rewards)
			box.Visible = amount ~= nil
			if amount then
				if kind == "Tickets" and amount == 1 then label = "Ticket" end
				UI.setReward(box, ctx.commas(amount), label, ctx.currencyIcon(kind), "XP")
			end
		end
	end

	------------------------------------------------------------------
	-- PLAYERS
	------------------------------------------------------------------
	local render
	local function view(userId)
		viewed = userId
		setInviting(false)
		render()
	end

	render = function()
		if not findMember(viewed) then viewed = player.UserId end
		UI.clearList(memberList)
		local list = members()
		count.Text = #list .. " / " .. (party and party.maxSize or ctx.maxPartySize)
		for i, m in ipairs(list) do
			local row = UI.clone("MemberRow", memberList, { LayoutOrder = i })
			setFace(row.Face, m.userId)
			row.PlayerName.Text = m.name
			row.Status.Text = m.leader and "Host" or m.ready and "Ready" or "Not ready"
			row.Status.TextColor3 = m.ready and UI.Colors.Green or row.Status.TextColor3
			UI.setSelected(row, m.userId == viewed)
			UI.setLook(row.View, m.userId == viewed and "On" or nil)
			row.Kick.Visible = amHost() and m.userId ~= player.UserId
			row.Activated:Connect(function() view(m.userId) end)
			row.View.Activated:Connect(function() view(m.userId) end)
			row.Kick.Activated:Connect(function()
				ctx.confirm("Kick " .. m.name .. " from the party?", "KICK", function()
					ctx.fireRemote("PartyKick", m.userId)
				end, true)
			end)
		end
		if amHost() and not isFull() then
			UI.clone("InviteRow", memberList, { LayoutOrder = #list + 1 }).Activated:Connect(function()
				setInviting(true)
			end)
		end
		setInviting(inviting)
		renderUnits()
		renderLevel()
	end

	------------------------------------------------------------------
	-- BUTTONS
	------------------------------------------------------------------
	changeBtn.Activated:Connect(function() ctx.manager.open("Play") end)
	leaveBtn.Activated:Connect(function() ctx.fireRemote("PartyLeave") end)
	startBtn.Activated:Connect(function()
		if not amHost() then
			ctx.fireRemote("PartyReady", not findMember(player.UserId).ready)
		elseif not ctx.pickedLevel then
			ctx.manager.open("Play")
		elseif not everyoneReady() then
			ctx.notify("Everyone has to press READY first")
		else
			ctx.fireRemote("PlayLevel", ctx.pickedLevel.tab.Name, ctx.pickedLevel.level.Id)
			ctx.manager.close()
		end
	end)
	UI.get("Back", invitePanel).Activated:Connect(function() setInviting(false) end)
	search:GetPropertyChangedSignal("Text"):Connect(renderInvites)
	friendBtn.Activated:Connect(function()
		friendsOnly = not friendsOnly
		UI.setLook(friendBtn, friendsOnly and "On" or nil)
		setInviting(true) -- it filters who you can invite
	end)

	------------------------------------------------------------------
	-- WHO IS IN THE SERVER
	------------------------------------------------------------------
	local function checkFriend(p)
		if p == player or isFriend[p.UserId] ~= nil then return end
		task.spawn(function()
			local ok, res = pcall(function() return player:IsFriendsWith(p.UserId) end)
			isFriend[p.UserId] = ok and res == true
			if inviting then renderInvites() end
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do checkFriend(p) end
	Players.PlayerAdded:Connect(function(p)
		checkFriend(p)
		if inviting then renderInvites() end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if inviting then renderInvites() end
		end)
	end)

	------------------------------------------------------------------
	-- INCOMING INVITE POP-UP
	------------------------------------------------------------------
	local popup = UI.get("PartyInvitePopup")
	local inviter = nil
	local popupToken = 0

	local function answer(accept)
		if accept ~= nil and inviter then ctx.fireRemote("PartyRespond", inviter, accept) end
		popupToken += 1
		popup.Visible = false
		inviter = nil
	end
	UI.get("Box/Accept", popup).Activated:Connect(function() answer(true) end)
	UI.get("Box/Decline", popup).Activated:Connect(function() answer(false) end)

	local function showInvite(data)
		inviter = data.userId
		popupToken += 1
		local token = popupToken
		UI.get("Box/Message", popup).Text = data.name .. " invited you to a party"
		setFace(UI.get("Box/Face", popup), data.userId)
		popup.Visible = true
		task.delay(data.seconds or INVITE_SECONDS, function()
			if popupToken == token then answer(nil) end
		end)
	end

	------------------------------------------------------------------
	-- SERVER UPDATES
	------------------------------------------------------------------
	ctx.hookRemote("PartyUpdate", function(kind, data)
		if kind == "state" then
			party = type(data) == "table" and data or nil
			ctx.partyState = party
			render()
		elseif kind == "notice" then
			if type(data) == "string" then ctx.notify(data) end
		elseif kind == "invite" then
			if type(data) == "table" then showInvite(data) end
		end
	end)

	ctx.unitSlots.onChanged(renderUnits)
	ctx.manager.setOpenCallback("Party", function()
		inviting = false
		render()
	end)
	render()
end

return PartyMenu
