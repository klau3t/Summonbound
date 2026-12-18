-- INVENTORY: tabs, unit counter, EXPAND, sort, card grid, details drawer,
-- feed / equip / sell / expand dialogs. Templates: ItemCard, FeedRow.
local Common = require(script.Parent.Common)

local Inventory = {}

function Inventory.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)

	local frame, content, header = S.menu(screen, "Inventory", "INVENTORY", 1.4)

	-- search box in the header, between the title ribbon and the close button, in
	-- the part of the header that lies inside the window (the top part hangs above it)
	S.textBox(header, "Search", "Search...", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.88, 0.7),
		Size = UDim2.fromScale(0.3, 0.46),
		ZIndex = 14,
	})

	------------------------------------------------------------------
	-- TAB ROW
	------------------------------------------------------------------
	local bar = S.frame(content, "TabRow", { Size = UDim2.fromScale(1, 0.095), ZIndex = 13 })
	S.tabBar(bar, "Tabs", { Size = UDim2.fromScale(0.5, 1), ZIndex = 13 })

	local store = S.frame(bar, "Capacity", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.655, 0.5),
		Size = UDim2.fromScale(0.15, 0.8),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.Store,
		ZIndex = 13,
	})
	S.new("UIStroke", { Name = "Border", Color = C.Cyan, Thickness = 2, Transparency = 0.6,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, store)
	S.text(store, "Label", 'UNITS <font color="#39F3FF">15</font> / 50', {
		RichText = true, ZIndex = 14, TextColor3 = C.Lavender,
	}, "value", 17)
	S.pad(store:FindFirstChild("Label"), 6, 2)

	S.button(bar, "Expand", "EXPAND", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.785, 0.5),
		Size = UDim2.fromScale(0.12, 0.8),
		ZIndex = 13,
	}, S.btnOpts("go", { cut = 10, maxSize = 24, looks = { Maxed = Seq.Dark } }))

	Common.sortControl(S, bar, "Sort", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.2, 0.8),
		ZIndex = 13,
	}, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 1, 6),
		Size = UDim2.new(0.2, 0, 0, 4 * 34 + 12),
		ZIndex = 100,
	})

	------------------------------------------------------------------
	-- CARD GRID
	------------------------------------------------------------------
	S.scroller(content, "Grid", {
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.fromScale(1, 0.88),
		ZIndex = 12,
	}, "grid", { CellSize = UDim2.fromOffset(150, 190), CellPadding = UDim2.fromOffset(14, 14) })
	S.text(content, "Empty", "No items", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.6, 0.07),
		Visible = false,
		ZIndex = 13,
	}, "small", 20)

	------------------------------------------------------------------
	-- DETAILS DRAWER  (slides out of the menu's right edge)
	------------------------------------------------------------------
	local clip = S.frame(frame, "DrawerClip", {
		ClipsDescendants = true,
		Position = UDim2.new(1, 0, 0.04, 0),
		Size = UDim2.new(0.42, 0, 0.92, 0),
		ZIndex = 5,
	})
	local drawer = S.panel(clip, "Drawer", {
		Position = UDim2.new(0, 6, 0, 6),
		Size = UDim2.new(1, -12, 1, -12),
		ZIndex = 5,
	}, { cut = 16, thickness = 3, border = S.seq(C.Cyan, C.Violet, C.Pink) })

	S.button(drawer, "Close", "◀", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.95, 0.015),
		Size = UDim2.fromScale(0.13, 0.05),
		ZIndex = 9,
	}, S.btnOpts("dark", { cut = 6, maxSize = 18 }))

	-- art box: rarity glow behind the picture, rarity line along the bottom
	local art = S.frame(drawer, "Art", {
		Position = UDim2.fromScale(0.06, 0.075),
		Size = UDim2.fromScale(0.88, 0.27),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.Deep,
		ClipsDescendants = true,
		ZIndex = 6,
	})
	S.corner(art, 6)
	local glow = S.frame(art, "Glow", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.Amber,
		ZIndex = 6,
	})
	S.new("UIGradient", { Name = "Shape", Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0.7),
	}) }, glow)
	S.frame(art, "RarityLine", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 3), BackgroundTransparency = 0, BackgroundColor3 = C.Amber, ZIndex = 8,
	})
	S.new("ImageLabel", {
		Name = "Preview", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.88, 0.88),
		Visible = false, ZIndex = 7,
	}, art)
	S.text(art, "Placeholder", "?", {
		Position = UDim2.fromScale(0.1, 0.08), Size = UDim2.fromScale(0.8, 0.84), ZIndex = 7,
	}, "glow", 96)
	S.button(art, "Favorite", "☆", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.97, 0.04),
		Size = UDim2.fromScale(0.14, 0.22),
		Visible = false,
		ZIndex = 9,
	}, S.btnOpts("dark", { cut = 0, corner = 6, maxSize = 26, font = "Black",
		looks = { On = Seq.Quest }, textColor = C.Lavender }))

	S.text(drawer, "Class", "UNIT", {
		Position = UDim2.fromScale(0.06, 0.352), Size = UDim2.fromScale(0.88, 0.028),
		TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Lavender, ZIndex = 6,
	}, "label", 14)
	S.text(drawer, "ItemName", "No item selected", {
		Position = UDim2.fromScale(0.06, 0.38), Size = UDim2.fromScale(0.88, 0.06),
		TextWrapped = true, ZIndex = 6,
	}, "title", 38)

	-- rarity chip (gold gradient, dark text)
	local chip = S.frame(drawer, "Rarity", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.445),
		Size = UDim2.fromScale(0.46, 0.034),
		BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 6,
	})
	S.cutGradient(chip, 6, Seq.Quest).Name = "Colors"
	S.text(chip, "Label", "LEGENDARY", { TextColor3 = C.Plum, ZIndex = 7 }, "label", 16)

	Common.xpBar(S, drawer, "XPBar", {
		Position = UDim2.fromScale(0.06, 0.495),
		Size = UDim2.fromScale(0.88, 0.03),
		ZIndex = 6,
	})

	-- stat rows: KEY ............ VALUE
	local stats = S.frame(drawer, "Stats", {
		Position = UDim2.fromScale(0.06, 0.54),
		Size = UDim2.fromScale(0.88, 0.205),
		ZIndex = 6,
	})
	S.list(stats, UDim.new(0, 4))
	for i = 1, 6 do
		local row = S.frame(stats, "Stat" .. i, {
			Size = UDim2.fromScale(1, 0.15),
			BackgroundTransparency = 0,
			BackgroundColor3 = C.Store,
			LayoutOrder = i,
			Visible = i <= 3,
			ZIndex = 6,
		})
		S.new("UIStroke", { Color = C.Violet, Thickness = 1, Transparency = 0.6,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
		S.text(row, "Key", "POWER", {
			Position = UDim2.fromScale(0.04, 0), Size = UDim2.fromScale(0.5, 1),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
		}, "label", 16)
		S.text(row, "Value", "3,560", {
			Position = UDim2.fromScale(0.46, 0), Size = UDim2.fromScale(0.5, 1),
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7,
		}, "value", 15)
	end

	S.text(drawer, "Description", "", {
		Position = UDim2.fromScale(0.06, 0.755), Size = UDim2.fromScale(0.88, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, ZIndex = 6,
	}, "small", 13)

	-- actions: FEED | EQUIP / INSPECT | SELL  (or USE for items)
	local actions = S.frame(drawer, "Actions", {
		Position = UDim2.fromScale(0.06, 0.825),
		Size = UDim2.fromScale(0.88, 0.16),
		ZIndex = 6,
	})
	S.new("UIGridLayout", {
		CellSize = UDim2.fromScale(0.485, 0.46),
		CellPadding = UDim2.fromScale(0.03, 0.08),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, actions)
	local acts = {
		{ "FeedBtn", "FEED", S.btnOpts("go", {}) },
		{ "EquipBtn", "EQUIP", { fill = Seq.Cool, looks = { Unequip = Seq.Hot } } },
		{ "InspectBtn", "INSPECT", S.btnOpts("purple", {}) },
		{ "SellBtn", "SELL", S.btnOpts("stop", {}) },
		{ "ActionBtn", "USE", S.btnOpts("primary", {}) },
	}
	for i, a in ipairs(acts) do
		local o = a[3]
		o.cut = 10
		o.maxSize = 28
		S.button(actions, a[1], a[2], { LayoutOrder = i, Visible = i <= 4, ZIndex = 7 }, o)
	end

	------------------------------------------------------------------
	-- POP-UPS (centred over a dimmed menu)
	------------------------------------------------------------------
	S.frame(content, "ModalDim", {
		BackgroundTransparency = 0.35,
		BackgroundColor3 = C.Black,
		Active = true,
		Visible = false,
		ZIndex = 30,
	})

	-- FEED PICKER
	local feed = Common.dialog(S, content, "FeedPicker", "FEED", UDim2.fromScale(0.62, 0.96), 31)
	Common.sortControl(S, feed, "FeedSort", {
		Position = UDim2.fromScale(0.3, 0.035), Size = UDim2.fromScale(0.3, 0.07), ZIndex = 33,
	}, {
		Position = UDim2.fromScale(0.3, 0.11), Size = UDim2.new(0.3, 0, 0, 4 * 34 + 12), ZIndex = 60,
	})
	S.button(feed, "SelectAll", "SELECT ALL", {
		Position = UDim2.fromScale(0.62, 0.035), Size = UDim2.fromScale(0.22, 0.07), ZIndex = 33,
	}, S.btnOpts("dark", { cut = 8, maxSize = 16 }))
	S.button(feed, "Cancel", "✕", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.96, 0.035), Size = UDim2.fromScale(0.09, 0.07), ZIndex = 33,
	}, S.btnOpts("stop", { cut = 6, maxSize = 22, font = "Black" }))
	S.text(feed, "Target", "Target:", {
		Position = UDim2.fromScale(0.06, 0.13), Size = UDim2.fromScale(0.88, 0.045),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
	}, "body", 15)
	S.text(feed, "Summary", "0 selected  •  0 XP", {
		Position = UDim2.fromScale(0.06, 0.18), Size = UDim2.fromScale(0.88, 0.045),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Cyan, ZIndex = 32,
	}, "head", 18)
	S.scroller(feed, "List", {
		Position = UDim2.fromScale(0.05, 0.24), Size = UDim2.fromScale(0.9, 0.63), ZIndex = 32,
	})
	S.button(feed, "Confirm", "FEED SELECTED", {
		Position = UDim2.fromScale(0.05, 0.89), Size = UDim2.fromScale(0.9, 0.08), ZIndex = 33,
	}, S.btnOpts("go", { cut = 12, maxSize = 26 }))

	-- SLOT PICKER (equip)
	local slotPicker = Common.dialog(S, content, "SlotPicker", "EQUIP  —  PICK A SLOT", UDim2.fromScale(0.5, 0.7), 31)
	S.text(slotPicker, "Target", "Target:", {
		Position = UDim2.fromScale(0.06, 0.17), Size = UDim2.fromScale(0.88, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
	}, "body", 15)
	S.button(slotPicker, "Cancel", "✕", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.96, 0.035), Size = UDim2.fromScale(0.11, 0.1), ZIndex = 33,
	}, S.btnOpts("stop", { cut = 6, maxSize = 22, font = "Black" }))
	S.scroller(slotPicker, "List", {
		Position = UDim2.fromScale(0.05, 0.26), Size = UDim2.fromScale(0.9, 0.7), ZIndex = 32,
	})

	-- SELL CONFIRMATION
	local sell = Common.dialog(S, content, "SellDialog", "SELL UNIT", UDim2.fromScale(0.44, 0.52), 31)
	S.text(sell, "ItemName", "", {
		Position = UDim2.fromScale(0.06, 0.22), Size = UDim2.fromScale(0.88, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
	}, "name", 22)
	S.text(sell, "Price", "Sell for 0 Coins", {
		Position = UDim2.fromScale(0.06, 0.35), Size = UDim2.fromScale(0.88, 0.17),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 32,
	}, "head", 30)
	S.text(sell, "Warning", "This action cannot be undone.", {
		Position = UDim2.fromScale(0.06, 0.56), Size = UDim2.fromScale(0.88, 0.09),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Red, ZIndex = 32,
	}, "body", 15)
	S.button(sell, "Cancel", "CANCEL", {
		Position = UDim2.fromScale(0.06, 0.76), Size = UDim2.fromScale(0.42, 0.16), ZIndex = 32,
	}, S.btnOpts("dark", { maxSize = 24 }))
	S.button(sell, "Confirm", "SELL", {
		Position = UDim2.fromScale(0.52, 0.76), Size = UDim2.fromScale(0.42, 0.16), ZIndex = 32,
	}, S.btnOpts("stop", { maxSize = 24 }))

	-- EXPAND STORAGE
	local expand = Common.dialog(S, content, "ExpandDialog", "EXPAND STORAGE", UDim2.fromScale(0.44, 0.5), 31)
	S.text(expand, "Info", "+10 unit slots", {
		Position = UDim2.fromScale(0.06, 0.24), Size = UDim2.fromScale(0.88, 0.14),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
	}, "body", 20)
	S.text(expand, "Cost", "0 GEMS", {
		Position = UDim2.fromScale(0.06, 0.42), Size = UDim2.fromScale(0.88, 0.16),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Cyan, ZIndex = 32,
	}, "head", 30)
	S.button(expand, "Cancel", "CANCEL", {
		Position = UDim2.fromScale(0.06, 0.74), Size = UDim2.fromScale(0.42, 0.18), ZIndex = 32,
	}, S.btnOpts("dark", { maxSize = 24 }))
	S.button(expand, "Confirm", "EXPAND", {
		Position = UDim2.fromScale(0.52, 0.74), Size = UDim2.fromScale(0.42, 0.18), ZIndex = 32,
	}, S.btnOpts("go", { maxSize = 24 }))

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- ITEM CARD (inventory + trait altar grids)
	local card = S.new("TextButton", {
		Name = "ItemCard",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(150, 190),
		ZIndex = 1,
	}, templates)
	local fill = S.frame(card, "Fill", { BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 1 })
	S.corner(fill, 6)
	S.new("UIGradient", { Name = "Colors", Color = S.seq(C.Row1, C.Deep), Rotation = 80 }, fill)
	local cglow = S.frame(card, "Glow", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04),
		Size = UDim2.fromScale(0.9, 0.62), BackgroundTransparency = 0, BackgroundColor3 = C.Amber, ZIndex = 1,
	})
	S.corner(cglow, 40)
	S.new("UIGradient", { Name = "Shape", Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(1, 1),
	}) }, cglow)
	local rs = S.new("UIStroke", {
		Name = "RarityStroke", Color = S.White, Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter,
	}, card)
	S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Yellow, C.Amber), Rotation = 90 }, rs)
	local sel = S.frame(card, "SelectedRing", {
		Position = UDim2.new(0, -5, 0, -5), Size = UDim2.new(1, 10, 1, 10), Visible = false, ZIndex = 1,
	})
	S.corner(sel, 9)
	S.new("UIStroke", { Color = C.Cyan, Thickness = 3, Transparency = 0.2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sel)
	S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.12, 0.1), Size = UDim2.fromScale(0.76, 0.55), Visible = false, ZIndex = 2,
	}, card)
	S.text(card, "Initial", "F", {
		Position = UDim2.fromScale(0.15, 0.12), Size = UDim2.fromScale(0.7, 0.5), ZIndex = 2,
		TextTransparency = 0.15,
	}, "glow", 72)
	local lvl = S.frame(card, "Level", {
		Position = UDim2.new(0, 6, 0, 6), Size = UDim2.fromScale(0.38, 0.13),
		BackgroundTransparency = 0.35, BackgroundColor3 = C.Black, ZIndex = 3,
	})
	S.cutGradient(lvl, 6).Name = "Shape"
	S.text(lvl, "Label", "LV 42", { ZIndex = 4 }, "head", 18)
	S.text(card, "ItemName", "Flame Ronin", {
		Position = UDim2.fromScale(0.05, 0.69), Size = UDim2.fromScale(0.9, 0.13),
		ZIndex = 3,
	}, "name", 17)
	S.text(card, "RarityText", "LEGENDARY", {
		Position = UDim2.fromScale(0.05, 0.83), Size = UDim2.fromScale(0.9, 0.11),
		TextColor3 = C.Yellow, ZIndex = 3,
	}, "label", 18)
	local eq = S.frame(card, "Equipped", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromScale(0.22, 0.22), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundTransparency = 0, BackgroundColor3 = C.Green, Rotation = 45, Visible = false, ZIndex = 3,
	})
	S.corner(eq, 3)
	S.text(eq, "Check", "✓", { Rotation = -45, TextColor3 = C.DarkInk, ZIndex = 4 }, "value", 18)
	S.reactive(card, 0)

	-- FEED ROW (feed picker list)
	local row = S.button(templates, "FeedRow", "", { Size = UDim2.new(1, 0, 0, 56) }, {
		fill = Seq.Row, selected = S.seq(Color3.fromRGB(70, 60, 20), Color3.fromRGB(40, 32, 12)),
		cut = 0, corner = 6, textStroke = false,
	})
	local rstroke = S.new("UIStroke", { Name = "RarityStroke", Color = C.Violet, Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
	S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Violet, C.Violet), Rotation = 90 }, rstroke)
	local box = S.frame(row, "Checkbox", {
		Position = UDim2.new(0, 10, 0.5, -12), Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 0, BackgroundColor3 = C.Deep, ZIndex = 3,
	})
	S.corner(box, 4)
	S.new("UIStroke", { Color = C.Cyan, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	S.text(box, "Check", "", { TextColor3 = C.Green, ZIndex = 4 }, "value", 20)
	S.text(row, "ItemName", "[Unit] Name", {
		Position = UDim2.new(0, 44, 0, 5), Size = UDim2.new(1, -150, 0.48, 0),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, "name", 17)
	S.text(row, "RarityText", "RARE", {
		Position = UDim2.new(0, 44, 0.52, 0), Size = UDim2.new(1, -150, 0.4, 0),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, "label", 14)
	S.text(row, "Favorite", "★ FAVORITE", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.3, 0), Size = UDim2.new(0, 100, 0.34, 0),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Yellow, Visible = false, ZIndex = 3,
	}, "label", 14)
	S.text(row, "XP", "+0 XP", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 96, 0.36, 0),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Yellow, ZIndex = 3,
	}, "head", 18)
end

return Inventory
