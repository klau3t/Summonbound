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
]]

local Players = game:GetService("Players")

local PartyMenu = {}

function PartyMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Party", "PARTY", 1.4)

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
	local function addFace(parent, userId, size)
		local img = theme.new("ImageLabel", {
			BackgroundColor3 = C.BgAccent,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(size, size),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Image = "",
			ZIndex = 3,
		}, parent)
		theme.new("UICorner", { CornerRadius = UDim.new(0, 6) }, img)
		theme.stroke(img, C.Stroke, 1.5, 0.3)

		local cached = thumbCache[userId]
		if cached then
			img.Image = cached
		else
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
		return img
	end

	------------------------------------------------------------------
	-- LEFT: SEARCH + PLAYER LIST
	------------------------------------------------------------------
	local search = theme.textBox(content, "Search players...", {
		Name = "Search",
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(0.33, 0.11),
	})
	local friendBtn = theme.button(content, "FRIENDS ONLY", {
		Position = UDim2.fromScale(0.34, 0),
		Size = UDim2.fromScale(0.18, 0.11),
	}, 14)

	local nameList = theme.scroller(content, {
		Position = UDim2.fromScale(0, 0.15), Size = UDim2.fromScale(0.5, 0.85),
	})

	------------------------------------------------------------------
	-- RIGHT: PARTY + COMMANDS
	------------------------------------------------------------------
	local display = theme.panel(content, {
		Position = UDim2.fromScale(0.53, 0), Size = UDim2.fromScale(0.47, 0.72),
	})
	display.BackgroundColor3 = C.Panel
	local partyTitle = theme.label(display, "PARTY", {
		Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot, Font = Enum.Font.GothamBlack,
	}, 16)
	local partyList = theme.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.05, 0.15),
		Size = UDim2.fromScale(0.9, 0.82),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Accent,
	}, display)
	theme.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, partyList)

	local commands = theme.panel(content, {
		Position = UDim2.fromScale(0.53, 0.76), Size = UDim2.fromScale(0.47, 0.24),
	})
	commands.BackgroundColor3 = C.Panel
	local grid = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.04, 0.15),
		Size = UDim2.fromScale(0.92, 0.7),
	}, commands)
	theme.new("UIGridLayout", {
		CellSize = UDim2.fromScale(0.31, 1),
		CellPadding = UDim2.fromScale(0.035, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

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
		theme.clearList(nameList)
		local q = search.Text:lower()
		local shown = 0
		for _, c in ipairs(getCandidates()) do
			local matches = (q == "") or (c.name:lower():find(q, 1, true) ~= nil)
			if matches and ((not friendOnly) or c.friend) then
				shown += 1
				local row = theme.new("Frame", {
					BackgroundColor3 = C.Panel2,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 52),
					LayoutOrder = shown,
				}, nameList)
				theme.sharpCorner(row)
				theme.outline(row, 2)

				addFace(row, c.userId, 38)

				theme.new("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 54, 0, 0),
					Size = UDim2.new(1, -184, 1, 0),
					Text = c.name .. (c.friend and "  ★" or ""),
					TextColor3 = c.friend and C.Gold or C.Text,
					Font = Enum.Font.GothamBold,
					TextSize = 18,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 3,
				}, row)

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

				local btn = theme.button(row, label, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(116, 36),
					BackgroundColor3 = enabled and C.Green or C.Panel,
					TextColor3 = enabled and C.Bg or C.SubText,
					ZIndex = 3,
					NoRipple = true,
				}, 15)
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
			theme.label(nameList, "No players found", {
				Size = UDim2.new(1, 0, 0, 30),
				TextColor3 = C.SubText,
				LayoutOrder = 1,
			}, 16)
		end
	end

	------------------------------------------------------------------
	-- PARTY LIST  ([face] name  LEADER/READY  [KICK])
	------------------------------------------------------------------
	local kickBtn, readyBtn

	local function refreshCommands()
		if not kickBtn then return end
		if kickMode then
			kickBtn.Text = "CANCEL"
			theme.setBase(kickBtn, C.Panel2)
		else
			kickBtn.Text = "KICK"
			theme.setBase(kickBtn, C.Red)
		end

		local myReady = false
		if party then
			for _, m in ipairs(party.members) do
				if m.userId == me() then myReady = m.ready end
			end
		end
		readyBtn.Text = myReady and "UNREADY" or "READY"
		theme.setBase(readyBtn, myReady and C.Green or C.Accent)
	end

	renderParty = function()
		theme.clearList(partyList)

		local count = party and #party.members or 1
		partyTitle.Text = string.format("PARTY  (%d/%d)", count, party and party.maxSize or ctx.maxPartySize)

		-- always show yourself, even when solo
		local members = party and party.members or {
			{ userId = me(), name = player.DisplayName, ready = false, leader = true },
		}

		for i, m in ipairs(members) do
			local row = theme.new("Frame", {
				BackgroundColor3 = C.Panel2,
				BorderSizePixel = 0,
				Size = UDim2.new(1, -4, 0, 52),
				LayoutOrder = i,
			}, partyList)
			theme.sharpCorner(row)
			theme.outline(row, 2)

			addFace(row, m.userId, 38)

			theme.new("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 54, 0, 4),
				Size = UDim2.new(1, -170, 0, 26),
				Text = m.name,
				TextColor3 = C.Text,
				Font = Enum.Font.GothamBold,
				TextSize = 18,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
			}, row)

			local status, statusColor
			if m.leader then
				status, statusColor = "★ LEADER", C.Gold
			elseif m.ready then
				status, statusColor = "READY!", C.Green
			else
				status, statusColor = "NOT READY", C.SubText
			end
			theme.new("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 54, 0, 28),
				Size = UDim2.new(1, -170, 0, 20),
				Text = status,
				TextColor3 = statusColor,
				Font = Enum.Font.GothamBlack,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
			}, row)

			-- KICK appears on the right of every other member while kicking
			if kickMode and amLeader() and m.userId ~= me() then
				local k = theme.button(row, "KICK", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(86, 36),
					BackgroundColor3 = C.Red,
					TextColor3 = C.Text,
					ZIndex = 3,
					NoRipple = true,
				}, 16)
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
	local function cmd(text, color, order, fn)
		local b = theme.button(grid, text, {
			LayoutOrder = order, BackgroundColor3 = color,
		}, 16)
		b.Activated:Connect(fn)
		return b
	end

	kickBtn = cmd("KICK", C.Red, 1, function()
		if not party then ctx.notify("You're not in a party"); return end
		if not amLeader() then ctx.notify("Only the party leader can kick"); return end
		if #party.members <= 1 then ctx.notify("There's nobody to kick"); return end
		kickMode = not kickMode
		if kickMode then ctx.notify("Choose who to kick") end
		renderParty()
	end)

	cmd("LEAVE", C.Orange, 2, function()
		if not party then ctx.notify("You're not in a party"); return end
		kickMode = false
		ctx.fireRemote("PartyLeave")
	end)

	readyBtn = cmd("READY", C.Accent, 3, function()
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
		theme.setBase(friendBtn, friendOnly and C.Green or C.Panel2)
		refreshNames()
	end)

	------------------------------------------------------------------
	-- INCOMING INVITE POP-UP
	------------------------------------------------------------------
	local popup = theme.new("Frame", {
		Name = "PartyInvitePopup",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 24),
		Size = UDim2.fromOffset(420, 92),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 180,
	}, ctx.screen)
	-- comic panel with a yellow inner line
	theme.sharpCorner(popup)
	theme.outline(popup, 3)
	theme.shadow(popup, 6)
	theme.stroke(popup, C.Hot, 3, 0)

	local popupFace = theme.new("ImageLabel", {
		BackgroundColor3 = C.BgAccent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(52, 52),
		ZIndex = 181,
	}, popup)
	theme.new("UICorner", { CornerRadius = UDim.new(0, 8) }, popupFace)

	local popupText = theme.new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(76, 8),
		Size = UDim2.new(1, -88, 0, 36),
		Text = "",
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 181,
	}, popup)

	local acceptBtn = theme.button(popup, "ACCEPT", {
		Position = UDim2.new(0, 76, 1, -40),
		Size = UDim2.fromOffset(140, 32),
		BackgroundColor3 = C.Green, TextColor3 = C.Bg, ZIndex = 182, NoRipple = true,
	}, 16)
	local declineBtn = theme.button(popup, "DECLINE", {
		Position = UDim2.new(0, 226, 1, -40),
		Size = UDim2.fromOffset(140, 32),
		BackgroundColor3 = C.Red, TextColor3 = C.Text, ZIndex = 182, NoRipple = true,
	}, 16)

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
