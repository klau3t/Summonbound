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

	LAYOUT (StarterGui > GameMenus > QuestMenu)
	  Content/TopBar/Tabs, DailyRewards   tabs are copies of Templates/Tab
	  Content/List                        copies of Templates/QuestRow
	  Content/Rewards/List                copies of Templates/RewardRow
	  Content/Requirements/Scroll/Text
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
	local UI = ctx.ui
	local player = ctx.player
	local content = ctx.manager.bind(UI, "Quest")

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
	local tabBar     = UI.get("TopBar/Tabs", content)
	local list       = UI.get("List", content)
	local rewardList = UI.get("Rewards/List", content)
	local reqText    = UI.get("Requirements/Scroll/Text", content)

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
		UI.clearList(rewardList)
		if not entries or #entries == 0 then
			local e = UI.clone("EmptyText", rewardList)
			e.Text = "—"
			return
		end

		for i, entry in ipairs(entries) do
			local row = UI.clone("RewardRow", rewardList, { LayoutOrder = i })
			UI.get("Label", row).Text = rewardLabel(entry)

			-- picture of the reward on the right
			local image, emoji = iconFor(entry)
			local img = UI.get("Icon/Image", row)
			local em = UI.get("Icon/Emoji", row)
			img.Image = image or ""
			img.Visible = image ~= nil
			em.Visible = image == nil
			em.Text = emoji or string.upper(string.sub(tostring(entry.name or "★"), 1, 1))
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
		UI.clearList(list)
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
			local row = UI.clone("QuestRow", list, { LayoutOrder = i })
			UI.setSelected(row, isSel)
			local stripe = row:FindFirstChild("Stripe")
			if stripe then stripe.Visible = isSel end

			UI.get("Title", row).Text = tostring(q.Description or "Unnamed quest")
			UI.get("Progress", row).Text = string.format("PROGRESS  %d / %d", math.min(prog, goal), goal)
			local barFill = row:FindFirstChild("Bar") and row.Bar:FindFirstChild("Fill")
			if barFill then barFill.Size = UDim2.fromScale(math.clamp(prog / goal, 0, 1), 1) end

			local done = prog >= goal
			local claimed = isClaimed(q)
			local claimLabel = claimed and "CLAIMED" or (done and "⚔ CLAIM" or "LOCKED")
			if q.Server then
				claimLabel = done and (q.MenuTurnIn and "⚔ CLAIM" or "AT NPC") or "IN PROGRESS"
			end
			local claimBtn = UI.get("Claim", row)
			UI.setText(claimBtn, claimLabel)
			local ready = done and not claimed and (not q.Server or q.MenuTurnIn)
			UI.setLook(claimBtn, ready and "Ready" or nil)
			local tc = claimBtn:GetAttribute(ready and "TextReady" or "TextIdle")
			if typeof(tc) == "Color3" then UI.setTextColor(claimBtn, tc) end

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
			local e = UI.clone("EmptyText", list, { LayoutOrder = 1 })
			e.Text = "No quests here yet"
		end
		updateDetails()
		list.CanvasPosition = pos
	end

	local function setTab(index)
		activeIndex = index
		selectedQuest = nil
		for i, b in pairs(tabButtons) do
			UI.setSelected(b, i == index)
		end
		renderList()
	end

	UI.clearList(tabBar)
	for i, tab in ipairs(tabsCfg) do
		local b = UI.clone("Tab", tabBar, { LayoutOrder = i })
		b.Size = UDim2.new(math.min(0.3, 1 / math.max(#tabsCfg, 1)), -10, 1, 0)
		UI.setText(b, string.upper(tostring(tab.Name or "TAB")))
		tabButtons[i] = b
		b.Activated:Connect(function() setTab(i) end)
	end

	UI.get("TopBar/DailyRewards", content).Activated:Connect(function() ctx.manager.open("Daily") end)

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
