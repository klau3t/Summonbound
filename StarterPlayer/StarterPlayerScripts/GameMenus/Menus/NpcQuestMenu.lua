--[[
	NpcQuestMenu  -  ModuleScript  (GameMenus/Menus)

	Two things, both driven entirely by what the server sends:

	1. The quest window that opens when you use an NPC's "Talk" prompt
	   (QuestTalk remote): the NPC's quests on the left, details on the right
	   with ACCEPT / TURN IN / ABANDON. Buttons only send QuestAction requests.

	2. A small quest tracker in the top-right corner listing your active quests
	   and their progress (QuestUpdate remote). It also shows toast messages.

	Quests and NPCs are configured in ReplicatedStorage/NPCQuestConfig.
]]

local NpcQuestMenu = {}

local STATE_STYLE = {
	-- prefix, which color in theme.Colors
	available = { "!  ", "Gold" },
	active    = { "…  ", "Cyan" },
	ready     = { "?  ", "Green" },
	done      = { "✓  ", "SubText" },
	cooldown  = { "⏱  ", "SubText" },
	locked    = { "✕  ", "SubText" },
}

function NpcQuestMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors

	local content = ctx.manager.createMenu(ctx.screen, theme, "NpcQuest", "QUESTS", 1.45)
	local header = content.Parent:FindFirstChild("Header")
	local titleLabel = header and header:FindFirstChild("Title")

	local payload = nil
	local selectedId = nil

	------------------------------------------------------------------
	-- LEFT: greeting + quest list
	------------------------------------------------------------------
	local greeting = theme.label(content, "", {
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(0.42, 0.2),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamMedium,
	}, 16)

	local list = theme.scroller(content, {
		Position = UDim2.fromScale(0, 0.22),
		Size = UDim2.fromScale(0.42, 0.78),
	})

	------------------------------------------------------------------
	-- RIGHT: details
	------------------------------------------------------------------
	local panel = theme.panel(content, {
		Position = UDim2.fromScale(0.44, 0),
		Size = UDim2.fromScale(0.56, 1),
	})
	panel.BackgroundColor3 = C.Panel

	local qName = theme.label(panel, "", {
		Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot, Font = Enum.Font.GothamBlack,
	}, 26)

	local qText = theme.label(panel, "", {
		Position = UDim2.fromScale(0.05, 0.14), Size = UDim2.fromScale(0.9, 0.2),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.Text, Font = Enum.Font.GothamMedium,
	}, 16)

	theme.label(panel, "OBJECTIVES", {
		Position = UDim2.fromScale(0.05, 0.35), Size = UDim2.fromScale(0.9, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.SubText, Font = Enum.Font.GothamBold,
	}, 13)

	local objLabel = theme.label(panel, "", {
		Position = UDim2.fromScale(0.05, 0.41), Size = UDim2.fromScale(0.9, 0.2),
		TextWrapped = true, RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.Text, Font = Enum.Font.GothamBold,
	}, 16)

	theme.label(panel, "REWARDS", {
		Position = UDim2.fromScale(0.05, 0.62), Size = UDim2.fromScale(0.9, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Gold, Font = Enum.Font.GothamBold,
	}, 13)

	local rewardLabel = theme.label(panel, "", {
		Position = UDim2.fromScale(0.05, 0.68), Size = UDim2.fromScale(0.9, 0.14),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.Hot, Font = Enum.Font.GothamBold,
	}, 15)

	local actionBtn = theme.button(panel, "ACCEPT", {
		Position = UDim2.fromScale(0.05, 0.84), Size = UDim2.fromScale(0.58, 0.12),
		BackgroundColor3 = C.Green, TextColor3 = C.Bg,
	}, 20)
	local abandonBtn = theme.button(panel, "ABANDON", {
		Position = UDim2.fromScale(0.66, 0.84), Size = UDim2.fromScale(0.29, 0.12),
		BackgroundColor3 = C.Panel2, TextColor3 = C.Red,
	}, 15)

	local emptyLabel = theme.label(panel, "Select a quest.", {
		Position = UDim2.fromScale(0.1, 0.4), Size = UDim2.fromScale(0.8, 0.2),
		TextColor3 = C.SubText, Font = Enum.Font.GothamBold,
	}, 18)

	------------------------------------------------------------------
	-- RENDER
	------------------------------------------------------------------
	local function currentQuest()
		if not payload then return nil end
		for _, q in ipairs(payload.quests) do
			if q.id == selectedId then return q end
		end
		return nil
	end

	local function colorOf(state)
		local style = STATE_STYLE[state] or STATE_STYLE.locked
		return C[style[2]] or C.Text
	end

	local actionState = nil -- what the main button currently does

	local function renderDetails()
		local q = currentQuest()
		emptyLabel.Visible = q == nil
		for _, o in ipairs({ qName, qText, objLabel, rewardLabel, actionBtn, abandonBtn }) do
			o.Visible = q ~= nil
		end
		if not q then return end

		qName.Text = q.name
		qText.Text = q.dialogue

		local lines = {}
		for _, o in ipairs(q.objectives) do
			local done = o.progress >= o.goal
			table.insert(lines, string.format('<font color="#%s">• %s   %d / %d</font>',
				(done and C.Green or C.Text):ToHex(), o.text, o.progress, o.goal))
		end
		objLabel.Text = table.concat(lines, "\n")
		rewardLabel.Text = #q.rewards > 0 and table.concat(q.rewards, "   •   ") or "—"

		abandonBtn.Visible = (q.state == "active" or q.state == "ready")
		actionBtn.Size = abandonBtn.Visible and UDim2.fromScale(0.58, 0.12) or UDim2.fromScale(0.9, 0.12)

		actionState = nil
		if q.state == "available" then
			actionState = "accept"
			actionBtn.Text = "ACCEPT"
			theme.setBase(actionBtn, C.Green); actionBtn.TextColor3 = C.Bg
		elseif q.state == "ready" then
			actionState = "turnin"
			actionBtn.Text = "TURN IN"
			theme.setBase(actionBtn, C.Accent); actionBtn.TextColor3 = C.Bg
		elseif q.state == "active" then
			actionBtn.Text = "IN PROGRESS"
			theme.setBase(actionBtn, C.Panel2); actionBtn.TextColor3 = C.SubText
		elseif q.state == "done" then
			actionBtn.Text = "COMPLETED"
			theme.setBase(actionBtn, C.Panel2); actionBtn.TextColor3 = C.Green
		elseif q.state == "cooldown" then
			actionBtn.Text = "AGAIN IN " .. ctx.formatTime(q.cooldown or 0)
			theme.setBase(actionBtn, C.Panel2); actionBtn.TextColor3 = C.SubText
		else
			actionBtn.Text = "LOCKED"
			theme.setBase(actionBtn, C.Panel2); actionBtn.TextColor3 = C.SubText
		end
	end

	local function render()
		theme.clearList(list)
		if not payload then return end

		if titleLabel then titleLabel.Text = string.upper(payload.title) end
		greeting.Text = payload.greeting

		if not currentQuest() then
			selectedId = nil
			-- prefer something actionable
			for _, state in ipairs({ "ready", "available", "active" }) do
				for _, q in ipairs(payload.quests) do
					if q.state == state then selectedId = q.id break end
				end
				if selectedId then break end
			end
			selectedId = selectedId or (payload.quests[1] and payload.quests[1].id)
		end

		for i, q in ipairs(payload.quests) do
			local style = STATE_STYLE[q.state] or STATE_STYLE.locked
			local b = theme.button(list, style[1] .. q.name, {
				Size = UDim2.new(1, 0, 0, 48),
				LayoutOrder = i,
				TextXAlignment = Enum.TextXAlignment.Left,
				BackgroundColor3 = q.id == selectedId and C.PanelHot or C.Panel2,
				TextColor3 = colorOf(q.state),
			}, 18)
			b.Activated:Connect(function()
				selectedId = q.id
				render()
			end)
		end
		if #payload.quests == 0 then
			theme.label(list, "No quests", { Size = UDim2.new(1, 0, 0, 30), TextColor3 = C.SubText }, 16)
		end

		renderDetails()
	end

	actionBtn.Activated:Connect(function()
		local q = currentQuest()
		if not (q and payload and actionState) then return end
		ctx.fireRemote("QuestAction", payload.npcId, q.id, actionState)
	end)

	abandonBtn.Activated:Connect(function()
		local q = currentQuest()
		if not (q and payload) then return end
		ctx.fireRemote("QuestAction", payload.npcId, q.id, "abandon")
	end)

	ctx.hookRemote("QuestTalk", function(dialog)
		print("[NpcQuest] dialog received:", type(dialog) == "table" and dialog.npcId or tostring(dialog))
		if type(dialog) ~= "table" then return end
		if not payload or payload.npcId ~= dialog.npcId then selectedId = nil end
		payload = dialog

		local ok, err = pcall(render)
		if not ok then
			ctx.reportProblem("NpcQuestMenu failed to draw the quest window:\n" .. tostring(err))
		end

		-- open() is ignored while another menu is mid-transition, so wait it out
		for _ = 1, 20 do
			if not ctx.manager.transitioning then break end
			task.wait(0.1)
		end
		ctx.manager.open("NpcQuest")
	end)

	------------------------------------------------------------------
	-- TRACKER  (top-right)
	------------------------------------------------------------------
	local tracker = theme.new("Frame", {
		Name = "QuestTracker",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.988, 0, 0.04, 0),
		Size = UDim2.fromOffset(250, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, ctx.hud)
	theme.new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, tracker)

	local function renderTracker(list_)
		for _, c in ipairs(tracker:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		tracker.Visible = #list_ > 0

		for i, t in ipairs(list_) do
			local card = theme.new("Frame", {
				BackgroundColor3 = C.Panel,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(250, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = i,
			}, tracker)
			theme.sharpCorner(card)
			theme.stroke(card, t.ready and C.Green or C.Stroke, 2, 0.2)
			theme.padding(card, 8, 6)
			theme.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, card)

			theme.label(card, (t.ready and "? " or "") .. t.name, {
				Size = UDim2.new(1, 0, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = t.ready and C.Green or C.Hot,
				Font = Enum.Font.GothamBlack,
				LayoutOrder = 0,
			}, 16)

			for j, o in ipairs(t.objectives) do
				theme.label(card, string.format("%s  %d/%d", o.text, o.progress, o.goal), {
					Size = UDim2.new(1, 0, 0, 16),
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = o.progress >= o.goal and C.Green or C.SubText,
					Font = Enum.Font.GothamMedium,
					TextTruncate = Enum.TextTruncate.AtEnd,
					LayoutOrder = j,
				}, 13)
			end
		end
	end

	ctx.hookRemote("QuestUpdate", function(list_, toast)
		if type(list_) == "table" then renderTracker(list_) end
		if type(toast) == "string" and toast ~= "" then ctx.notify(toast) end
	end)
end

return NpcQuestMenu
