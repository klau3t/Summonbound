--[[
	QuestMenu  -  ModuleScript  (GameMenus/Menus)

	Change from the previous version: quest rows are reactive (gentle hover
	grow, press squish) like every other pressable element.
]]

local QuestMenu = {}

function QuestMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Quest", "QUEST LOG", 1.45)

	-- First tab = quests from NPCs / auto-given (server-driven); then the configured tabs.
	local tabsCfg = { { Name = "Active", Server = true, Quests = {} } }
	for _, t in ipairs(ctx.asTable(ctx.asTable(ctx.config.Quests).Tabs)) do
		table.insert(tabsCfg, t)
	end
	local serverQuests = {}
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

	local function currentQuests()
		local tab = tabsCfg[activeIndex]
		if tab and tab.Server then return serverQuests end
		return tab and ctx.asTable(tab.Quests) or {}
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

	local tabBar = theme.new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.1),
	}, content)
	local list = theme.scroller(content, {
		Position = UDim2.fromScale(0, 0.13), Size = UDim2.fromScale(0.6, 0.87),
	})

	local rewardPanel = theme.panel(content, {
		Position = UDim2.fromScale(0.62, 0.13), Size = UDim2.fromScale(0.38, 0.52),
	})
	rewardPanel.BackgroundColor3 = C.Panel
	theme.label(rewardPanel, "★  REWARDS", {
		Position = UDim2.fromScale(0.08, 0.06), Size = UDim2.fromScale(0.84, 0.14),
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
	}, 20)
	local rewardText = theme.label(rewardPanel, "", {
		Position = UDim2.fromScale(0.08, 0.3), Size = UDim2.fromScale(0.84, 0.55),
		TextWrapped = true, Font = Enum.Font.GothamBold, TextColor3 = C.Hot,
	}, 26)

	local reqPanel = theme.panel(content, {
		Position = UDim2.fromScale(0.62, 0.69), Size = UDim2.fromScale(0.38, 0.31),
	})
	reqPanel.BackgroundColor3 = C.Panel
	theme.label(reqPanel, "REQUIREMENTS", {
		Position = UDim2.fromScale(0.08, 0.06), Size = UDim2.fromScale(0.84, 0.2),
		TextColor3 = C.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
	}, 14)
	local reqText = theme.label(reqPanel, "", {
		Position = UDim2.fromScale(0.08, 0.3), Size = UDim2.fromScale(0.84, 0.6),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.GothamMedium,
	}, 15)

	local function updateDetails()
		if selectedQuest then
			rewardText.Text = tostring(selectedQuest.Reward or "")
			if selectedQuest.Server then
				reqText.Text = tostring(selectedQuest.Requirement or "")
			else
				reqText.Text = string.format("%s\n\nProgress:  %d / %d",
					tostring(selectedQuest.Requirement or ""),
					math.min(progressOf(selectedQuest), goalOf(selectedQuest)),
					goalOf(selectedQuest))
			end
		else
			rewardText.Text = ""
			reqText.Text = ""
		end
	end

	renderList = function()
		local pos = list.CanvasPosition
		theme.clearList(list)
		local quests = currentQuests()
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
			local tabNow = tabsCfg[activeIndex]
			theme.label(list, (tabNow and tabNow.Server) and "No active quests. Talk to NPCs to get some!" or "No quests configured yet", {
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
		selectedQuest = currentQuests()[1]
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

	-- Server quests (accepted from NPCs, or given automatically)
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
				Description = t.name,
				Requirement = text,
				Reward = table.concat(t.rewards or {}, ", "),
				Goal = math.max(goal, 1), Progress = prog,
				MenuTurnIn = t.menuTurnIn, Giver = t.giver,
			})
		end

		if selectedQuest and selectedQuest.Server then
			local keep = nil
			for _, q in ipairs(serverQuests) do
				if q.Id == selectedQuest.Id then keep = q break end
			end
			selectedQuest = keep or serverQuests[1]
		elseif tabsCfg[activeIndex] and tabsCfg[activeIndex].Server and not selectedQuest then
			selectedQuest = serverQuests[1]
		end
		renderList()
	end)

	setTab(1)
end

return QuestMenu
