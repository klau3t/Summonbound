local SummonMenu = {}

function SummonMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Summon", "SUMMON", 1.35)

	local db           = ctx.unitDatabase
	local rotation     = ctx.summonRotation
	local summonConfig = ctx.summonConfig

	local activeTabKey = "Gems"   -- "Gems" or "Coins"

	------------------------------------------------------------------
	-- CONSTANT RARITY OUTLINE HELPERS  (MenuConfig.RarityOutline)
	------------------------------------------------------------------
	local function buildSequence(colors)
		local n = #colors
		if n == 1 then return ColorSequence.new(colors[1]) end
		local keys = {}
		for i, c in ipairs(colors) do
			keys[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
		end
		return ColorSequence.new(keys)
	end

	-- Applies the fixed gradient outline. Returns a label color for the rarity.
	local function applyOutline(stroke, rarity)
		local old = stroke:FindFirstChildOfClass("UIGradient")
		if old then old:Destroy() end

		local map = ctx.config and ctx.config.RarityOutline
		local colors = map and rarity and map[rarity]

		if colors and #colors > 0 then
			stroke.Color = Color3.new(1, 1, 1)
			local g = Instance.new("UIGradient")
			g.Color = buildSequence(colors)
			g.Rotation = (#colors <= 2) and 90 or 45
			g.Parent = stroke
			return (#colors <= 2) and colors[1] or Color3.new(1, 1, 1)
		end

		local fallback = (rarity and ctx.rarityColor(rarity)) or C.Stroke
		stroke.Color = fallback
		return fallback
	end

	------------------------------------------------------------------
	-- TOP BAR: TABS + ROTATION TIMER
	------------------------------------------------------------------
	local topBar = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 0.1),
	}, content)

	local tabButtons = {}
	local tabNames = { "Gems", "Coins" }
	for i, key in ipairs(tabNames) do
		local cfg = summonConfig.Tabs[key]
		local b = theme.button(topBar, cfg.Title, {
			Position = UDim2.fromScale((i - 1) * 0.26, 0),
			Size = UDim2.fromScale(0.24, 1),
			BackgroundColor3 = C.Panel2,
		}, 18)
		tabButtons[key] = b
	end

	local rotationTimer = theme.label(topBar, "", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.4, 0.7),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
	}, 15)

	------------------------------------------------------------------
	-- UNIT SHOWCASE ROW  (6 cards side-by-side)
	------------------------------------------------------------------
	local showcase = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.fromScale(1, 0.55),
	}, content)
	theme.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0.01, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, showcase)

	-- Six slots: we build them once and re-fill them whenever the tab
	-- or rotation changes.
	local cardSlots = {}
	for i = 1, 6 do
		local card = theme.new("Frame", {
			Name = "Slot" .. i,
			BackgroundColor3 = C.Panel,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(0.155, 1),
			LayoutOrder = i,
		}, showcase)
		theme.sharpCorner(card)

		-- constant rarity outline (single stroke, filled in refreshShowcase)
		local st = theme.new("UIStroke", {
			Name = "RarityStroke",
			Color = C.Stroke,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = 0,
		}, card)

		-- portrait
		local portrait = theme.new("ImageLabel", {
			Name = "Portrait",
			BackgroundColor3 = C.BgAccent,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Image = "",
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromScale(0.06, 0.06),
			Size = UDim2.fromScale(0.88, 0.55),
		}, card)
		theme.sharpCorner(portrait)
		theme.outline(portrait, 2)

		-- placeholder text in the portrait (for units without an icon)
		local placeholder = theme.label(portrait, "?", {
			Size = UDim2.fromScale(1, 1),
			TextColor3 = C.SubText,
			Font = Enum.Font.GothamBlack,
		}, 44)

		-- rarity tag
		local rarityLabel = theme.label(card, "", {
			Position = UDim2.fromScale(0.06, 0.63),
			Size = UDim2.fromScale(0.88, 0.1),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = Enum.Font.GothamBold,
		}, 11)

		-- name
		local nameLabel = theme.label(card, "", {
			Position = UDim2.fromScale(0.04, 0.74),
			Size = UDim2.fromScale(0.92, 0.12),
			TextWrapped = true,
			Font = Enum.Font.GothamBlack,
		}, 12)

		-- roll %
		local percentLabel = theme.label(card, "", {
			Position = UDim2.fromScale(0.06, 0.87),
			Size = UDim2.fromScale(0.88, 0.1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = C.Hot,
			Font = Enum.Font.GothamBlack,
		}, 13)

		cardSlots[i] = {
			card = card,
			stroke = st,
			portrait = portrait,
			placeholder = placeholder,
			rarityLabel = rarityLabel,
			nameLabel = nameLabel,
			percentLabel = percentLabel,
		}
	end

	------------------------------------------------------------------
	-- SUMMON BUTTONS (bottom)
	------------------------------------------------------------------
	local buttonBar = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.72),
		Size = UDim2.fromScale(1, 0.26),
	}, content)
	theme.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0.02, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, buttonBar)

	local summonButtons = {}

	------------------------------------------------------------------
	-- RENDER HELPERS
	------------------------------------------------------------------
	local function refreshRotationTimer()
		local secs = rotation.getSecondsUntilNext()
		rotationTimer.Text = "ROTATES IN:  " .. ctx.formatTime(secs)
	end

	local function refreshShowcase()
		local pool = rotation.getCurrentPool(activeTabKey)
		for i, slot in ipairs(cardSlots) do
			local unit = pool[i]
			if unit then
				slot.card.Visible = true

				-- name
				slot.nameLabel.Text = tostring(unit.Name or "Unnamed")

				-- rarity (constant gradient outline + matching label color)
				slot.rarityLabel.Text = string.upper(tostring(unit.Rarity or "?"))
				slot.rarityLabel.TextColor3 = applyOutline(slot.stroke, unit.Rarity)
				slot.stroke.Thickness = 3

				-- portrait
				local hasIcon = type(unit.Icon) == "string" and unit.Icon ~= ""
				if hasIcon then
					slot.portrait.Image = unit.Icon
					slot.placeholder.Visible = false
				else
					slot.portrait.Image = ""
					slot.placeholder.Visible = true
					slot.placeholder.Text = string.sub(tostring(unit.Name or "?"), 1, 1)
				end

				-- percentage
				local pct = unit._rollPercent or 0
				slot.percentLabel.Text = string.format("%.2f%%", pct)
			else
				slot.card.Visible = false
			end
		end
	end

	local function refreshSummonButtons()
		for _, b in ipairs(summonButtons) do
			b:Destroy()
		end
		summonButtons = {}

		local cfg = summonConfig.Tabs[activeTabKey]
		for i, option in ipairs(cfg.Options) do
			local cost = option.Cost
			local b = theme.button(buttonBar,
				option.Label .. "   -   " .. ctx.commas(cost.Amount) .. " " .. cost.Currency,
				{
					Size = UDim2.fromScale(0.29, 0.72),
					LayoutOrder = i,
					BackgroundColor3 = (activeTabKey == "Gems") and C.Accent2 or C.Accent,
					TextColor3 = C.Text,
				}, 20)
			summonButtons[i] = b

			b.Activated:Connect(function()
				local have = player:GetAttribute(cost.Currency) or 0
				if have < cost.Amount then
					ctx.notify("Not enough " .. cost.Currency .. " (need " ..
						ctx.commas(cost.Amount) .. ")")
					return
				end

				-- Unit storage check (the server enforces this too)
				local count = player:GetAttribute("UnitCount")
				local cap = player:GetAttribute("UnitCapacity")
				if type(count) == "number" and type(cap) == "number"
					and count + option.Rolls > cap then
					ctx.notify(string.format("Unit storage full (%d / %d). Expand it in your Inventory.",
						count, cap))
					return
				end

				-- Do NOT deduct locally. The server owns the currency and
				-- will deduct on success, then replicate the new value back
				-- via the Player Attribute. Any local write here would
				-- conflict with that.
				ctx.fireRemote("SummonUnit", activeTabKey, option.Rolls)
				ctx.notify("Summoning x" .. option.Rolls .. " ...")
			end)
		end
	end

	local function setTab(key)
		activeTabKey = key
		for k, b in pairs(tabButtons) do
			theme.setBase(b, k == key and C.Accent2 or C.Panel2)
			b.TextColor3 = k == key and C.White or C.Text
		end
		refreshShowcase()
		refreshSummonButtons()
	end

	for key, b in pairs(tabButtons) do
		b.Activated:Connect(function() setTab(key) end)
	end

	------------------------------------------------------------------
	-- SERVER RESPONSE  (real flow): show what the player got
	------------------------------------------------------------------
	ctx.hookRemote("SummonResult", function(templates)
		if type(templates) ~= "table" or #templates == 0 then return end
		ctx._lastSummonTab = activeTabKey
		ctx.summonReveal.play(ctx, templates, function()
			ctx.notify("Summon complete  —  " .. #templates .. " units")
		end)
	end)

	------------------------------------------------------------------
	-- TICK
	------------------------------------------------------------------
	refreshRotationTimer()
	setTab("Gems")

	task.spawn(function()
		local lastIndex = rotation.getRotationIndex()
		while ctx.screen.Parent do
			refreshRotationTimer()
			local idx = rotation.getRotationIndex()
			if idx ~= lastIndex then
				lastIndex = idx
				-- rotation just changed: refresh showcase
				refreshShowcase()
			end
			task.wait(1)
		end
	end)
end

return SummonMenu
