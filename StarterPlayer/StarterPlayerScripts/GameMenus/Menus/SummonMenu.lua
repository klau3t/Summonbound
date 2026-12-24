--[[
	SummonMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > SummonMenu work (the look lives there).
	  Content/Gems, Coins      banner tabs
	  Content/SecretOdds       chance of the ??? unit (it has no card), or a rounding note
	  Content/RotationTimer, Currency
	  Content/Slot1..8         Art (Portrait, Placeholder, Glow), Line, UnitName,
	                           RarityText, Chance, RarityStroke
	                           1 and 2 are the tall cards: Mythical and Uber
	  Content/Option1..3       summon buttons (Label, Cost)
]]

local SummonMenu = {}

local TALL = { Mythical = 1, Uber = 2 } -- rarities with a tall card, and which one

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
		Gems = UI.get("Gems", content),
		Coins = UI.get("Coins", content),
	}
	local rotationTimer = UI.get("RotationTimer/Label", content)
	local currencyLabel = UI.get("Currency/Label", content)
	currencyLabel.TextXAlignment = Enum.TextXAlignment.Right
	local secretOdds = UI.get("SecretOdds", content)

	local cardSlots = {}
	for i = 1, 8 do
		local card = UI.get("Slot" .. i, content)
		cardSlots[i] = {
			card = card,
			stroke = UI.get("RarityStroke", card),
			glow = UI.get("Art/Glow", card),
			line = UI.get("Line", card),
			portrait = UI.get("Art/Portrait", card),
			placeholder = UI.get("Art/Placeholder", card),
			rarityLabel = UI.get("RarityText", card),
			nameLabel = UI.get("UnitName", card),
			percentLabel = UI.get("Chance", card),
		}
	end

	------------------------------------------------------------------
	-- RENDER HELPERS
	------------------------------------------------------------------
	local function refreshRotationTimer()
		local secs = rotation.getSecondsUntilNext()
		rotationTimer.Text = "New units in " .. (secs < 3600
			and string.format("%02d:%02d", secs // 60, secs % 60) or ctx.formatTime(secs))
	end

	-- exact, so all the shown chances add up to 100% (Roblox's rule for paid random items)
	local function percentText(unit)
		return (string.format("%.4f", unit._rollPercent or 0):gsub("%.?0+$", "")) .. "%"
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
		local glow = ctx.config.RarityGlow[unit.Rarity] or rc
		slot.glow.BackgroundColor3 = glow
		slot.line.BackgroundColor3 = glow
		-- Uber keeps changing colour
		local moving = ctx.rarityValue(unit.Rarity)
		UI.clearAnimated(slot.rarityLabel)
		if type(moving) == "function" then UI.registerAnimated(slot.rarityLabel, moving, true) end

		-- portrait
		local hasIcon = type(unit.Icon) == "string" and unit.Icon ~= ""
		slot.placeholder.Visible = not UI.setUnitPicture(slot.portrait, tostring(unit.Name), hasIcon and unit.Icon or nil)
		slot.placeholder.Text = string.sub(tostring(unit.Name or "?"), 1, 1)

		-- percentage
		slot.percentLabel.Text = percentText(unit)
	end

	local function refreshShowcase()
		for _, slot in ipairs(cardSlots) do slot.card.Visible = false end
		secretOdds.Text = "Chances are rounded" -- 1 in 6 has no exact percentage
		local nextSmall, hasTall = 3, false
		for _, unit in ipairs(rotation.getCurrentPool(activeTabKey)) do
			if unit.Rarity == "Unknown" then
				secretOdds.Text = "Secret ??? unit: " .. percentText(unit)
			else
				local i = TALL[unit.Rarity]
				if i then
					hasTall = true
				else
					i = nextSmall
					nextSmall += 1
				end
				fillCard(cardSlots[i], unit)
			end
		end
		-- a banner without tall cards has its small ones in the middle
		for i = 3, 8 do
			local card = cardSlots[i].card
			local home = card:GetAttribute(UI.isPhone and "Phone_Position" or "Pc_Position")
			card.Position = hasTall and home or home - UDim2.fromScale(0.227, 0)
		end
	end

	local function refreshCurrency()
		local currency = summonConfig.Tabs[activeTabKey].Options[1].Cost.Currency
		UI.setPrice(currencyLabel, ctx.commas(player:GetAttribute(currency) or 0), currency, ctx.currencyIcon(currency))
	end
	for _, currency in ipairs({ "Gems", "Coins" }) do
		player:GetAttributeChangedSignal(currency):Connect(refreshCurrency)
	end

	local function refreshSummonButtons()
		for i = 1, 3 do
			local option = summonConfig.Tabs[activeTabKey].Options[i]
			local b = UI.get("Option" .. i, content)
			b.Visible = option ~= nil
			if option then
				UI.setText(b, "SUMMON " .. option.Label)
				UI.setPrice(UI.get("Cost", b), ctx.commas(option.Cost.Amount), option.Cost.Currency,
					ctx.currencyIcon(option.Cost.Currency))
			end
		end
	end

	for i = 1, 3 do
		UI.get("Option" .. i, content).Activated:Connect(function()
			local option = summonConfig.Tabs[activeTabKey].Options[i]
			local cost = option.Cost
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

	local function popCards()
		local cards = {}
		for i, slot in ipairs(cardSlots) do cards[i] = slot.card end
		UI.popIn(cards)
	end
	ctx.manager.setOpenCallback("Summon", popCards)

	local function setTab(key)
		activeTabKey = key
		for k, b in pairs(tabButtons) do
			UI.setSelected(b, k == key)
		end
		refreshShowcase()
		refreshCurrency()
		refreshSummonButtons()
	end

	for key, b in pairs(tabButtons) do
		b.Activated:Connect(function()
			setTab(key)
			popCards()
		end)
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
