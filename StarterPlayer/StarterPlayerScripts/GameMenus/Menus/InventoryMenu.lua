--[[
	InventoryMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > InventoryMenu work (the look lives there).

	LAYOUT (in the ScreenGui)
	  Content/Units, Items, Cosmetics   tabs (one per MenuConfig.Inventory tab)
	  Content/Search, Sort (+ SortOptions), Capacity, Expand (the + button)
	  Content/Grid                      copies of Templates/ItemCard
	  Content/SlotPicker                Slot1..3, Cancel (over ModalDim)
	  Side                              the picked thing: Card, Favorite, ItemName,
	                                    Element, Stat1..4, XPBar, Description,
	                                    FeedBtn, EquipBtn, InspectBtn, SellBtn, ActionBtn

	STORAGE
	  Server-enforced caps on units, items and cosmetics (see
	  ReplicatedStorage/InventoryConfig). The counter and EXPAND button follow the
	  open tab. Expanding costs Gems (UpgradeUnitCapacity(kind) remote). The server
	  pushes <Prefix>Count / <Prefix>Capacity / <Prefix>CapacityUpgrades
	  (Unit..., Item..., Cosmetic...) as player attributes.

	ctx.getItems("Units" / "Items" / "Cosmetics"), ctx.findItem(id), ctx.onInventory(fn)
	  The player's things, for other menus; fn runs after every server push.

	ctx.inventoryFocusUnit(unitId)
	  Opens the inventory on the Units tab, selects that unit, scrolls to it,
	  pulses it. Used by the HUD unit slots.

	Evolution is handled from the Inspect overlay. On every InventoryUpdate push,
	if the selected unit changed (e.g. evolved), the details and the
	Inspect overlay both refresh.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ItemRegistry    = require(ReplicatedStorage:WaitForChild("ItemRegistry"))
local InventoryConfig = require(ReplicatedStorage:WaitForChild("InventoryConfig"))

local InventoryMenu = {}

local RARITY_ORDER = {
	Common = 1, Uncommon = 2, Rare = 3, Epic = 4,
	Legendary = 5, Mythical = 6, Mythic = 6, Uber = 7, Unknown = 7,
}
local function rarityRank(r)
	return RARITY_ORDER[r] or 0
end

local function makeComparator(sortState)
	return function(a, b)
		local av, bv
		local key = sortState.by

		if key == "Name" then
			av = a:getName():lower()
			bv = b:getName():lower()
		elseif key == "Rarity" then
			av = rarityRank(a:getRarity())
			bv = rarityRank(b:getRarity())
		elseif key == "Level" then
			av = (type(a.getLevel) == "function" and a:getLevel()) or 0
			bv = (type(b.getLevel) == "function" and b:getLevel()) or 0
		elseif key == "Power" then
			av = (type(a.getPower) == "function" and a:getPower()) or 0
			bv = (type(b.getPower) == "function" and b:getPower()) or 0
		else
			av, bv = 0, 0
		end

		if sortState.order == "asc" then
			return av < bv
		else
			return av > bv
		end
	end
end

-- Sort button + its dropdown of Opt_<Key> buttons.
local function bindSortControl(UI, button, dropdown, onChange)
	local state = { by = "Rarity", order = "desc" }
	local keys = { "Name", "Rarity", "Level", "Power" }

	local function refresh()
		local arrow = state.order == "asc" and "▲" or "▼"
		UI.setText(button, "Sort: " .. state.by .. "  " .. arrow)
		for _, key in ipairs(keys) do
			local opt = dropdown:FindFirstChild("Opt_" .. key)
			if opt then
				local on = key == state.by
				UI.setText(opt, (on and ((state.order == "asc") and "▲  " or "▼  ") or "") .. key)
				UI.setSelected(opt, on)
			end
		end
	end

	for _, key in ipairs(keys) do
		local opt = dropdown:FindFirstChild("Opt_" .. key)
		if opt then
			opt.Activated:Connect(function()
				if state.by == key then
					state.order = (state.order == "asc") and "desc" or "asc"
				else
					state.by = key
					state.order = "desc"
				end
				refresh()
				dropdown.Visible = false
				if onChange then onChange() end
			end)
		end
	end

	button.Activated:Connect(function()
		dropdown.Visible = not dropdown.Visible
		if dropdown.Visible then refresh() end
	end)

	dropdown.Visible = false
	refresh()
	return { button = button, dropdown = dropdown, state = state, refresh = refresh }
end

function InventoryMenu.build(ctx)
	local UI      = ctx.ui
	local C       = UI.Colors
	local manager = ctx.manager
	local player  = ctx.player

	local content, menuFrame = manager.bind(UI, "Inventory")
	local search     = UI.get("Search", content)
	local grid       = UI.get("Grid", content)
	local emptyLabel = UI.get("Empty", content)
	UI.fitGrid(grid, { 5, 250 / 226 }, { 3, 0.72 })

	local tabsCfg = ctx.asTable(ctx.asTable(ctx.config.Inventory).Tabs)
	local activeIndex = 1
	local selectedItem = nil
	local cardsById = {} -- [itemId] = { card, index }  (rebuilt by renderGrid)
	local renderGrid

	------------------------------------------------------------------
	-- THE PLAYER'S THINGS  (also used by other menus)
	------------------------------------------------------------------
	local data = {} -- [tab index] = list of item objects
	for i = 1, #tabsCfg do data[i] = {} end

	local function tabIndex(name)
		for i, tab in ipairs(tabsCfg) do
			if tab.Name == name then return i end
		end
		return nil
	end

	local inventoryListeners = {}
	ctx.onInventory = function(fn) table.insert(inventoryListeners, fn) end
	ctx.getItems = function(kind) return data[tabIndex(kind)] or {} end
	ctx.findItem = function(id)
		for _, list in ipairs(data) do
			for _, item in ipairs(list) do
				if item:getId() == id then return item end
			end
		end
		return nil
	end

	-- how many of something the player has (kind "Unit" or "Item"), for evolution costs
	ctx.getClientInventoryCount = function(kind, name, excludeId)
		local total = 0
		for _, item in ipairs(ctx.getItems(kind .. "s")) do
			if item:getName() == name and item:getId() ~= excludeId then
				total += kind == "Item" and (item.Amount or 1) or 1
			end
		end
		return total
	end

	------------------------------------------------------------------
	-- DETAILS
	------------------------------------------------------------------
	local side        = UI.get("Side", menuFrame)
	local cardHolder  = UI.get("Card", side)
	local favoriteBtn = UI.get("Favorite", side)
	local element     = UI.get("Element", side)
	local xpBar       = UI.get("XPBar", side)
	local description = UI.get("Description", side)
	local feedBtn     = UI.get("FeedBtn", side)
	local equipBtn    = UI.get("EquipBtn", side)
	local inspectBtn  = UI.get("InspectBtn", side)
	local sellBtn     = UI.get("SellBtn", side)
	local actionBtn   = UI.get("ActionBtn", side)

	local refs = { name = UI.get("ItemName", side), stats = {} }
	for i = 1, 4 do
		local row = UI.get("Stat" .. i, side)
		refs.stats[i] = { row = row, key = UI.get("Key", row), value = UI.get("Value", row) }
	end

	local function updateDetails()
		local item = selectedItem
		side.Visible = item ~= nil
		if not item then return end

		-- the picture is a card without its texts
		UI.clearList(cardHolder)
		local card = item:renderCard(ctx, cardHolder, 1, false)
		card.Size = UDim2.fromScale(1, 1)
		for _, name in ipairs({ "ItemName", "RarityText", "Level", "Equipped" }) do card[name].Visible = false end
		for _, name in ipairs({ "Glow", "Icon", "Initial" }) do
			card[name].Position = UDim2.new()
			card[name].Size = UDim2.fromScale(1, 1)
		end

		item:renderDetails(ctx, refs)

		local isUnit = item:getClass() == "Unit"
		for _, piece in ipairs({ favoriteBtn, element, xpBar, feedBtn, equipBtn, inspectBtn, sellBtn }) do
			piece.Visible = isUnit
		end
		description.Visible = not isUnit
		actionBtn.Visible = item:getClass() == "Cosmetic"

		if isUnit then
			local favorite = item.Favorite == true
			UI.setText(favoriteBtn, favorite and "★" or "☆")
			UI.setLook(favoriteBtn, favorite and "On" or nil)
			UI.setText(element, item:getElement())
			UI.get("Fill", xpBar).Size = UDim2.fromScale(math.clamp(item:getXP() / item:getXPToNext(), 0, 1), 1)
			UI.setText(xpBar, string.format("XP: %s / %s", ctx.commas(item:getXP()), ctx.commas(item:getXPToNext())))
			local equipped = item.EquippedSlot ~= nil
			UI.setText(equipBtn, equipped and "UNEQUIP" or "EQUIP")
			UI.setLook(equipBtn, equipped and "Unequip" or nil)
		else
			description.Text = tostring(item.Description or "")
			UI.setText(actionBtn, item.Equipped and "TAKE OFF" or "WEAR")
		end
	end

	favoriteBtn.Activated:Connect(function()
		local unit = selectedItem
		unit.Favorite = not (unit.Favorite == true)
		ctx.fireRemote("ToggleFavorite", unit:getId())
		renderGrid()
		ctx.notify(unit:getName() .. (unit.Favorite and " is now a favorite" or " is no longer a favorite"))
	end)

	feedBtn.Activated:Connect(function() ctx.openUpgrade(selectedItem) end)
	inspectBtn.Activated:Connect(function() ctx.inspectUnit(selectedItem) end)

	sellBtn.Activated:Connect(function()
		local unit = selectedItem
		if unit.Favorite == true then
			ctx.notify("Favorites can't be sold")
			return
		end
		ctx.confirm(string.format("Sell %s (level %d) for %s Coins? You can't get it back.",
			unit:getName(), unit:getLevel(), ctx.commas(unit:getSellPrice())), "SELL", function()
			ctx.fireRemote("SellUnit", unit:getId())
		end, true)
	end)

	actionBtn.Activated:Connect(function()
		ctx.fireRemote("InventoryAction", tabsCfg[activeIndex].Name, selectedItem:getId(),
			selectedItem.Equipped and "unequip" or "equip")
	end)

	------------------------------------------------------------------
	-- EQUIP
	------------------------------------------------------------------
	local modalDim   = UI.get("ModalDim", content)
	local slotPicker = UI.get("SlotPicker", content)

	local function closeSlotPicker()
		slotPicker.Visible = false
		modalDim.Visible = false
	end
	UI.get("Cancel", slotPicker).Activated:Connect(closeSlotPicker)
	menuFrame:GetPropertyChangedSignal("Visible"):Connect(closeSlotPicker)

	equipBtn.Activated:Connect(function()
		local unit = selectedItem
		if unit.EquippedSlot then
			ctx.fireRemote("UnequipUnit", unit.EquippedSlot)
			unit.EquippedSlot = nil
			renderGrid()
			return
		end
		for i = 1, ctx.unitSlots.getNumSlots() do
			local occupant = ctx.unitSlots.get(i)
			UI.setText(UI.get("Slot" .. i, slotPicker),
				string.format("SLOT %d: %s", i, occupant and occupant:getName() or "empty"))
		end
		slotPicker.Visible = true
		modalDim.Visible = true
	end)

	for i = 1, ctx.unitSlots.getNumSlots() do
		UI.get("Slot" .. i, slotPicker).Activated:Connect(function()
			closeSlotPicker()
			if not selectedItem then return end
			selectedItem.EquippedSlot = i
			ctx.fireRemote("EquipUnitToSlot", i, selectedItem:getId())
			renderGrid()
		end)
	end

	------------------------------------------------------------------
	-- GRID
	------------------------------------------------------------------
	local sort = bindSortControl(UI, UI.get("Sort", content), UI.get("SortOptions", content), function() renderGrid() end)
	local compare = makeComparator(sort.state)

	renderGrid = function()
		local query = search.Text:lower()
		local items = {}
		for _, item in ipairs(data[activeIndex]) do
			if item:getName():lower():find(query, 1, true) then table.insert(items, item) end
		end
		table.sort(items, function(a, b)
			local favA, favB = a.Favorite == true, b.Favorite == true
			if favA ~= favB then return favA end
			return compare(a, b)
		end)

		if not table.find(items, selectedItem) then selectedItem = items[1] end

		UI.clearList(grid)
		cardsById = {}
		for i, item in ipairs(items) do
			local card = item:renderCard(ctx, grid, i, item == selectedItem)
			cardsById[item:getId()] = { card = card, index = i }
			card.Activated:Connect(function()
				local old = selectedItem and cardsById[selectedItem:getId()]
				if old then old.card.SelectedRing.Visible = false end
				selectedItem = item
				card.SelectedRing.Visible = true
				updateDetails()
			end)
		end
		emptyLabel.Visible = #items == 0
		emptyLabel.Text = query ~= "" and "Nothing found" or "Nothing here yet"
		updateDetails()
	end
	search:GetPropertyChangedSignal("Text"):Connect(function() renderGrid() end)

	------------------------------------------------------------------
	-- STORAGE  (counter and + for the open tab)
	------------------------------------------------------------------
	local currency  = InventoryConfig.Currency
	local capacity  = UI.get("Capacity", content)
	local expandBtn = UI.get("Expand", content)

	local function storageNumbers(kind)
		local prefix = InventoryConfig.Storage[kind].Prefix
		local upgrades = player:GetAttribute(prefix .. "CapacityUpgrades") or 0
		local count = player:GetAttribute(prefix .. "Count") or #ctx.getItems(kind)
		local cap = player:GetAttribute(prefix .. "Capacity") or InventoryConfig.getCapacity(upgrades, kind)
		return count, cap, upgrades
	end

	local function refreshCapacity()
		local kind = tabsCfg[activeIndex].Name
		local count, cap, upgrades = storageNumbers(kind)
		UI.setText(capacity, string.format("%s %d / %d", kind, count, cap))
		UI.setTextColor(capacity, count >= cap and C.Red or C.Text)
		UI.setLook(expandBtn, InventoryConfig.getUpgradeCost(upgrades, kind) == nil and "Maxed" or nil)
	end

	expandBtn.Activated:Connect(function()
		local kind = tabsCfg[activeIndex].Name
		local _, cap, upgrades = storageNumbers(kind)
		local cost = InventoryConfig.getUpgradeCost(upgrades, kind)
		if not cost then
			ctx.notify("You already have the most room there is (" .. cap .. ")")
			return
		end
		local add = InventoryConfig.Storage[kind].Upgrade
		ctx.confirm(string.format("Get room for %d more %s (%d → %d) for %s %s?",
			add, kind:lower(), cap, cap + add, ctx.commas(cost), currency), "BUY", function()
			if (player:GetAttribute(currency) or 0) < cost then
				ctx.notify("Not enough " .. currency .. " (need " .. ctx.commas(cost) .. ")")
				return
			end
			ctx.fireRemote("UpgradeUnitCapacity", kind)
		end)
	end)

	local lastCap = {}
	for kind, s in pairs(InventoryConfig.Storage) do
		local function onCapacityAttr()
			local _, cap = storageNumbers(kind)
			if lastCap[kind] and cap > lastCap[kind] then
				ctx.notify("You now have room for " .. cap .. " " .. kind:lower())
			end
			lastCap[kind] = cap
			refreshCapacity()
		end
		player:GetAttributeChangedSignal(s.Prefix .. "Capacity"):Connect(onCapacityAttr)
		player:GetAttributeChangedSignal(s.Prefix .. "CapacityUpgrades"):Connect(refreshCapacity)
		player:GetAttributeChangedSignal(s.Prefix .. "Count"):Connect(refreshCapacity)
		onCapacityAttr()
	end

	------------------------------------------------------------------
	-- TABS
	------------------------------------------------------------------
	local function setTab(index)
		activeIndex = index
		selectedItem = nil
		for i, tab in ipairs(tabsCfg) do UI.setSelected(UI.get(tab.Name, content), i == index) end
		renderGrid()
		refreshCapacity()
	end
	for i, tab in ipairs(tabsCfg) do
		UI.get(tab.Name, content).Activated:Connect(function() setTab(i) end)
	end

	------------------------------------------------------------------
	-- FOCUS A UNIT  (HUD unit slots call this)
	------------------------------------------------------------------
	local function scrollToSelected()
		local entry = selectedItem and cardsById[selectedItem:getId()]
		if not entry then return end

		local layout = grid:FindFirstChildOfClass("UIGridLayout")
		local row = math.floor((entry.index - 1) / math.max(layout.AbsoluteCellCount.X, 1))
		local cellH = layout.CellSize.Y.Offset
		local y = 10 + row * (cellH + layout.CellPadding.Y.Offset)
		TweenService:Create(grid, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ CanvasPosition = Vector2.new(0, math.max(0, y - (grid.AbsoluteWindowSize.Y - cellH) / 2)) }):Play()

		-- the card's ring pulses a few times
		local stroke = entry.card.SelectedRing:FindFirstChildOfClass("UIStroke")
		TweenService:Create(stroke, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true),
			{ Thickness = 8 }):Play()
	end

	ctx.inventoryFocusUnit = function(unitId)
		manager.open("Inventory")
		search.Text = ""
		setTab(tabIndex("Units"))
		local unit = unitId and ctx.findItem(unitId)
		if not unit then return end
		selectedItem = unit
		renderGrid()
		-- wait for the menu to finish opening and the grid to lay out
		task.delay(0.4, function()
			if menuFrame.Visible then scrollToSelected() end
		end)
	end

	------------------------------------------------------------------
	-- SERVER PUSH
	------------------------------------------------------------------
	ctx.hookRemote("InventoryUpdate", function(tabName, items)
		local index = tabIndex(tabName)
		if not index then return end

		local built = {}
		for _, raw in ipairs(ctx.asTable(items)) do
			local wrapped = ItemRegistry.wrap(raw)
			if wrapped then table.insert(built, wrapped) end
		end
		data[index] = built

		if index == activeIndex then
			-- keep the same thing picked: the push holds a fresh copy of it (e.g. evolved)
			selectedItem = selectedItem and ctx.findItem(selectedItem:getId())
			renderGrid()
		end
		if selectedItem and ctx.refreshInspectIfOpen then ctx.refreshInspectIfOpen(selectedItem) end
		for _, fn in ipairs(inventoryListeners) do fn() end
	end)

	setTab(1)
end

return InventoryMenu
