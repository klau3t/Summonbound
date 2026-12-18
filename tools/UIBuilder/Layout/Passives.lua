-- TRAITS (passive rolling): unit picker | slots + roll | rarity safeguards,
-- plus the "roll again?" confirm pop-up. Template: TraitSlot.
local Common = require(script.Parent.Common)

local Passives = {}

function Passives.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local pc = env.passiveConfig or {}
	local _, content = S.menu(screen, "Passives", "TRAITS", 1.35)

	------------------------------------------------------------------
	-- LEFT: UNIT PICKER
	------------------------------------------------------------------
	local left = S.panel(content, "Units", {
		Size = UDim2.fromScale(0.29, 1), ZIndex = 12,
	}, { cut = 14, thickness = 2 })
	S.text(left, "Heading", "SELECT A UNIT", {
		Position = UDim2.fromScale(0.06, 0.02), Size = UDim2.fromScale(0.88, 0.07),
		TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 26)
	S.scroller(left, "Grid", {
		Position = UDim2.fromScale(0.04, 0.11), Size = UDim2.fromScale(0.92, 0.86), ZIndex = 13,
	}, "grid", { CellSize = UDim2.fromOffset(90, 118), CellPadding = UDim2.fromOffset(12, 12) })
	S.text(left, "Empty", "No Legendary or higher units yet.", {
		Position = UDim2.fromScale(0.1, 0.4), Size = UDim2.fromScale(0.8, 0.2),
		TextWrapped = true, Visible = false, ZIndex = 14,
	}, "small", 16)

	------------------------------------------------------------------
	-- MIDDLE: DETAIL
	------------------------------------------------------------------
	local mid = S.panel(content, "Detail", {
		Position = UDim2.fromScale(0.30, 0), Size = UDim2.fromScale(0.51, 1), ZIndex = 12,
	}, { cut = 14, thickness = 2 })
	S.text(mid, "UnitName", "Flame Ronin", {
		Position = UDim2.fromScale(0.04, 0.025), Size = UDim2.fromScale(0.92, 0.09),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
	}, "title", 40)
	S.text(mid, "Sub", "LEGENDARY  •  2 trait slots  •  lock a slot to keep it", {
		Position = UDim2.fromScale(0.04, 0.12), Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
	}, "small", 16)
	local slotRow = S.frame(mid, "SlotRow", {
		Position = UDim2.fromScale(0.04, 0.2), Size = UDim2.fromScale(0.92, 0.38), ZIndex = 13,
	})
	S.list(slotRow, UDim.new(0.02, 0), {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	S.text(mid, "Totals", "No trait bonuses yet.", {
		Position = UDim2.fromScale(0.04, 0.6), Size = UDim2.fromScale(0.92, 0.13),
		TextWrapped = true, TextColor3 = C.Pale, ZIndex = 13,
	}, "body", 17)

	local legend = {}
	for _, g in ipairs(pc.Grades or {}) do
		table.insert(legend, string.format('<font color="#%s">%s</font>', g.Color:ToHex(), g.Name))
	end
	S.text(mid, "Legend", "GRADES   " .. table.concat(legend, "  <  "), {
		Position = UDim2.fromScale(0.04, 0.74), Size = UDim2.fromScale(0.46, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, RichText = true, ZIndex = 13,
	}, "label", 20)
	S.text(mid, "Balance", "GEMS:  0    COINS:  0", {
		Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(0.46, 0.06),
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13,
	}, "small", 15)
	S.button(mid, "Roll", "ROLL", {
		Position = UDim2.fromScale(0.04, 0.82), Size = UDim2.fromScale(0.92, 0.14), ZIndex = 13,
	}, S.btnOpts("primary", { cut = 14, maxSize = 28, looks = { Off = Seq.Dark } }))
	S.text(mid, "Empty", "Select a unit to roll its traits.", {
		Position = UDim2.fromScale(0.1, 0.4), Size = UDim2.fromScale(0.8, 0.2),
		TextWrapped = true, ZIndex = 13,
	}, "small", 20)

	------------------------------------------------------------------
	-- RIGHT: SAFEGUARDS (one toggle per rarity in PassiveConfig.RarityOrder)
	------------------------------------------------------------------
	local right = S.panel(content, "Safeguard", {
		Position = UDim2.fromScale(0.82, 0), Size = UDim2.fromScale(0.18, 1), ZIndex = 12,
	}, { cut = 14, thickness = 2, border = Seq.Quest })
	S.text(right, "Heading", "SAFEGUARD", {
		Position = UDim2.fromScale(0.06, 0.02), Size = UDim2.fromScale(0.88, 0.06),
		TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 24)
	S.text(right, "Hint", "Ask before rerolling these rarities", {
		Position = UDim2.fromScale(0.06, 0.085), Size = UDim2.fromScale(0.88, 0.1),
		TextWrapped = true, ZIndex = 13,
	}, "small", 13)
	local rl = S.frame(right, "List", {
		Position = UDim2.fromScale(0.06, 0.2), Size = UDim2.fromScale(0.88, 0.78), ZIndex = 13,
	})
	S.list(rl, UDim.new(0.02, 0))
	for i, rarity in ipairs(pc.RarityOrder or {}) do
		local b = S.button(rl, rarity, string.upper(rarity), {
			Size = UDim2.fromScale(1, 0.12), LayoutOrder = i, ZIndex = 13,
		}, { fill = Seq.Dark, selected = Seq.Purple, cut = 8, maxSize = 20 }) -- outline keeps rarity colours readable
		S.new("UIStroke", { Name = "RarityStroke", Color = C.Violet, Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	end

	------------------------------------------------------------------
	-- "ROLL AGAIN?" POP-UP
	------------------------------------------------------------------
	local dim = S.frame(content, "ConfirmDialog", {
		BackgroundTransparency = 0.45, BackgroundColor3 = C.Black,
		Active = true, Visible = false, ZIndex = 30,
	})
	local box = Common.dialog(S, dim, "Box", "ROLL AGAIN?", UDim2.fromScale(0.62, 0.52), 31)
	box.Visible = true
	S.text(box, "Hint", "These traits will be replaced:", {
		Position = UDim2.fromScale(0.06, 0.2), Size = UDim2.fromScale(0.88, 0.08),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
	}, "small", 16)
	S.text(box, "List", "", {
		Position = UDim2.fromScale(0.06, 0.3), Size = UDim2.fromScale(0.88, 0.42),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, ZIndex = 32,
	}, "body", 17)
	S.button(box, "Cancel", "CANCEL", {
		Position = UDim2.fromScale(0.06, 0.78), Size = UDim2.fromScale(0.41, 0.15), ZIndex = 32,
	}, S.btnOpts("dark", { cut = 10, maxSize = 24 }))
	S.button(box, "Go", "ROLL ANYWAY", {
		Position = UDim2.fromScale(0.53, 0.78), Size = UDim2.fromScale(0.41, 0.15), ZIndex = 32,
	}, S.btnOpts("stop", { cut = 10, maxSize = 24 }))

	------------------------------------------------------------------
	-- TEMPLATE: TraitSlot
	--   RarityStroke, SlotLabel, Grade, Tier, TraitName, Value,
	--   Lock (Look_On when locked)
	------------------------------------------------------------------
	local slot = S.frame(templates, "TraitSlot", {
		Size = UDim2.fromScale(0.42, 1), BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 13,
	})
	S.corner(slot, 6)
	S.new("UIGradient", { Name = "Fill", Color = S.seq(C.Row1, C.Deep), Rotation = 90 }, slot)
	S.new("UIStroke", { Name = "RarityStroke", Color = C.Violet, Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, slot)
	S.text(slot, "SlotLabel", "SLOT 1", {
		Position = UDim2.fromScale(0.06, 0.03), Size = UDim2.fromScale(0.5, 0.09),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
	}, "label", 16)
	S.text(slot, "Grade", "S", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.95, 0.02),
		Size = UDim2.fromScale(0.36, 0.2), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 15,
	}, "head", 44)
	S.text(slot, "Tier", "LEGENDARY", {
		Position = UDim2.fromScale(0.06, 0.24), Size = UDim2.fromScale(0.88, 0.09),
		TextColor3 = C.Yellow, ZIndex = 14,
	}, "label", 16)
	S.text(slot, "TraitName", "EMPTY", {
		Position = UDim2.fromScale(0.04, 0.34), Size = UDim2.fromScale(0.92, 0.17),
		TextWrapped = true, ZIndex = 14,
	}, "name", 18)
	S.text(slot, "Value", "+12% Damage", {
		Position = UDim2.fromScale(0.04, 0.53), Size = UDim2.fromScale(0.92, 0.2),
		TextWrapped = true, TextColor3 = C.Yellow, ZIndex = 14,
	}, "body", 15)
	S.button(slot, "Lock", "LOCK", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(0.84, 0.15), ZIndex = 14,
	}, S.btnOpts("dark", { cut = 8, maxSize = 20, looks = { On = Seq.Go } }))
end

return Passives
