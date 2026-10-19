local PlayMenu = {}

function PlayMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local content = ctx.manager.createMenu(ctx.screen, theme, "Play", "STAGE SELECT", 1.4)

	local tabsCfg = ctx.asTable(ctx.asTable(ctx.config.Play).Tabs)
	local tabButtons = {}
	local activeIndex = 1
	local selectedLevel = nil

	local tabBar = theme.new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.11),
	}, content)

	local display = theme.panel(content, {
		Position = UDim2.fromScale(0.53, 0.15),
		Size = UDim2.fromScale(0.47, 0.51),
	})
	display.BackgroundColor3 = C.Panel
	local dTitle = theme.label(display, "", {
		Position = UDim2.fromScale(0.06, 0.05), Size = UDim2.fromScale(0.88, 0.17),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot, Font = Enum.Font.GothamBlack,
	}, 26)
	local dDiff = theme.label(display, "", {
		Position = UDim2.fromScale(0.06, 0.24), Size = UDim2.fromScale(0.88, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
	}, 16)
	local dDesc = theme.label(display, "", {
		Position = UDim2.fromScale(0.06, 0.36), Size = UDim2.fromScale(0.88, 0.34),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, Font = Enum.Font.GothamMedium,
		TextColor3 = C.SubText,
	}, 16)
	local playBtn = theme.button(display, "⚔  BEGIN STAGE", {
		Position = UDim2.fromScale(0.06, 0.76), Size = UDim2.fromScale(0.88, 0.19),
		BackgroundColor3 = C.Accent2, TextColor3 = C.Text,
	}, 22)

	local rewards = theme.panel(content, {
		Position = UDim2.fromScale(0.53, 0.7), Size = UDim2.fromScale(0.47, 0.3),
	})
	rewards.BackgroundColor3 = C.Panel
	theme.label(rewards, "★  REWARDS", {
		Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.88, 0.2),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Gold, Font = Enum.Font.GothamBlack,
	}, 18)
	local rewardText = theme.label(rewards, "", {
		Position = UDim2.fromScale(0.06, 0.3), Size = UDim2.fromScale(0.88, 0.62),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.GothamMedium, TextWrapped = true,
	}, 16)

	local levelList = theme.scroller(content, {
		Position = UDim2.fromScale(0, 0.15), Size = UDim2.fromScale(0.5, 0.85),
	})

	local function clearDisplay()
		selectedLevel = nil
		dTitle.Text = "No stage selected"
		dDiff.Text = ""
		dDesc.Text = ""
		rewardText.Text = ""
	end

	local function selectLevel(level)
		selectedLevel = level
		dTitle.Text = tostring(level.Name or "Unnamed")
		if level.Difficulty then
			dDiff.Text = "⚡ " .. string.upper(tostring(level.Difficulty))
			dDiff.TextColor3 = ctx.difficultyColors[level.Difficulty] or C.SubText
		else
			dDiff.Text = ""
		end
		dDesc.Text = tostring(level.Description or "")
		local lines = {}
		for _, r in ipairs(ctx.asTable(level.Rewards)) do
			table.insert(lines, "  ◆  " .. tostring(r))
		end
		rewardText.Text = table.concat(lines, "\n")
	end

	playBtn.Activated:Connect(function()
		if not selectedLevel then
			ctx.notify("Select a stage first!")
			return
		end
		-- Party rules (the server enforces them too): only the leader starts,
		-- and everyone else must be ready.
		local ps = ctx.partyState
		if ps then
			if ps.leader ~= ctx.player.UserId then
				ctx.notify("Only the party leader can start a level")
				return
			end
			for _, m in ipairs(ps.members) do
				if not m.leader and not m.ready then
					ctx.notify("Party members not readied")
					return
				end
			end
		end

		local tab = tabsCfg[activeIndex]
		ctx.fireRemote("PlayLevel", tab and tab.Name or "", tostring(selectedLevel.Name or ""))
		ctx.manager.close()
	end)

	local function populate(index)
		activeIndex = index
		for i, b in pairs(tabButtons) do
			theme.setBase(b, i == index and C.Accent2 or C.Panel2)
			b.TextColor3 = i == index and C.White or C.Text
		end
		theme.clearList(levelList)
		clearDisplay()

		local tab = tabsCfg[index]
		local levels = tab and ctx.asTable(tab.Levels) or {}
		local buttons = {}
		for i, level in ipairs(levels) do
			local b = theme.button(levelList, tostring(level.Name or "Unnamed"), {
				Size = UDim2.new(1, 0, 0, 52),
				LayoutOrder = i,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, 18)
			buttons[i] = b
			b.Activated:Connect(function()
				for _, other in ipairs(buttons) do
					theme.setBase(other, C.Panel2)
					other.TextColor3 = C.Text
				end
				theme.setBase(b, C.Accent2)
				b.TextColor3 = C.White
				selectLevel(level)
			end)
		end
		if #levels == 0 then
			theme.label(levelList, "No stages configured yet", {
				Size = UDim2.new(1, 0, 0, 30),
				TextColor3 = C.SubText,
				LayoutOrder = 1,
			}, 16)
		else
			theme.setBase(buttons[1], C.Accent2)
			buttons[1].TextColor3 = C.White
			selectLevel(levels[1])
		end
	end

	local tabW, tabStep = theme.tabGeometry(#tabsCfg, 1, 0.31, 0.035)
	for i, tab in ipairs(tabsCfg) do
		local b = theme.button(tabBar, string.upper(tostring(tab.Name or "TAB")), {
			Position = UDim2.fromScale((i - 1) * tabStep, 0),
			Size = UDim2.fromScale(tabW, 1),
		}, 20)
		tabButtons[i] = b
		b.Activated:Connect(function() populate(i) end)
	end

	populate(1)
end

return PlayMenu
