-- SUMMON: banner tabs, the ??? odds line, "new units in" and the currency across the
-- top; Mythical and Uber as tall cards on the left (Slot1, Slot2), the other six in two
-- rows of three on the right (Slot3..8), every card with its chance; three summon
-- buttons along the bottom (Option1..3).
local Common = require(script.Parent.Common)

local Summon = {}

local function card(S, content, name, pc, phone, big)
	local C = S.C
	local x, y, w, h = table.unpack(pc)
	local pw, ph = phone[3], phone[4]
	local c = S.put(S.frame(content, name, {
		BackgroundTransparency = 0, BackgroundColor3 = C.Deep, ZIndex = 12,
	}), pc, phone)
	S.corner(c, 8)

	-- picture part: rarity light behind the unit
	local artH = big and 393 or 164
	local artPh = ph - 47
	local art = S.put(S.frame(c, "Art", { ZIndex = 12, ClipsDescendants = true }), { x, y, w, artH }, { 0, 0, pw, artPh })
	local glow = S.frame(art, "Glow", { BackgroundTransparency = 0, BackgroundColor3 = C.Violet, ZIndex = 12 })
	S.new("UIGradient", { Name = "Shape", Rotation = -90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.9),
	}) }, glow)
	S.new("ImageLabel", {
		Name = "Portrait", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.04, 0.04), Size = UDim2.fromScale(0.92, 0.96), ZIndex = 13,
	}, art)
	S.text(art, "Placeholder", "?", {
		Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 13,
	}, "glow", big and 150 or 90)
	S.put(S.frame(c, "Line", { BackgroundTransparency = 0, BackgroundColor3 = C.Violet, ZIndex = 13 }),
		{ x, y + artH, w, 4 }, { 0, artPh, pw, 2 })

	-- name, rarity, chance
	local t = y + artH
	local rows = big and { { 14, 38 }, { 52, 28 }, { 82, 60 } } or { { 7, 25 }, { 32, 19 }, { 51, 36 } }
	for i, row in ipairs({ { "UnitName", "Unit name", "name" }, { "RarityText", "RARITY", "label" }, { "Chance", "1%", "value" } }) do
		S.put(S.text(c, row[1], row[2], { ZIndex = 13 }, row[3], rows[i][2]),
			{ x + 8, t + rows[i][1], w - 16, rows[i][2] }, { 2, artPh + (i - 1) * 15, pw - 4, 16 })
	end

	local rs = S.new("UIStroke", {
		Name = "RarityStroke", Color = S.White, Thickness = 4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
	}, c)
	S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Violet, C.Violet), Rotation = 90 }, rs)
end

function Summon.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Summon", "SUMMON")

	-- on phones the tabs sit in the title bar, to leave room for the cards
	for i, key in ipairs({ "Gems", "Coins" }) do
		S.put(Common.tab(S, content, key, key == "Gems" and "GEM BANNER" or "COIN BANNER", { ZIndex = 20 }, Seq.Purple),
			{ 199 + (i - 1) * 312, 215, 296, 58 }, { 228 + (i - 1) * 240, -45, 234, 44 })
	end
	S.put(S.text(content, "SecretOdds", "Secret ??? unit: 0.001%", { ZIndex = 13, TextColor3 = C.Pale }, "name", 24),
		{ 830, 215, 510, 58 }, { 8, 4, 300, 20 })
	Common.chip(S, content, "RotationTimer", "New units in 42:18", { 1356, 213, 218, 62 }, { 390, 4, 210, 20 })
	Common.chip(S, content, "Currency", "1,340", { 1588, 213, 131, 62 }, { 620, 4, 132, 20 })

	card(S, content, "Slot1", { 199, 297, 326, 552 }, { 8, 32, 134, 190 }, true)
	card(S, content, "Slot2", { 545, 297, 326, 552 }, { 149, 32, 134, 190 }, true)
	for i = 0, 5 do
		local col, row = i % 3, i // 3
		card(S, content, "Slot" .. (i + 3), { 911 + col * 278, 297 + row * 286, 258, 266 },
			{ 295 + col * 155, 32 + row * 98, 147, 92 })
	end

	for i, color in ipairs({ Seq.Cool, Seq.Purple, Seq.Gold }) do
		local x = 199 + (i - 1) * 517
		local b = S.put(S.button(content, "Option" .. i, "SUMMON x1", { ZIndex = 13 }, { fill = color, maxSize = 44 }),
			{ x, 875, 492, 108 }, { 8 + (i - 1) * 251, 230, 242, 46 })
		local label = b.Label
		label.TextXAlignment = Enum.TextXAlignment.Left
		S.put(label, { x + 26, 890, 296, 78 }, { 8, 6, 140, 34 })
		S.put(S.text(b, "Cost", "50", { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 15 }, "value", 38),
			{ x + 360, 895, 104, 68 }, { 176, 8, 58, 30 })
	end
end

return Summon
