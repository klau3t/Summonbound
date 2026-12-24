-- EVOLVE: Choose (the units that can evolve) and Unit (the picked unit, what it needs and a
-- black shadow of what it becomes). Template: NeedRow.
local Common = require(script.Parent.Common)

local Evolve = {}

function Evolve.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local LEFT = Enum.TextXAlignment.Left
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Evolve", "EVOLVE", { neon = true })
	local PC, PHONE = { 170, 195, 1580, 815 }, { 0, 0, 760, 280 }

	------------------------------------------------------------------
	-- CHOOSE A UNIT
	------------------------------------------------------------------
	local choose = S.put(S.frame(content, "Choose", { ZIndex = 12 }), PC, PHONE)
	S.put(S.text(choose, "Heading", "Choose a unit to evolve", { TextXAlignment = LEFT, ZIndex = 13 }, "head", 40),
		{ 197, 221, 700, 50 }, { 12, 12, 330, 30 })
	S.put(S.textBox(choose, "Search", "Search...", { ZIndex = 13 }), { 1348, 217, 378, 56 }, { 512, 6, 240, 44 })
	S.put(S.scroller(choose, "Grid", { ZIndex = 12 }, "grid"), { 197, 293, 1529, 640 }, { 8, 56, 744, 188 })
	S.put(S.text(choose, "Note", "Only units from your inventory that can evolve show up here.", { ZIndex = 13 }, "small", 26),
		{ 197, 944, 1529, 40 }, { 8, 250, 744, 22 })

	------------------------------------------------------------------
	-- ONE UNIT
	------------------------------------------------------------------
	local one = S.put(S.frame(content, "Unit", { Visible = false, ZIndex = 12 }), PC, PHONE)
	local yours = Common.portrait(S, one, "Yours", { 197, 219, 480, 768 }, { 8, 6, 176, 268 }, {
		icon = { { 212, 270, 450, 520 }, { 8, 30, 160, 116 } },
		name = { { 212, 804, 450, 54 }, { 4, 150, 168, 26 } },
		rarity = { { 212, 860, 450, 34 }, { 4, 178, 168, 20 } },
	})
	Common.chip(S, yours, "Level", "Lv 60", { 215, 236, 90, 34 }, { 6, 6, 66, 22 })
	S.put(S.button(yours, "ChangeUnit", "CHANGE UNIT", { ZIndex = 14 }, { fill = Seq.Dark, maxSize = 26 }),
		{ 281, 911, 312, 60 }, { 8, 218, 160, 44 })

	local need = S.put(S.panel(one, "Need", { ZIndex = 12 }), { 696, 219, 532, 768 }, { 192, 6, 376, 268 })
	S.put(S.text(need, "Heading", "YOU NEED", { TextColor3 = C.Yellow, ZIndex = 13 }, "head", 34),
		{ 716, 236, 492, 44 }, { 8, 4, 360, 24 })
	local list = S.put(S.scroller(need, "List", { BackgroundTransparency = 1, ZIndex = 13 }, "grid"),
		{ 704, 284, 516, 446 }, { 2, 28, 372, 166 })
	list.Border:Destroy()
	S.put(S.text(need, "Note", "The units and coins get used up.", { ZIndex = 13 }, "small", 22),
		{ 716, 734, 492, 32 }, { 8, 196, 360, 18 })
	S.put(S.text(need, "Arrow", "→", { TextColor3 = C.Yellow, ZIndex = 13 }, "head", 90), { 862, 766, 200, 84 }, false)
	S.put(S.button(need, "Evolve", "EVOLVE", { ZIndex = 13 }, { fill = Seq.Go, looks = { Off = Seq.Dark }, maxSize = 56 }),
		{ 719, 859, 486, 110 }, { 8, 216, 360, 46 })

	-- the script turns the picture black until the unit has evolved
	local mystery = Common.portrait(S, one, "Mystery", { 1247, 219, 480, 768 }, { 576, 6, 176, 268 }, {
		icon = { { 1262, 270, 450, 520 }, { 8, 30, 160, 116 } },
		name = { { 1262, 804, 450, 54 }, { 8, 152, 160, 44 } },
		rarity = { { 1262, 860, 450, 40 }, { 4, 197, 168, 24 } },
	})
	mystery.Glow.BackgroundColor3 = C.Pink
	mystery.ItemName.TextWrapped = true
	S.corner(S.frame(mystery, "Flash", { BackgroundColor3 = S.White, ZIndex = 20 }), 8)

	------------------------------------------------------------------
	-- TEMPLATE  NeedRow: Tile (Icon, Label), Title, Have, Check, Outline (green or red)
	------------------------------------------------------------------
	local row = S.panel(templates, "NeedRow", { ZIndex = 14 }, { fill = Seq.Row, border = false })
	S.box(row, { 0, 0, 484, 126 }, { 340, 44 })
	S.new("UIStroke", {
		Name = "Outline", Color = C.Green, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, row)
	local tile = S.put(S.panel(row, "Tile", { ZIndex = 15 }, { fill = Seq.Cool }), { 16, 22, 82, 82 }, { 5, 5, 34, 34 })
	S.put(S.new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, ZIndex = 16,
	}, tile), { 20, 26, 74, 74 })
	S.put(S.text(tile, "Label", "60", { ZIndex = 16 }, "head", 36), { 22, 28, 70, 70 }, { 3, 3, 28, 28 })
	S.put(S.text(row, "Title", "Level 60", { TextXAlignment = LEFT, ZIndex = 15 }, "name", 28),
		{ 116, 32, 300, 34 }, { 48, 2, 240, 22 })
	S.put(S.text(row, "Have", "Yours is 42", { TextXAlignment = LEFT, ZIndex = 15 }, "small", 22),
		{ 116, 68, 300, 28 }, { 48, 24, 240, 18 })
	S.put(S.text(row, "Check", "✓", { ZIndex = 15 }, "value", 44), { 424, 36, 48, 54 }, { 304, 8, 28, 28 })
end

return Evolve
