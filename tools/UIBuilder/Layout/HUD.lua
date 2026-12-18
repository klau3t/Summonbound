-- HUD: currency pills (top centre), menu tiles 2 x 2 + INVENTORY bar (left middle,
-- clear of the thumbstick), unit hotbar of square cards (bottom centre).
local HUD = {}

function HUD.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local hud = S.frame(screen, "HUD", { ZIndex = 1 })

	------------------------------------------------------------------
	-- NAV  (2 x 2 tiles: picture on top, name across the bottom)
	------------------------------------------------------------------
	-- Nav ends at 60% height and the INVENTORY bar starts there: both have the same
	-- width (0.16 of the screen, 110..250 px), so they line up on every screen
	local nav = S.frame(hud, "Nav", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0.012, 0.6),
		Size = UDim2.fromScale(0.16, 0.4), -- tall box: the square is sized by the width
	})
	S.new("UIAspectRatioConstraint", { AspectRatio = 1 }, nav)
	S.new("UISizeConstraint", { MaxSize = Vector2.new(250, 250), MinSize = Vector2.new(110, 110) }, nav)
	S.new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -5, 0.5, -5),
		CellPadding = UDim2.fromOffset(10, 10),
		FillDirectionMaxCells = 2,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, nav)

	local items = {
		{ "Play", "PLAY", "▶", Seq.Play },
		{ "Party", "PARTY", "♥", Seq.Party },
		{ "Teleport", "WARP", "◎", Seq.Warp },
		{ "Quests", "QUESTS", "!", Seq.Quest },
	}
	for i, it in ipairs(items) do
		local b = S.button(nav, it[1], it[2], { LayoutOrder = i }, {
			fill = it[4], corner = 16, maxSize = 22, padX = 2, padY = 0,
		})
		local label = b:FindFirstChild("Label")
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.new(0.5, 0, 1, -6)
		label.Size = UDim2.fromScale(1, 0.3)
		local icon = S.badge(b, "Icon", it[3], it[4], {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.4),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Size = UDim2.fromScale(0.76, 0.76), -- big picture; the name overlaps its bottom edge
			ZIndex = b.ZIndex + 1,
		})
		label.ZIndex = icon.ZIndex + 2 -- over the picture MainHUD puts in the Icon
	end

	------------------------------------------------------------------
	-- INVENTORY BUTTON  (wide bar under the tiles)
	------------------------------------------------------------------
	local inv = S.button(hud, "InventoryButton", "INVENTORY", {
		Position = UDim2.new(0.012, 0, 0.6, 10),
		Size = UDim2.fromScale(0.16, 0.085),
	}, { fill = Seq.Hot, corner = 14, maxSize = 26, padX = 8 })
	S.new("UISizeConstraint", { MaxSize = Vector2.new(250, 62), MinSize = Vector2.new(110, 44) }, inv)

	------------------------------------------------------------------
	-- CURRENCIES  (pills; the icon sticks out of the pill's left end)
	------------------------------------------------------------------
	local stats = S.frame(hud, "Currencies", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.55, 0, 0, 14), -- a bit right of centre: Roblox's buttons sit top-left
		Size = UDim2.fromScale(0.46, 0.065),
	})
	-- min 260 px keeps it clear of Roblox's top-left buttons on a phone
	S.new("UISizeConstraint", { MaxSize = Vector2.new(660, 50), MinSize = Vector2.new(260, 34) }, stats)
	S.list(stats, UDim.new(0.04, 0), {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})

	local function currencyRow(parent, name, order)
		local row = S.panel(parent, name, {
			Size = UDim2.fromScale(0.3, 0.8),
			LayoutOrder = order or 0,
		}, { fill = S.seq(C.Navy2, C.Deep), corner = 100, thickness = 3 })
		S.text(row, "CurrencyName", string.upper(name), {
			Visible = false,
		}, "label", 14)
		S.text(row, "Value", "0", {
			Position = UDim2.fromScale(0.3, 0.12),
			Size = UDim2.fromScale(0.64, 0.76),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, "value", 26)
		local icon = S.frame(row, "Icon", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.08, 0.5),
			Size = UDim2.fromScale(1.45, 1.45),
			ZIndex = 3,
		})
		S.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, icon)
		S.new("ImageLabel", {
			Name = "Image", BackgroundTransparency = 1, Image = "",
			ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1), ZIndex = 3,
		}, icon)
		S.text(icon, "Emoji", "◆", { ZIndex = 3 }, "value", 28)
		return row
	end

	local emoji = { Gems = "💎", Coins = "🪙", Tickets = "🎟️" }
	for i, c in ipairs(env.config.Currencies or {}) do
		local row = currencyRow(stats, tostring(c.Name), i)
		row.Icon.Emoji.Text = emoji[c.Name] or "◆"
	end
	currencyRow(templates, "CurrencyRow", 0)

	------------------------------------------------------------------
	-- UNIT HOTBAR  (square cards; rarity outline + glow from the bottom)
	------------------------------------------------------------------
	local units = S.frame(hud, "Units", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromScale(0.3, 0.17),
	})
	S.new("UIAspectRatioConstraint", { AspectRatio = 3.3 }, units)
	S.new("UISizeConstraint", { MaxSize = Vector2.new(420, 128), MinSize = Vector2.new(200, 62) }, units)
	S.list(units, UDim.new(0.025, 0), {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	})

	for i = 1, 3 do
		local slot = S.new("TextButton", {
			Name = "Slot" .. i,
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Size = UDim2.fromScale(1, 1),
			LayoutOrder = i,
		}, units)
		local fill = S.frame(slot, "Fill", { BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 1 })
		S.new("UIGradient", { Name = "Colors", Color = Seq.Panel, Rotation = 90 }, fill)
		S.corner(fill, 14)
		S.corner(slot, 14)
		S.reactive(slot, 14)
		-- the rarity border: the game recolours it per unit (or animates it)
		local st = S.new("UIStroke", {
			Name = "RarityStroke", Color = S.White, Thickness = 3.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
		}, slot)
		S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Plum, C.Plum), Rotation = 45 }, st)
		-- glow rising from the bottom in the rarity colour
		local glow = S.frame(slot, "Glow", {
			BackgroundTransparency = 0, BackgroundColor3 = C.Violet, ZIndex = 1,
		})
		S.corner(glow, 14)
		S.new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 1),
		}) }, glow)
		-- pending-selection ring (shown while choosing a slot)
		local ring = S.frame(slot, "PendingRing", {
			Position = UDim2.new(0, -6, 0, -6), Size = UDim2.new(1, 12, 1, 12), ZIndex = 1,
			Visible = false,
		})
		S.corner(ring, 18)
		S.new("UIStroke", { Color = C.Yellow, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
		-- frame image for Common / Uncommon (MenuConfig.RarityFrames)
		S.new("ImageLabel", {
			Name = "RarityFrame", BackgroundTransparency = 1, Image = "",
			Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false,
		}, slot)
		S.text(slot, "Plus", "+", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.38),
			Size = UDim2.fromScale(0.5, 0.5),
			TextColor3 = C.Yellow,
			ZIndex = 3,
		}, "head", 60)
		S.text(slot, "UnitName", "EMPTY", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.64),
			Size = UDim2.fromScale(0.9, 0.18),
			ZIndex = 3,
		}, "name", 18)
		S.text(slot, "Sub", "EQUIP A UNIT", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.82),
			Size = UDim2.fromScale(0.9, 0.12),
			TextColor3 = C.Lavender,
			ZIndex = 3,
		}, "small", 12)
	end
end

return HUD
