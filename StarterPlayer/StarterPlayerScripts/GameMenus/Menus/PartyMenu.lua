local Players = game:GetService("Players")

local PartyMenu = {}

function PartyMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Party", "PARTY", 1.4)

	local friendOnly = false
	local friendCache = {}
	local selectedCandidate = nil
	local selectedMember = nil
	local party = {
		{ name = player.DisplayName, userId = player.UserId, ready = false, leader = true },
	}

	local refreshNames, renderParty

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

	local display = theme.panel(content, {
		Position = UDim2.fromScale(0.53, 0), Size = UDim2.fromScale(0.47, 0.64),
	})
	display.BackgroundColor3 = C.Panel
	local partyTitle = theme.label(display, "PARTY", {
		Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.12),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot, Font = Enum.Font.GothamBlack,
	}, 16)
	local partyList = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.05, 0.18),
		Size = UDim2.fromScale(0.9, 0.78),
	}, display)
	theme.new("UIListLayout", {
		Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}, partyList)

	local commands = theme.panel(content, {
		Position = UDim2.fromScale(0.53, 0.68), Size = UDim2.fromScale(0.47, 0.32),
	})
	commands.BackgroundColor3 = C.Panel
	theme.label(commands, "COMMANDS", {
		Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.2),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.SubText, Font = Enum.Font.GothamBold,
	}, 14)
	local grid = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.05, 0.27),
		Size = UDim2.fromScale(0.9, 0.68),
	}, commands)
	theme.new("UIGridLayout", {
		CellSize = UDim2.fromScale(0.48, 0.46),
		CellPadding = UDim2.fromScale(0.04, 0.08),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local function inParty(userId)
		for _, m in ipairs(party) do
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

	refreshNames = function()
		theme.clearList(nameList)
		local q = search.Text:lower()
		local shown = 0
		for _, c in ipairs(getCandidates()) do
			local matches = (q == "") or (c.name:lower():find(q, 1, true) ~= nil)
			if matches and ((not friendOnly) or c.friend) then
				shown += 1
				local text = c.name .. (inParty(c.userId) and "  (in party)" or "")
				local b = theme.button(nameList, text, {
					Size = UDim2.new(1, 0, 0, 42),
					LayoutOrder = shown,
					TextXAlignment = Enum.TextXAlignment.Left,
				}, 18)
				theme.setBase(b, selectedCandidate == c.userId and C.Accent2 or C.Panel2)
				if c.friend then
					theme.label(b, "★ FRIEND", {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(0.98, 0.5),
						Size = UDim2.fromScale(0.3, 0.5),
						TextColor3 = C.Gold,
						TextXAlignment = Enum.TextXAlignment.Right,
						Font = Enum.Font.GothamBold,
					}, 12)
				end
				b.Activated:Connect(function()
					selectedCandidate = c.userId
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

	renderParty = function()
		theme.clearList(partyList)
		partyTitle.Text = string.format("PARTY  (%d/%d)", #party, ctx.maxPartySize)
		for i, m in ipairs(party) do
			local text = m.name .. (m.leader and "  ★ LEADER" or "")
			local b = theme.button(partyList, text, {
				Size = UDim2.new(1, 0, 0.21, 0),
				LayoutOrder = i,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, 16)
			theme.setBase(b, selectedMember == m.userId and C.Accent2 or C.Panel2)
			if m.ready then
				theme.label(b, "READY!", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(0.98, 0.5),
					Size = UDim2.fromScale(0.3, 0.5),
					TextColor3 = C.Green,
					TextXAlignment = Enum.TextXAlignment.Right,
					Font = Enum.Font.GothamBlack,
				}, 12)
			end
			b.Activated:Connect(function()
				selectedMember = m.userId
				renderParty()
			end)
		end
		refreshNames()
	end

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
	Players.PlayerRemoving:Connect(function(p)
		for i = #party, 1, -1 do
			if party[i].userId == p.UserId then table.remove(party, i) end
		end
		task.defer(renderParty)
	end)

	search:GetPropertyChangedSignal("Text"):Connect(refreshNames)
	friendBtn.Activated:Connect(function()
		friendOnly = not friendOnly
		theme.setBase(friendBtn, friendOnly and C.Green or C.Panel2)
		refreshNames()
	end)

	local function cmd(text, color, order, fn)
		local b = theme.button(grid, text, {
			LayoutOrder = order, BackgroundColor3 = color,
		}, 16)
		b.Activated:Connect(fn)
	end

	cmd("INVITE", C.Green, 1, function()
		if not selectedCandidate then ctx.notify("Select a player first"); return end
		if inParty(selectedCandidate) then ctx.notify("Already in your party"); return end
		if #party >= ctx.maxPartySize then ctx.notify("Party is full"); return end
		for _, c in ipairs(getCandidates()) do
			if c.userId == selectedCandidate then
				table.insert(party, { name = c.name, userId = c.userId, ready = false, leader = false })
				ctx.fireRemote("PartyInvite", c.userId)
				ctx.notify(c.name .. "  joined the party")
				break
			end
		end
		renderParty()
	end)

	cmd("KICK", C.Red, 2, function()
		if not selectedMember then ctx.notify("Select a party member"); return end
		if selectedMember == player.UserId then ctx.notify("Use LEAVE to disband"); return end
		for i, m in ipairs(party) do
			if m.userId == selectedMember then
				table.remove(party, i)
				ctx.fireRemote("PartyKick", m.userId)
				ctx.notify(m.name .. "  was removed")
				break
			end
		end
		selectedMember = nil
		renderParty()
	end)

	cmd("LEAVE", C.Orange, 3, function()
		party = {
			{ name = player.DisplayName, userId = player.UserId, ready = false, leader = true },
		}
		selectedMember = nil
		ctx.fireRemote("PartyLeave")
		ctx.notify("Party disbanded")
		renderParty()
	end)

	cmd("READY", C.Accent, 4, function()
		party[1].ready = not party[1].ready
		ctx.fireRemote("PartyReady", party[1].ready)
		renderParty()
	end)

	ctx.manager.setOpenCallback("Party", renderParty)
	renderParty()
end

return PartyMenu
