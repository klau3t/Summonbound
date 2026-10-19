--[[
	MainHUD  -  ModuleScript  (GameMenus/Menus)

	Nav buttons, currency display, inventory button, unit slots.
	Manga look: paper buttons with ink badges, currency rows with yellow value
	boxes, a red tilted INVENTORY button and a yellow inked UNITS header.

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
	local INK     = C.Ink or C.Outline
	local WHITE   = Color3.new(1, 1, 1)
	local hud     = ctx.hud
	local player  = ctx.player
	local manager = ctx.manager
	local config  = ctx.config

	------------------------------------------------------------------
	-- LEFT NAV  (paper buttons, ink icon badge, Luckiest Guy lettering)
	------------------------------------------------------------------
	local nav = theme.new("Frame", {
		Name = "Nav",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.012, 0.48),
		Size = UDim2.fromScale(0.11, 0.38),
	}, hud)
	theme.new("UIListLayout", {
		Padding = UDim.new(0.045, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}, nav)
	theme.new("UISizeConstraint", { MaxSize = Vector2.new(200, 320) }, nav)

	local navItems = {
		{ text = "PLAY",     icon = "▶", menu = "Play", color = C.Hot },
		{ text = "PARTY",    icon = "✦", menu = "Party" },
		{ text = "TELEPORT", icon = "◎", menu = "Teleport" },
		{ text = "QUESTS",   icon = "!", menu = "Quest" },
	}
	for i, item in ipairs(navItems) do
		local b = theme.button(nav, "", {
			Name = item.text,
			Size = UDim2.fromScale(1, 0.21),
			LayoutOrder = i,
			BackgroundColor3 = item.color or C.Panel,
			Shadow = 6,
		}, 22)
		-- round ink badge with a white glyph
		local badge = theme.new("Frame", {
			Name = "Badge",
			BackgroundColor3 = INK,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromScale(0.78, 0.78),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 3,
		}, b)
		theme.new("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
		local glyph = theme.label(badge, item.icon, {
			Name = "Glyph",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.62, 0.62),
			TextColor3 = WHITE,
			ZIndex = 4,
		}, 22)
		glyph:SetAttribute("InkNever", true)
		theme.refreshInk(glyph)

		local label = theme.label(b, item.text, {
			Name = "Label",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.3, 0.54),
			Size = UDim2.fromScale(0.7, 0.62),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.Text,
			Font = theme.Fonts.Nav,
			ZIndex = 3,
		}, 24)
		label:SetAttribute("InkNever", true)
		theme.refreshInk(label)

		b.Activated:Connect(function()
			manager.toggle(item.menu)
		end)
	end

	------------------------------------------------------------------
	-- CURRENCIES  (paper rows, yellow value boxes)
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
		Padding = UDim.new(0.07, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}, stats)
	theme.new("UISizeConstraint", { MaxSize = Vector2.new(280, 170) }, stats)

	local rowHeight = (1 - 0.07 * math.max(#currencies - 1, 0)) / math.max(#currencies, 1)
	rowHeight = math.min(rowHeight, 0.29)
	for i, c in ipairs(currencies) do
		local cname = tostring(c.Name or "?")
		local row = theme.panel(stats, {
			Name = cname,
			Size = UDim2.fromScale(1, rowHeight), LayoutOrder = i,
			Shadow = 5,
		})
		row.BackgroundColor3 = C.Panel

		theme.label(row, string.upper(cname), {
			Name = "CurrencyName",
			Position = UDim2.fromScale(0.05, 0.14),
			Size = UDim2.fromScale(0.36, 0.72),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.Text,
			Font = theme.Fonts.Title,
		}, 22)

		-- yellow value box
		local box = theme.new("Frame", {
			Name = "ValueBox",
			BackgroundColor3 = C.Hot,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.82, 0.5),
			Size = UDim2.fromScale(0.42, 0.7),
			ZIndex = 2,
		}, row)
		theme.outline(box, 2)
		local value = theme.label(box, "0", {
			Name = "Value",
			Position = UDim2.fromScale(0.06, 0.04),
			Size = UDim2.fromScale(0.88, 0.92),
			TextColor3 = C.Text,
			Font = theme.Fonts.Title,
			ZIndex = 3,
		}, 26)
		value:SetAttribute("InkNever", true)
		theme.refreshInk(value)

		-- Currency icon at the end of the row.
		-- Uses c.Icon from MenuConfig.Currencies (which reads AssetIds.Currencies) if set,
		-- otherwise c.Emoji, otherwise a built-in emoji for known currencies.
		local iconHolder = theme.new("Frame", {
			Name = "CurrencyIcon",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.985, 0.5),
			Size = UDim2.fromScale(0.15, 0.92),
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
	-- INVENTORY BUTTON  (red, tilted, inked white lettering)
	------------------------------------------------------------------
	local inv = theme.button(hud, "INVENTORY", {
		Name = "InventoryButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.975),
		Size = UDim2.fromScale(0.14, 0.075),
		BackgroundColor3 = C.Accent,
		Rotation = -2,
		Font = theme.Fonts.Title,
		Shadow = 6,
	}, 40)
	local invInk = inv:FindFirstChild("InkStroke")
	if invInk then invInk.Thickness = 4 end
	inv:SetAttribute("InkThickness", 2.5)
	theme.refreshInk(inv)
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
		Padding = UDim.new(0.035, 0), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, unitBox)
	theme.new("UISizeConstraint", { MaxSize = Vector2.new(240, 440) }, unitBox)
	-- yellow comic header, tilted, with an ink drop shadow
	theme.titleText(unitBox, "UNITS", {
		name = "UnitsHeader",
		size = UDim2.fromScale(0.62, 0.1),
		rotation = -3,
		color = C.Hot,
		depth = 4,
		ink = 3,
		maxSize = 40,
	}).LayoutOrder = 0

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
			slot.stroke.Color = INK
			slot.rarityLabel.Text = "EQUIP A UNIT"
			slot.rarityLabel.TextColor3 = WHITE
			if slot.dots then slot.dots.ImageColor3 = INK end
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

		-- Constant label color: bright end of the rarity gradient (it sits on
		-- the black tag, so light colours read best)
		local labelColor
		if colors then
			labelColor = (#colors <= 2) and colors[1] or Color3.new(1, 1, 1)
		else
			labelColor = ctx.rarityColor(rarity) or C.SubText
		end
		slot.rarityLabel.TextColor3 = labelColor
		if slot.dots then slot.dots.ImageColor3 = ctx.rarityColor(rarity) or labelColor end
		slot.rarityText = string.upper(tostring(rarity))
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
			local level = type(item.getLevel) == "function" and item:getLevel() or nil
			slot.rarityLabel.Text = (level and ("LV " .. tostring(level) .. "  ·  ") or "") .. (slot.rarityText or "")
		else
			slot.nameLabel.Text = isPending and "SELECT A UNIT..." or "EMPTY"
			applyRarity(slot, nil)
		end
		slot.plus.Visible = item == nil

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
			BorderSizePixel = 0,
			Text = "",
			Size = UDim2.fromScale(1, 0.28),
			LayoutOrder = i,
		}, unitBox)
		theme.sharpCorner(card)
		if theme.makeReactive then
			theme.makeReactive(card, { hoverScale = 1.04, ripple = false, tilt = -1.5 })
		end

		-- Main outline (constant gradient or animated by fx), wrapped in a thin
		-- ink rim, then a hard comic shadow
		local st = theme.new("UIStroke", {
			Name = "RarityStroke",
			Color = C.Stroke,
			Thickness = 4,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Miter,
			Transparency = 0,
		}, card)
		local rim = theme.new("Frame", { Name = "InkRim", BackgroundTransparency = 1, ZIndex = 1 })
		theme.new("UIStroke", {
			Color = INK, Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Miter,
		}, rim)
		theme.deco(card, rim, { l = -4, t = -4, r = 4, b = 4 })
		theme.shadow(card, 6, INK, 6)

		-- Pending-selection highlight: a yellow ring outside the ink rim
		-- (separate so it never fights the rarity look)
		local pendingRing = theme.new("Frame", { Name = "PendingRing", BackgroundTransparency = 1, ZIndex = 1 })
		local pendingStroke = theme.new("UIStroke", {
			Name = "PendingStroke",
			Color = C.Hot,
			Thickness = 5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Miter,
			Transparency = 1,
		}, pendingRing)
		theme.deco(card, pendingRing, { l = -6, t = -6, r = 6, b = 6 })

		-- rarity-tinted screentone (needs AssetIds.UI.Halftone)
		local dots = theme.halftone(card, { tile = 22, transparency = 0.55, zIndex = 1 })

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
			Position = UDim2.fromScale(0.07, 0.14),
			Size = UDim2.fromScale(0.86, 0.42),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.Text,
			Font = theme.Fonts.Title,
			ZIndex = 2,
		}, 26)
		nameLabel:SetAttribute("InkNever", true)
		theme.refreshInk(nameLabel)

		-- black tag: "LV 42  ·  LEGENDARY" in the rarity colour
		local tag, rarityLabel = theme.tag(card, "", WHITE, {
			Name = "RarityTag",
			Position = UDim2.fromScale(0.07, 0.62),
			Size = UDim2.fromScale(0.86, 0.22),
			ZIndex = 2,
		}, 13)
		rarityLabel.TextXAlignment = Enum.TextXAlignment.Left

		-- big ink "+" on empty slots
		local plus = theme.label(card, "+", {
			Name = "Plus",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.95, 0.36),
			Size = UDim2.fromScale(0.3, 0.5),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = C.Text,
			Font = theme.Fonts.Title,
			ZIndex = 2,
		}, 40)
		plus:SetAttribute("InkNever", true)
		theme.refreshInk(plus)

		local slot = {
			card = card, fxHandle = nil,
			stroke = st, pendingStroke = pendingStroke, frameImage = frameImage,
			rarityLabel = rarityLabel, nameLabel = nameLabel, tag = tag, plus = plus, dots = dots,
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
