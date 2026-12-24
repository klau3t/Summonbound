-- TRAITS: your units | the picked unit with its slots and the ROLL button | every trait with
-- its chance, and which rarities to ask about before replacing. Template: TraitSlot.
local Common = require(script.Parent.Common)

local Passives = {}

function Passives.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Passives", "TRAITS")

	------------------------------------------------------------------
	-- LEFT: YOUR UNITS
	------------------------------------------------------------------
	local left = S.put(S.panel(content, "Units", { ZIndex = 12 }), { 197, 219, 380, 768 }, { 8, 6, 138, 268 })
	S.put(S.text(left, "Heading", "YOUR UNITS", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 216, 234, 340, 34 }, { 8, 4, 124, 20 })
	S.put(S.text(left, "Hint", "Legendary and up have traits", { TextXAlignment = LEFT, ZIndex = 13 }, "small", 20),
		{ 216, 265, 340, 26 }, false)
	S.put(S.scroller(left, "Grid", { BackgroundTransparency = 1, ZIndex = 13 }, "grid"),
		{ 201, 292, 372, 690 }, { 0, 26, 138, 240 }).Border:Destroy()
	S.put(S.text(left, "Empty", "You have no Legendary or higher units yet", {
		TextWrapped = true, Visible = false, ZIndex = 14,
	}, "small", 24), { 227, 480, 320, 100 }, { 8, 80, 114, 90 })

	------------------------------------------------------------------
	-- MIDDLE: THE PICKED UNIT
	------------------------------------------------------------------
	local mid = S.put(S.panel(content, "Detail", { ZIndex = 12 }), { 595, 219, 770, 768 }, { 152, 6, 454, 268 })
	local face = S.put(S.panel(mid, "Face", { ZIndex = 13 }, { fill = Seq.Row }), { 621, 239, 94, 94 }, false)
	S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromScale(1, 1), ZIndex = 14,
	}, face)
	S.put(S.text(face, "Initial", "F", { ZIndex = 14 }, "glow", 60), { 631, 249, 74, 74 })
	S.put(S.text(mid, "UnitName", "Flame Shogun", { TextXAlignment = LEFT, ZIndex = 13 }, "title", 40),
		{ 734, 250, 600, 48 }, { 10, 4, 200, 24 })
	S.put(S.text(mid, "Sub", "Mythical · 2 trait slots", { TextXAlignment = LEFT, RichText = true, ZIndex = 13 }, "small", 24),
		{ 734, 296, 600, 30 }, { 216, 7, 230, 19 })
	local slotRow = S.put(S.frame(mid, "SlotRow", { ZIndex = 13 }), { 621, 353, 718, 328 }, { 2, 34, 450, 144 })
	S.list(slotRow, UDim.new(0.006, 0), {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	S.put(S.text(mid, "Hint", "Lock a slot to keep its trait.", { ZIndex = 13 }, "small", 22),
		{ 621, 694, 718, 30 }, false)
	S.put(S.text(mid, "Grades", "Grades", { RichText = true, ZIndex = 13 }, "value", 24),
		{ 621, 730, 718, 34 }, { 6, 181, 442, 20 })
	S.put(S.text(mid, "Balance", "You have 0 gems and 0 coins", { ZIndex = 13 }, "small", 22),
		{ 621, 818, 718, 30 }, { 6, 200, 442, 18 })
	local roll, label = S.button(mid, "Roll", "ROLL 1 SLOT", { ZIndex = 13 }, {
		fill = Seq.Cool, looks = { Off = Seq.Dark }, maxSize = 40, align = RIGHT,
	})
	S.put(roll, { 621, 863, 718, 94 }, { 6, 220, 442, 44 })
	label.Size = UDim2.fromScale(0.5, 1)
	for i, name in ipairs({ "RollPrice", "LockPrice" }) do
		S.put(S.text(roll, name, "75", { TextXAlignment = RIGHT, ZIndex = 15 }, "value", 32),
			{ 990 + (i - 1) * 162, 885, 150, 50 }, { 226 + (i - 1) * 104, 8, 98, 28 })
	end

	------------------------------------------------------------------
	-- RIGHT: EVERY TRAIT AND ITS CHANCE, ASK BEFORE REPLACING
	------------------------------------------------------------------
	local list = S.put(S.panel(content, "TraitList", { ZIndex = 12 }), { 1383, 219, 345, 430 }, { 612, 6, 140, 268 })
	S.put(S.text(list, "Heading", "TRAIT LIST", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 1405, 234, 300, 34 }, { 8, 4, 124, 20 })
	for i = 1, 6 do
		local y = 275 + (i - 1) * 59
		local row = S.put(S.panel(list, "Trait" .. i, { ZIndex = 13 }, { fill = Seq.Row, thickness = 2 }),
			{ 1405, y, 302, 50 }, { 5, 28 + (i - 1) * 39.5, 130, 37 })
		S.put(S.text(row, "TraitName", "Scholar", { TextXAlignment = LEFT, ZIndex = 14 }, "value", 22),
			{ 1417, y + 11, 100, 28 }, { 4, 1, 80, 19 })
		S.put(S.text(row, "Chance", "45%", { ZIndex = 14 }, "value", 20), { 1519, y + 11, 54, 28 }, { 85, 1, 42, 19 })
		S.put(S.text(row, "Stat", "XP Gain", { TextXAlignment = RIGHT, ZIndex = 14 }, "small", 18),
			{ 1573, y + 11, 124, 28 }, { 4, 18, 122, 18 })
	end

	local ask = S.put(S.panel(content, "Ask", { ZIndex = 20 }), { 1383, 667, 345, 320 }, { 146, -45, 560, 44 })
	S.put(S.text(ask, "Heading", "ASK BEFORE REPLACING", {
		TextXAlignment = LEFT, TextWrapped = true, TextColor3 = C.Yellow, ZIndex = 21,
	}, "head", 26), { 1405, 682, 304, 34 }, { 8, 10, 44, 24 })
	for i, rarity in ipairs({ "Epic", "Legendary", "Mythical" }) do
		local px = ({ 58, 182, 366 })[i] -- in the title bar on phones
		local pw = ({ 42, 100, 86 })[i]
		local y = 736 + (i - 1) * 74
		S.put(S.text(ask, rarity .. "Label", rarity, { TextXAlignment = LEFT, ZIndex = 21 }, "value", 26),
			{ 1405, y + 6, 180, 32 }, { px, 11, pw, 22 })
		Common.toggle(S, ask, rarity, { 1605, y, 102, 44 }, { px + pw + 2, 0, 68, 44 })
	end

	------------------------------------------------------------------
	-- TEMPLATE  TraitSlot: RarityStroke, SlotLabel, Tier, Grade (tile), TraitName, Value, Lock
	------------------------------------------------------------------
	local slot = S.panel(templates, "TraitSlot", { ZIndex = 13 }, { fill = Seq.Row, border = false })
	S.box(slot, { 0, 0, 350, 328 }, { 124, 144 })
	S.new("UIStroke", { Name = "RarityStroke", Color = C.Violet, Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, slot)
	S.put(S.text(slot, "SlotLabel", "SLOT 1", { TextXAlignment = LEFT, ZIndex = 14 }, "small", 22), { 16, 12, 130, 30 }, false)
	S.put(S.text(slot, "Tier", "LEGENDARY", { TextXAlignment = RIGHT, ZIndex = 14 }, "value", 22), { 150, 12, 184, 30 }, false)
	-- a square in the middle, however narrow the slot is
	local gradeBox = S.put(S.frame(slot, "GradeBox", { ZIndex = 14 }), { 0, 50, 350, 100 }, { 0, 5, 124, 38 })
	local tile = S.panel(gradeBox, "Grade", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 14,
	}, { fill = Seq.Dark })
	S.text(tile, "Label", "S", {
		Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 15,
	}, "glow", 60)
	S.put(S.text(slot, "TraitName", "Precision", { ZIndex = 14 }, "name", 32), { 8, 160, 334, 38 }, { 2, 46, 120, 18 })
	S.put(S.text(slot, "Value", "+9% Crit Chance", { TextColor3 = C.Green, TextWrapped = true, ZIndex = 14 }, "value", 24),
		{ 8, 200, 334, 30 }, { 0, 63, 124, 36 })
	S.put(S.button(slot, "Lock", "LOCK", { ZIndex = 14 }, { fill = Seq.Dark, looks = { On = Seq.Go }, maxSize = 28 }),
		{ 18, 240, 314, 58 }, { 4, 99, 116, 44 })
end

return Passives
