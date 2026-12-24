--[[
	UpgradeMenu  -  ModuleScript  (GameMenus/Menus)

	Feeds units and items to one unit. ctx.openUpgrade(unit) opens it.
	Makes StarterGui > GameMenus > UpgradeMenu work (the look lives there).
	  Content/Unit        Card, Level, NewLevel, XPBar, Power, ChangeUnit
	  Content/All, Units, Items   tabs
	  Content/Grid        copies of Templates/ItemCard, tap to pick
	  Content/Total       Count, XP, Clear, Feed
	  Content/Empty

	The new level and power come from XPCurve.add, the same function the server
	uses. Favorites can't be picked (the server refuses them too).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local XPCurve = require(ReplicatedStorage:WaitForChild("XPCurve"))

local UpgradeMenu = {}

local MAX_PICKED = 500 -- the server refuses longer lists

function UpgradeMenu.build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local content = ctx.manager.bind(UI, "Upgrade")

	local unitPanel = UI.get("Unit", content)
	local grid      = UI.get("Grid", content)
	local empty     = UI.get("Empty", content)
	local feedBtn   = UI.get("Total/Feed", content)
	local xpBar     = UI.get("XPBar", unitPanel)
	UI.fitGrid(grid, { 5, 246 / 190 }, { 4, 114 / 120 })

	local tabs = {}
	for _, name in ipairs({ "All", "Units", "Items" }) do tabs[name] = UI.get(name, content) end

	local targetId = nil
	local activeTab = "All"
	local picked = {} -- [id] = item

	local function totals()
		local count, xp = 0, 0
		for _, item in pairs(picked) do
			count += 1
			xp += item:getXpValue()
		end
		return count, xp
	end

	local function green(text)
		return string.format('<font color="#%s">%s</font>', C.Green:ToHex(), text)
	end

	local function refreshNumbers()
		local unit = ctx.findItem(targetId)
		if not unit then return end
		local count, xp = totals()
		local newLevel = XPCurve.add(unit:getLevel(), unit:getXP(), unit.MaxLevel, xp)
		local maxed = unit:getLevel() >= unit.MaxLevel

		UI.get("Level", unitPanel).Text = "Level " .. unit:getLevel()
		UI.get("NewLevel", unitPanel).Text = maxed and "MAX" or newLevel > unit:getLevel() and "→ " .. newLevel or ""
		UI.get("Fill", xpBar).Size = UDim2.fromScale(math.clamp(unit:getXP() / unit:getXPToNext(), 0, 1), 1)
		UI.setText(xpBar, string.format("XP: %s / %s", ctx.commas(unit:getXP()), ctx.commas(unit:getXPToNext())))
		local power, newPower = unit:getPower(), unit:getStatsAtLevel(newLevel).Power
		UI.get("Power/Value", unitPanel).Text = ctx.commas(power)
			.. (newPower > power and green(" → " .. ctx.commas(newPower)) or "")

		UI.get("Total/Count", content).Text = count .. " selected"
		UI.get("Total/XP", content).Text = "+" .. ctx.commas(xp) .. " XP"
		UI.setLook(feedBtn, (count == 0 or maxed) and "Off" or nil)
	end

	local function markCard(card, on)
		card.Equipped.Visible = on
		card.SelectedRing.Visible = on
	end

	local function render()
		local unit = ctx.findItem(targetId)
		if not unit then return end

		local holder = UI.get("Card", unitPanel)
		UI.clearList(holder)
		unit:renderCard(ctx, holder, 1, false).Size = UDim2.fromScale(1, 1)
		for name, b in pairs(tabs) do UI.setSelected(b, name == activeTab) end

		-- lowest XP first: that's what you usually feed
		local list, stillHere = {}, {}
		for _, kind in ipairs({ "Units", "Items" }) do
			for _, item in ipairs(ctx.getItems(kind)) do
				local id = item:getId()
				if id ~= targetId and item:getXpValue() > 0 then
					if picked[id] and not item.Favorite then stillHere[id] = item end
					if activeTab == "All" or activeTab == kind then table.insert(list, item) end
				end
			end
		end
		picked = stillHere
		table.sort(list, function(a, b)
			if (a.Favorite == true) ~= (b.Favorite == true) then return b.Favorite == true end
			local xa, xb = a:getXpValue(), b:getXpValue()
			if xa ~= xb then return xa < xb end
			return tostring(a:getId()) < tostring(b:getId())
		end)

		UI.clearList(grid)
		empty.Visible = #list == 0
		for i, item in ipairs(list) do
			local id = item:getId()
			local card = item:renderCard(ctx, grid, i, false)
			card.SelectedRing:FindFirstChildOfClass("UIStroke").Color = C.Green
			local favorite = item.Favorite == true
			card.XpPill.Visible = not favorite
			UI.setText(card.XpPill, "+" .. ctx.commas(item:getXpValue()) .. " XP")
			card.Shade.Visible = favorite
			markCard(card, picked[id] ~= nil)
			card.Activated:Connect(function()
				if favorite then
					ctx.notify("Favorites can't be fed")
					return
				end
				if not picked[id] and totals() >= MAX_PICKED then
					ctx.notify("You can feed " .. MAX_PICKED .. " at a time")
					return
				end
				picked[id] = not picked[id] and item or nil
				markCard(card, picked[id] ~= nil)
				refreshNumbers()
			end)
		end
		refreshNumbers()
	end

	for name, b in pairs(tabs) do
		b.Activated:Connect(function()
			activeTab = name
			render()
		end)
	end

	UI.get("Total/Clear", content).Activated:Connect(function()
		picked = {}
		render()
	end)

	UI.get("ChangeUnit", unitPanel).Activated:Connect(function()
		ctx.manager.open("Inventory")
	end)

	feedBtn.Activated:Connect(function()
		local unit = ctx.findItem(targetId)
		if not unit then return end
		local count, xp = totals()
		if count == 0 then
			ctx.notify("Tap what you want to feed first")
			return
		end
		if unit:getLevel() >= unit.MaxLevel then
			ctx.notify(unit:getName() .. " is already at the highest level")
			return
		end
		local ids, equipped = {}, 0
		for id, item in pairs(picked) do
			table.insert(ids, id)
			if item.EquippedSlot then equipped += 1 end
		end
		local message = string.format("Feed %d to %s for %s XP? You can't get them back.", count, unit:getName(), ctx.commas(xp))
		if equipped > 0 then
			message ..= string.format(" %d of them %s in your team!", equipped, equipped == 1 and "is" or "are")
		end
		ctx.confirm(message, "FEED", function()
			ctx.fireRemote("FeedUnit", unit:getId(), ids)
			ctx.notify("Feeding " .. count .. "...")
		end)
	end)

	ctx.onInventory(function()
		if ctx.manager.currentMenu ~= "Upgrade" then return end
		if ctx.findItem(targetId) then render() else ctx.manager.close() end
	end)

	ctx.openUpgrade = function(unit)
		targetId = unit:getId()
		picked = {}
		activeTab = "All"
		render()
		ctx.manager.open("Upgrade")
	end
end

return UpgradeMenu
