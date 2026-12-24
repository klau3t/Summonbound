-- HUD: four tiles (left), currencies (bottom left), the three equipped units (bottom centre)
-- and the active quests (top right). On phones the currencies move to the top, clear of the
-- thumbstick. Each group keeps its shape and hangs from its own corner on every screen.
local Common = require(script.Parent.Common)

local HUD = {}

function HUD.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local LEFT = Enum.TextXAlignment.Left
	local hud = S.box(S.frame(screen, "HUD", { ZIndex = 1 }), { 0, 0, 1920, 1080 }, { 844, 390 })

	-- ax, ay: the corner or edge it hangs from
	local function group(name, ax, ay, pc, phone)
		local g = S.put(S.frame(hud, name), pc, phone)
		g.AnchorPoint = Vector2.new(ax, ay)
		g.Position = UDim2.fromScale((pc[1] + ax * pc[3]) / 1920, (pc[2] + ay * pc[4]) / 1080)
		g:SetAttribute("Phone_Position", UDim2.fromScale((phone[1] + ax * phone[3]) / 844, (phone[2] + ay * phone[4]) / 390))
		S.new("UIAspectRatioConstraint", { AspectRatio = pc[3] / pc[4] }, g)
			:SetAttribute("Phone_AspectRatio", phone[3] / phone[4])
		return g
	end

	------------------------------------------------------------------
	-- NAV
	------------------------------------------------------------------
	local nav = group("Nav", 0, 0.5, { 28, 330, 360, 360 }, { 12, 62, 230, 132 })
	for i, it in ipairs({
		{ "Play", Seq.Play }, { "Inventory", Seq.Cool }, { "Warp", Seq.Warp }, { "Quests", Seq.Quest },
	}) do
		local col, row = (i - 1) % 2, (i - 1) // 2
		S.put(S.button(nav, it[1], string.upper(it[1]), {}, { fill = it[2], maxSize = 30, padX = 0 }),
			{ 28 + col * 188, 330 + row * 188, 172, 172 }, { col * 118, row * 70, 112, 62 })
	end

	------------------------------------------------------------------
	-- CURRENCIES
	------------------------------------------------------------------
	local stats = group("Currencies", 0, 1, { 28, 834, 250, 218 }, { 240, 8, 354, 30 })
	for i, c in ipairs(env.config.Currencies) do
		local y = 834 + (i - 1) * 76
		local row = S.put(S.panel(stats, c.Name, {}, { fill = Seq.Row }), { 28, y, 250, 66 }, { (i - 1) * 120, 0, 114, 30 })
		S.put(S.new("ImageLabel", {
			Name = "Icon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, ZIndex = 2,
		}, row), { 42, y + 8, 54, 50 }, { 4, 2, 26, 26 })
		S.put(S.text(row, "Value", "0", { TextXAlignment = LEFT, ZIndex = 2 }, "value", 30),
			{ 106, y + 14, 162, 38 }, { 34, 4, 76, 22 })
	end

	------------------------------------------------------------------
	-- EQUIPPED UNITS
	------------------------------------------------------------------
	local units = group("Units", 0.5, 1, { 610, 750, 700, 310 }, { 212, 260, 420, 128 })
	for i, at in ipairs({
		{ { 635, 782, 198, 262 }, { 8, 12, 132, 112 }, -8 },
		{ { 850, 758, 220, 290 }, { 144, 4, 132, 114 }, 0 },
		{ { 1087, 782, 198, 262 }, { 280, 12, 132, 112 }, 8 },
	}) do
		local slot = Common.itemCard(S, units, "Slot" .. i)
		slot.Rotation = at[3]
		slot.LayoutOrder = i
		slot.SelectedRing.Border.Color = C.Yellow
		-- picture for Common / Uncommon outlines (MenuConfig.RarityFrames)
		S.new("ImageLabel", {
			Name = "RarityFrame", BackgroundTransparency = 1, Image = "", Visible = false,
			Size = UDim2.fromScale(1, 1), ZIndex = 4,
		}, slot)
		S.text(slot, "Plus", "+", {
			Position = UDim2.fromScale(0.2, 0.18), Size = UDim2.fromScale(0.6, 0.5), TextColor3 = C.Yellow, ZIndex = 3,
		}, "head", 90)
		S.put(slot, at[1], at[2])
	end

	------------------------------------------------------------------
	-- ACTIVE QUESTS  (Quest3 is not shown on phones)
	------------------------------------------------------------------
	local tracker = group("QuestTracker", 1, 0, { 1498, 22, 396, 250 }, { 606, 8, 230, 162 })
	tracker.Visible = false
	local header = S.put(S.panel(tracker, "Header", {}, { fill = Seq.Quest }), { 1498, 22, 396, 46 }, { 0, 0, 230, 26 })
	S.put(S.text(header, "Label", "ACTIVE QUESTS", { TextXAlignment = LEFT, ZIndex = 2 }, "head", 26),
		{ 1516, 28, 360, 34 }, { 8, 3, 214, 20 })
	for i = 1, 3 do
		local y, py = 68 + (i - 1) * 68, 28 + (i - 1) * 45
		local row = S.put(S.panel(tracker, "Quest" .. i, {}, { fill = Seq.Panel }), { 1498, y, 396, 68 }, { 0, py, 230, 44 })
		local name = S.put(S.text(row, "QuestName", "Summon 10 units", {
			TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
		}, "name", 20), { 1516, y + 8, 270, 26 }, { 8, 4, 160, 20 })
		-- long texts end in ... on phones instead of getting tiny
		name:SetAttribute("Phone_TextScaled", false)
		name.TextSize = 15
		S.put(S.text(row, "Count", "4 / 10", { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2 }, "small", 20),
			{ 1790, y + 8, 86, 26 }, { 170, 4, 52, 20 })
		local bar = Common.xpBar(S, row, "Bar", { 1518, y + 40, 356, 18 }, { 8, 28, 214, 10 }, Seq.Go)
		bar.Label:Destroy()
	end
end

return HUD
