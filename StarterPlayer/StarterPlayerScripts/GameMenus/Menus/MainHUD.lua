--[[
	MainHUD  -  ModuleScript  (GameMenus/Menus)

	Nav buttons, currency display, inventory button, unit slots.

	UNIT SLOT OUTLINES
	  Common, Uncommon : constant gradient outline (MenuConfig.RarityOutline),
	                 or a rarity frame image if MenuConfig.RarityFrames has one.
	  Rare         : blue outline + twinkling sparkles
	  Epic         : purple outline + soft glow
	  Legendary    : shiny metallic gold outline, sweeping shimmer + sheen, glints
	  Mythical     : red flame licks around the slot + rising sparks
	  Uber         : rainbow trails chasing each other around the outline
	  Unknown      : TV glitch (RGB-split ghosts, slices, blocks, scanline)

	The effects live in the shared GameMenus/RarityFX module (also used by the
	passive menu and the inspect overlay). Only slots holding an animated
	rarity run any per-frame work.
	Inventory / summon cards are NOT affected: they keep their constant outlines.
]]

local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityFX = require(script.Parent.Parent:WaitForChild("RarityFX"))

local MainHUD = {}

function MainHUD.build(ctx)
	local theme   = ctx.theme
	local C       = theme.Colors
	local hud     = ctx.hud
	local player  = ctx.player
	local manager = ctx.manager
	local config  = ctx.config

	------------------------------------------------------------------
	-- LEFT NAV
	------------------------------------------------------------------
	local nav = theme.new("Frame", {
		Name = "Nav",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.012, 0.48),
		Size = UDim2.fromScale(0.11, 0.38),
	}, hud)
	theme.new("UIListLayout", {
		Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}, nav)
	theme.new("UISizeConstraint", { MaxSize = Vector2.new(200, 320) }, nav)

	local navItems = {
		{ text = "▶  PLAY",     menu = "Play" },
		{ text = "▶  PARTY",    menu = "Party" },
		{ text = "▶  TELEPORT", menu = "Teleport" },
		{ text = "▶  QUESTS",   menu = "Quest" },
	}
	for i, item in ipairs(navItems) do
		local b = theme.button(nav, item.text, {
			Size = UDim2.fromScale(1, 0.22),
			LayoutOrder = i,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = C.Panel,
			TextColor3 = C.Hot,
		}, 22)
		local stripe = theme.new("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Size = UDim2.fromScale(0.015, 0.7),
			Position = UDim2.fromScale(0, 0.15),
			ZIndex = 2,
		}, b)
		theme.new("UIGradient", { Color = theme.Gradients.Hot, Rotation = 90 }, stripe)
		b.Activated:Connect(function()
			manager.toggle(item.menu)
		end)
	end

	------------------------------------------------------------------
	-- CURRENCIES
	------------------------------------------------------------------
	local currencies = ctx.asTable(config.Currencies)
	local stats = theme.new("Frame", {
		Name = "Currencies",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0.012, 0.985),
		Size = UDim2.fromScale(0.16, 0.19),
	}, hud)
	theme.new("UIListLayout", {
		Padding = UDim.new(0.04, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}, stats)
	theme.new("UISizeConstraint", { MaxSize = Vector2.new(280, 170) }, stats)

	local rowHeight = (1 - 0.04 * math.max(#currencies - 1, 0)) / math.max(#currencies, 1)
	rowHeight = math.min(rowHeight, 0.29)
	for i, c in ipairs(currencies) do
		local cname = tostring(c.Name or "?")
		local row = theme.panel(stats, {
			Size = UDim2.fromScale(1, rowHeight), LayoutOrder = i,
		})
		row.BackgroundColor3 = C.Panel
		row.BackgroundTransparency = 0.05

		theme.new("Frame", {
			BackgroundColor3 = c.Color or C.Accent,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(0.02, 0.9),
			Position = UDim2.fromScale(0, 0.05),
			ZIndex = 2,
		}, row)

		theme.label(row, cname, {
			Position = UDim2.fromScale(0.08, 0.15),
			Size = UDim2.fromScale(0.45, 0.7),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.Text,
			Font = Enum.Font.GothamBold,
		}, 20)

		local value = theme.label(row, "0", {
			Position = UDim2.fromScale(0.42, 0.15),
			Size = UDim2.fromScale(0.42, 0.7),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = c.Color or C.Hot,
			Font = Enum.Font.GothamBlack,
		}, 22)

		-- Currency icon at the end of the row.
		-- Uses c.Icon from MenuConfig.Currencies (which reads AssetIds.Currencies) if set,
		-- otherwise c.Emoji, otherwise a built-in emoji for known currencies.
		local iconHolder = theme.new("Frame", {
			Name = "CurrencyIcon",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.98, 0.5),
			Size = UDim2.fromScale(0.13, 0.86),
			ZIndex = 3,
		}, row)
		theme.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, iconHolder)

		local iconId = type(c.Icon) == "string" and c.Icon:match("^rbxassetid://%d+$") and c.Icon or nil
		if iconId and iconId ~= "rbxassetid://0" then
			theme.new("ImageLabel", {
				BackgroundTransparency = 1,
				Image = iconId,
				ScaleType = Enum.ScaleType.Fit,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 3,
			}, iconHolder)
		else
			local DEFAULT_EMOJI = { Gems = "💎", Coins = "🪙", Tickets = "🎟️" }
			theme.label(iconHolder, tostring(c.Emoji or DEFAULT_EMOJI[cname] or "◆"), {
				Size = UDim2.fromScale(1, 1),
				TextColor3 = c.Color or C.Hot,
				ZIndex = 3,
			}, 30)
		end

		local function refresh()
			local v = player:GetAttribute(cname)
			if type(v) ~= "number" then v = 0 end
			value.Text = ctx.commas(v)
		end
		refresh()
		player:GetAttributeChangedSignal(cname):Connect(refresh)
	end

	------------------------------------------------------------------
	-- INVENTORY BUTTON
	------------------------------------------------------------------
	local inv = theme.button(hud, "INVENTORY", {
		Name = "InventoryButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.975),
		Size = UDim2.fromScale(0.14, 0.075),
		BackgroundColor3 = C.Accent2,
		TextColor3 = C.Text,
	}, 22)
	theme.new("UISizeConstraint", {
		MaxSize = Vector2.new(260, 62), MinSize = Vector2.new(100, 34),
	}, inv)
	inv.Activated:Connect(function()
		ctx.fireRemote("OpenInventory")
		manager.toggle("Inventory")
	end)

	------------------------------------------------------------------
	-- UNIT SLOTS
	------------------------------------------------------------------
	local unitBox = theme.new("Frame", {
		Name = "Units",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.988, 0.5),
		Size = UDim2.fromScale(0.13, 0.55),
	}, hud)
	theme.new("UIListLayout", {
		Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}, unitBox)
	theme.new("UISizeConstraint", { MaxSize = Vector2.new(240, 440) }, unitBox)
	theme.label(unitBox, "── UNITS ──", {
		Size = UDim2.fromScale(1, 0.09),
		LayoutOrder = 0,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
	}, 22)

	local unitSlots = {}

	-- Returns a usable image id for the rarity, or nil if not set yet.
	local function getFrameImage(rarity)
		local frames = config.RarityFrames
		local id = frames and rarity and frames[rarity]
		if type(id) ~= "string" or id == "" or id == "rbxassetid://0" then
			return nil
		end
		return id
	end

	------------------------------------------------------------------
	-- SLOT RARITY APPLICATION
	------------------------------------------------------------------
	local function applyRarity(slot, rarity)
		-- Don't rebuild (and restart animations) if nothing changed.
		local key = rarity or ""
		if slot.appliedKey == key then return end
		slot.appliedKey = key
		slot.rarity = rarity

		if slot.fxHandle then
			slot.fxHandle:destroy()
			slot.fxHandle = nil
		end

		if not rarity then
			slot.frameImage.Visible = false
			RarityFX.applyStatic(slot.stroke, nil)
			slot.rarityLabel.Text = ""
			slot.rarityLabel.TextColor3 = C.SubText
			return
		end

		local colors = config.RarityOutline and config.RarityOutline[rarity]

		if RarityFX.isAnimated(rarity) then
			-- Animated tier: effects replace images / constant outline
			slot.frameImage.Visible = false
			slot.fxHandle = RarityFX.attach(slot.card, slot.stroke, rarity, { zIndex = 5 })
		else
			local image = getFrameImage(rarity)
			if image then
				slot.frameImage.Image = image
				slot.frameImage.Visible = true
				slot.stroke.Enabled = false
			else
				slot.frameImage.Visible = false
				RarityFX.applyStatic(slot.stroke, rarity)
			end
		end

		-- Constant label color: bright end of the rarity gradient
		local labelColor
		if colors then
			labelColor = (#colors <= 2) and colors[1] or Color3.new(1, 1, 1)
		else
			labelColor = ctx.rarityColor(rarity) or C.SubText
		end
		slot.rarityLabel.TextColor3 = labelColor
		slot.rarityLabel.Text = "◆ " .. string.upper(tostring(rarity)) .. " ◆"
	end

	local function applySlotData(slot, index, item, isPending)
		slot.data = item
		if item then
			local name = "Unnamed"
			if type(item.getName) == "function" then
				name = item:getName()
			end
			slot.nameLabel.Text = name
			applyRarity(slot, item.Rarity)
		else
			slot.nameLabel.Text = isPending and "SELECT A UNIT..." or "EMPTY"
			applyRarity(slot, nil)
		end

		slot.pendingStroke.Transparency = isPending and 0 or 1
	end

	local function refreshSlotsFromState()
		local pendingSlot = ctx.unitSlots.getPending()
		for i, slot in ipairs(unitSlots) do
			applySlotData(slot, i, ctx.unitSlots.get(i), pendingSlot == i)
		end
	end

	for i = 1, ctx.numUnitSlots do
		local card = theme.new("TextButton", {
			Name = "Unit" .. i,
			AutoButtonColor = false,
			BackgroundColor3 = C.Panel,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Text = "",
			Size = UDim2.fromScale(1, 0.28),
			LayoutOrder = i,
		}, unitBox)
		theme.sharpCorner(card)
		if theme.makeReactive then
			theme.makeReactive(card, { hoverScale = 1.04, ripple = false })
		end

		-- Main outline (constant gradient or animated by fx)
		local st = theme.new("UIStroke", {
			Name = "RarityStroke",
			Color = C.Stroke,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = 0,
		}, card)

		-- Pending-selection highlight (separate so it never fights the rarity look)
		local pendingStroke = theme.new("UIStroke", {
			Name = "PendingStroke",
			Color = C.Hot,
			Thickness = 5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = 1,
		}, card)

		-- Rarity frame image (Common / Uncommon only, if you provide ids)
		local frameImage = theme.new("ImageLabel", {
			Name = "RarityFrame",
			BackgroundTransparency = 1,
			Image = "",
			ScaleType = Enum.ScaleType.Stretch,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0),
			ZIndex = 1,
			Visible = false,
		}, card)

		local nameLabel = theme.label(card, "EMPTY", {
			Position = UDim2.fromScale(0.06, 0.18),
			Size = UDim2.fromScale(0.88, 0.38),
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBlack,
			ZIndex = 2,
		}, 20)
		local rarityLabel = theme.label(card, "", {
			Position = UDim2.fromScale(0.06, 0.6),
			Size = UDim2.fromScale(0.88, 0.22),
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBold,
			ZIndex = 2,
		}, 13)

		local slot = {
			card = card, fxHandle = nil,
			stroke = st, pendingStroke = pendingStroke, frameImage = frameImage,
			rarityLabel = rarityLabel, nameLabel = nameLabel,
			rarity = nil, appliedKey = false,
			data = nil, index = i,
		}
		unitSlots[i] = slot

		-- Clicking a slot takes you to that unit in your inventory (selected,
		-- scrolled into view, details open). An empty slot just opens the
		-- inventory on the Units tab. Unequipping is done from the details.
		card.Activated:Connect(function()
			local current = ctx.unitSlots.get(i)
			ctx.fireRemote("OpenInventory")
			if type(ctx.inventoryFocusUnit) == "function" then
				local id = current and type(current.getId) == "function" and current:getId() or nil
				ctx.inventoryFocusUnit(id)
			else
				manager.open("Inventory")
			end
		end)
	end

	local function seedFromConfig(units)
		units = ctx.asTable(units)
		for i, u in ipairs(units) do
			ctx.unitSlots.set(i, u)
		end
		refreshSlotsFromState()
	end
	seedFromConfig(config.MainUnits)

	local ItemRegistry = require(ReplicatedStorage:WaitForChild("ItemRegistry"))

	ctx.hookRemote("EquippedSlotsUpdate", function(payload)
		if type(payload) ~= "table" then return end

		for i = 1, ctx.numUnitSlots do
			local raw = payload[i]
			if raw then
				local obj = raw
				if type(raw.getClass) ~= "function" then
					obj = ItemRegistry.wrap(raw)
				end
				if obj then
					ctx.unitSlots.set(i, obj)
				else
					ctx.unitSlots.clear(i)
				end
			else
				ctx.unitSlots.clear(i)
			end
		end
		refreshSlotsFromState()
	end)

	ctx.unitSlots.onChanged(refreshSlotsFromState)
end

return MainHUD
