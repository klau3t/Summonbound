-- SUMMON REVEAL (case-opening reel + results). Full-screen, shown by the game.
-- Template: RevealCard (used for the reel cards and the result cards).
local SummonReveal = {}

local REEL_H = 180 + 70

function SummonReveal.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq

	local root = S.frame(screen, "SummonReveal", {
		BackgroundTransparency = 0.15, BackgroundColor3 = C.Deep,
		Active = true, Visible = false, ZIndex = 500,
	})
	-- neon light from the corners
	for _, g in ipairs({ { "GlowPink", C.Pink, Vector2.new(1, 0), 135 }, { "GlowCyan", C.Cyan, Vector2.new(0, 1), -45 } }) do
		local f = S.frame(root, g[1], {
			AnchorPoint = g[3], Position = UDim2.fromScale(g[3].X, g[3].Y),
			Size = UDim2.fromScale(0.7, 0.8), BackgroundTransparency = 0, BackgroundColor3 = g[2], ZIndex = 500,
		})
		S.new("UIGradient", { Rotation = g[4], Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1),
		}) }, f)
	end

	S.heading(root, "Header", "SUMMONING...", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.06),
		Size = UDim2.fromScale(0.6, 0.1),
		ZIndex = 501,
	}, { maxSize = 72, depth = 5, align = Enum.TextXAlignment.Center })

	-- the reel band
	local band = S.frame(root, "ReelFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.new(1, 0, 0, REEL_H),
		ClipsDescendants = true,
		BackgroundTransparency = 0,
		ZIndex = 501,
	})
	S.dress(band, { cut = 0, fill = S.seq(C.Navy2, C.Deep), thickness = 3, rotation = 90 })
	local glow = S.frame(band, "Glow", {
		BackgroundTransparency = 0.85, BackgroundColor3 = C.Pink, ZIndex = 501,
	})
	S.new("UIGradient", { Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
	}) }, glow)
	S.frame(band, "Reel", { Size = UDim2.new(0, 0, 1, 0), ZIndex = 502 })
	for _, left in ipairs({ true, false }) do
		local f = S.frame(band, left and "FadeLeft" or "FadeRight", {
			AnchorPoint = Vector2.new(left and 0 or 1, 0),
			Position = UDim2.fromScale(left and 0 or 1, 0),
			Size = UDim2.new(0.22, 0, 1, 0),
			BackgroundTransparency = 0, BackgroundColor3 = C.Deep, ZIndex = 508,
		})
		S.new("UIGradient", { Rotation = left and 0 or 180, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1),
		}) }, f)
	end
	S.frame(band, "Marker", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 4, 1, 0), BackgroundTransparency = 0, BackgroundColor3 = C.Yellow, ZIndex = 510,
	})
	S.text(band, "TopArrow", "▼", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(40, 28), TextColor3 = C.Yellow, ZIndex = 511,
	}, "head", 28)
	S.text(band, "BottomArrow", "▲", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(40, 28), TextColor3 = C.Yellow, ZIndex = 511,
	}, "head", 28)

	S.text(root, "Progress", "1 / 10", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.4, 0.05), TextColor3 = C.Cyan, ZIndex = 501,
	}, "glow", 34)
	S.button(root, "Skip", "SKIP  ▶", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.94),
		Size = UDim2.fromScale(0.14, 0.065), ZIndex = 600,
	}, S.btnOpts("primary", { cut = 12, maxSize = 30 }))

	-- results (same shell as the menus)
	local results, content = S.menu(root, "Results", "RESULTS", 1.5, {
		name = "Results", size = UDim2.fromScale(0.85, 0.82), maxSize = Vector2.new(1200, 800),
	})
	results.ZIndex = 550
	S.scroller(content, "Grid", {
		Size = UDim2.fromScale(1, 0.84), ZIndex = 12,
	}, "grid", { CellSize = UDim2.fromOffset(110, 140), CellPadding = UDim2.fromOffset(14, 14) })
	S.button(content, "Continue", "CONTINUE", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.4, 0.12), ZIndex = 13,
	}, S.btnOpts("go", { cut = 14, maxSize = 34 }))

	-- TEMPLATE: RevealCard
	--   Fill (tinted by the game), RarityStroke, Portrait, Initial,
	--   UnitName, RarityText, Gloss
	local card = S.frame(templates, "RevealCard", {
		Size = UDim2.fromOffset(130, 180), BackgroundTransparency = 0, BackgroundColor3 = C.Row1, ZIndex = 503,
	})
	S.corner(card, 6)
	S.new("UIGradient", { Name = "Shade", Rotation = 90, Color = S.seq(S.White, Color3.fromRGB(90, 90, 120)) }, card)
	local rs = S.new("UIStroke", { Name = "RarityStroke", Color = C.Violet, Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Violet, C.Violet), Rotation = 90 }, rs)
	local portrait = S.new("ImageLabel", {
		Name = "Portrait", BackgroundTransparency = 0.3, BackgroundColor3 = C.Deep, BorderSizePixel = 0,
		Image = "", ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.07, 0.06), Size = UDim2.fromScale(0.86, 0.6), ZIndex = 504,
	}, card)
	S.corner(portrait, 5)
	S.text(card, "Initial", "?", {
		Position = UDim2.fromScale(0.07, 0.08), Size = UDim2.fromScale(0.86, 0.56), ZIndex = 505,
	}, "glow", 72)
	S.text(card, "UnitName", "Unit", {
		Position = UDim2.fromScale(0.05, 0.69), Size = UDim2.fromScale(0.9, 0.15),
		TextWrapped = true, ZIndex = 505,
	}, "name", 15)
	S.text(card, "RarityText", "RARE", {
		Position = UDim2.fromScale(0.05, 0.85), Size = UDim2.fromScale(0.9, 0.11), ZIndex = 505,
	}, "label", 16)
	local gloss = S.frame(card, "Gloss", {
		Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 506,
	})
	S.corner(gloss, 6)
	S.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.84), NumberSequenceKeypoint.new(1, 1),
	}) }, gloss)
end

return SummonReveal
