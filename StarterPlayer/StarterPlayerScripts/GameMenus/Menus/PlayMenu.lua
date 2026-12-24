--[[
	PlayMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > PlayMenu work (the look lives there).
	  Content/Tabs       one copy of Templates/Tab per MenuConfig.Play tab (world)
	  Content/Stages     one copy of Templates/ListButton per stage
	  Content/Details    StageName, Difficulty, Description, Begin
	  Content/Rewards    List (one line per reward)
]]

local PlayMenu = {}

function PlayMenu.build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local content = ctx.manager.bind(UI, "Play")

	local tabsCfg = ctx.asTable(ctx.asTable(ctx.config.Play).Tabs)
	local tabButtons = {}
	local activeIndex = 1
	local selectedLevel = nil

	local tabBar     = UI.get("Tabs", content)
	local levelList  = UI.get("Stages", content)
	local display    = UI.get("Details", content)
	local dTitle     = UI.get("StageName", display)
	local dDiff      = UI.get("Difficulty", display)
	local dDesc      = UI.get("Description", display)
	local playBtn    = UI.get("Begin", display)
	local rewardText = UI.get("Rewards/List", content)

	local function clearDisplay()
		selectedLevel = nil
		UI.setText(dTitle, "No stage selected")
		dDiff.Text = ""
		dDesc.Text = ""
		rewardText.Text = ""
	end

	local function selectLevel(level)
		selectedLevel = level
		UI.setText(dTitle, string.upper(tostring(level.Name or "Unnamed")))
		if level.Difficulty then
			dDiff.Text = "⚡ " .. string.upper(tostring(level.Difficulty))
			dDiff.TextColor3 = ctx.difficultyColors[level.Difficulty] or C.SubText
		else
			dDiff.Text = ""
		end
		dDesc.Text = string.format("%d waves  •  %s", level.Waves, level.Boss and "Boss" or "No boss")
		local lines = {}
		for _, kind in ipairs({ "Coins", "Gems", "Tickets", "UnitXP" }) do
			local amount = level.Rewards[kind]
			if amount then table.insert(lines, "◆  " .. ctx.commas(amount) .. " " .. (kind == "UnitXP" and "Unit XP" or kind)) end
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
		ctx.fireRemote("PlayLevel", tab and tab.Name or "", selectedLevel.Id)
		ctx.manager.close()
	end)

	local function populate(index)
		activeIndex = index
		for i, b in pairs(tabButtons) do
			UI.setSelected(b, i == index)
		end
		UI.clearList(levelList)
		clearDisplay()

		local tab = tabsCfg[index]
		local levels = {}
		for _, world in ipairs(tab and tab.Worlds or {}) do
			for _, level in ipairs(world.Levels) do table.insert(levels, level) end
		end
		local buttons = {}
		for i, level in ipairs(levels) do
			local b = UI.clone("ListButton", levelList, { LayoutOrder = i })
			UI.setText(b, tostring(level.Name or "Unnamed"))
			buttons[i] = b
			b.Activated:Connect(function()
				for _, other in ipairs(buttons) do
					UI.setSelected(other, other == b)
				end
				selectLevel(level)
			end)
		end
		if #levels == 0 then
			local e = UI.clone("EmptyText", levelList, { LayoutOrder = 1 })
			e.Text = "No stages configured yet"
		else
			UI.setSelected(buttons[1], true)
			selectLevel(levels[1])
		end
	end

	UI.clearList(tabBar)
	for i, tab in ipairs(tabsCfg) do
		local b = UI.clone("Tab", tabBar, { LayoutOrder = i })
		b.Size = UDim2.new(math.min(0.31, 1 / math.max(#tabsCfg, 1)), -10, 1, 0)
		UI.setText(b, string.upper(tostring(tab.Name or "TAB")))
		tabButtons[i] = b
		b.Activated:Connect(function() populate(i) end)
	end

	populate(1)
end

return PlayMenu
