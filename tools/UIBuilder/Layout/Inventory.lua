-- INVENTORY: tabs, unit counter with + (more room), sort and search over the card grid,
-- and the picked thing's details in their own panel to the right of the window (Side).
-- SlotPicker: which team slot to equip to.
local Common = require(script.Parent.Common)

local Inventory = {}

function Inventory.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local frame, content = S.menu(screen, "Inventory", "INVENTORY", {
		box = { 90, 110, 1290, 900 }, phone = { 528, 326 }, phoneX = 306, neon = true, exact = true, phoneBanner = 172,
	})

	-- on phones the tabs sit in the title bar
	local x = 117
	for _, tab in ipairs({ { "Units", 146, 174, 76 }, { "Items", 146, 254, 76 }, { "Cosmetics", 206, 334, 146 } }) do
		S.put(Common.tab(S, content, tab[1], string.upper(tab[1]), { ZIndex = 20 }),
			{ x, 217, tab[2], 56 }, { tab[3], -45, tab[4], 44 })
		x += tab[2] + 14
	end
	Common.chip(S, content, "Capacity", "Units 15 / 200", { 679, 217, 226, 56 }, { 166, 6, 130, 44 })
	S.put(S.button(content, "Expand", "+", { ZIndex = 13 }, { fill = Seq.Go, looks = { Maxed = Seq.Dark }, maxSize = 44 }),
		{ 919, 217, 56, 56 }, { 302, 6, 44, 44 })
	Common.sortControl(S, content, "Sort", { 997, 217, 356, 56 }, { 352, 6, 168, 44 })

	S.put(S.panel(content, "GridPanel", { ZIndex = 11 }), { 117, 293, 1236, 690 }, false)
	S.put(S.textBox(content, "Search", "Search...", { ZIndex = 14 }), { 134, 308, 376, 44 }, { 8, 6, 152, 44 })
	S.put(S.scroller(content, "Grid", { BackgroundTransparency = 1, ZIndex = 12 }, "grid"),
		{ 121, 360, 1230, 620 }, { 8, 56, 512, 220 }).Border:Destroy()
	S.put(S.text(content, "Empty", "Nothing here yet", { Visible = false, ZIndex = 13 }, "name", 28),
		{ 317, 600, 836, 50 }, { 60, 140, 400, 30 })

	------------------------------------------------------------------
	-- DETAILS
	------------------------------------------------------------------
	local side = S.put(S.panel(frame, "Side", { ZIndex = 12, Active = true }, { thickness = 4 }),
		{ 1396, 198, 440, 760 }, { 534, 0, 226, 326 })
	S.glow(side)
	S.put(S.frame(side, "Card", { ZIndex = 13 }), { 1423, 225, 210, 210 }, { 8, 8, 88, 88 })
	S.put(S.button(side, "Favorite", "☆", { ZIndex = 16 }, {
		fill = Seq.Dark, looks = { On = Seq.Quest }, maxSize = 34, studs = false, padX = 0, padY = 0,
	}), { 1583, 231, 44, 44 }, { 52, 8, 44, 44 })
	S.put(S.text(side, "ItemName", "Flame Ronin", { TextWrapped = true, ZIndex = 13 }, "name", 30),
		{ 1650, 226, 172, 80 }, { 102, 8, 120, 42 })
	local element = S.put(S.panel(side, "Element", { ZIndex = 13 }, { fill = Seq.Gold }),
		{ 1690, 316, 92, 92 }, { 110, 56, 104, 36 })
	element:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	S.put(S.text(element, "Label", "Fire", { ZIndex = 14 }, "value", 22), { 1696, 346, 80, 32 }, { 4, 8, 96, 20 })
	for i = 1, 4 do
		Common.statRow(S, side, "Stat" .. i, "Rarity", { 1421, 461 + (i - 1) * 49, 390, 38 }, { 8, 102 + (i - 1) * 25, 210, 22 })
	end
	Common.xpBar(S, side, "XPBar", { 1421, 671, 390, 34 }, { 8, 203, 210, 20 })
	S.put(S.text(side, "Description", "", {
		TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Visible = false, ZIndex = 13,
	}, "body", 22), { 1421, 671, 390, 160 }, { 8, 203, 210, 66 })
	for i, a in ipairs({
		{ "FeedBtn", "FEED", { fill = S.seq(Color3.fromRGB(255, 170, 60), Color3.fromRGB(245, 115, 30)) } },
		{ "EquipBtn", "EQUIP", { fill = Seq.Go, looks = { Unequip = Seq.Dark } } },
		{ "InspectBtn", "INSPECT", { fill = Seq.Cool } },
		{ "SellBtn", "SELL", { fill = Seq.Stop } },
	}) do
		local col, row = (i - 1) % 2, (i - 1) // 2
		a[3].maxSize = 32
		S.put(S.button(side, a[1], a[2], { ZIndex = 13 }, a[3]),
			{ 1423 + col * 204, 729 + row * 106, 182, 84 }, { 8 + col * 107, 229 + row * 48, 103, 44 })
	end
	S.put(S.button(side, "ActionBtn", "WEAR", { Visible = false, ZIndex = 13 }, { fill = Seq.Go, maxSize = 32 }),
		{ 1423, 835, 386, 84 }, { 8, 277, 210, 44 })

	------------------------------------------------------------------
	-- EQUIP: PICK A SLOT
	------------------------------------------------------------------
	S.frame(content, "ModalDim", {
		BackgroundTransparency = 0.35, BackgroundColor3 = C.Black, Active = true, Visible = false, ZIndex = 30,
	})
	local picker = S.put(S.panel(content, "SlotPicker", { Visible = false, Active = true, ZIndex = 31 }, { thickness = 4 }),
		{ 435, 340, 600, 480 }, { 84, 24, 360, 232 })
	S.put(S.text(picker, "Title", "PICK A SLOT", { ZIndex = 32 }, "title", 42), { 465, 360, 470, 60 }, { 12, 10, 290, 32 })
	S.put(S.button(picker, "Cancel", "X", { ZIndex = 32 }, { fill = Seq.Stop, maxSize = 36, studs = false }),
		{ 955, 362, 56, 56 }, { 308, 6, 44, 44 })
	for i = 1, 3 do
		S.put(S.button(picker, "Slot" .. i, "SLOT " .. i, { ZIndex = 32 }, { fill = Seq.Dark, selected = Seq.Go, maxSize = 28 }),
			{ 465, 445 + (i - 1) * 118, 540, 98 }, { 12, 58 + (i - 1) * 56, 336, 48 })
	end
end

return Inventory
