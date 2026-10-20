-- HUD: nav buttons (left), currencies (bottom-left), INVENTORY (bottom), unit slots (right)
local HUD = {}

function HUD.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local hud = S.frame(screen, "HUD", { ZIndex = 1 })

	------------------------------------------------------------------
	-- NAV
	------------------------------------------------------------------
	local nav = S.frame(hud, "Nav", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.012, 0.48),
		Size = UDim2.fromScale(0.115, 0.38),
	})
	S.list(nav, UDim.new(0.045, 0))
	S.new("UISizeConstraint", { MaxSize = Vector2.new(210, 320) }, nav)

	local items = {
		{ "Play", "PLAY", "▶", Seq.Play },
		{ "Party", "PARTY", "♥", Seq.Party },
		{ "Teleport", "TELEPORT", "◎", Seq.Warp },
		{ "Quests", "QUESTS", "!", Seq.Quest },
	}
	for i, it in ipairs(items) do
		local b = S.button(nav, it[1], it[2], {
			Size = UDim2.fromScale(1, 0.215),
			LayoutOrder = i,
		}, {
			fill = Seq.Row, border = Seq.Neon, cut = 12, thickness = 2.5,
			align = Enum.TextXAlignment.Left, maxSize = 30, padX = 0,
			textStroke = C.Black, textStrokeThickness = 2, textStrokeT = 0,
		})
		local label = b:FindFirstChild("Label")
		label.Position = UDim2.fromScale(0.36, 0)
		label.Size = UDim2.fromScale(0.62, 1)
		S.badge(b, "Icon", it[3], it[4], {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromScale(0.66, 0.66),
			ZIndex = 3,
		})
	end

	------------------------------------------------------------------
	-- CURRENCIES  (one row per currency; the game clones the template for
	-- any currency added to MenuConfig later)
	------------------------------------------------------------------
	local stats = S.frame(hud, "Currencies", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0.012, 0.985),
		Size = UDim2.fromScale(0.16, 0.19),
	})
	S.list(stats, UDim.new(0.07, 0))
	S.new("UISizeConstraint", { MaxSize = Vector2.new(290, 175) }, stats)

	local function currencyRow(parent, name, order)
		local row = S.panel(parent, name, {
			Size = UDim2.fromScale(1, 0.29),
			LayoutOrder = order or 0,
		}, { fill = Seq.Row, cut = 10, thickness = 2.5 })
		S.text(row, "CurrencyName", string.upper(name), {
			Position = UDim2.fromScale(0.07, 0.18),
			Size = UDim2.fromScale(0.34, 0.64),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, "label", 20)
		local value = S.text(row, "Value", "0", {
			Position = UDim2.fromScale(0.36, 0.1),
			Size = UDim2.fromScale(0.44, 0.8),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		}, "value", 28)
		S.new("UIStroke", {
			Name = "Glow", Color = C.Cyan, Thickness = 2, Transparency = 0.7,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}, value)
		local icon = S.frame(row, "Icon", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.97, 0.5),
			Size = UDim2.fromScale(0.15, 0.86),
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
	local tmpl = currencyRow(templates, "CurrencyRow", 0)
	tmpl.Size = UDim2.new(0, 280, 0, 50)

	------------------------------------------------------------------
	-- INVENTORY BUTTON
	------------------------------------------------------------------
	local inv = S.button(hud, "InventoryButton", "INVENTORY", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.975),
		Size = UDim2.fromScale(0.14, 0.075),
	}, {
		fill = Seq.Hot, border = Seq.Gold, cut = 16, thickness = 3,
		maxSize = 38, textStroke = C.Plum, textStrokeThickness = 2.5, textStrokeT = 0,
	})
	S.new("UISizeConstraint", { MaxSize = Vector2.new(270, 64), MinSize = Vector2.new(110, 36) }, inv)
	local invLabel = inv:FindFirstChild("Label")
	invLabel.Text = "🛍  INVENTORY"

	------------------------------------------------------------------
	-- UNIT SLOTS
	------------------------------------------------------------------
	local units = S.frame(hud, "Units", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.988, 0.5),
		Size = UDim2.fromScale(0.13, 0.55),
	})
	S.list(units, UDim.new(0.03, 0), { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	S.new("UISizeConstraint", { MaxSize = Vector2.new(250, 450) }, units)
	S.text(units, "Header", "UNITS", {
		Size = UDim2.fromScale(1, 0.1),
		LayoutOrder = 0,
	}, "glow", 38)

	for i = 1, 3 do
		local slot = S.new("TextButton", {
			Name = "Slot" .. i,
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 0.28),
			LayoutOrder = i,
		}, units)
		local fill = S.frame(slot, "Fill", { BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 1 })
		S.new("UIGradient", { Name = "Colors", Color = Seq.Panel, Rotation = 30 }, fill)
		S.corner(fill, 6)
		S.reactive(slot, 0)
		-- the rarity border: the game recolours it per unit (or animates it)
		local st = S.new("UIStroke", {
			Name = "RarityStroke", Color = C.Cyan, Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter,
		}, slot)
		S.new("UIGradient", { Name = "RarityGradient", Color = Seq.Cool, Rotation = 45 }, st)
		-- glow on the left in the rarity colour
		local glow = S.frame(slot, "Glow", {
			BackgroundTransparency = 0, BackgroundColor3 = C.Cyan,
			Size = UDim2.fromScale(0.6, 1), ZIndex = 1,
		})
		S.corner(glow, 6)
		S.new("UIGradient", { Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1),
		}) }, glow)
		-- pending-selection ring (shown while choosing a slot)
		local ring = S.frame(slot, "PendingRing", {
			Position = UDim2.new(0, -6, 0, -6), Size = UDim2.new(1, 12, 1, 12), ZIndex = 1,
			Visible = false,
		})
		S.corner(ring, 8)
		S.new("UIStroke", { Color = C.Yellow, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
		-- frame image for Common / Uncommon (MenuConfig.RarityFrames)
		S.new("ImageLabel", {
			Name = "RarityFrame", BackgroundTransparency = 1, Image = "",
			Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false,
		}, slot)
		S.text(slot, "UnitName", "EMPTY", {
			Position = UDim2.fromScale(0.08, 0.16),
			Size = UDim2.fromScale(0.84, 0.4),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
		}, "name", 22)
		S.text(slot, "Sub", "EQUIP A UNIT", {
			Position = UDim2.fromScale(0.08, 0.6),
			Size = UDim2.fromScale(0.84, 0.24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.Lavender,
			ZIndex = 3,
		}, "label", 18)
		S.text(slot, "Plus", "+", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.95, 0.4),
			Size = UDim2.fromScale(0.25, 0.55),
			TextColor3 = C.Cyan,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
		}, "head", 44)
	end
end

return HUD
