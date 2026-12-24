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

	-- "nothing here" text for empty lists
	S.text(templates, "EmptyText", "Nothing here yet", {
		Size = UDim2.new(1, 0, 0, 34),
		TextColor3 = C.Lavender,
	}, "small", 16)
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

-- SORT control: a button plus a dropdown with one option per sort key.
--   <name>          button   (Label shows "SORT: RARITY ▼")
--   <name>Options   frame    Opt_Name / Opt_Rarity / Opt_Level / Opt_Power
function Common.sortControl(S, parent, name, buttonProps, dropProps)
	local C, Seq = S.C, S.Seq
	local btn = S.button(parent, name, "SORT: RARITY ▼", buttonProps,
		S.btnOpts("dark", { cut = 10, maxSize = 20, font = "Bangers" }))
	local drop = S.panel(parent, name .. "Options", dropProps, { fill = Seq.Row, cut = 8, thickness = 2 })
	drop.Visible = false
	S.list(drop, UDim.new(0, 4))
	S.pad(drop, 6)
	for i, key in ipairs({ "Name", "Rarity", "Level", "Power" }) do
		S.button(drop, "Opt_" .. key, "     " .. key, {
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = i,
			ZIndex = drop.ZIndex + 1,
		}, {
			fill = Seq.Dark, selected = Seq.Cool, cut = 0, corner = 4, maxSize = 16,
			align = Enum.TextXAlignment.Left, font = "Bold", textStroke = false,
			textColor = C.Pale, textOn = S.White, textOff = C.Pale,
		})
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
function Common.xpBar(S, parent, name, props)
	local C = S.C
	local bar = S.frame(parent, name, props)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = C.Deep
	S.corner(bar, 4)
	S.new("UIStroke", { Color = C.Cyan, Thickness = 1.5, Transparency = 0.4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bar)
	local fill = S.frame(bar, "Fill", {
		BackgroundTransparency = 0, BackgroundColor3 = S.White,
		Size = UDim2.fromScale(0.64, 1), ZIndex = bar.ZIndex + 1,
	})
	S.corner(fill, 4)
	S.new("UIGradient", { Name = "Colors", Color = S.Seq.Cool }, fill)
	S.text(bar, "Label", "LV 42 · 64%", {
		ZIndex = bar.ZIndex + 2,
	}, "head", 14)
	return bar
end

return Common
