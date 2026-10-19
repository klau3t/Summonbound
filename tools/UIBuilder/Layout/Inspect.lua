-- INSPECT overlay (opened from the inventory): portrait + level slider +
-- EVOLVE on the left, stats preview + traits on the right, evolve dialog.
-- Templates: TraitBox, ReqRow.
local Common = require(script.Parent.Common)

local Inspect = {}

function Inspect.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)

	local overlay = S.frame(screen, "InspectOverlay", {
		BackgroundTransparency = 0.5, BackgroundColor3 = C.Black,
		Active = true, Visible = false, ZIndex = 50,
	})
	-- same shell as the menus (header strip, neon border, cut corners)
	local panel, content = S.menu(overlay, "Inspect", "INSPECT", 1.55, {
		name = "Panel", visible = true,
		size = UDim2.fromScale(0.82, 0.87), maxSize = Vector2.new(1180, 780),
	})

	------------------------------------------------------------------
	-- LEFT: PORTRAIT
	------------------------------------------------------------------
	local left = S.panel(content, "Portrait", {
		Size = UDim2.fromScale(0.42, 1), ClipsDescendants = true, ZIndex = 12,
	}, { cut = 14, thickness = 2 })
	local rays = S.frame(left, "Rays", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32),
		Size = UDim2.fromScale(0.95, 0.7), BackgroundTransparency = 0, BackgroundColor3 = C.Yellow, ZIndex = 12,
	})
	S.corner(rays, 400)
	S.new("UIGradient", { Name = "Glow", Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 1),
	}), Rotation = 90 }, rays)
	S.new("ImageLabel", {
		Name = "Image", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.06, 0.04), Size = UDim2.fromScale(0.88, 0.56), ZIndex = 13,
	}, left)
	S.text(left, "Placeholder", "?", {
		Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.88, 0.5), ZIndex = 13,
	}, "glow", 150)
	S.text(left, "UnitName", "Flame Ronin", {
		Position = UDim2.fromScale(0.06, 0.62), Size = UDim2.fromScale(0.88, 0.1),
		TextWrapped = true, ZIndex = 13,
	}, "title", 44)
	S.text(left, "Rarity", "◆ LEGENDARY ◆", {
		Position = UDim2.fromScale(0.06, 0.73), Size = UDim2.fromScale(0.88, 0.06),
		TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 26)

	local track = S.frame(left, "SliderTrack", {
		Position = UDim2.fromScale(0.06, 0.82), Size = UDim2.fromScale(0.88, 0.04),
		BackgroundTransparency = 0, BackgroundColor3 = C.Deep, Active = true, ZIndex = 13,
	})
	S.corner(track, 6)
	S.new("UIStroke", { Color = C.Cyan, Thickness = 1.5, Transparency = 0.4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, track)
	local fill = S.frame(track, "SliderFill", {
		Size = UDim2.fromScale(0.4, 1), BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 14,
	})
	S.corner(fill, 6)
	S.new("UIGradient", { Name = "Colors", Color = Seq.Hot }, fill)
	local knob = S.frame(track, "SliderKnob", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.4, 0.5),
		Size = UDim2.new(0, 16, 1.7, 0), BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 15,
	})
	S.corner(knob, 4)
	S.new("UIStroke", { Color = C.Pink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, knob)

	S.button(left, "Evolve", "EVOLVE", {
		Position = UDim2.fromScale(0.06, 0.89), Size = UDim2.fromScale(0.88, 0.08),
		Visible = false, ZIndex = 14,
	}, S.btnOpts("go", { cut = 10, maxSize = 26,
		looks = { Locked = Seq.Dark, Short = Seq.Stop } }))

	------------------------------------------------------------------
	-- RIGHT: STATS + TRAITS
	------------------------------------------------------------------
	local right = S.panel(content, "Stats", {
		Position = UDim2.fromScale(0.44, 0), Size = UDim2.fromScale(0.56, 1), ZIndex = 12,
	}, { cut = 14, thickness = 2 })
	S.text(right, "Heading", "STATS PREVIEW", {
		Position = UDim2.fromScale(0.04, 0.02), Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 28)
	S.text(right, "Level", "LEVEL:  42  /  100", {
		Position = UDim2.fromScale(0.04, 0.085), Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Cyan, ZIndex = 13,
	}, "head", 30)
	for i = 1, 3 do
		S.text(right, "Left" .. i, "Base Power:  100", {
			Position = UDim2.fromScale(0.04, 0.155 + (i - 1) * 0.055), Size = UDim2.fromScale(0.45, 0.05),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
		}, "body", 17)
		S.text(right, "Right" .. i, "Total Power:  3,560", {
			Position = UDim2.fromScale(0.51, 0.155 + (i - 1) * 0.055), Size = UDim2.fromScale(0.45, 0.05),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
		}, "body", 17)
	end
	S.text(right, "TraitsHeading", "TRAITS", {
		Position = UDim2.fromScale(0.04, 0.35), Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 28)
	local tg = S.scroller(right, "Traits", {
		Position = UDim2.fromScale(0.04, 0.42), Size = UDim2.fromScale(0.92, 0.55), ZIndex = 13,
	}, "grid", { CellSize = UDim2.fromOffset(124, 70), CellPadding = UDim2.fromOffset(14, 14) })
	tg.BackgroundTransparency = 1

	local detail = S.panel(right, "TraitDetail", {
		Position = UDim2.fromScale(0.04, 0.42), Size = UDim2.fromScale(0.92, 0.55),
		Visible = false, ZIndex = 14,
	}, { cut = 10, thickness = 2, fill = Seq.Row })
	S.button(detail, "Back", "◀  BACK", {
		Position = UDim2.fromScale(0.03, 0.04), Size = UDim2.fromScale(0.25, 0.13), ZIndex = 15,
	}, S.btnOpts("dark", { cut = 8, maxSize = 20 }))
	S.text(detail, "TraitName", "Trait", {
		Position = UDim2.fromScale(0.03, 0.2), Size = UDim2.fromScale(0.94, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 15,
	}, "head", 30)
	S.text(detail, "Sub", "HOOK", {
		Position = UDim2.fromScale(0.03, 0.31), Size = UDim2.fromScale(0.94, 0.055),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Cyan, ZIndex = 15,
	}, "label", 18)
	S.text(detail, "Description", "", {
		Position = UDim2.fromScale(0.03, 0.38), Size = UDim2.fromScale(0.94, 0.14),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, ZIndex = 15,
	}, "small", 16)
	S.text(detail, "ValuesHeading", "VALUES", {
		Position = UDim2.fromScale(0.03, 0.53), Size = UDim2.fromScale(0.94, 0.055),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 15,
	}, "label", 18)
	S.text(detail, "Values", "", {
		Position = UDim2.fromScale(0.03, 0.6), Size = UDim2.fromScale(0.94, 0.36),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, TextColor3 = C.Yellow, ZIndex = 15,
	}, "body", 16)

	------------------------------------------------------------------
	-- EVOLVE DIALOG (covers the panel)
	------------------------------------------------------------------
	local ev = Common.dialog(S, panel, "EvolveDialog", "EVOLVE UNIT", UDim2.fromScale(0.7, 0.8), 60)
	S.button(ev, "Close", "✕", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromScale(0.07, 0.08), ZIndex = 61,
	}, { fill = S.seq(C.Red, Color3.fromRGB(214, 20, 60)), cut = 8, maxSize = 26, font = "Black", textStroke = false })
	S.text(ev, "Into", "INTO", {
		Position = UDim2.fromScale(0.06, 0.17), Size = UDim2.fromScale(0.88, 0.04),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61,
	}, "label", 18)
	S.text(ev, "Target", "→ Flame Shogun", {
		Position = UDim2.fromScale(0.06, 0.21), Size = UDim2.fromScale(0.88, 0.07),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 61,
	}, "head", 32)
	S.text(ev, "ReqHeading", "REQUIREMENTS", {
		Position = UDim2.fromScale(0.06, 0.29), Size = UDim2.fromScale(0.88, 0.04),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61,
	}, "label", 18)
	S.scroller(ev, "List", {
		Position = UDim2.fromScale(0.06, 0.34), Size = UDim2.fromScale(0.88, 0.48), ZIndex = 61,
	})
	S.button(ev, "Cancel", "CANCEL", {
		Position = UDim2.fromScale(0.06, 0.86), Size = UDim2.fromScale(0.42, 0.1), ZIndex = 61,
	}, S.btnOpts("dark", { cut = 10, maxSize = 24 }))
	S.button(ev, "Confirm", "EVOLVE", {
		Position = UDim2.fromScale(0.52, 0.86), Size = UDim2.fromScale(0.42, 0.1), ZIndex = 61,
	}, S.btnOpts("go", { cut = 10, maxSize = 24 }))

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- TraitBox: Label (RichText), RarityStroke; Look_Empty for unused slots
	local tb = S.button(templates, "TraitBox", "Trait", { Size = UDim2.fromOffset(124, 70), ZIndex = 14 }, {
		fill = Seq.Row, looks = { Empty = Seq.Dark }, cut = 0, corner = 6, font = "Black",
		maxSize = 17, textStroke = false,
	})
	tb:FindFirstChild("Label").RichText = true
	tb:FindFirstChild("Label").TextWrapped = true
	S.new("UIStroke", { Name = "RarityStroke", Color = C.Violet, Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tb)

	-- ReqRow: Label, Count; the game tints it with the OkColor / MissingColor attributes
	local rr = S.frame(templates, "ReqRow", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 0.2, BackgroundColor3 = C.Row1, ZIndex = 62,
	})
	S.corner(rr, 5)
	rr:SetAttribute("OkColor", Color3.fromRGB(18, 70, 48))
	rr:SetAttribute("MissingColor", Color3.fromRGB(86, 18, 42))
	S.text(rr, "Label", "Coins", {
		Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.56, 0.8),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 63,
	}, "body", 17)
	S.text(rr, "Count", "0 / 0", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.96, 0.5),
		Size = UDim2.fromScale(0.4, 0.8), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 63,
	}, "value", 17)
end

return Inspect
