-- Shared pieces several menus use: templates (Tab, ListButton, EmptyText) and
-- builders for a sort control and a dialog box.
local Common = {}

local built = false

function Common.templates(S, templates)
	if built then return end
	built = true
	local C, Seq = S.C, S.Seq

	-- tab button: dark, cyan -> violet when selected
	Common.tab(S, templates, "Tab", "TAB", { Size = UDim2.fromOffset(150, 44) })

	-- a full-width list row button (teleports, stages, equip slots...)
	S.button(templates, "ListButton", "ROW", { Size = UDim2.new(1, 0, 0, 56) }, {
		fill = Seq.Row, border = Seq.Neon, selected = Seq.Cool, cut = 10, thickness = 2,
		align = Enum.TextXAlignment.Left, maxSize = 24, padX = 18,
		textStroke = C.Black, textStrokeThickness = 1.5, textStrokeT = 0.3,
	})

	Common.itemCard(S, templates)

	-- "nothing here" text for empty lists
	S.text(templates, "EmptyText", "Nothing here yet", {
		Size = UDim2.new(1, 0, 0, 34),
		TextColor3 = C.Lavender,
	}, "small", 16)
end

-- ITEM CARD: a unit, item or cosmetic in a grid. ItemBase:renderCard fills it in.
--   XpPill   "+125 XP" (Upgrade menu)       Shade   dark cover with a word on it
function Common.itemCard(S, parent, name)
	local C = S.C
	local card = S.new("TextButton", {
		Name = name or "ItemCard", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
	}, parent)
	local W, H, PW, PH = 190, 246, 120, 114
	S.box(card, { 0, 0, W, H }, { PW, PH })
	local fill = S.frame(card, "Fill", { BackgroundTransparency = 0, BackgroundColor3 = C.Deep })
	S.corner(fill, 8)
	local glow = S.put(S.frame(card, "Glow", { BackgroundTransparency = 0, BackgroundColor3 = C.Amber }),
		{ 0, 0, W, 188 }, { 0, 0, PW, 81 })
	S.corner(glow, 8)
	S.new("UIGradient", { Name = "Shape", Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.88), NumberSequenceKeypoint.new(1, 0.25),
	}) }, glow)
	S.corner(S.texture(glow, "SpeedLines", { ImageTransparency = 0.75 }), 8)
	local stroke = S.new("UIStroke", {
		Name = "RarityStroke", Color = S.White, Thickness = 4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
	}, card)
	S.corner(card, 8)
	S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Yellow, C.Amber), Rotation = 90 }, stroke)
	local ring = S.frame(card, "SelectedRing", {
		Position = UDim2.fromOffset(-5, -5), Size = UDim2.new(1, 10, 1, 10), Visible = false,
	})
	S.corner(ring, 11)
	S.ink(ring, 3).Color = S.White

	S.put(S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, Visible = false, ZIndex = 2,
	}, card), { 8, 8, W - 16, 178 }, { 4, 4, PW - 8, 76 })
	S.put(S.text(card, "Initial", "F", { ZIndex = 2 }, "glow", 90), { 20, 40, W - 40, 110 }, { 40, 22, PW - 80, 36 })
	local level = S.put(S.panel(card, "Level", { ZIndex = 3 }, { fill = S.seq(C.Deep), thickness = 2 }),
		{ 10, 10, 54, 24 }, { 4, 4, 52, 18 })
	S.put(S.text(level, "Label", "Lv 42", { ZIndex = 4 }, "value", 16), { 13, 12, 48, 20 }, { 1, 1, 50, 16 })
	S.put(S.text(card, "ItemName", "Flame Ronin", { ZIndex = 3 }, "name", 22), { 6, 190, W - 12, 26 }, { 0, 81, PW, 17 })
	S.put(S.text(card, "RarityText", "LEGENDARY", { ZIndex = 3 }, "label", 17), { 6, 216, W - 12, 20 }, { 1, 97, PW - 2, 16 })

	local tick = S.put(S.panel(card, "Equipped", { Visible = false, ZIndex = 3 }, { fill = S.Seq.Go, thickness = 2 }),
		{ W - 46, 10, 36, 34 }, { PW - 26, 4, 22, 20 })
	S.text(tick, "Check", "✓", { ZIndex = 4 }, "value", 26)
	local pill = S.put(S.panel(card, "XpPill", { Visible = false, ZIndex = 3 }, { fill = S.seq(C.Deep), thickness = 2 }),
		{ 30, 154, W - 60, 28 }, { 10, 61, PW - 20, 19 })
	S.put(S.text(pill, "Label", "+125 XP", { TextColor3 = C.Green, ZIndex = 4 }, "value", 19),
		{ 34, 156, W - 68, 24 }, { 1, 1, PW - 22, 17 })
	local shade = S.frame(card, "Shade", {
		BackgroundTransparency = 0.35, BackgroundColor3 = C.Black, Visible = false, ZIndex = 5,
	})
	S.box(shade, { 0, 0, W, H }, { PW, PH })
	S.corner(shade, 8)
	S.put(S.text(shade, "Label", "FAVORITE", { TextColor3 = C.Pale, ZIndex = 6 }, "head", 26),
		{ 8, 95, W - 16, 40 }, { 4, 40, PW - 8, 20 })
	S.reactive(card, 8)
	return card
end

-- A big picture of a unit. Same pieces as an ItemCard, so ItemBase:fillCard fills it in.
-- at: icon, name and rarity, each { pc, phone } like S.put
function Common.portrait(S, parent, name, pc, phone, at)
	local C = S.C
	local p = S.put(S.panel(parent, name, { ZIndex = 12 }, { border = false }), pc, phone)
	local glow = S.frame(p, "Glow", { BackgroundTransparency = 0, BackgroundColor3 = C.Amber, ZIndex = 12 })
	S.corner(glow, 8)
	S.new("UIGradient", { Name = "Shape", Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92), NumberSequenceKeypoint.new(0.72, 0.35), NumberSequenceKeypoint.new(0.8, 1),
		NumberSequenceKeypoint.new(1, 1),
	}) }, glow)
	local rays = S.texture(p, "Sunburst", { ImageTransparency = 0.8, ZIndex = 12 })
	S.corner(rays, 8)
	glow.Shape:Clone().Parent = rays -- fades out where the light does
	local stroke = S.new("UIStroke", {
		Name = "RarityStroke", Color = S.White, Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
	}, p)
	S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Yellow, C.Amber), Rotation = 90 }, stroke)
	local icon = S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, Visible = false, ZIndex = 13,
	}, p)
	icon:SetAttribute("FullBody", true)
	icon:SetAttribute("Centered", true) -- it grows and breathes from its middle
	S.put(icon, table.unpack(at.icon))
	S.put(S.text(p, "Initial", "F", { ZIndex = 13 }, "glow", 260), table.unpack(at.icon))
	S.put(S.text(p, "ItemName", "Flame Ronin", { ZIndex = 14 }, "title", 46), table.unpack(at.name))
	S.put(S.text(p, "RarityText", "LEGENDARY", { ZIndex = 14 }, "head", 28), table.unpack(at.rarity))
	return p
end

-- A row "name ....... value" in a dark box (labels Key and Value).
-- split: how much of the width the name gets on phones (0.4)
function Common.statRow(S, parent, name, key, pc, phone, split)
	split = split or 0.4
	local row = S.put(S.panel(parent, name, { ZIndex = parent.ZIndex + 1 }, { fill = S.Seq.Row, thickness = 2 }), pc, phone)
	local x, y, w, h = table.unpack(pc)
	local pad = 0.18 * h
	S.put(S.text(row, "Key", key, { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = row.ZIndex + 1 }, "small", 24),
		{ x + 15, y + pad, w * 0.4, h - 2 * pad }, { 7, 2, phone[3] * (split + 0.02) - 7, phone[4] - 4 })
	S.put(S.text(row, "Value", "", { TextXAlignment = Enum.TextXAlignment.Right, RichText = true, ZIndex = row.ZIndex + 1 }, "value", 24),
		{ x + w * 0.42, y + pad, w * 0.58 - 15, h - 2 * pad }, { phone[3] * (split + 0.02), 2, phone[3] * (0.98 - split) - 7, phone[4] - 4 })
	return row
end

-- A tab button (also used directly for fixed tab rows). color: when selected
function Common.tab(S, parent, name, text, props, color)
	return S.button(parent, name, text, props, {
		fill = S.Seq.Dark, selected = color or S.Seq.Cool, maxSize = 28,
	})
end

-- A small dark box with one line of text in it ("Label"), like a timer or an amount.
function Common.chip(S, parent, name, text, pc, phone)
	local f = S.put(S.panel(parent, name, { ZIndex = 13 }, { fill = S.Seq.Row }), pc, phone)
	S.put(S.text(f, "Label", text, { ZIndex = 14 }, "value", 24),
		{ pc[1] + 14, pc[2] + 8, pc[3] - 28, pc[4] - 16 }, phone and { 4, 1, phone[3] - 8, phone[4] - 2 })
	return f
end

-- ON / OFF switch: Knob slides over, UI.setToggle flips it.
function Common.toggle(S, parent, name, pc, phone)
	local b = S.put(S.button(parent, name, "ON", { ZIndex = parent.ZIndex + 1 }, {
		fill = S.Seq.Dark, selected = S.Seq.Go, maxSize = 20, padX = 1, studs = false,
	}), pc, phone)
	local knob = S.frame(b, "Knob", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.78, 0.5), Size = UDim2.fromScale(0.72, 0.72),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 0, BackgroundColor3 = S.White,
		ZIndex = b.ZIndex + 3,
	})
	S.corner(knob, 100)
	S.ink(knob, 2)
	knob:SetAttribute("Phone_Size", UDim2.fromScale(0.5, 0.5))
	b.Label.Size = UDim2.fromScale(0.62, 1)
	return b
end

-- SORT control: a button plus a dropdown with one option per sort key.
--   <name>          button   (Label shows "Sort: Rarity  ▼")
--   <name>Options   frame    Opt_Name / Opt_Rarity / Opt_Level / Opt_Power
function Common.sortControl(S, parent, name, pc, phone)
	local btn = S.put(S.button(parent, name, "Sort: Rarity  ▼", { ZIndex = 13 }, { fill = S.Seq.Row, maxSize = 24, studs = false }), pc, phone)
	local drop = S.put(S.panel(parent, name .. "Options", { Visible = false, Active = true, ZIndex = 100 }, { fill = S.Seq.Row }),
		{ pc[1], pc[2] + pc[4] + 8, pc[3], 4 * 58 + 12 }, { phone[1], phone[2] + phone[4] + 4, phone[3], 4 * 47 + 6 })
	for i, key in ipairs({ "Name", "Rarity", "Level", "Power" }) do
		S.put(S.button(drop, "Opt_" .. key, key, { ZIndex = 101 }, {
			fill = S.Seq.Dark, selected = S.Seq.Cool, maxSize = 24, studs = false,
		}), { pc[1] + 8, pc[2] + pc[4] + 16 + (i - 1) * 58, pc[3] - 16, 52 }, { 4, 4 + (i - 1) * 47, phone[3] - 8, 44 })
	end
	return btn, drop
end

-- A centred dialog panel with a heading. Returns the panel.
function Common.dialog(S, parent, name, title, size, zIndex)
	local C = S.C
	local d = S.panel(parent, name, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		Visible = false,
		ZIndex = zIndex or 20,
	}, { cut = 16, thickness = 3 })
	S.heading(d, "Title", title, {
		Position = UDim2.fromScale(0.06, 0.03),
		Size = UDim2.fromScale(0.75, 0.13),
		ZIndex = d.ZIndex + 1,
	}, { maxSize = 34, depth = 3 })
	return d
end

-- One reward: picture (Icon, or the text Glyph when there is none), Amount, Kind.
-- UI.setReward fills it in.
function Common.rewardBox(S, parent, name, pc, phone)
	local z = parent.ZIndex + 1
	local x, y, w, h = table.unpack(pc)
	local pw, ph = phone[3], phone[4]
	local box = S.put(S.panel(parent, name, { ZIndex = z }, { fill = S.Seq.Row }), pc, phone)
	S.put(S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, ZIndex = z + 1,
	}, box), { x + 8, y + 0.09 * h, w - 16, 0.48 * h }, { 4, 3, pw - 8, ph - 40 })
	S.put(S.text(box, "Glyph", "XP", { TextColor3 = S.C.Cyan, ZIndex = z + 1 }, "head", 44),
		{ x + 8, y + 0.12 * h, w - 16, 0.42 * h }, { 4, 3, pw - 8, ph - 40 })
	S.put(S.text(box, "Amount", "500", { ZIndex = z + 1 }, "value", 26),
		{ x + 6, y + 0.6 * h, w - 12, 0.18 * h }, { 2, ph - 37, pw - 4, 18 })
	S.put(S.text(box, "Kind", "Coins", { ZIndex = z + 1 }, "small", 18),
		{ x + 6, y + 0.79 * h, w - 12, 0.15 * h }, { 2, ph - 19, pw - 4, 16 })
	return box
end

-- XP bar: Fill (scaled by the game) + Label
function Common.xpBar(S, parent, name, pc, phone, color)
	local bar = S.put(S.panel(parent, name, { ZIndex = parent.ZIndex + 1 }, { fill = S.seq(S.C.Deep) }), pc, phone)
	local fill = S.frame(bar, "Fill", {
		BackgroundTransparency = 0, BackgroundColor3 = S.White,
		Size = UDim2.fromScale(0.64, 1), ZIndex = bar.ZIndex + 1,
	})
	S.corner(fill, 8)
	S.new("UIGradient", { Name = "Colors", Color = color or S.Seq.Gold, Rotation = 90 }, fill)
	S.text(bar, "Label", "XP: 64 / 100", {
		Position = UDim2.fromScale(0.02, 0.08), Size = UDim2.fromScale(0.96, 0.84), ZIndex = bar.ZIndex + 2,
	}, "value", 24)
	return bar
end

return Common
