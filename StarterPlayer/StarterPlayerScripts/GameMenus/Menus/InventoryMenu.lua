--[[
	InventoryMenu  -  ModuleScript  (GameMenus/Menus)

	LAYOUT
	  * Tab buttons (Units / Items / Cosmetics) share the left of the tab bar
	    evenly; the unit storage counter ("UNITS 37 / 50") and the EXPAND
	    button sit on the right.
	  * Big grid of everything you own (cells size themselves to the width).
	  * Character image, stats AND the actions (FEED | EQUIP | INSPECT | SELL,
	    or USE for items) live in a DETAILS drawer that slides out of the
	    right side of the menu when you click something. Click the item again
	    to reopen it. The menu slides left a little to make room.
	  * FEED / EQUIP / SELL / EXPAND open as centered pop-ups over a dimmed menu.

	UNIT STORAGE
	  Server-enforced cap on units (see ReplicatedStorage/InventoryConfig).
	  Expanding costs Gems (UpgradeUnitCapacity remote). The server pushes
	  UnitCount / UnitCapacity / UnitCapacityUpgrades as player attributes.

	ctx.inventoryFocusUnit(unitId)
	  Opens the inventory on the Units tab, selects that unit, scrolls to it,
	  pulses it and opens the details. Used by the HUD unit slots.

	Evolution is handled from the Inspect overlay.

	On every InventoryUpdate push, if the currently selected unit's
	state changed (e.g. evolved), the details drawer and the Inspect
	overlay both refresh without needing the player to close and reopen.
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

local function applyRarityToStroke(ctx, stroke, rarity)
	local theme = ctx.theme
	local C = theme.Colors

	if not rarity then
		stroke.Color = C.Stroke
		stroke.Thickness = 2
		return
	end

	local animated = {
		Legendary = "pulse",
		Mythical  = "pulse",
		Mythic    = "pulse",
		Uber      = "rainbow",
		Unknown   = "glitch",
	}
	local kind = animated[rarity]

	if kind then
		local baseColor = ctx.rarityColor(rarity) or C.Hot
		stroke.Color = baseColor
		stroke.Thickness = 3

		if kind == "rainbow" then
			stroke.Color = Color3.new(1, 1, 1)
			if not stroke:FindFirstChild("RainbowGradient") then
				theme.new("UIGradient", {
					Name = "RainbowGradient",
					Color = theme.Gradients.Rainbow,
					Rotation = 0,
				}, stroke)
			end
		elseif kind == "pulse" then
			local base = baseColor
			theme.registerAnimated(stroke, function()
				local t = os.clock()
				local s = (math.sin(t * 3) + 1) * 0.5
				return base:Lerp(Color3.new(1, 1, 1), s * 0.35)
			end, false)
		elseif kind == "glitch" then
			local palette = {
				Color3.fromRGB(0, 0, 0),
				Color3.fromRGB(0, 255, 60),
				Color3.fromRGB(140, 0, 255),
				Color3.fromRGB(20, 20, 20),
				Color3.fromRGB(0, 180, 40),
				Color3.fromRGB(90, 0, 180),
			}
			theme.registerAnimated(stroke, function()
				if math.random() < 0.2 then
					return palette[math.random(1, 3)]
				end
				return palette[math.random(1, #palette)]
			end, false)
		end
		return
	end

	local col = ctx.rarityColor(rarity) or C.Stroke
	stroke.Color = col
	stroke.Thickness = 2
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

local function buildSortControl(theme, C, parent, opts)
	local sortOptions = { "Name", "Rarity", "Level", "Power" }

	local state = {
		by    = opts.defaultBy or "Rarity",
		order = opts.defaultOrder or "desc",
	}

	local button = theme.button(parent, "", {
		Position = opts.buttonPosition,
		Size     = opts.buttonSize,
		BackgroundColor3 = C.Panel2,
		ZIndex = opts.buttonZIndex or 5,
	}, 16)

	local dropdownParent = opts.dropdownParent or parent

	local dropdown = theme.new("Frame", {
		BackgroundColor3 = C.BgAccent,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		Position = opts.dropdownPosition,
		Size = UDim2.new(opts.dropdownWidth.Scale, opts.dropdownWidth.Offset,
			0, #sortOptions * 32 + 8),
		Visible = false,
		ZIndex = opts.zIndex or 100,
	}, dropdownParent)
	theme.sharpCorner(dropdown)
	theme.outline(dropdown, 2)
	theme.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	}, dropdown)
	theme.padding(dropdown, 4)

	local rows = {}

	local function refresh()
		local arrow = state.order == "asc" and "▲" or "▼"
		button.Text = "SORT: " .. string.upper(state.by) .. "  " .. arrow

		for _, entry in ipairs(rows) do
			local name = entry.name
			local btn = entry.button
			if name == state.by then
				btn.Text = (state.order == "asc" and "▲  " or "▼  ") .. name
				btn.BackgroundColor3 = C.Accent2
				btn.TextColor3 = C.White
			else
				btn.Text = "     " .. name
				btn.BackgroundColor3 = C.Panel2
				btn.TextColor3 = C.Text
			end
		end
	end

	for i, name in ipairs(sortOptions) do
		local row = theme.button(dropdown, "     " .. name, {
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = i,
			BackgroundColor3 = C.Panel2,
			TextColor3 = C.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = (opts.zIndex or 100) + 1,
			NoRipple = true,
		}, 13)
		table.insert(rows, { name = name, button = row })

		row.Activated:Connect(function()
			if state.by == name then
				state.order = (state.order == "asc") and "desc" or "asc"
			else
				state.by = name
				state.order = "desc"
			end
			refresh()
			dropdown.Visible = false
			if opts.onChange then opts.onChange() end
		end)
	end

	button.Activated:Connect(function()
		dropdown.Visible = not dropdown.Visible
		if dropdown.Visible then
			refresh()
		end
	end)

	refresh()

	return { button = button, dropdown = dropdown, state = state, refresh = refresh }
end

function InventoryMenu.build(ctx)
	local theme   = ctx.theme
	local C       = theme.Colors
	local manager = ctx.manager
	local player  = ctx.player

	local content = manager.createMenu(ctx.screen, theme, "Inventory", "INVENTORY", 1.4)

	local menuFrame = content.Parent
	local menuScale = menuFrame:FindFirstChildOfClass("UIScale")
	local defaultHeader = menuFrame:FindFirstChild("Header")
	if defaultHeader then defaultHeader.Visible = false end
	content.Position = UDim2.fromScale(0.03, 0.02)
	content.Size     = UDim2.fromScale(0.94, 0.95)

	------------------------------------------------------------------
	-- TOP BAR
	------------------------------------------------------------------
	local topBar = theme.new("Frame", {
		Name = "TopBar",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 0.09),
		ZIndex = 5,
	}, content)

	-- the menu's animated burst title, moved into the top bar; the burst
	-- itself bursts out from behind the main panel and search box
	if manager.moveTitle then
		manager.moveTitle("Inventory", topBar,
			UDim2.fromScale(0, 0.42), UDim2.fromScale(0.22, 1.45),
			{ burstParent = content, burstY = 0.03, burstZIndex = 1 })
	end

	local search = theme.textBox(topBar, "Search...", {
		Name = "Search",
		Position = UDim2.fromScale(0.24, 0.08),
		Size = UDim2.fromScale(0.5, 0.84),
		ZIndex = 6,
	})

	local renderGrid
	local renderFeedList

	local mainSort = buildSortControl(theme, C, topBar, {
		buttonPosition   = UDim2.fromScale(0.76, 0.08),
		buttonSize       = UDim2.fromScale(0.16, 0.84),
		buttonZIndex     = 6,
		dropdownParent   = content,
		dropdownPosition = UDim2.new(0.76, 0, 0.09, 4),
		dropdownWidth    = UDim.new(0.16, 0),
		defaultBy = "Rarity",
		defaultOrder = "desc",
		zIndex = 100,
		onChange = function()
			if renderGrid then renderGrid() end
		end,
	})

	local close = theme.new("TextButton", {
		Name = "CustomClose",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.06, 0.84),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Text = "✕",
		TextColor3 = Color3.new(1, 1, 1),
		Font = theme.Fonts.Title,
		TextScaled = true,
		Rotation = 4,
		ZIndex = 6,
	}, topBar)
	theme.sharpCorner(close)
	theme.outline(close, 3)
	theme.new("UIAspectRatioConstraint", {
		AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height,
	}, close)
	theme.textLimit(close, 30)
	close:SetAttribute("InkAlways", true)
	theme.refreshInk(close)
	theme.shadow(close, 4)
	theme.makeReactive(close, { hoverScale = 1.12, ripple = false, tilt = -8 })
	close.Activated:Connect(function() manager.close() end)

	------------------------------------------------------------------
	-- MAIN PANEL  (tabs + big grid, full width)
	------------------------------------------------------------------
	local mainPanel = theme.panel(content, {
		Name = "MainPanel",
		Position = UDim2.fromScale(0, 0.105),
		Size = UDim2.fromScale(1, 0.895),
		ZIndex = 2,
	})
	mainPanel.BackgroundColor3 = C.BgAccent
	mainPanel.BackgroundTransparency = 0.1

	local tabsCfg = ctx.asTable(ctx.asTable(ctx.config.Inventory).Tabs)
	local tabButtons = {}
	local activeIndex = 1

	local data = {}
	for i = 1, #tabsCfg do data[i] = {} end

	local tabBar = theme.new("Frame", {
		Name = "TabBar",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.02, 0.02),
		Size = UDim2.fromScale(0.96, 0.095),
		ZIndex = 3,
	}, mainPanel)
	-- Tabs share the left part of the bar evenly so they always fit.
	local TAB_AREA, TAB_GAP = 0.56, 0.012
	local nTabs = math.max(#tabsCfg, 1)
	local tabW = (TAB_AREA - TAB_GAP * (nTabs - 1)) / nTabs
	for i, tab in ipairs(tabsCfg) do
		local b = theme.button(tabBar, string.upper(tostring(tab.Name or "TAB")), {
			Position = UDim2.fromScale((i - 1) * (tabW + TAB_GAP), 0),
			Size = UDim2.fromScale(tabW, 1),
			BackgroundColor3 = C.Panel2,
			ZIndex = 4,
		}, 26)
		tabButtons[i] = b
	end

	-- Unit storage counter + expand button (right side of the tab bar)
	local capacityLabel = theme.label(tabBar, "", {
		Name = "UnitCapacity",
		Position = UDim2.fromScale(TAB_AREA + 0.015, 0.1),
		Size = UDim2.fromScale(0.25, 0.8),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBlack,
		RichText = true,
		ZIndex = 4,
	}, 20)

	local expandBtn = theme.button(tabBar, "+ EXPAND", {
		Name = "ExpandStorage",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.16, 1),
		BackgroundColor3 = C.Hot,
		ZIndex = 4,
	}, 18)

	local grid = theme.scroller(mainPanel, {
		Name = "Grid",
		Position = UDim2.fromScale(0.02, 0.14),
		Size = UDim2.fromScale(0.96, 0.84),
		ZIndex = 3,
	}, true)
	local gridLayout = theme.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(130, 156),
		CellPadding = UDim2.fromOffset(14, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	-- Cells grow to fill the row: as many ~130px cards as fit, stretched evenly.
	local MIN_CELL, CELL_GAP = 132, 14
	local function updateGridCells()
		local scale = (menuScale and menuScale.Scale > 0) and menuScale.Scale or 1
		local width = grid.AbsoluteSize.X / scale - 18 - 6 -- scroller padding + scrollbar
		if width <= 0 then return end
		local cols = math.max(1, math.floor((width + CELL_GAP) / (MIN_CELL + CELL_GAP)))
		local cellW = math.floor((width - CELL_GAP * (cols - 1)) / cols)
		local cellH = math.floor(cellW * 1.2)
		local current = gridLayout.CellSize
		if current.X.Offset ~= cellW or current.Y.Offset ~= cellH then
			gridLayout.CellSize = UDim2.fromOffset(cellW, cellH)
		end
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateGridCells)
	task.defer(updateGridCells)

	local emptyLabel = theme.label(mainPanel, "", {
		Name = "Empty",
		Position = UDim2.fromScale(0.2, 0.5),
		Size = UDim2.fromScale(0.6, 0.07),
		TextColor3 = C.SubText,
		ZIndex = 4,
		Visible = false,
	}, 20)

	------------------------------------------------------------------
	-- DETAILS DRAWER  (slides out of the menu's right edge)
	------------------------------------------------------------------
	local DRAWER_FRAC = 0.42
	local drawerClip = theme.new("Frame", {
		Name = "DrawerClip",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.new(1, 0, 0.04, 0),
		Size = UDim2.new(DRAWER_FRAC, 0, 0.92, 0),
		ZIndex = 5,
	}, menuFrame)

	local CLOSED_POS = UDim2.new(-1, -16, 0, 6)
	local OPEN_POS   = UDim2.new(0, 6, 0, 6)

	local drawer = theme.panel(drawerClip, {
		Name = "Drawer",
		Position = CLOSED_POS,
		Size = UDim2.new(1, -22, 1, -22),
		ZIndex = 5,
		NoShadow = true,
	})
	drawer.BackgroundColor3 = C.Bg
	theme.shadow(drawer, 9, C.Accent)
	theme.halftone(drawer, { tile = 36, transparency = 0.88 })

	theme.label(drawer, "DETAILS", {
		Position = UDim2.fromScale(0.06, 0.015),
		Size = UDim2.fromScale(0.6, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		ZIndex = 6,
	}, 20)

	local drawerClose = theme.button(drawer, "◀", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.95, 0.012),
		Size = UDim2.fromScale(0.14, 0.05),
		BackgroundColor3 = C.Panel2,
		TextColor3 = C.Hot,
		ZIndex = 7,
		NoRipple = true,
	}, 16)

	local imagePanel = theme.panel(drawer, {
		Name = "CharacterImage",
		Position = UDim2.fromScale(0.06, 0.075),
		Size = UDim2.fromScale(0.88, 0.26),
		ZIndex = 6,
	})
	imagePanel.BackgroundColor3 = C.Panel
	imagePanel.ClipsDescendants = true
	local artRays = theme.sunburst(imagePanel, {
		size = UDim2.fromScale(1.7, 1.7),
		color = C.Hot,
		transparency = 0.45,
		zIndex = 6,
	})

	local imagePlaceholder = theme.label(imagePanel, "?", {
		Position = UDim2.fromScale(0.08, 0.1),
		Size = UDim2.fromScale(0.84, 0.8),
		TextColor3 = C.Text,
		Font = theme.Fonts.Title,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 7,
	}, 90)
	imagePlaceholder:SetAttribute("InkNever", true)
	theme.refreshInk(imagePlaceholder)

	local characterImage = theme.new("ImageLabel", {
		Name = "Preview",
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.06, 0.06),
		Size = UDim2.fromScale(0.88, 0.88),
		Visible = false,
		ZIndex = 7,
	}, imagePanel)

	local favoriteBtn = theme.new("TextButton", {
		Name = "FavoriteButton",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.975, 0.03),
		Size = UDim2.fromScale(0.14, 0.2),
		BackgroundColor3 = C.BgAccent,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Text = "☆",
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextStrokeTransparency = 0.6,
		ZIndex = 8,
		Visible = false,
	}, imagePanel)
	theme.sharpCorner(favoriteBtn)
	theme.outline(favoriteBtn, 2)
	theme.makeReactive(favoriteBtn, { hoverScale = 1.15, ripple = false })

	local dClass = theme.label(drawer, "", {
		Position = UDim2.fromScale(0.06, 0.345),
		Size = UDim2.fromScale(0.88, 0.028),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.SubText,
		ZIndex = 6,
	}, 12)

	local dName = theme.label(drawer, "No item selected", {
		Position = UDim2.fromScale(0.06, 0.37),
		Size = UDim2.fromScale(0.88, 0.058),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		Font = theme.Fonts.Title,
		TextColor3 = C.SubText,
		ZIndex = 6,
	}, 34)
	dName:SetAttribute("InkThickness", 2)

	local dRarity = theme.label(drawer, "", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.432),
		Size = UDim2.fromScale(0.5, 0.03),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 6,
	}, 13)
	dRarity.FontFace = theme.FontFaces.Heavy
	dRarity:SetAttribute("InkNever", true)
	theme.refreshInk(dRarity)

	local refs = { statLabels = {} }
	for i = 1, 6 do
		local l = theme.label(drawer, "", {
			Position = UDim2.fromScale(0.06, 0.472 + (i - 1) * 0.036),
			Size = UDim2.fromScale(0.88, 0.03),
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 0,
			BackgroundColor3 = C.Panel,
			Font = theme.Fonts.Title,
			TextColor3 = C.SubText,
			ZIndex = 6,
		}, 15)
		theme.outline(l, 1)
		theme.padding(l, 6, 1)
		refs.statLabels[i] = l
	end

	local xpBar = theme.xpBar(drawer, {
		Position = UDim2.fromScale(0.06, 0.69),
		Size = UDim2.fromScale(0.88, 0.034),
		ZIndex = 6,
	})
	refs.xpBar = xpBar

	local dDesc = theme.label(drawer, "", {
		Position = UDim2.fromScale(0.06, 0.732),
		Size = UDim2.fromScale(0.88, 0.085),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamMedium,
		ZIndex = 6,
	}, 13)

	-- ACTIONS (inside the drawer): FEED / EQUIP / INSPECT / SELL, or USE for items
	local actionGrid = theme.new("Frame", {
		Name = "Actions",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.06, 0.83),
		Size = UDim2.fromScale(0.88, 0.155),
		ZIndex = 6,
	}, drawer)
	theme.new("UIGridLayout", {
		CellSize = UDim2.fromScale(0.485, 0.46),
		CellPadding = UDim2.fromScale(0.03, 0.08),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, actionGrid)

	local function makeActionBtn(name, text, color, order)
		local b = theme.button(actionGrid, text, {
			LayoutOrder = order,
			BackgroundColor3 = color,
			ZIndex = 7,
			Visible = false,
		}, 22)
		b.Name = name
		return b
	end

	local feedBtn    = makeActionBtn("FeedBtn",    "FEED",    C.Green,   1)
	local equipBtn   = makeActionBtn("EquipBtn",   "EQUIP",   C.Accent2, 2)
	local inspectBtn = makeActionBtn("InspectBtn", "INSPECT", C.Purple,  3)
	local sellBtn    = makeActionBtn("SellBtn",    "SELL",    C.Red,     4)
	local actionBtn  = makeActionBtn("ActionBtn",  "USE",     C.Accent2, 5)

	refs.dClass    = dClass
	refs.dName     = dName
	refs.dRarity   = dRarity
	refs.dDesc     = dDesc
	refs.actionBtn = actionBtn

	-- open / close -------------------------------------------------
	local drawerOpen = false
	local menuCenter = UDim2.fromScale(0.5, 0.5)

	local function drawerShiftPx()
		local scale = (menuScale and menuScale.Scale > 0) and menuScale.Scale or 1
		return (menuFrame.AbsoluteSize.X / scale) * DRAWER_FRAC * 0.5
	end

	local function setDrawerOpen(open, instant)
		if open == drawerOpen and not instant then return end
		drawerOpen = open

		local panelPos = open and OPEN_POS or CLOSED_POS
		local menuPos = open and UDim2.new(0.5, -drawerShiftPx(), 0.5, 0) or menuCenter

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
	-- MODAL POP-UPS  (feed picker, slot picker, sell dialog)
	-- Centered over the menu with a dimmed backdrop.
	------------------------------------------------------------------
	local modalDim = theme.new("Frame", {
		Name = "ModalDim",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Active = true, -- blocks clicks on the menu underneath
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 9,
	}, content)

	local feedPicker, slotPicker, sellDialog
	local function refreshModalDim()
		modalDim.Visible = (feedPicker and feedPicker.Visible)
			or (slotPicker and slotPicker.Visible)
			or (sellDialog and sellDialog.Visible)
			or false
	end

	-- FEED PICKER  (no client-side cap on selection)
	feedPicker = theme.panel(content, {
		Name = "FeedPicker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.96),
		Visible = false,
		ZIndex = 10,
	})
	feedPicker.BackgroundColor3 = C.Panel
	theme.stroke(feedPicker, C.Accent, 2.5, 0)

	local headerY = 0.02
	local headerH = 0.07

	local feedSort = buildSortControl(theme, C, feedPicker, {
		buttonPosition   = UDim2.fromScale(0.04, headerY),
		buttonSize       = UDim2.fromScale(0.40, headerH),
		buttonZIndex     = 12,
		dropdownParent   = feedPicker,
		dropdownPosition = UDim2.new(0.04, 0, headerY + headerH + 0.005, 0),
		dropdownWidth    = UDim.new(0.40, 0),
		defaultBy = "Rarity",
		defaultOrder = "desc",
		zIndex = 30,
		onChange = function()
			if renderFeedList and feedPicker.Visible then
				renderFeedList()
			end
		end,
	})

	local selectAllBtn = theme.button(feedPicker, "SELECT ALL", {
		Position = UDim2.fromScale(0.46, headerY),
		Size     = UDim2.fromScale(0.30, headerH),
		BackgroundColor3 = C.Panel2,
		TextColor3 = C.Hot,
		ZIndex = 12,
	}, 13)

	local cancelFeed = theme.button(feedPicker, "X", {
		Position = UDim2.fromScale(0.78, headerY),
		Size     = UDim2.fromScale(0.18, headerH),
		BackgroundColor3 = C.Red,
		TextColor3 = C.Text,
		ZIndex = 12,
	}, 22)

	local feedTarget = theme.label(feedPicker, "", {
		Position = UDim2.fromScale(0.05, 0.11),
		Size = UDim2.fromScale(0.9, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
		ZIndex = 11,
	}, 14)

	local feedSummary = theme.label(feedPicker, "0 selected   •   0 XP", {
		Position = UDim2.fromScale(0.05, 0.16),
		Size = UDim2.fromScale(0.9, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		ZIndex = 11,
	}, 15)

	local feedList = theme.scroller(feedPicker, {
		Position = UDim2.fromScale(0.05, 0.22),
		Size = UDim2.fromScale(0.9, 0.65),
		ZIndex = 11,
	})

	local confirmFeed = theme.button(feedPicker, "FEED SELECTED", {
		Position = UDim2.fromScale(0.05, 0.88),
		Size = UDim2.fromScale(0.9, 0.09),
		BackgroundColor3 = C.Green,
		TextColor3 = C.Bg,
		ZIndex = 12,
	}, 18)

	-- SLOT PICKER
	slotPicker = theme.panel(content, {
		Name = "SlotPicker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.7),
		Visible = false,
		ZIndex = 10,
	})
	slotPicker.BackgroundColor3 = C.Panel
	theme.stroke(slotPicker, C.Accent, 2.5, 0)

	theme.label(slotPicker, "EQUIP  —  pick a slot", {
		Position = UDim2.fromScale(0.05, 0.03),
		Size = UDim2.fromScale(0.75, 0.09),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		ZIndex = 11,
	}, 20)

	local slotTarget = theme.label(slotPicker, "", {
		Position = UDim2.fromScale(0.05, 0.125),
		Size = UDim2.fromScale(0.9, 0.07),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
		ZIndex = 11,
	}, 14)

	local cancelSlot = theme.button(slotPicker, "X", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.975, 0.02),
		Size = UDim2.fromScale(0.11, 0.1),
		BackgroundColor3 = C.Red,
		TextColor3 = C.Text,
		ZIndex = 12,
	}, 22)

	local slotList = theme.scroller(slotPicker, {
		Position = UDim2.fromScale(0.05, 0.22),
		Size = UDim2.fromScale(0.9, 0.74),
		ZIndex = 11,
	})

	-- SELL CONFIRMATION
	sellDialog = theme.panel(content, {
		Name = "SellDialog",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.44, 0.52),
		Visible = false,
		ZIndex = 20,
	})
	sellDialog.BackgroundColor3 = C.Panel
	theme.stroke(sellDialog, C.Red, 2.5, 0)

	theme.label(sellDialog, "SELL UNIT", {
		Position = UDim2.fromScale(0.06, 0.04),
		Size = UDim2.fromScale(0.88, 0.14),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		ZIndex = 21,
	}, 24)

	local sellNameLabel = theme.label(sellDialog, "", {
		Position = UDim2.fromScale(0.06, 0.21),
		Size = UDim2.fromScale(0.88, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBold,
		ZIndex = 21,
	}, 18)

	local sellPriceLabel = theme.label(sellDialog, "", {
		Position = UDim2.fromScale(0.06, 0.34),
		Size = UDim2.fromScale(0.88, 0.2),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Gold,
		Font = Enum.Font.GothamBlack,
		ZIndex = 21,
	}, 28)

	local sellWarning = theme.label(sellDialog,
		"This action cannot be undone.", {
			Position = UDim2.fromScale(0.06, 0.57),
			Size = UDim2.fromScale(0.88, 0.09),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.Red,
			Font = Enum.Font.GothamBold,
			ZIndex = 21,
		}, 15)

	local sellCancel = theme.button(sellDialog, "CANCEL", {
		Position = UDim2.fromScale(0.06, 0.76),
		Size = UDim2.fromScale(0.42, 0.16),
		BackgroundColor3 = C.Panel2,
		TextColor3 = C.Text,
		ZIndex = 21,
	}, 18)

	local sellConfirm = theme.button(sellDialog, "CONFIRM", {
		Position = UDim2.fromScale(0.52, 0.76),
		Size = UDim2.fromScale(0.42, 0.16),
		BackgroundColor3 = C.Red,
		TextColor3 = C.Text,
		ZIndex = 21,
	}, 18)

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
		Unit     = C.Accent,
		Item     = C.Green,
		Cosmetic = C.Accent2,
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
		if isFav then
			favoriteBtn.Text = "★"
			favoriteBtn.TextColor3 = C.Gold
			favoriteBtn.BackgroundColor3 = C.PanelHot
		else
			favoriteBtn.Text = "☆"
			favoriteBtn.TextColor3 = C.SubText
			favoriteBtn.BackgroundColor3 = C.BgAccent
		end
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
	-- DETAILS / ACTION BAR
	------------------------------------------------------------------
	local function clearDetails()
		dClass.Text = ""
		dName.Text = "No item selected"
		dName.TextColor3 = C.SubText
		dRarity.Text = ""
		theme.clearAnimated(dRarity)
		dDesc.Text = ""
		for _, l in ipairs(refs.statLabels) do
			l.Text = ""
			l.Visible = false
		end
		xpBar.set(0, 1)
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
		xpBar.set(curXp, nextXp)

		local cls = selectedItem:getClass()
		local isUnit = (cls == "Unit")

		feedBtn.Visible    = isUnit
		equipBtn.Visible   = isUnit
		inspectBtn.Visible = isUnit
		sellBtn.Visible    = isUnit

		if isUnit then
			actionBtn.Visible = false
			if type(selectedItem.EquippedSlot) == "number" then
				equipBtn.Text = "UNEQUIP"
				theme.setBase(equipBtn, C.Orange)
			else
				equipBtn.Text = "EQUIP"
				theme.setBase(equipBtn, C.Accent2)
			end
		else
			if selectedItem.Action then
				actionBtn.Text = string.upper(tostring(selectedItem.Action))
				actionBtn.Visible = true
			else
				actionBtn.Visible = false
			end
		end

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
			selectAllBtn.Text = "DESELECT ALL"
		else
			selectAllBtn.Text = "SELECT ALL"
		end
	end

	selectAllBtn.Activated:Connect(function()
		local selectable = {}
		for _, c in ipairs(feedOrderedCandidates) do
			if c.Favorite ~= true then
				table.insert(selectable, c)
			end
		end

		local allSelected = (#selectable > 0)
			and (function()
				local n = 0
				for _ in pairs(feedSelections) do n += 1 end
				return n >= #selectable
			end)()

		if allSelected then
			feedSelections = {}
		else
			feedSelections = {}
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

		theme.clearList(feedList)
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
			theme.label(feedList, "Nothing to feed", {
				Size = UDim2.new(1, 0, 0, 30),
				TextColor3 = C.SubText,
				ZIndex = 12,
			}, 15)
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

			local row = theme.button(feedList, "", {
				Size = UDim2.new(1, 0, 0, 54),
				LayoutOrder = i,
				BackgroundColor3 = wasSelected and C.PanelHot
					or (isFav and C.Panel or C.Panel2),
				ZIndex = 12,
				NoRipple = true,
			}, 16)

			local rarityStroke = theme.stroke(row, C.Stroke, 2, 0)
			applyRarityToStroke(ctx, rarityStroke, rarity)

			local checkbox = theme.new("Frame", {
				Name = "Checkbox",
				BackgroundColor3 = C.BgAccent,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 8, 0.5, -11),
				Size = UDim2.new(0, 22, 0, 22),
				ZIndex = 13,
			}, row)
			theme.sharpCorner(checkbox)
			theme.outline(checkbox, 2)

			local checkmark = theme.label(checkbox, wasSelected and "✓" or "", {
				Size = UDim2.fromScale(1, 1),
				TextColor3 = C.Green,
				Font = Enum.Font.GothamBlack,
				TextScaled = true,
				ZIndex = 14,
			}, 18)

			if wasSelected then
				feedSelections[id] = candidate
			end

			theme.label(row, "[" .. cls .. "]  " .. candidate:getName(), {
				Position = UDim2.new(0, 40, 0, 4),
				Size = UDim2.new(1, -140, 0.5, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
				TextColor3 = isFav and C.SubText or C.Text,
				ZIndex = 13,
			}, 17)

			local rarityColor = ctx.rarityColor(rarity) or C.SubText
			theme.label(row,
				"◆ " .. string.upper(tostring(rarity or "?")) .. " ◆",
				{
					Position = UDim2.new(0, 40, 0.5, 0),
					Size = UDim2.new(1, -140, 0.45, 0),
					TextXAlignment = Enum.TextXAlignment.Left,
					Font = Enum.Font.GothamBold,
					TextColor3 = isFav and C.SubText or rarityColor,
					ZIndex = 13,
				}, 12)

			if isFav then
				theme.label(row, "★ FAVORITE", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.3, 0),
					Size = UDim2.new(0, 100, 0.35, 0),
					TextXAlignment = Enum.TextXAlignment.Right,
					TextColor3 = C.Gold,
					Font = Enum.Font.GothamBlack,
					ZIndex = 13,
				}, 13)
			end

			theme.label(row, "+" .. xp .. " XP", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, isFav and 0.7 or 0.5, 0),
				Size = UDim2.new(0, 90, 0.35, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = isFav and C.SubText or C.Gold,
				Font = Enum.Font.GothamBlack,
				ZIndex = 13,
			}, 15)

			if not isFav then
				row.Activated:Connect(function()
					if feedSelections[id] then
						feedSelections[id] = nil
						checkmark.Text = ""
						theme.setBase(row, C.Panel2)
					else
						feedSelections[id] = candidate
						checkmark.Text = "✓"
						theme.setBase(row, C.PanelHot)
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
		theme.clearList(slotList)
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

			local b = theme.button(slotList, label, {
				Size = UDim2.new(1, 0, 0, 56),
				LayoutOrder = i,
				BackgroundColor3 = C.Panel2,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 12,
			}, 20)

			if occupant == slotTargetItem then
				theme.setBase(b, C.Green)
			end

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
		theme.clearList(grid)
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
		local rayColor = (selectedItem and ctx.rarityColor(selectedItem:getRarity())) or C.Hot
		theme.setBurstColor(artRays, rayColor)
		if image then
			characterImage.Image = image
			characterImage.Visible = true
			imagePlaceholder.Visible = false
		else
			characterImage.Visible = false
			imagePlaceholder.Visible = true
		end
	end

	local function setTab(index)
		activeIndex = index
		selectedItem = nil
		for i, b in pairs(tabButtons) do
			theme.setBase(b, i == index and C.Accent2 or C.Panel2)
			b.TextColor3 = i == index and Color3.new(1, 1, 1) or C.Text
		end
		renderGrid()
	end

	for i, b in ipairs(tabButtons) do
		b.Activated:Connect(function() setTab(i) end)
	end

	search:GetPropertyChangedSignal("Text"):Connect(renderGrid)

	------------------------------------------------------------------
	-- UNIT STORAGE  (counter, expand pop-up)
	------------------------------------------------------------------
	local currency = InventoryConfig.Currency

	local function unitsTabIndex()
		for i, tab in ipairs(tabsCfg) do
			if tab.Name == "Units" then return i end
		end
		return 1
	end

	local function storageNumbers()
		local upgrades = player:GetAttribute("UnitCapacityUpgrades") or 0
		local count = player:GetAttribute("UnitCount")
		if type(count) ~= "number" then count = #(data[unitsTabIndex()] or {}) end
		local cap = player:GetAttribute("UnitCapacity")
		if type(cap) ~= "number" then cap = InventoryConfig.getCapacity(upgrades) end
		return count, cap, upgrades
	end

	local expandDialog = theme.panel(content, {
		Name = "ExpandDialog",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.44, 0.5),
		Visible = false,
		ZIndex = 20,
	})
	expandDialog.BackgroundColor3 = C.Panel
	theme.stroke(expandDialog, C.Accent, 2.5, 0)

	theme.label(expandDialog, "EXPAND UNIT STORAGE", {
		Position = UDim2.fromScale(0.06, 0.05),
		Size = UDim2.fromScale(0.88, 0.14),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		ZIndex = 21,
	}, 24)
	local expandInfo = theme.label(expandDialog, "", {
		Position = UDim2.fromScale(0.06, 0.24),
		Size = UDim2.fromScale(0.88, 0.14),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBold,
		ZIndex = 21,
	}, 20)
	local expandCost = theme.label(expandDialog, "", {
		Position = UDim2.fromScale(0.06, 0.42),
		Size = UDim2.fromScale(0.88, 0.16),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Gold,
		Font = Enum.Font.GothamBlack,
		ZIndex = 21,
	}, 26)
	local expandCancel = theme.button(expandDialog, "CANCEL", {
		Position = UDim2.fromScale(0.06, 0.74),
		Size = UDim2.fromScale(0.42, 0.18),
		BackgroundColor3 = C.Panel2,
		TextColor3 = C.Text,
		ZIndex = 21,
	}, 18)
	local expandConfirm = theme.button(expandDialog, "EXPAND", {
		Position = UDim2.fromScale(0.52, 0.74),
		Size = UDim2.fromScale(0.42, 0.18),
		BackgroundColor3 = C.Green,
		TextColor3 = C.Bg,
		ZIndex = 21,
	}, 18)

	local function closeExpand()
		expandDialog.Visible = false
		modalDim.Visible = feedPicker.Visible or slotPicker.Visible or sellDialog.Visible
	end
	expandCancel.Activated:Connect(closeExpand)

	local function refreshCapacity()
		local count, cap, upgrades = storageNumbers()
		local full = count >= cap
		capacityLabel.Text = string.format('UNITS  <font color="#%s">%d</font> / %d',
			(full and C.Red or C.Accent):ToHex(), count, cap)

		local cost = InventoryConfig.getUpgradeCost(upgrades)
		if cost then
			expandBtn.Text = "+ EXPAND"
			theme.setBase(expandBtn, C.Hot)
		else
			expandBtn.Text = "MAXED"
			theme.setBase(expandBtn, C.Panel2)
		end
	end

	expandBtn.Activated:Connect(function()
		local count, cap, upgrades = storageNumbers()
		local cost = InventoryConfig.getUpgradeCost(upgrades)
		if not cost then
			ctx.notify("Unit storage is already at the maximum (" .. cap .. ").")
			return
		end
		expandInfo.Text = string.format("+%d unit slots   (%d  →  %d)",
			InventoryConfig.UpgradeAmount, cap, cap + InventoryConfig.UpgradeAmount)
		expandCost.Text = ctx.commas(cost) .. " " .. string.upper(currency)
		feedPicker.Visible = false
		slotPicker.Visible = false
		sellDialog.Visible = false
		expandDialog.Visible = true
		modalDim.Visible = true
	end)

	expandConfirm.Activated:Connect(function()
		local _, _, upgrades = storageNumbers()
		local cost = InventoryConfig.getUpgradeCost(upgrades)
		closeExpand()
		if not cost then return end
		local have = player:GetAttribute(currency) or 0
		if have < cost then
			ctx.notify("Not enough " .. currency .. " (need " .. ctx.commas(cost) .. ")")
			return
		end
		ctx.fireRemote("UpgradeUnitCapacity")
	end)

	local lastCap = nil
	local function onCapacityAttr()
		local _, cap = storageNumbers()
		if lastCap and cap > lastCap then
			ctx.notify("Unit storage expanded to " .. cap .. "!")
		end
		lastCap = cap
		refreshCapacity()
	end
	player:GetAttributeChangedSignal("UnitCapacity"):Connect(onCapacityAttr)
	player:GetAttributeChangedSignal("UnitCapacityUpgrades"):Connect(refreshCapacity)
	player:GetAttributeChangedSignal("UnitCount"):Connect(refreshCapacity)
	onCapacityAttr()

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
		local y = 6 + row * (cellH + CELL_GAP)
		local target = math.max(0, y - (view - cellH) / 2)

		TweenService:Create(grid, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ CanvasPosition = Vector2.new(0, target) }):Play()

		-- locator pulse on the card: a yellow ring outside its ink rim
		local holder = theme.new("Frame", { Name = "LocatorPulse", BackgroundTransparency = 1, ZIndex = 9 })
		local ring = theme.new("UIStroke", {
			Color = C.Hot,
			Thickness = 7,
			Transparency = 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Miter,
		}, holder)
		theme.deco(entry.card, holder, { l = -6, t = -6, r = 6, b = 6 })
		local tw = TweenService:Create(ring,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true),
			{ Thickness = 2, Transparency = 0.7 })
		tw.Completed:Connect(function() holder:Destroy() end)
		tw:Play()
	end

	ctx.inventoryFocusUnit = function(unitId)
		local idx = unitsTabIndex()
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
		-- that keeps the same Id) reflect instantly.
		if selectedItem then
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
