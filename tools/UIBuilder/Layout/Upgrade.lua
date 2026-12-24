-- UPGRADE (feeding): the unit with its level and power before and after on the left, the
-- units and items to feed on the right, and the total with CLEAR and FEED under them.
local Common = require(script.Parent.Common)

local Upgrade = {}

function Upgrade.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Upgrade", "UPGRADE")

	------------------------------------------------------------------
	-- LEFT: the unit
	------------------------------------------------------------------
	local left = S.put(S.panel(content, "Unit", { ZIndex = 12 }), { 199, 221, 436, 764 }, { 8, 6, 200, 268 })
	S.put(S.frame(left, "Card", { ZIndex = 13 }), { 270, 241, 294, 330 }, { 38, 6, 124, 112 })
	S.put(S.text(left, "Level", "Level 42", { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 }, "head", 34),
		{ 225, 586, 220, 44 }, { 8, 122, 110, 20 })
	S.put(S.text(left, "NewLevel", "→ 44", {
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Green, ZIndex = 13,
	}, "head", 34), { 450, 586, 160, 44 }, { 120, 122, 72, 20 })
	Common.xpBar(S, left, "XPBar", { 225, 637, 384, 36 }, { 8, 145, 184, 20 }, Seq.Go)
	Common.statRow(S, left, "Power", "Power", { 225, 690, 384, 52 }, { 8, 171, 184, 32 })
	S.put(S.button(left, "ChangeUnit", "CHANGE UNIT", { ZIndex = 13 }, { fill = Seq.Dark, maxSize = 26 }),
		{ 225, 883, 384, 58 }, { 8, 216, 184, 45 })

	------------------------------------------------------------------
	-- RIGHT: what to feed (on phones the tabs sit in the title bar)
	------------------------------------------------------------------
	for i, name in ipairs({ "All", "Units", "Items" }) do
		S.put(Common.tab(S, content, name, string.upper(name), { ZIndex = 20 }, Seq.Go),
			{ 657 + (i - 1) * 162, 221, 146, 58 }, { 272 + (i - 1) * 146, -45, 140, 44 })
	end
	S.put(S.text(content, "Hint", "Tap what you want to feed", { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13 }, "name", 24),
		{ 1290, 232, 436, 38 }, false)
	S.put(S.scroller(content, "Grid", { ZIndex = 12 }, "grid", { CellPadding = UDim2.fromOffset(16, 16) }),
		{ 657, 299, 1069, 556 }, { 216, 6, 536, 214 })
	S.put(S.text(content, "Empty", "Nothing to feed here", { Visible = false, ZIndex = 13 }, "name", 28),
		{ 757, 540, 869, 50 }, { 260, 90, 440, 30 })

	local bar = S.put(S.panel(content, "Total", { ZIndex = 12 }, { fill = Seq.Row }), { 657, 877, 1069, 108 }, { 216, 226, 536, 48 })
	S.put(S.text(bar, "Count", "0 selected", { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 }, "head", 32),
		{ 684, 895, 400, 42 }, { 10, 4, 230, 21 })
	S.put(S.text(bar, "XP", "+0 XP", {
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Green, ZIndex = 13,
	}, "value", 26), { 684, 937, 400, 32 }, { 10, 25, 230, 19 })
	S.put(S.button(bar, "Clear", "CLEAR", { ZIndex = 13 }, { fill = Seq.Dark, maxSize = 30 }),
		{ 1114, 891, 186, 80 }, { 262, 2, 110, 44 })
	S.put(S.button(bar, "Feed", "FEED", { ZIndex = 13 }, { fill = Seq.Go, looks = { Off = Seq.Dark }, maxSize = 42 }),
		{ 1332, 891, 376, 80 }, { 380, 2, 152, 44 })
end

return Upgrade
