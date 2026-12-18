--[[
	InventoryMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > InventoryMenu work (the look lives there).

	LAYOUT (in the ScreenGui)
	  Header/Search                 filters by name
	  Content/TabRow                Tabs (copies of Templates/Tab, one per
	                                MenuConfig.Inventory tab), Capacity counter,
	                                Expand, Sort (+ SortOptions dropdown)
	  Content/Grid                  copies of Templates/ItemCard
	  DrawerClip/Drawer             details: art, name, rarity, XP, stats, actions
	                                (FEED | EQUIP | INSPECT | SELL, or USE for items);
	                                slides out of the menu's right edge
	  Content/FeedPicker, SlotPicker, SellDialog, ExpandDialog   pop-ups over ModalDim

	STORAGE
	  Server-enforced caps on units, items and cosmetics (see
	  ReplicatedStorage/InventoryConfig). The counter and EXPAND button follow the
	  open tab. Expanding costs Gems (UpgradeUnitCapacity(kind) remote). The server
	  pushes <Prefix>Count / <Prefix>Capacity / <Prefix>CapacityUpgrades
	  (Unit..., Item..., Cosmetic...) as player attributes.

	ctx.inventoryFocusUnit(unitId)
	  Opens the inventory on the Units tab, selects that unit, scrolls to it,
	  pulses it and opens the details. Used by the HUD unit slots.

	Evolution is handled from the Inspect overlay. On every InventoryUpdate push,
	if the selected unit changed (e.g. evolved), the details drawer and the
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

local function validImage(id)
	if type(id) ~= "string" then return nil end
	local n = id:match("^rbxassetid://(%d+)$")
	if n and tonumber(n) > 0 then return id end
	return nil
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
		UI.setText(button, "SORT: " .. string.upper(state.by) .. "  " .. arrow)
		for _, key in ipairs(keys) do
			local opt = dropdown:FindFirstChild("Opt_" .. key)
			if opt then
				local on = key == state.by
				UI.setText(opt, (on and ((state.order == "asc") and "▲  " or "▼  ") or "     ") .. key)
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
	local menuScale = menuFrame:FindFirstChild("OpenScale")

	local search    = UI.get("Header/Search", menuFrame)
	local tabRow    = UI.get("TabRow", content)
	local grid      = UI.get("Grid", content)
	local gridLayout = grid:FindFirstChildOfClass("UIGridLayout")
	local emptyLabel = UI.get("Empty", content)

	local renderGrid
	local renderFeedList

	local mainSort = bindSortControl(UI, UI.get("Sort", tabRow), UI.get("SortOptions", tabRow), function()
		if renderGrid then renderGrid() end
	end)

	------------------------------------------------------------------
	-- TABS
	------------------------------------------------------------------
	local tabsCfg = ctx.asTable(ctx.asTable(ctx.config.Inventory).Tabs)
	local tabButtons = {}
	local activeIndex = 1

	local data = {}
	for i = 1, #tabsCfg do data[i] = {} end

	local tabsHolder = UI.get("Tabs", tabRow)
	UI.clearList(tabsHolder)
	for i, tab in ipairs(tabsCfg) do
		local b = UI.clone("Tab", tabsHolder, { Name = tostring(tab.Name or ("Tab" .. i)), LayoutOrder = i })
		b.Size = UDim2.new(1 / math.max(#tabsCfg, 1), -10, 1, 0)
		UI.setText(b, string.upper(tostring(tab.Name or "TAB")))
		tabButtons[i] = b
	end

	local capacityLabel = UI.get("Capacity/Label", tabRow)
	local expandBtn = UI.get("Expand", tabRow)

	-- Cells grow to fill the row: as many ~150px cards as fit, stretched evenly.
	local MIN_CELL = 140
	local CELL_GAP = gridLayout.CellPadding.X.Offset
	local CELL_RATIO = gridLayout.CellSize.Y.Offset / math.max(gridLayout.CellSize.X.Offset, 1)
	local function updateGridCells()
		local scale = (menuScale and menuScale.Scale > 0) and menuScale.Scale or 1
		local width = grid.AbsoluteSize.X / scale - 26 - 6 -- padding + scrollbar
		if width <= 0 then return end
		local cols = math.max(1, math.floor((width + CELL_GAP) / (MIN_CELL + CELL_GAP)))
		local cellW = math.floor((width - CELL_GAP * (cols - 1)) / cols)
		local cellH = math.floor(cellW * CELL_RATIO)
		local current = gridLayout.CellSize
		if current.X.Offset ~= cellW or current.Y.Offset ~= cellH then
			gridLayout.CellSize = UDim2.fromOffset(cellW, cellH)
		end
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateGridCells)
	task.defer(updateGridCells)

	------------------------------------------------------------------
	-- DETAILS DRAWER  (slides out of the menu's right edge)
	------------------------------------------------------------------
	local drawerClip = UI.get("DrawerClip", menuFrame)
	local drawer = UI.get("Drawer", drawerClip)
	local DRAWER_FRAC = drawerClip.Size.X.Scale
	local OPEN_POS = drawer.Position
	local CLOSED_POS = UDim2.new(-1, -16, OPEN_POS.Y.Scale, OPEN_POS.Y.Offset)
	drawer.Position = CLOSED_POS

	local drawerClose = UI.get("Close", drawer)
	local art = UI.get("Art", drawer)
	local characterImage = UI.get("Preview", art)
	local imagePlaceholder = UI.get("Placeholder", art)
	local artGlow = art:FindFirstChild("Glow")
	local artLine = art:FindFirstChild("RarityLine")
	local favoriteBtn = UI.get("Favorite", art)

	local refs = {
		dClass = UI.get("Class", drawer),
		dName = UI.get("ItemName", drawer),
		dRarity = UI.get("Rarity/Label", drawer),
		dRarityChip = UI.get("Rarity", drawer),
		dDesc = UI.get("Description", drawer),
		stats = {},
	}
	for i = 1, 6 do
		local row = drawer:FindFirstChild("Stats") and drawer.Stats:FindFirstChild("Stat" .. i)
		if row then
			refs.stats[i] = { row = row, key = UI.get("Key", row), value = UI.get("Value", row) }
		end
	end

	local xpBarFrame = UI.get("XPBar", drawer)
	local xpFill = UI.get("Fill", xpBarFrame)
	local xpLabel = UI.get("Label", xpBarFrame)
	local function setXp(current, max)
		current = math.max(0, math.floor(current or 0))
		max = math.max(1, math.floor(max or 1))
		local pct = math.clamp(current / max, 0, 1)
		TweenService:Create(xpFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(pct, 1) }):Play()
		xpLabel.Text = current .. " / " .. max .. " XP"
	end

	local actions = UI.get("Actions", drawer)
	local feedBtn    = UI.get("FeedBtn", actions)
	local equipBtn   = UI.get("EquipBtn", actions)
	local inspectBtn = UI.get("InspectBtn", actions)
	local sellBtn    = UI.get("SellBtn", actions)
	local actionBtn  = UI.get("ActionBtn", actions)
	refs.actionBtn = actionBtn

	-- open / close -------------------------------------------------
	local drawerOpen = false
	local menuCenter = menuFrame.Position -- where the ScreenGui puts the window

	local function drawerShiftPx()
		local scale = (menuScale and menuScale.Scale > 0) and menuScale.Scale or 1
		return (menuFrame.AbsoluteSize.X / scale) * DRAWER_FRAC * 0.5
	end

	local function setDrawerOpen(open, instant)
		if open == drawerOpen and not instant then return end
		drawerOpen = open

		local panelPos = open and OPEN_POS or CLOSED_POS
		local menuPos = open and (menuCenter + UDim2.fromOffset(-drawerShiftPx(), 0)) or menuCenter

		if instant then
			drawer.Position = panelPos
			menuFrame.Position = menuPos
			return
		end

		TweenService:Create(drawer,
			TweenInfo.new(open and 0.42 or 0.28, open and Enum.EasingStyle.Back or Enum.EasingStyle.Quad,
				open and Enum.EasingDirection.Out or Enum.EasingDirection.In),
			{ Position = panelPos }):Play()
		TweenService:Create(menuFrame,
			TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = menuPos }):Play()
	end

	-- always start closed, and snap shut whenever the menu opens or closes
	menuFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		setDrawerOpen(false, true)
	end)

	drawerClose.Activated:Connect(function() setDrawerOpen(false) end)

	------------------------------------------------------------------
	-- MODAL POP-UPS  (feed picker, slot picker, sell dialog, expand)
	------------------------------------------------------------------
	local modalDim     = UI.get("ModalDim", content)
	local feedPicker   = UI.get("FeedPicker", content)
	local slotPicker   = UI.get("SlotPicker", content)
	local sellDialog   = UI.get("SellDialog", content)
	local expandDialog = UI.get("ExpandDialog", content)

	local function refreshModalDim()
		modalDim.Visible = feedPicker.Visible or slotPicker.Visible
			or sellDialog.Visible or expandDialog.Visible
	end

	-- FEED PICKER
	local feedSort = bindSortControl(UI, UI.get("FeedSort", feedPicker), UI.get("FeedSortOptions", feedPicker), function()
		if renderFeedList and feedPicker.Visible then renderFeedList() end
	end)
	local selectAllBtn = UI.get("SelectAll", feedPicker)
	local cancelFeed   = UI.get("Cancel", feedPicker)
	local feedTarget   = UI.get("Target", feedPicker)
	local feedSummary  = UI.get("Summary", feedPicker)
	local feedList     = UI.get("List", feedPicker)
	local confirmFeed  = UI.get("Confirm", feedPicker)

	-- SLOT PICKER
	local slotTarget = UI.get("Target", slotPicker)
	local cancelSlot = UI.get("Cancel", slotPicker)
	local slotList   = UI.get("List", slotPicker)

	-- SELL CONFIRMATION
	local sellNameLabel  = UI.get("ItemName", sellDialog)
	local sellPriceLabel = UI.get("Price", sellDialog)
	local sellCancel     = UI.get("Cancel", sellDialog)
	local sellConfirm    = UI.get("Confirm", sellDialog)

	local pendingSellUnit = nil

	local function closeSellDialog()
		pendingSellUnit = nil
		sellDialog.Visible = false
		refreshModalDim()
	end

	sellCancel.Activated:Connect(closeSellDialog)

	sellConfirm.Activated:Connect(function()
		if not pendingSellUnit then return end
		local unit = pendingSellUnit
		closeSellDialog()

		ctx.fireRemote("SellUnit", unit:getId())
		ctx.notify("Selling " .. unit:getName() .. " for " ..
			ctx.commas(unit:getSellPrice()) .. " Coins...")
	end)

	------------------------------------------------------------------
	-- CLASS DISPATCH
	------------------------------------------------------------------
	local CLASS_TO_TAB = {
		Unit     = "Units",
		Item     = "Items",
		Cosmetic = "Cosmetics",
	}
	local CLASS_TAG_COLOR = {
		Unit     = C.Pink,
		Item     = C.Green,
		Cosmetic = C.Cyan,
	}
	ctx.classTagColor = function(cls)
		return CLASS_TAG_COLOR[cls] or C.SubText
	end

	ctx.getClientInventoryCount = function(kind, name, excludeId)
		local total = 0
		for _, list in pairs(data) do
			for _, obj in ipairs(list) do
				if type(obj.getClass) == "function" and obj:getClass() == kind then
					if obj:getName() == name and obj:getId() ~= excludeId then
						if kind == "Item" then
							total += (obj.Amount or 1)
						else
							total += 1
						end
					end
				end
			end
		end
		return total
	end

	local selectedItem = nil
	local cardsById = {}   -- [itemId] = { card, index }  (rebuilt by renderGrid)
	local updateDetails
	local updateFavoriteButton
	local refreshCapacity

	local function itemBelongsToTab(item, tabName)
		local cls = item:getClass()
		local target = CLASS_TO_TAB[cls]
		return (not target) or (target == tabName)
	end

	------------------------------------------------------------------
	-- FAVORITE STAR
	------------------------------------------------------------------
	updateFavoriteButton = function()
		local item = selectedItem
		if not item or item:getClass() ~= "Unit" then
			favoriteBtn.Visible = false
			return
		end

		favoriteBtn.Visible = true
		local isFav = (item.Favorite == true)
		UI.setText(favoriteBtn, isFav and "★" or "☆")
		UI.setLook(favoriteBtn, isFav and "On" or nil)
		UI.setTextColor(favoriteBtn, isFav and Color3.fromRGB(58, 26, 0) or C.SubText)
	end

	favoriteBtn.Activated:Connect(function()
		if not selectedItem or selectedItem:getClass() ~= "Unit" then
			return
		end

		selectedItem.Favorite = not (selectedItem.Favorite == true)
		updateFavoriteButton()

		ctx.fireRemote("ToggleFavorite", selectedItem:getId())
		renderGrid()

		if selectedItem.Favorite then
			ctx.notify("★ " .. selectedItem:getName() .. " favorited")
		else
			ctx.notify("☆ " .. selectedItem:getName() .. " unfavorited")
		end
	end)

	------------------------------------------------------------------
	-- COMPARATORS
	------------------------------------------------------------------
	local mainComparator = makeComparator(mainSort.state)
	local feedComparator = makeComparator(feedSort.state)

	local function gridComparator(a, b)
		local aFav = (a.Favorite == true)
		local bFav = (b.Favorite == true)
		if aFav ~= bFav then
			return aFav
		end
		return mainComparator(a, b)
	end

	local function getSorted()
		local items = data[activeIndex] or {}
		local activeTab = tabsCfg[activeIndex]
		local activeTabName = activeTab and activeTab.Name or ""
		local q = search.Text:lower()

		local out = {}
		for _, item in ipairs(items) do
			local iname = item:getName()
			local matchesSearch = (q == "") or iname:lower():find(q, 1, true)
			local matchesTab = itemBelongsToTab(item, activeTabName)
			if matchesSearch and matchesTab then
				table.insert(out, item)
			end
		end

		table.sort(out, gridComparator)
		return out
	end

	------------------------------------------------------------------
	-- DETAILS / ACTIONS
	------------------------------------------------------------------
	local function clearDetails()
		refs.dClass.Text = ""
		refs.dName.Text = "No item selected"
		refs.dRarity.Text = ""
		refs.dRarityChip.Visible = false
		UI.clearAnimated(refs.dRarity)
		refs.dDesc.Text = ""
		for _, s in ipairs(refs.stats) do
			s.row.Visible = false
		end
		setXp(0, 1)
		favoriteBtn.Visible = false

		feedBtn.Visible = false
		equipBtn.Visible = false
		inspectBtn.Visible = false
		sellBtn.Visible = false
		actionBtn.Visible = false

		setDrawerOpen(false)
	end

	updateDetails = function()
		if not selectedItem then
			clearDetails()
			return
		end

		refs.dRarityChip.Visible = true
		selectedItem:renderDetails(ctx, refs)

		local curXp = 0
		local nextXp = 1
		if type(selectedItem.getXP) == "function" then
			local ok, res = pcall(selectedItem.getXP, selectedItem)
			if ok and type(res) == "number" then curXp = res end
		end
		if type(selectedItem.getXPToNext) == "function" then
			local ok, res = pcall(selectedItem.getXPToNext, selectedItem)
			if ok and type(res) == "number" and res > 0 then nextXp = res end
		end
		setXp(curXp, nextXp)

		local cls = selectedItem:getClass()
		local isUnit = (cls == "Unit")

		feedBtn.Visible    = isUnit
		equipBtn.Visible   = isUnit
		inspectBtn.Visible = isUnit
		sellBtn.Visible    = isUnit

		if isUnit then
			actionBtn.Visible = false
			if type(selectedItem.EquippedSlot) == "number" then
				UI.setText(equipBtn, "UNEQUIP")
				UI.setLook(equipBtn, "Unequip")
			else
				UI.setText(equipBtn, "EQUIP")
				UI.setLook(equipBtn, nil)
			end
		else
			if selectedItem.Action then
				UI.setText(actionBtn, string.upper(tostring(selectedItem.Action)))
				actionBtn.Visible = true
			else
				actionBtn.Visible = false
			end
		end

		-- art box takes the rarity colour
		local rc = ctx.rarityColor(selectedItem:getRarity()) or C.Cyan
		if artGlow then artGlow.BackgroundColor3 = rc end
		if artLine then artLine.BackgroundColor3 = rc end

		updateFavoriteButton()
	end

	------------------------------------------------------------------
	-- FEED PICKER LOGIC
	------------------------------------------------------------------
	local feedTargetItem = nil
	local feedSelections = {}
	local feedOrderedCandidates = {}

	local function closeFeedPicker()
		feedTargetItem = nil
		feedSelections = {}
		feedOrderedCandidates = {}
		feedPicker.Visible = false
		feedSort.dropdown.Visible = false
		refreshModalDim()
	end
	cancelFeed.Activated:Connect(closeFeedPicker)

	local function updateFeedSummary()
		local count = 0
		local totalXp = 0
		for _, item in pairs(feedSelections) do
			count += 1
			if type(item.getXpValue) == "function" then
				totalXp += item:getXpValue() or 0
			end
		end
		feedSummary.Text = count .. " selected   •   " .. totalXp .. " XP"

		local selectableCount = 0
		for _, c in ipairs(feedOrderedCandidates) do
			if c.Favorite ~= true then
				selectableCount += 1
			end
		end

		if selectableCount > 0 and count >= selectableCount then
			UI.setText(selectAllBtn, "DESELECT ALL")
		else
			UI.setText(selectAllBtn, "SELECT ALL")
		end
	end

	selectAllBtn.Activated:Connect(function()
		local selectable = {}
		for _, c in ipairs(feedOrderedCandidates) do
			if c.Favorite ~= true then
				table.insert(selectable, c)
			end
		end

		local n = 0
		for _ in pairs(feedSelections) do n += 1 end
		local allSelected = (#selectable > 0) and n >= #selectable

		feedSelections = {}
		if not allSelected then
			for _, c in ipairs(selectable) do
				feedSelections[c:getId()] = c
			end
		end

		renderFeedList()
	end)

	renderFeedList = function()
		local previouslySelected = {}
		for id in pairs(feedSelections) do
			previouslySelected[id] = true
		end

		UI.clearList(feedList)
		feedSelections = {}
		feedOrderedCandidates = {}

		if not feedTargetItem then return end

		local candidates = {}
		for _, list in pairs(data) do
			for _, candidate in ipairs(list) do
				if candidate ~= feedTargetItem then
					local xp = 0
					if type(candidate.getXpValue) == "function" then
						xp = candidate:getXpValue() or 0
					end
					if xp > 0 then
						table.insert(candidates, candidate)
					end
				end
			end
		end

		table.sort(candidates, feedComparator)
		feedOrderedCandidates = candidates

		if #candidates == 0 then
			local e = UI.clone("EmptyText", feedList)
			e.Text = "Nothing to feed"
			updateFeedSummary()
			return
		end

		for i, candidate in ipairs(candidates) do
			local xp = candidate:getXpValue() or 0
			local id = candidate:getId()
			local cls = candidate:getClass()
			local rarity = candidate:getRarity()
			local isFav = (candidate.Favorite == true)
			local wasSelected = previouslySelected[id] == true and not isFav

			local row = UI.clone("FeedRow", feedList, { LayoutOrder = i })
			UI.setRarityStroke(UI.get("RarityStroke", row), rarity, ctx)
			UI.setSelected(row, wasSelected)
			local check = UI.get("Checkbox/Check", row)
			check.Text = wasSelected and "✓" or ""
			if wasSelected then
				feedSelections[id] = candidate
			end

			local nameLabel = UI.get("ItemName", row)
			nameLabel.Text = "[" .. cls .. "]  " .. candidate:getName()
			if isFav then nameLabel.TextColor3 = C.SubText end

			local rarityText = UI.get("RarityText", row)
			rarityText.Text = string.upper(tostring(rarity or "?"))
			rarityText.TextColor3 = isFav and C.SubText or (ctx.rarityColor(rarity) or C.SubText)

			local fav = row:FindFirstChild("Favorite")
			if fav then fav.Visible = isFav end
			local xpLbl = UI.get("XP", row)
			xpLbl.Text = "+" .. xp .. " XP"
			if isFav then
				xpLbl.TextColor3 = C.SubText
				xpLbl.Position = UDim2.new(xpLbl.Position.X.Scale, xpLbl.Position.X.Offset, 0.7, 0)
			end

			if not isFav then
				row.Activated:Connect(function()
					if feedSelections[id] then
						feedSelections[id] = nil
						check.Text = ""
						UI.setSelected(row, false)
					else
						feedSelections[id] = candidate
						check.Text = "✓"
						UI.setSelected(row, true)
					end
					updateFeedSummary()
				end)
			end
		end

		updateFeedSummary()
	end

	local function openFeedPicker(unit)
		feedTargetItem = unit
		slotPicker.Visible = false
		sellDialog.Visible = false
		feedPicker.Visible = true
		refreshModalDim()
		feedTarget.Text = "Target:  " .. unit:getName() ..
			"   (Lv " .. unit:getLevel() .. ")"
		renderFeedList()
	end

	confirmFeed.Activated:Connect(function()
		if not feedTargetItem then return end

		local ids = {}
		for id in pairs(feedSelections) do
			table.insert(ids, id)
		end
		if #ids == 0 then
			ctx.notify("Select at least one item to feed")
			return
		end

		-- Server accepts up to 500 now.
		ctx.fireRemote("FeedUnit", feedTargetItem:getId(), ids)
		ctx.notify("Feeding " .. #ids .. " item(s)...")
	end)

	------------------------------------------------------------------
	-- SLOT PICKER LOGIC
	------------------------------------------------------------------
	local slotTargetItem = nil

	local function closeSlotPicker()
		slotTargetItem = nil
		slotPicker.Visible = false
		refreshModalDim()
	end
	cancelSlot.Activated:Connect(closeSlotPicker)

	local function renderSlotList()
		UI.clearList(slotList)
		if not slotTargetItem then return end

		local numSlots = ctx.unitSlots.getNumSlots()
		for i = 1, numSlots do
			local occupant = ctx.unitSlots.get(i)
			local label = "SLOT " .. i
			if occupant then
				label = label .. "  (" .. occupant:getName() .. ")"
			else
				label = label .. "  (empty)"
			end

			local b = UI.clone("ListButton", slotList, { LayoutOrder = i })
			UI.setText(b, label)
			UI.setSelected(b, occupant == slotTargetItem)

			b.Activated:Connect(function()
				local wasEquippedHere = (slotTargetItem.EquippedSlot == i)
				if wasEquippedHere then
					slotTargetItem.EquippedSlot = nil
					ctx.fireRemote("UnequipUnit", i)
					ctx.notify(slotTargetItem:getName() .. " unequipped")
				else
					slotTargetItem.EquippedSlot = i
					ctx.fireRemote("EquipUnitToSlot", i, slotTargetItem:getId())
					ctx.notify(slotTargetItem:getName() .. " → Slot " .. i)
				end
				closeSlotPicker()
				updateDetails()
				renderGrid()
			end)
		end
	end

	local function openSlotPicker(unit)
		slotTargetItem = unit
		feedPicker.Visible = false
		sellDialog.Visible = false
		slotPicker.Visible = true
		refreshModalDim()
		slotTarget.Text = "Target:  " .. unit:getName()
		renderSlotList()
	end

	------------------------------------------------------------------
	-- BUTTON HANDLERS
	------------------------------------------------------------------
	feedBtn.Activated:Connect(function()
		if not selectedItem then return end
		if selectedItem:getClass() ~= "Unit" then
			ctx.notify("Only units can be fed")
			return
		end
		openFeedPicker(selectedItem)
	end)

	equipBtn.Activated:Connect(function()
		if not selectedItem then return end
		if selectedItem:getClass() ~= "Unit" then return end
		if type(selectedItem.EquippedSlot) == "number" then
			local oldSlot = selectedItem.EquippedSlot
			selectedItem.EquippedSlot = nil
			ctx.fireRemote("UnequipUnit", oldSlot)
			ctx.notify(selectedItem:getName() .. " unequipped")
			updateDetails()
			renderGrid()
		else
			openSlotPicker(selectedItem)
		end
	end)

	inspectBtn.Activated:Connect(function()
		if not selectedItem then return end
		if selectedItem:getClass() ~= "Unit" then return end
		ctx.inspectUnit(selectedItem)
	end)

	sellBtn.Activated:Connect(function()
		if not selectedItem then return end
		if selectedItem:getClass() ~= "Unit" then return end

		if selectedItem.Favorite == true then
			ctx.notify("★ Favorited units cannot be sold.")
			return
		end

		pendingSellUnit = selectedItem
		sellNameLabel.Text = selectedItem:getName()
		sellPriceLabel.Text = "Sell for " ..
			ctx.commas(selectedItem:getSellPrice()) .. " Coins"
		feedPicker.Visible = false
		slotPicker.Visible = false
		sellDialog.Visible = true
		refreshModalDim()
	end)

	actionBtn.Activated:Connect(function()
		if not selectedItem then return end
		local tab = tabsCfg[activeIndex]
		ctx.fireRemote("InventoryAction",
			tab and tab.Name or "",
			selectedItem:getId(),
			string.lower(tostring(selectedItem.Action or "use")))
	end)

	------------------------------------------------------------------
	-- GRID RENDER
	------------------------------------------------------------------
	renderGrid = function()
		UI.clearList(grid)
		cardsById = {}

		local items = getSorted()
		local shown = 0
		local selectedVisible = false

		for i, item in ipairs(items) do
			shown += 1
			if item == selectedItem then selectedVisible = true end

			local card = item:renderCard(ctx, grid, i, item == selectedItem)
			cardsById[item:getId()] = { card = card, index = i }
			card.Activated:Connect(function()
				selectedItem = item
				renderGrid()
				setDrawerOpen(true) -- slide the details out
			end)
		end

		if not selectedVisible then selectedItem = nil end

		if shown == 0 then
			emptyLabel.Text = "No items"
			emptyLabel.Visible = true
		else
			emptyLabel.Visible = false
		end

		updateDetails()

		local image = nil
		if selectedItem then
			image = validImage(selectedItem.Preview) or validImage(selectedItem.Icon)
		end
		if image then
			characterImage.Image = image
			characterImage.Visible = true
			imagePlaceholder.Visible = false
		else
			characterImage.Visible = false
			imagePlaceholder.Visible = true
			imagePlaceholder.Text = selectedItem and string.sub(selectedItem:getName(), 1, 1) or "?"
		end
	end

	local function setTab(index)
		activeIndex = index
		selectedItem = nil
		for i, b in pairs(tabButtons) do
			UI.setSelected(b, i == index)
		end
		renderGrid()
		refreshCapacity()
	end

	for i, b in ipairs(tabButtons) do
		b.Activated:Connect(function() setTab(i) end)
	end

	search:GetPropertyChangedSignal("Text"):Connect(renderGrid)

	------------------------------------------------------------------
	-- STORAGE  (counter + expand pop-up for the open tab)
	------------------------------------------------------------------
	local currency = InventoryConfig.Currency

	local function tabIndex(name)
		for i, tab in ipairs(tabsCfg) do
			if tab.Name == name then return i end
		end
		return 1
	end

	-- the open tab's storage ("Units" / "Items" / "Cosmetics"); any other tab shows units
	local function activeKind()
		local name = tabsCfg[activeIndex] and tabsCfg[activeIndex].Name
		return InventoryConfig.Storage[name] and name or "Units"
	end

	local function storageNumbers(kind)
		local prefix = InventoryConfig.Storage[kind].Prefix
		local upgrades = player:GetAttribute(prefix .. "CapacityUpgrades") or 0
		local count = player:GetAttribute(prefix .. "Count")
		if type(count) ~= "number" then count = #(data[tabIndex(kind)] or {}) end
		local cap = player:GetAttribute(prefix .. "Capacity")
		if type(cap) ~= "number" then cap = InventoryConfig.getCapacity(upgrades, kind) end
		return count, cap, upgrades
	end

	local expandInfo    = UI.get("Info", expandDialog)
	local expandCost    = UI.get("Cost", expandDialog)
	local expandCancel  = UI.get("Cancel", expandDialog)
	local expandConfirm = UI.get("Confirm", expandDialog)
	local expandKind    = "Units" -- the tab the open pop-up expands

	local function closeExpand()
		expandDialog.Visible = false
		refreshModalDim()
	end
	expandCancel.Activated:Connect(closeExpand)

	refreshCapacity = function()
		local kind = activeKind()
		local count, cap, upgrades = storageNumbers(kind)
		local full = count >= cap
		capacityLabel.Text = string.format('%s <font color="#%s">%d</font> / %d',
			kind:upper(), (full and C.Red or C.Cyan):ToHex(), count, cap)

		local cost = InventoryConfig.getUpgradeCost(upgrades, kind)
		if cost then
			UI.setText(expandBtn, "EXPAND")
			UI.setLook(expandBtn, nil)
		else
			UI.setText(expandBtn, "MAXED")
			UI.setLook(expandBtn, "Maxed")
		end
	end

	expandBtn.Activated:Connect(function()
		local kind = activeKind()
		local noun = kind:sub(1, -2):lower() -- "unit" / "item" / "cosmetic"
		local _, cap, upgrades = storageNumbers(kind)
		local cost = InventoryConfig.getUpgradeCost(upgrades, kind)
		if not cost then
			ctx.notify(kind:sub(1, -2) .. " storage is already at the maximum (" .. cap .. ").")
			return
		end
		local add = InventoryConfig.Storage[kind].Upgrade
		expandKind = kind
		expandInfo.Text = string.format("+%d %s slots   (%d  →  %d)", add, noun, cap, cap + add)
		expandCost.Text = ctx.commas(cost) .. " " .. string.upper(currency)
		feedPicker.Visible = false
		slotPicker.Visible = false
		sellDialog.Visible = false
		expandDialog.Visible = true
		refreshModalDim()
	end)

	expandConfirm.Activated:Connect(function()
		local _, _, upgrades = storageNumbers(expandKind)
		local cost = InventoryConfig.getUpgradeCost(upgrades, expandKind)
		closeExpand()
		if not cost then return end
		local have = player:GetAttribute(currency) or 0
		if have < cost then
			ctx.notify("Not enough " .. currency .. " (need " .. ctx.commas(cost) .. ")")
			return
		end
		ctx.fireRemote("UpgradeUnitCapacity", expandKind)
	end)

	local lastCap = {}
	for kind, s in pairs(InventoryConfig.Storage) do
		local function onCapacityAttr()
			local _, cap = storageNumbers(kind)
			if lastCap[kind] and cap > lastCap[kind] then
				ctx.notify(kind:sub(1, -2) .. " storage expanded to " .. cap .. "!")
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
	-- FOCUS A UNIT  (HUD unit slots call this)
	------------------------------------------------------------------
	local function scrollToSelected()
		local entry = selectedItem and cardsById[selectedItem:getId()]
		if not entry then return end

		local cols = math.max(gridLayout.AbsoluteCellCount.X, 1)
		local row = math.floor((entry.index - 1) / cols)
		local cellH = gridLayout.CellSize.Y.Offset
		local scale = (menuScale and menuScale.Scale > 0) and menuScale.Scale or 1
		local view = grid.AbsoluteWindowSize.Y / scale
		local y = 10 + row * (cellH + CELL_GAP)
		local target = math.max(0, y - (view - cellH) / 2)

		TweenService:Create(grid, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ CanvasPosition = Vector2.new(0, target) }):Play()

		-- locator pulse: the card's selection ring flashes yellow a few times
		local ring = entry.card:FindFirstChild("SelectedRing")
		local stroke = ring and ring:FindFirstChildOfClass("UIStroke")
		if stroke then
			ring.Visible = true
			local oldColor, oldThickness = stroke.Color, stroke.Thickness
			stroke.Color = C.Hot
			stroke.Thickness = 7
			local tw = TweenService:Create(stroke,
				TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true),
				{ Thickness = 2, Transparency = 0.7 })
			tw.Completed:Connect(function()
				stroke.Color = oldColor
				stroke.Thickness = oldThickness
				stroke.Transparency = 0.2
			end)
			tw:Play()
		end
	end

	ctx.inventoryFocusUnit = function(unitId)
		local idx = tabIndex("Units")
		manager.open("Inventory")
		if search.Text ~= "" then search.Text = "" end
		if activeIndex ~= idx then setTab(idx) end

		selectedItem = nil
		if unitId then
			for _, obj in ipairs(data[idx] or {}) do
				if obj:getId() == unitId then
					selectedItem = obj
					break
				end
			end
		end
		renderGrid()

		if selectedItem then
			-- wait for the menu to finish opening and the grid to lay out
			task.delay(0.4, function()
				if not menuFrame.Visible or not selectedItem then return end
				setDrawerOpen(true)
				scrollToSelected()
			end)
		end
	end

	------------------------------------------------------------------
	-- SERVER PUSH
	------------------------------------------------------------------
	ctx.hookRemote("InventoryUpdate", function(tabRef, items)
		local idx
		if type(tabRef) == "number" then
			idx = tabRef
		else
			for i, tab in ipairs(tabsCfg) do
				if tab.Name == tabRef then
					idx = i
					break
				end
			end
		end
		if not idx then return end

		local built = {}
		for _, raw in ipairs(ctx.asTable(items)) do
			local wrapped = ItemRegistry.wrap(raw)
			if wrapped then
				table.insert(built, wrapped)
			end
		end
		data[idx] = built

		-- Re-point the currently selected item at the fresh instance.
		-- This is what makes evolution (and any other in-place change
		-- that keeps the same Id) reflect instantly. Only the shown tab's push
		-- can hold it; the other tabs' pushes would wrongly clear it.
		if selectedItem and idx == activeIndex then
			local prevId = selectedItem:getId()
			local replacement = nil
			for _, obj in ipairs(built) do
				if obj:getId() == prevId then
					replacement = obj
					break
				end
			end
			selectedItem = replacement
		end

		updateDetails()

		-- If the Inspect overlay is currently showing the selected
		-- unit, ask it to refresh too.
		if selectedItem and type(ctx.refreshInspectIfOpen) == "function" then
			ctx.refreshInspectIfOpen(selectedItem)
		end

		if feedPicker.Visible and feedTargetItem then
			for _, list in pairs(data) do
				for _, obj in ipairs(list) do
					if obj:getId() == feedTargetItem:getId() then
						feedTargetItem = obj
						break
					end
				end
			end
			renderFeedList()
		end

		if idx == activeIndex then
			renderGrid()
		end
	end)

	ctx.inventoryRefresh = function()
		renderGrid()
	end

	setTab(1)
end

return InventoryMenu
