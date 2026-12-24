--[[
	SummonMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > SummonMenu work (the look lives there).
	  Content/TopBar/Tabs/Gems, Coins     banner tabs
	  Content/TopBar/RotationTimer
	  Content/Showcase/Slot1..6           Portrait, Placeholder, RarityText,
	                                      UnitName, Chance/Label, RarityStroke, Glow
	                                      (Slot7, Slot8 and the ??? strip under the grid
	                                      are copied from Slot6 when the game runs)
	  Content/Buttons                     copies of Templates/SummonButton
	                                      (Label, Cost; Look_Coins on the Coins tab)
]]

local SummonMenu = {}

local FAIL_MESSAGES = {
	restricted = "Summons aren't available for your account. Nothing was spent.",
	policy_error = "We couldn't check if you can summon. Nothing was spent. Try again soon.",
}

function SummonMenu.build(ctx)
	local UI = ctx.ui
	local player = ctx.player
	local content = ctx.manager.bind(UI, "Summon")

	local rotation     = ctx.summonRotation
	local summonConfig = ctx.summonConfig

	local activeTabKey = "Gems"   -- "Gems" or "Coins"

	local tabButtons = {
		Gems = UI.get("TopBar/Tabs/Gems", content),
		Coins = UI.get("TopBar/Tabs/Coins", content),
	}
	local rotationTimer = UI.get("TopBar/RotationTimer", content)

	local function bindCard(card)
		return {
			card = card,
			stroke = UI.get("RarityStroke", card),
			glow = card:FindFirstChild("Glow"),
			portrait = UI.get("Portrait", card),
			placeholder = UI.get("Placeholder", card),
			rarityLabel = UI.get("RarityText", card),
			nameLabel = UI.get("UnitName", card),
			percentLabel = UI.get("Chance/Label", card),
		}
	end

	local showcase = UI.get("Showcase", content)
	local grid = showcase:FindFirstChildOfClass("UIGridLayout")
	local lastCard = UI.get("Slot6", showcase)

	-- ??? units get their own wide strip under the grid
	local secretCard = lastCard:Clone()
	secretCard.Name = "SecretSlot"
	local secretSlot = bindCard(secretCard)
	local function placeInStrip(piece, x, y, w, h)
		piece.AnchorPoint = Vector2.new(0, 0)
		piece.Position = UDim2.fromScale(x, y)
		piece.Size = UDim2.fromScale(w, h)
	end
	if secretSlot.glow then placeInStrip(secretSlot.glow, 0.01, 0.06, 0.98, 0.88) end
	placeInStrip(secretSlot.portrait, 0.02, 0.08, 0.16, 0.84)
	placeInStrip(secretSlot.placeholder, 0.02, 0.08, 0.16, 0.84)
	placeInStrip(secretSlot.rarityLabel, 0.2, 0.12, 0.45, 0.34)
	placeInStrip(secretSlot.nameLabel, 0.2, 0.5, 0.45, 0.36)
	placeInStrip(UI.get("Chance", secretCard), 0.7, 0.27, 0.27, 0.46)
	secretSlot.rarityLabel.TextXAlignment = Enum.TextXAlignment.Left
	secretSlot.nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	secretCard.Visible = false
	secretCard.Parent = content

	local cardSlots = {}
	for i = 1, 8 do
		local card = showcase:FindFirstChild("Slot" .. i)
		if not card then
			card = lastCard:Clone()
			card.Name = "Slot" .. i
			card.LayoutOrder = i
			card.Parent = showcase
		end
		cardSlots[i] = bindCard(card)
	end

	-- 3 x 2 as designed, or 4 x 2 with room below for the ??? strip
	local fullPos, fullSize = showcase.Position, showcase.Size
	local cell, padding, columns = grid.CellSize, grid.CellPadding, grid.FillDirectionMaxCells
	local function scaleY(size, by) return UDim2.new(size.X.Scale, size.X.Offset, size.Y.Scale * by, size.Y.Offset * by) end
	secretCard.AnchorPoint = showcase.AnchorPoint
	secretCard.Position = fullPos + scaleY(UDim2.new(0, 0, fullSize.Y.Scale, fullSize.Y.Offset), 0.82)
	secretCard.Size = scaleY(fullSize, 0.18)
	local function layoutShowcase(unitCount, hasSecret)
		local wide = unitCount > 6
		grid.FillDirectionMaxCells = wide and 4 or columns
		grid.CellSize = wide and UDim2.fromScale(0.235, cell.Y.Scale) or cell
		grid.CellPadding = wide and UDim2.fromScale(0.02, padding.Y.Scale) or padding
		showcase.Size = hasSecret and scaleY(fullSize, 0.79) or fullSize
		secretCard.Visible = hasSecret
	end

	local buttonBar = UI.get("Buttons", content)
	local summonButtons = {}

	------------------------------------------------------------------
	-- RENDER HELPERS
	------------------------------------------------------------------
	local function refreshRotationTimer()
		local secs = rotation.getSecondsUntilNext()
		rotationTimer.Text = "ROTATES IN:  " .. ctx.formatTime(secs)
	end

	local function fillCard(slot, unit)
		slot.card.Visible = true

		-- name
		slot.nameLabel.Text = tostring(unit.Name or "Unnamed")

		-- rarity (constant gradient outline + matching label color)
		slot.rarityLabel.Text = string.upper(tostring(unit.Rarity or "?"))
		local labelColor = UI.setRarityStroke(slot.stroke, unit.Rarity, ctx)
		local rc = ctx.rarityColor(unit.Rarity) or labelColor
		slot.rarityLabel.TextColor3 = rc
		if slot.glow then slot.glow.BackgroundColor3 = rc end

		-- portrait
		local hasIcon = type(unit.Icon) == "string" and unit.Icon ~= ""
		if hasIcon then
			slot.portrait.Image = unit.Icon
			slot.portrait.Visible = true
			slot.placeholder.Visible = false
		else
			slot.portrait.Image = ""
			slot.portrait.Visible = false
			slot.placeholder.Visible = true
			slot.placeholder.Text = string.sub(tostring(unit.Name or "?"), 1, 1)
		end

		-- percentage
		local pct = unit._rollPercent or 0
		slot.percentLabel.Text = string.format("%.3f%%", pct)
	end

	local function refreshShowcase()
		local units, secret = {}, nil
		for _, unit in ipairs(rotation.getCurrentPool(activeTabKey)) do
			if unit.Rarity == "Unknown" then
				secret = unit
			else
				table.insert(units, unit)
			end
		end
		layoutShowcase(#units, secret ~= nil)
		for i, slot in ipairs(cardSlots) do
			if units[i] then
				fillCard(slot, units[i])
			else
				slot.card.Visible = false
			end
		end
		if secret then
			fillCard(secretSlot, secret)
			secretSlot.rarityLabel.Text = "???"
		end
	end

	-- currency picture from MenuConfig.Currencies (AssetIds), nil when unset
	local function currencyIcon(name)
		for _, cur in ipairs(ctx.asTable(ctx.config.Currencies)) do
			if cur.Name == name and cur.Icon and cur.Icon ~= "" then
				return cur.Icon
			end
		end
		return nil
	end

	local function refreshSummonButtons()
		for _, b in ipairs(summonButtons) do
			b:Destroy()
		end
		summonButtons = {}

		local cfg = summonConfig.Tabs[activeTabKey]
		for i, option in ipairs(cfg.Options) do
			local cost = option.Cost
			local b = UI.clone("SummonButton", buttonBar, { LayoutOrder = i })
			UI.setText(b, string.upper(option.Label))
			UI.setLook(b, activeTabKey == "Coins" and "Coins" or nil)
			local costLabel = b:FindFirstChild("Cost")
			if costLabel then
				local icon = currencyIcon(cost.Currency)
				costLabel.Text = ctx.commas(cost.Amount) .. (icon and "" or (" " .. string.upper(cost.Currency)))
				if icon then
					-- currency picture just left of the amount; the pair stays centred
					local basePos = costLabel.Position
					local img = UI.new("ImageLabel", {
						Name = "CurrencyIcon",
						Image = icon,
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0.5),
						ZIndex = costLabel.ZIndex,
					}, costLabel)
					local function place()
						local h = costLabel.AbsoluteSize.Y * 1.3
						img.Size = UDim2.fromOffset(h, h)
						costLabel.Position = basePos + UDim2.fromOffset((h + 4) / 2, 0)
						img.Position = UDim2.new(0.5, -costLabel.TextBounds.X / 2 - 4, 0.5, 0)
					end
					costLabel:GetPropertyChangedSignal("TextBounds"):Connect(place)
					costLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
					place()
				end
			end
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
			UI.setSelected(b, k == key)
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
	ctx.hookRemote("SummonResult", function(templates, reason)
		if FAIL_MESSAGES[reason] then
			ctx.notify(FAIL_MESSAGES[reason])
			return
		end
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
