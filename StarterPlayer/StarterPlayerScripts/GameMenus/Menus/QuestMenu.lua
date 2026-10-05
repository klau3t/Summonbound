--[[
	QuestMenu  -  ModuleScript  (GameMenus/Menus)

	TABS     Daily / Weekly / Event (the tabs in MenuConfig.Quests).
	         Quests from NPCs and auto-given quests (NPCQuestConfig) are filed by
	         their Category ("Daily" | "Weekly" | "Event"); a quest whose category has no
	         tab goes to the first tab. Quests listed in MenuConfig.Quests (client-only)
	         still show after them.

	DETAILS  Right side: a small REWARDS box (one reward per row, stacked, with an
	         image of the reward on the right of each row) and a big REQUIREMENTS box
	         with large bold text.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestMenu = {}

local DEFAULT_EMOJI = { Gems = "💎", Coins = "🪙", Tickets = "🎟️" }

local function safeRequire(name)
	local m = ReplicatedStorage:FindFirstChild(name)
	if m and m:IsA("ModuleScript") then
		local ok, result = pcall(require, m)
		if ok then return result end
	end
	return nil
end

local function validImage(id)
	if type(id) ~= "string" then return nil end
	local n = id:match("^rbxassetid://(%d+)$")
	if n and tonumber(n) > 0 then return id end
	return nil
end

function QuestMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Quest", "QUEST LOG", 1.45)

	local ItemDatabase     = safeRequire("ItemDatabase")
	local CosmeticDatabase = safeRequire("CosmeticDatabase")

	-- Tabs come from MenuConfig.Quests (Daily / Weekly / Event); fall back to those three.
	local tabsCfg = {}
	for _, t in ipairs(ctx.asTable(ctx.asTable(ctx.config.Quests).Tabs)) do
		table.insert(tabsCfg, t)
	end
	if #tabsCfg == 0 then
		tabsCfg = { { Name = "Daily", Quests = {} }, { Name = "Weekly", Quests = {} }, { Name = "Event", Quests = {} } }
	end

	local serverQuests = {}   -- from the server (NPC / auto-given), each has .Category
	local activeIndex = 1
	local selectedQuest = nil
	local claimedLocal = {}
	local tabButtons = {}
	local renderList

	for _, tab in ipairs(tabsCfg) do
		for i, q in ipairs(ctx.asTable(tab.Quests)) do
			if q.Id == nil then q.Id = tostring(tab.Name) .. "_" .. i end
		end
	end

	-- which tab a server quest belongs in
	local function tabIndexFor(category)
		local want = string.lower(tostring(category or ""))
		for i, tab in ipairs(tabsCfg) do
			if string.lower(tostring(tab.Name)) == want then return i end
		end
		return 1
	end

	local function currentQuests()
		local out = {}
		for _, q in ipairs(serverQuests) do
			if tabIndexFor(q.Category) == activeIndex then table.insert(out, q) end
		end
		local tab = tabsCfg[activeIndex]
		for _, q in ipairs(ctx.asTable(tab and tab.Quests)) do
			table.insert(out, q)
		end
		return out
	end

	local function goalOf(q) return math.max(q.Goal or 1, 1) end
	local function progressOf(q)
		if q.Server then return q.Progress end
		local a = player:GetAttribute("QuestProgress_" .. tostring(q.Id))
		if type(a) == "number" then return a end
		return q.Progress or 0
	end
	local function isClaimed(q)
		if q.Server then return false end
		return claimedLocal[q.Id] == true
			or player:GetAttribute("QuestClaimed_" .. tostring(q.Id)) == true
	end

	------------------------------------------------------------------
	-- LAYOUT
	------------------------------------------------------------------
	local tabBar = theme.new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.1),
	}, content)
	local list = theme.scroller(content, {
		Position = UDim2.fromScale(0, 0.13), Size = UDim2.fromScale(0.6, 0.87),
	})

	-- REWARDS: small box, rows stacked, picture on the right of each row
	local rewardPanel = theme.panel(content, {
		Position = UDim2.fromScale(0.62, 0.13), Size = UDim2.fromScale(0.38, 0.425),
	})
	rewardPanel.BackgroundColor3 = C.Panel
	theme.label(rewardPanel, "★  REWARDS", {
		Position = UDim2.fromScale(0.06, 0.04), Size = UDim2.fromScale(0.88, 0.12),
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
	}, 17)

	local rewardList = theme.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.05, 0.19),
		Size = UDim2.fromScale(0.9, 0.78),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Accent,
	}, rewardPanel)
	theme.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, rewardList)

	-- REQUIREMENTS: big box, big bold text
	local reqPanel = theme.panel(content, {
		Position = UDim2.fromScale(0.62, 0.575), Size = UDim2.fromScale(0.38, 0.425),
	})
	reqPanel.BackgroundColor3 = C.Panel
	theme.label(reqPanel, "REQUIREMENTS", {
		Position = UDim2.fromScale(0.06, 0.04), Size = UDim2.fromScale(0.88, 0.12),
		TextColor3 = C.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
	}, 18)

	local reqScroll = theme.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.06, 0.19),
		Size = UDim2.fromScale(0.88, 0.78),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.Accent,
	}, reqPanel)
	local reqText = theme.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "",
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, reqScroll)

	------------------------------------------------------------------
	-- REWARD ROWS
	------------------------------------------------------------------
	-- entry: { kind = "Currency"|"Item"|"Cosmetic"|"Unit"|"Text", name, count, text }
	local function iconFor(entry)
		if entry.kind == "Currency" then
			for _, c in ipairs(ctx.asTable(ctx.config.Currencies)) do
				if c.Name == entry.name then
					local img = validImage(c.Icon)
					if img then return img, nil end
					return nil, c.Emoji or DEFAULT_EMOJI[entry.name]
				end
			end
			return nil, DEFAULT_EMOJI[entry.name]
		elseif entry.kind == "Item" then
			local t = ItemDatabase and ItemDatabase.getByName(entry.name)
			return t and validImage(t.Icon), nil
		elseif entry.kind == "Cosmetic" then
			local t = CosmeticDatabase and CosmeticDatabase.getByName(entry.name)
			return t and validImage(t.Icon), nil
		elseif entry.kind == "Unit" then
			local t = ctx.unitDatabase and ctx.unitDatabase.getTemplateByName(entry.name)
			return t and validImage(t.Icon), nil
		elseif entry.kind == "Text" then
			local lowered = string.lower(entry.text or "")
			for name, emoji in pairs(DEFAULT_EMOJI) do
				if lowered:find(string.lower(name), 1, true) then return nil, emoji end
			end
		end
		return nil, nil
	end

	local function rewardLabel(entry)
		if entry.kind == "Text" then return entry.text end
		if entry.kind == "Currency" then return string.format("%s  %s", ctx.commas(entry.count or 0), entry.name) end
		if (entry.count or 1) > 1 then return string.format("%dx  %s", entry.count, entry.name) end
		return entry.name
	end

	local function renderRewards(entries)
		theme.clearList(rewardList)
		if not entries or #entries == 0 then
			theme.label(rewardList, "—", {
				Size = UDim2.new(1, 0, 0, 30), TextColor3 = C.SubText,
			}, 18)
			return
		end

		for i, entry in ipairs(entries) do
			local row = theme.new("Frame", {
				BackgroundColor3 = C.BgAccent,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Size = UDim2.new(1, -4, 0, 40),
				LayoutOrder = i,
			}, rewardList)
			theme.sharpCorner(row)

			theme.new("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0, 0),
				Size = UDim2.new(1, -62, 1, 0),
				Text = rewardLabel(entry),
				TextColor3 = C.Hot,
				Font = Enum.Font.GothamBold,
				TextSize = 18,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, row)

			-- picture of the reward on the right
			local holder = theme.new("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -5, 0.5, 0),
				Size = UDim2.fromOffset(32, 32),
				BackgroundColor3 = C.Panel2,
				BorderSizePixel = 0,
			}, row)
			theme.sharpCorner(holder)

			local image, emoji = iconFor(entry)
			if image then
				theme.new("ImageLabel", {
					BackgroundTransparency = 1,
					Image = image,
					ScaleType = Enum.ScaleType.Fit,
					Size = UDim2.fromScale(1, 1),
				}, holder)
			else
				theme.label(holder, emoji or string.upper(string.sub(tostring(entry.name or "★"), 1, 1)), {
					Size = UDim2.fromScale(1, 1),
					TextColor3 = C.Gold,
					Font = Enum.Font.GothamBlack,
				}, 22)
			end
		end
	end

	------------------------------------------------------------------
	-- DETAILS
	------------------------------------------------------------------
	local function updateDetails()
		local q = selectedQuest
		if not q then
			renderRewards(nil)
			reqText.Text = ""
			return
		end

		renderRewards(q.RewardEntries or (q.Reward and q.Reward ~= "" and { { kind = "Text", text = tostring(q.Reward) } }) or nil)

		if q.Server then
			reqText.Text = tostring(q.Requirement or "")
		else
			reqText.Text = string.format("%s\n\nProgress:  %d / %d",
				tostring(q.Requirement or ""),
				math.min(progressOf(q), goalOf(q)),
				goalOf(q))
		end
	end

	------------------------------------------------------------------
	-- QUEST LIST
	------------------------------------------------------------------
	renderList = function()
		local pos = list.CanvasPosition
		theme.clearList(list)
		local quests = currentQuests()

		-- keep the selection valid for this tab
		local stillThere = false
		for _, q in ipairs(quests) do
			if selectedQuest and q.Id == selectedQuest.Id and q.Server == selectedQuest.Server then
				selectedQuest = q
				stillThere = true
				break
			end
		end
		if not stillThere then selectedQuest = quests[1] end

		for i, q in ipairs(quests) do
			local isSel = selectedQuest == q
			local goal = goalOf(q)
			local prog = progressOf(q)
			local row = theme.new("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = isSel and C.PanelHot or C.Panel2,
				BorderSizePixel = 0,
				Text = "",
				Size = UDim2.new(1, 0, 0, 70),
				LayoutOrder = i,
			}, list)
			theme.sharpCorner(row)
			theme.outline(row, isSel and 3 or 2)
			theme.stroke(row, isSel and C.Accent or C.Stroke, isSel and 2 or 1, 0)
			theme.makeReactive(row, { hoverScale = 1.02, pressScale = 0.98, ripple = false })

			if isSel then
				local stripe = theme.new("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					Size = UDim2.fromScale(0.012, 0.8),
					Position = UDim2.fromScale(0, 0.1),
					ZIndex = 2,
				}, row)
				theme.new("UIGradient", { Color = theme.Gradients.Hot, Rotation = 90 }, stripe)
			end

			theme.label(row, tostring(q.Description or "Unnamed quest"), {
				Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.6, 0.48),
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, 18)
			theme.label(row, string.format("PROGRESS  %d / %d", math.min(prog, goal), goal), {
				Position = UDim2.fromScale(0.04, 0.62), Size = UDim2.fromScale(0.6, 0.26),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = C.SubText,
				Font = Enum.Font.GothamMedium,
			}, 13)

			local done = prog >= goal
			local claimed = isClaimed(q)
			local claimLabel = claimed and "CLAIMED" or (done and "⚔ CLAIM" or "LOCKED")
			if q.Server then
				claimLabel = done and (q.MenuTurnIn and "⚔ CLAIM" or "AT NPC") or "IN PROGRESS"
			end
			local claimBtn = theme.button(row, claimLabel, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(0.97, 0.5),
				Size = UDim2.fromScale(0.3, 0.66),
			}, 16)
			if done and not claimed and (not q.Server or q.MenuTurnIn) then
				theme.setBase(claimBtn, C.Accent2)
				claimBtn.TextColor3 = C.Hot
			else
				theme.setBase(claimBtn, Color3.fromRGB(80, 48, 66))
				claimBtn.TextColor3 = C.SubText
			end

			claimBtn.Activated:Connect(function()
				selectedQuest = q
				if q.Server then
					if done and q.MenuTurnIn then
						ctx.fireRemote("QuestAction", "", q.Id, "turnin")
					elseif done then
						ctx.notify("Turn this quest in with " .. tostring(q.Giver or "its NPC"))
					else
						ctx.notify("Quest not complete yet")
					end
					renderList()
					return
				end
				if claimed then ctx.notify("Already claimed")
				elseif not done then ctx.notify("Quest not complete yet")
				else
					claimedLocal[q.Id] = true
					local tab = tabsCfg[activeIndex]
					ctx.fireRemote("ClaimQuest", tab and tab.Name or "", q.Id)
					ctx.notify("Claimed:  " .. tostring(q.Reward or "reward"))
				end
				renderList()
			end)
			row.Activated:Connect(function()
				selectedQuest = q
				renderList()
			end)
		end
		if #quests == 0 then
			theme.label(list, "No quests here yet", {
				Size = UDim2.new(1, 0, 0, 30),
				TextColor3 = C.SubText,
				LayoutOrder = 1,
			}, 16)
		end
		updateDetails()
		list.CanvasPosition = pos
	end

	local function setTab(index)
		activeIndex = index
		selectedQuest = nil
		for i, b in pairs(tabButtons) do
			theme.setBase(b, i == index and C.Accent2 or C.Panel2)
			b.TextColor3 = i == index and C.Hot or C.Text
		end
		renderList()
	end

	local tabW, tabStep = theme.tabGeometry(#tabsCfg, 0.62, 0.14, 0.01)
	for i, tab in ipairs(tabsCfg) do
		local b = theme.button(tabBar, string.upper(tostring(tab.Name or "TAB")), {
			Position = UDim2.fromScale((i - 1) * tabStep, 0),
			Size = UDim2.fromScale(tabW, 1),
		}, 16)
		tabButtons[i] = b
		b.Activated:Connect(function() setTab(i) end)
	end

	local dailyBtn = theme.button(tabBar, "★  DAILY REWARDS  ▶", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.34, 1),
		BackgroundColor3 = C.Accent,
		TextColor3 = C.Bg,
	}, 16)
	dailyBtn.Activated:Connect(function() ctx.manager.open("Daily") end)

	player.AttributeChanged:Connect(function(attr)
		if string.sub(attr, 1, 5) == "Quest" then renderList() end
	end)

	------------------------------------------------------------------
	-- SERVER QUESTS (accepted from NPCs, or given automatically)
	------------------------------------------------------------------
	ctx.hookRemote("QuestUpdate", function(trackerList)
		if type(trackerList) ~= "table" then return end
		serverQuests = {}
		for _, t in ipairs(trackerList) do
			local goal, prog, lines = 0, 0, {}
			for _, o in ipairs(t.objectives or {}) do
				goal += o.goal
				prog += math.min(o.progress, o.goal)
				table.insert(lines, string.format("• %s   %d / %d", o.text, o.progress, o.goal))
			end
			local text = (t.description ~= "" and (t.description .. "\n\n") or "") .. table.concat(lines, "\n")
			if not t.menuTurnIn and t.giver then
				text ..= "\n\nTurn in: " .. t.giver
			end
			table.insert(serverQuests, {
				Id = t.id, Server = true,
				Category = t.category,
				Description = t.name,
				Requirement = text,
				RewardEntries = t.rewardEntries,
				Reward = table.concat(t.rewards or {}, ", "),
				Goal = math.max(goal, 1), Progress = prog,
				MenuTurnIn = t.menuTurnIn, Giver = t.giver,
			})
		end
		renderList()
	end)

	setTab(1)
end

return QuestMenu
