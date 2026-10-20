--[[
	PartyMenu  -  ModuleScript  (GameMenus/Menus)

	View of the server's party state (ServerStorage/PartyService). Buttons only send
	requests; everything shown comes from PartyUpdate.

	LEFT   Players in the server, each row:  [face]  name  ........  [INVITE]
	RIGHT  Your party, each row:             [face]  name  LEADER/READY  [KICK*]
	       COMMANDS: KICK, LEAVE, READY
	       * Press KICK, then a KICK button appears beside every member: click the one
	         you want to remove (press CANCEL to back out). Leader only.
	       Incoming invites pop up with ACCEPT / DECLINE.

	Other menus read the current party from ctx.partyState (nil when solo).

	LAYOUT (StarterGui > GameMenus)
	  PartyMenu/Content/Search, FriendsOnly, Players   (Templates/PlayerRow)
	  PartyMenu/Content/Members/Title, List            (Templates/MemberRow)
	  PartyMenu/Content/Commands/Buttons/Kick, Leave, Ready
	  PartyInvitePopup                                 Face, Message, Accept, Decline
]]

local Players = game:GetService("Players")

local PartyMenu = {}

function PartyMenu.build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local player = ctx.player
	local content = ctx.manager.bind(UI, "Party")

	local friendOnly = false
	local friendCache = {}
	local sentInvites = {}      -- [userId] = os.clock() when it expires
	local INVITE_SECONDS = 30
	local party = nil           -- latest state from the server, or nil
	local kickMode = false

	local refreshNames, renderParty

	------------------------------------------------------------------
	-- FACES  (headshot thumbnails, cached)
	------------------------------------------------------------------
	local thumbCache = {}
	local function setFace(img, userId)
		if not img then return end
		local cached = thumbCache[userId]
		if cached then
			img.Image = cached
			return
		end
		img.Image = ""
		task.spawn(function()
			local ok, url = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if ok and url then
				thumbCache[userId] = url
				if img.Parent then img.Image = url end
			end
		end)
	end

	local search     = UI.get("Search", content)
	local friendBtn  = UI.get("FriendsOnly", content)
	local nameList   = UI.get("Players", content)
	local partyTitle = UI.get("Members/Title", content)
	local partyList  = UI.get("Members/List", content)
	local kickBtn    = UI.get("Commands/Buttons/Kick", content)
	local leaveBtn   = UI.get("Commands/Buttons/Leave", content)
	local readyBtn   = UI.get("Commands/Buttons/Ready", content)

	------------------------------------------------------------------
	-- HELPERS
	------------------------------------------------------------------
	local function me() return player.UserId end

	local function amLeader()
		return party ~= nil and party.leader == me()
	end

	local function inMyParty(userId)
		if not party then return false end
		for _, m in ipairs(party.members) do
			if m.userId == userId then return true end
		end
		return false
	end

	local function getCandidates()
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				table.insert(list, {
					name = p.DisplayName,
					userId = p.UserId,
					friend = friendCache[p.UserId] == true,
				})
			end
		end
		table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
		return list
	end

	------------------------------------------------------------------
	-- PLAYER LIST  ([face] name ........ [INVITE])
	------------------------------------------------------------------
	refreshNames = function()
		UI.clearList(nameList)
		local q = search.Text:lower()
		local shown = 0
		for _, c in ipairs(getCandidates()) do
			local matches = (q == "") or (c.name:lower():find(q, 1, true) ~= nil)
			if matches and ((not friendOnly) or c.friend) then
				shown += 1
				local row = UI.clone("PlayerRow", nameList, { LayoutOrder = shown })
				setFace(row:FindFirstChild("Face"), c.userId)

				local nameLabel = UI.get("PlayerName", row)
				nameLabel.Text = c.name .. (c.friend and "  ★" or "")
				if c.friend then
					nameLabel.TextColor3 = nameLabel:GetAttribute("FriendColor") or C.Gold
				end

				-- INVITE on the right
				local label, enabled
				if inMyParty(c.userId) then
					label, enabled = "IN PARTY", false
				elseif (sentInvites[c.userId] or 0) > os.clock() then
					label, enabled = "INVITED", false
				elseif party and not amLeader() then
					label, enabled = "LEADER ONLY", false
				elseif party and #party.members >= party.maxSize then
					label, enabled = "FULL", false
				else
					label, enabled = "INVITE", true
				end

				local btn = UI.get("Action", row)
				UI.setText(btn, label)
				UI.setLook(btn, enabled and nil or "Off")
				if not enabled then UI.setTextColor(btn, C.SubText) end
				btn.Activated:Connect(function()
					if not enabled then return end
					ctx.fireRemote("PartyInvite", c.userId)
					sentInvites[c.userId] = os.clock() + INVITE_SECONDS
					task.delay(INVITE_SECONDS + 0.2, refreshNames)
					refreshNames()
				end)
			end
		end
		if shown == 0 then
			local e = UI.clone("EmptyText", nameList, { LayoutOrder = 1 })
			e.Text = "No players found"
		end
	end

	------------------------------------------------------------------
	-- PARTY LIST  ([face] name  LEADER/READY  [KICK])
	------------------------------------------------------------------
	local function refreshCommands()
		UI.setText(kickBtn, kickMode and "CANCEL" or "KICK")
		UI.setLook(kickBtn, kickMode and "Cancel" or nil)

		local myReady = false
		if party then
			for _, m in ipairs(party.members) do
				if m.userId == me() then myReady = m.ready end
			end
		end
		UI.setText(readyBtn, myReady and "UNREADY" or "READY")
		UI.setLook(readyBtn, myReady and "On" or nil)
	end

	renderParty = function()
		UI.clearList(partyList)

		local count = party and #party.members or 1
		partyTitle.Text = string.format("PARTY  (%d/%d)", count, party and party.maxSize or ctx.maxPartySize)

		-- always show yourself, even when solo
		local members = party and party.members or {
			{ userId = me(), name = player.DisplayName, ready = false, leader = true },
		}

		for i, m in ipairs(members) do
			local row = UI.clone("MemberRow", partyList, { LayoutOrder = i })
			setFace(row:FindFirstChild("Face"), m.userId)
			UI.get("PlayerName", row).Text = m.name

			local status, statusColor
			if m.leader then
				status, statusColor = "★ LEADER", C.Gold
			elseif m.ready then
				status, statusColor = "READY!", C.Green
			else
				status, statusColor = "NOT READY", C.SubText
			end
			local statusLabel = UI.get("Status", row)
			statusLabel.Text = status
			statusLabel.TextColor3 = statusColor

			-- KICK appears on the right of every other member while kicking
			local k = UI.get("Kick", row)
			k.Visible = kickMode and amLeader() and m.userId ~= me()
			if k.Visible then
				k.Activated:Connect(function()
					ctx.fireRemote("PartyKick", m.userId)
					kickMode = false
					refreshCommands()
					renderParty()
				end)
			end
		end

		refreshCommands()
		refreshNames()
	end

	------------------------------------------------------------------
	-- COMMANDS
	------------------------------------------------------------------
	kickBtn.Activated:Connect(function()
		if not party then ctx.notify("You're not in a party"); return end
		if not amLeader() then ctx.notify("Only the party leader can kick"); return end
		if #party.members <= 1 then ctx.notify("There's nobody to kick"); return end
		kickMode = not kickMode
		if kickMode then ctx.notify("Choose who to kick") end
		renderParty()
	end)

	leaveBtn.Activated:Connect(function()
		if not party then ctx.notify("You're not in a party"); return end
		kickMode = false
		ctx.fireRemote("PartyLeave")
	end)

	readyBtn.Activated:Connect(function()
		if not party then ctx.notify("Invite someone to start a party first"); return end
		if amLeader() then ctx.notify("The leader doesn't need to ready up"); return end
		local myReady = false
		for _, m in ipairs(party.members) do
			if m.userId == me() then myReady = m.ready end
		end
		ctx.fireRemote("PartyReady", not myReady)
	end)

	------------------------------------------------------------------
	-- FRIENDS + SEARCH
	------------------------------------------------------------------
	local function checkFriend(p)
		if p == player or friendCache[p.UserId] ~= nil then return end
		task.spawn(function()
			local ok, res = pcall(function() return player:IsFriendsWith(p.UserId) end)
			friendCache[p.UserId] = (ok and res) and true or false
			refreshNames()
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do checkFriend(p) end
	Players.PlayerAdded:Connect(function(p) checkFriend(p); refreshNames() end)
	Players.PlayerRemoving:Connect(function() task.defer(refreshNames) end)

	search:GetPropertyChangedSignal("Text"):Connect(refreshNames)
	friendBtn.Activated:Connect(function()
		friendOnly = not friendOnly
		UI.setLook(friendBtn, friendOnly and "On" or nil)
		UI.setTextColor(friendBtn, friendOnly and Color3.fromRGB(6, 42, 23) or C.Pale)
		refreshNames()
	end)

	------------------------------------------------------------------
	-- INCOMING INVITE POP-UP
	------------------------------------------------------------------
	local popup      = UI.get("PartyInvitePopup")
	local popupFace  = UI.get("Face", popup)
	local popupText  = UI.get("Message", popup)
	local acceptBtn  = UI.get("Accept", popup)
	local declineBtn = UI.get("Decline", popup)
	popup.Visible = false

	local pendingInviter = nil
	local popupToken = 0

	local function hidePopup()
		popupToken += 1
		popup.Visible = false
		pendingInviter = nil
	end

	local function showInvite(data)
		pendingInviter = data.userId
		popupToken += 1
		local my = popupToken
		popupText.Text = data.name .. " invited you to a party"
		popupFace.Image = thumbCache[data.userId] or ""
		if not thumbCache[data.userId] then
			task.spawn(function()
				local ok, url = pcall(function()
					return Players:GetUserThumbnailAsync(data.userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				end)
				if ok and url then
					thumbCache[data.userId] = url
					if popupToken == my then popupFace.Image = url end
				end
			end)
		end
		popup.Visible = true
		task.delay(data.seconds or INVITE_SECONDS, function()
			if popupToken == my then hidePopup() end
		end)
	end

	acceptBtn.Activated:Connect(function()
		if pendingInviter then ctx.fireRemote("PartyRespond", pendingInviter, true) end
		hidePopup()
	end)
	declineBtn.Activated:Connect(function()
		if pendingInviter then ctx.fireRemote("PartyRespond", pendingInviter, false) end
		hidePopup()
	end)

	------------------------------------------------------------------
	-- SERVER UPDATES
	------------------------------------------------------------------
	ctx.hookRemote("PartyUpdate", function(kind, data)
		if kind == "state" then
			party = (type(data) == "table") and data or nil
			ctx.partyState = party
			if not party or party.leader ~= me() then kickMode = false end
			renderParty()
		elseif kind == "notice" then
			if type(data) == "string" then ctx.notify(data) end
		elseif kind == "invite" then
			if type(data) == "table" then
				showInvite(data)
				ctx.notify(data.name .. " invited you to a party")
			end
		end
	end)

	ctx.manager.setOpenCallback("Party", renderParty)
	renderParty()
end

return PartyMenu
