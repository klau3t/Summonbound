-- INSPECT overlay (opened from the inventory): the unit on the left, level preview, stats
-- and traits in the middle, abilities on the right. Detail replaces the ability list when
-- one is tapped. Templates: TraitCard, AbilityRow.
local Common = require(script.Parent.Common)

local Inspect = {}

local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right

function Inspect.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)

	local overlay = S.frame(screen, "InspectOverlay", {
		BackgroundTransparency = 0.5, BackgroundColor3 = C.Black, Active = true, Visible = false, ZIndex = 50,
	})
	local _, content = S.menu(overlay, "Inspect", "INSPECT", { name = "Panel", visible = true })

	------------------------------------------------------------------
	-- LEFT: the unit
	------------------------------------------------------------------
	local left = Common.portrait(S, content, "Portrait", { 197, 219, 500, 768 }, { 8, 6, 166, 268 }, {
		icon = { { 212, 280, 470, 480 }, { 8, 50, 150, 80 } },
		name = { { 217, 766, 460, 54 }, { 4, 130, 158, 24 } },
		rarity = { { 217, 822, 460, 34 }, { 4, 154, 158, 18 } },
	})
	Common.chip(S, left, "Element", "Fire", { 215, 237, 110, 40 }, { 6, 6, 74, 24 })
	S.put(S.button(left, "Favorite", "☆", { ZIndex = 16 }, {
		fill = Seq.Dark, looks = { On = Seq.Quest }, maxSize = 34, studs = false, padX = 0, padY = 0,
	}), { 633, 233, 48, 48 }, { 116, 6, 44, 44 })
	S.put(S.text(left, "LevelText", "Level 42 / 120", { TextXAlignment = LEFT, ZIndex = 14 }, "value", 24),
		{ 224, 862, 230, 28 }, { 8, 174, 150, 18 })
	S.put(S.text(left, "NextLevel", "XP to level 43", { TextXAlignment = RIGHT, ZIndex = 14 }, "small", 22),
		{ 460, 862, 210, 28 }, false)
	Common.xpBar(S, left, "XPBar", { 224, 893, 446, 30 }, { 8, 194, 150, 18 }, Seq.Go)
	S.put(S.text(left, "EvolveNote", "Evolves at level 60", { ZIndex = 14 }, "small", 22),
		{ 224, 938, 446, 32 }, { 4, 226, 158, 20 })
	S.put(S.button(left, "Evolve", "EVOLVE", { Visible = false, ZIndex = 14 }, { fill = S.Ribbon.Evolve, maxSize = 30 }),
		{ 224, 931, 446, 46 }, { 8, 218, 150, 44 })

	------------------------------------------------------------------
	-- MIDDLE: stats and traits
	------------------------------------------------------------------
	local stats = S.put(S.panel(content, "Stats", { ZIndex = 12 }), { 715, 219, 470, 452 }, { 180, 6, 290, 148 })
	S.put(S.text(stats, "Heading", "STATS", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 736, 230, 110, 34 }, { 8, 3, 76, 22 })
	S.put(S.text(stats, "Preview", "Level 42", { TextXAlignment = RIGHT, RichText = true, ZIndex = 13 }, "value", 22),
		{ 860, 232, 304, 30 }, { 82, 3, 200, 22 })
	-- the track is thin, its touch area is not
	local touch = S.put(S.frame(stats, "Slider", { Active = true, ZIndex = 13 }), { 736, 262, 428, 40 }, { 12, 20, 266, 44 })
	local track = S.put(S.panel(touch, "Track", { ZIndex = 13 }, { fill = S.seq(C.Deep) }), { 736, 274, 428, 16 }, { 0, 17, 266, 10 })
	local fill = S.frame(track, "Fill", { BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 14 })
	S.corner(fill, 8)
	S.new("UIGradient", { Name = "Colors", Color = S.seq(C.Cyan, C.Violet) }, fill)
	local knob = S.frame(track, "Knob", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 18, 2, 0),
		BackgroundTransparency = 0, BackgroundColor3 = S.White, ZIndex = 15,
	})
	S.corner(knob, 4)
	S.ink(knob, 3)
	-- Power has a row of its own on phones, the others sit two by two
	for i = 1, 7 do
		local col, row = i % 2, i // 2
		Common.statRow(S, stats, "Stat" .. i, "Power", { 736, 306 + (i - 1) * 51, 428, 42 },
			i == 1 and { 6, 62, 278, 20 } or { 6 + col * 141, 62 + row * 21, 137, 20 }, ({ [3] = 0.685, [7] = 0.48 })[i] or i > 1 and 0.66 or nil)
	end

	local traits = S.put(S.panel(content, "Traits", { ZIndex = 12 }), { 715, 689, 470, 298 }, { 180, 160, 290, 114 })
	S.put(S.text(traits, "Heading", "TRAITS", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 736, 700, 110, 34 }, { 8, 4, 68, 20 })
	S.put(S.text(traits, "Slots", "1 slot", { TextXAlignment = LEFT, ZIndex = 13 }, "small", 22),
		{ 856, 703, 310, 30 }, { 82, 4, 200, 20 })
	local list = S.put(S.scroller(traits, "List", { BackgroundTransparency = 1, ZIndex = 13 }, "grid"),
		{ 722, 736, 456, 246 }, { 2, 24, 286, 88 })
	list.Border:Destroy()

	------------------------------------------------------------------
	-- RIGHT: abilities
	------------------------------------------------------------------
	local right = S.put(S.panel(content, "Abilities", { ZIndex = 12 }), { 1203, 219, 524, 768 }, { 476, 6, 276, 268 })
	local all = S.put(S.frame(right, "All", { ZIndex = 12 }), { 1203, 219, 524, 768 }, { 0, 0, 276, 268 })
	S.put(S.text(all, "Heading", "ABILITIES", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 1224, 234, 150, 34 }, { 8, 3, 104, 22 })
	S.put(S.text(all, "Hint", "tap one for more", { TextXAlignment = LEFT, ZIndex = 13 }, "small", 22),
		{ 1384, 238, 330, 30 }, { 116, 3, 154, 22 })
	local grid = S.put(S.scroller(all, "List", { BackgroundTransparency = 1, ZIndex = 13 }, "grid"),
		{ 1210, 272, 510, 708 }, { 2, 26, 272, 238 })
	grid.Border:Destroy()

	local d = S.put(S.frame(right, "Detail", { Visible = false, ZIndex = 12 }), { 1203, 219, 524, 768 }, { 0, 0, 276, 268 })
	S.put(S.button(d, "Back", "BACK", { ZIndex = 13 }, { fill = Seq.Cool, maxSize = 24 }),
		{ 1224, 235, 100, 46 }, { 6, 6, 70, 44 })
	S.put(S.text(d, "Heading", "ABILITY 1 OF 5", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 1342, 241, 360, 36 }, { 86, 17, 182, 22 })
	-- shortcut: no move preview yet, only the unit; add it when the moves exist
	local preview = S.put(S.panel(d, "Preview", { ZIndex = 13 }, { fill = Seq.Row }), { 1224, 291, 483, 195 }, false)
	S.put(S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, ZIndex = 14,
	}, preview), { 1370, 300, 190, 176 })
	S.put(S.text(preview, "Initial", "F", { ZIndex = 14 }, "glow", 110), { 1370, 320, 190, 136 })
	S.put(S.text(S.put(S.panel(d, "Number", { ZIndex = 13 }, { fill = Seq.Quest, }), { 1224, 499, 56, 56 }, { 8, 56, 36, 36 }),
		"Label", "1", { ZIndex = 14 }, "head", 34), { 1230, 505, 44, 44 }, { 3, 3, 30, 30 })
	S.put(S.text(d, "AbilityName", "Ember Slash", { TextXAlignment = LEFT, ZIndex = 13 }, "name", 34),
		{ 1294, 497, 413, 40 }, { 52, 54, 216, 22 })
	S.put(S.text(d, "Kind", "Fire", { TextXAlignment = LEFT, TextColor3 = C.Orange, ZIndex = 13 }, "small", 20),
		{ 1294, 536, 413, 24 }, { 52, 76, 216, 17 })
	S.put(S.text(d, "Description", "", {
		TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 13,
	}, "body", 22), { 1224, 568, 483, 150 }, { 8, 98, 260, 64 })
	Common.statRow(S, d, "Power", "Power", { 1224, 734, 483, 44 }, { 8, 166, 260, 22 })
	Common.statRow(S, d, "Cooldown", "Cooldown", { 1224, 788, 483, 44 }, { 8, 192, 260, 22 })
	for i = 1, 5 do
		local b = S.button(d, "Slot" .. i, tostring(i), { ZIndex = 13 }, { fill = i == 5 and Seq.Stop or Seq.Quest, maxSize = 32 })
		S.put(b, { 1224 + (i - 1) * 98, 918, 90, 52 }, { 6 + (i - 1) * 53, 220, 50, 44 })
		S.ring(b, S.White)
	end

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- TraitCard: Grade, TraitName, Bonus, Rarity (Label), RarityStroke
	local tc = S.panel(templates, "TraitCard", { ZIndex = 14 }, { fill = Seq.Row, border = false })
	S.box(tc, { 0, 0, 424, 62 }, { 254, 40 })
	S.new("UIStroke", {
		Name = "RarityStroke", Color = C.Violet, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, tc)
	S.put(S.text(S.put(S.panel(tc, "Grade", { ZIndex = 15 }, { fill = Seq.Row }), { 9, 9, 44, 44 }, { 5, 6, 28, 28 }),
		"Label", "S", { ZIndex = 16 }, "head", 30), { 12, 12, 38, 38 }, { 2, 2, 24, 24 })
	S.put(S.text(tc, "TraitName", "Brutality", { TextXAlignment = LEFT, ZIndex = 15 }, "name", 24),
		{ 66, 5, 210, 28 }, { 40, 2, 128, 19 })
	S.put(S.text(tc, "Bonus", "+22% Power", { TextXAlignment = LEFT, ZIndex = 15 }, "small", 20),
		{ 66, 33, 210, 24 }, { 40, 20, 128, 19 })
	S.put(S.text(tc, "Rarity", "Mythical", { TextXAlignment = RIGHT, ZIndex = 15 }, "value", 20),
		{ 280, 17, 130, 28 }, { 170, 10, 78, 20 })

	-- AbilityRow: Number (tile, Ultimate = red), AbilityName, Summary, Cooldown
	local ar = S.button(templates, "AbilityRow", "", { ZIndex = 14 }, {
		fill = Seq.Row, looks = { Ultimate = S.seq(Color3.fromRGB(92, 38, 44), Color3.fromRGB(70, 28, 34)) }, studs = false,
	})
	S.box(ar, { 0, 0, 478, 104 }, { 240, 50 })
	S.put(S.text(S.put(S.panel(ar, "Number", { ZIndex = 16 }, { fill = Seq.Quest }), { 17, 24, 56, 56 }, { 6, 8, 34, 34 }),
		"Label", "1", { ZIndex = 17 }, "head", 34), { 23, 30, 44, 44 }, { 3, 3, 28, 28 })
	S.put(S.text(ar, "AbilityName", "Ember Slash", { TextXAlignment = LEFT, ZIndex = 16 }, "name", 24),
		{ 86, 18, 300, 30 }, { 46, 13, 146, 24 })
	S.put(S.text(ar, "Summary", "A quick slash", {
		TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 16,
	}, "small", 19), { 86, 50, 378, 46 }, false)
	S.put(S.text(ar, "Cooldown", "6s", { TextXAlignment = RIGHT, ZIndex = 16 }, "value", 20),
		{ 394, 12, 70, 26 }, { 194, 14, 40, 22 })
end

return Inspect
