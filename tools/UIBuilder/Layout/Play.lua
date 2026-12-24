-- PLAY: tabs, the world list with eight big level buttons under it (left), and the
-- chosen level with its rewards and the PLAY button (right). Template: WorldRow.
local Common = require(script.Parent.Common)

local Play = {}

function Play.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Play", "PLAY")

	-- on phones the tabs sit in the title bar
	for i, name in ipairs({ "Worlds", "Raids", "Events" }) do
		S.put(Common.tab(S, content, name, string.upper(name), { ZIndex = 20 }, Seq.Go),
			{ 199 + (i - 1) * 516, 215, 498, 60 }, { 200 + (i - 1) * 169, -45, 163, 44 })
	end

	local left = S.put(S.panel(content, "Left", { ZIndex = 12 }), { 199, 295, 796, 688 }, { 8, 6, 400, 268 })
	local list = S.put(S.scroller(left, "Worlds", { BackgroundTransparency = 1, ZIndex = 13 }),
		{ 203, 299, 788, 404 }, { 2, 2, 396, 136 })
	list.Border:Destroy()
	S.put(S.text(left, "LevelsTitle", "LEVELS", {
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 26), { 218, 708, 300, 32 }, { 10, 140, 200, 18 })
	for n = 1, 8 do
		local col, row = (n - 1) % 4, (n - 1) // 4
		local b = S.put(S.button(left, "Level" .. n, tostring(n), { ZIndex = 13 }, {
			fill = Seq.Dark, looks = { Open = Seq.Go, Beaten = Seq.Cool }, maxSize = 56, padX = 2,
		}), { 220 + col * 190, 750, 170, 97 }, { 10 + col * 97, 162 + row * 52, 89, 45 })
		if row == 1 then b.Position = b.Position + UDim2.fromScale(0, 117 / 688) end
		S.ring(b, S.White)
	end

	-- the chosen level
	local preview = S.put(S.panel(content, "Preview", { ZIndex = 12 }, {
		fill = S.seq(Color3.fromRGB(90, 206, 170), Color3.fromRGB(42, 108, 140)),
	}), { 1018, 296, 706, 324 }, { 416, 6, 336, 92 })
	local band = S.put(S.frame(preview, "Band", {
		BackgroundTransparency = 0.25, BackgroundColor3 = C.Deep, ZIndex = 13,
	}), { 1018, 534, 706, 86 }, { 0, 42, 336, 50 })
	S.corner(band, 8)
	S.put(S.text(band, "WorldName", "World 1", { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14 }, "head", 34),
		{ 1038, 548, 666, 38 }, { 10, 3, 316, 24 })
	S.put(S.text(band, "Info", "Level 1 · 10 waves · No boss", { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14 }, "small", 19),
		{ 1038, 587, 666, 23 }, { 10, 28, 316, 17 })

	local rewards = S.put(S.panel(content, "Rewards", { ZIndex = 12 }), { 1018, 640, 706, 245 }, { 416, 106, 336, 112 })
	S.put(S.text(rewards, "Heading", "REWARDS", {
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 26), { 1036, 651, 300, 32 }, { 10, 4, 200, 17 })
	for i, kind in ipairs({ "Coins", "Gems", "Tickets", "UnitXP" }) do
		Common.rewardBox(S, rewards, kind, { 1038 + (i - 1) * 171, 694, 153, 154 }, { 8 + (i - 1) * 81, 24, 76, 82 })
	end

	S.put(S.button(content, "Begin", "PLAY", { ZIndex = 13 }, { fill = Seq.Go, maxSize = 48 }),
		{ 1018, 904, 706, 78 }, { 416, 226, 336, 48 })
	S.put(S.text(content, "Empty", "Nothing here yet. Coming later!", { Visible = false, ZIndex = 13 }, "name", 30),
		{ 1018, 560, 706, 60 }, { 416, 120, 336, 40 })

	-- WORLD ROW
	local row = S.box(S.button(templates, "WorldRow", "World 1", {
		Size = UDim2.new(1, 0, 0, 118),
	}, { fill = Seq.Row, studs = false }), { 218, 314, 746, 118 }, { 370, 62 })
	row:SetAttribute("Phone_Size", UDim2.new(1, 0, 0, 62))
	S.ring(row, C.Green)
	S.put(S.panel(row, "Picture", { ZIndex = 2 }, {
		fill = S.seq(Color3.fromRGB(90, 206, 170), Color3.fromRGB(42, 108, 140)),
	}), { 235, 331, 124, 80 }, { 8, 8, 66, 46 })
	row.Label.TextXAlignment = Enum.TextXAlignment.Left
	S.put(row.Label, { 370, 340, 370, 42 }, { 80, 7, 180, 26 })
	row.Label.UITextSizeConstraint.MaxTextSize = 32
	S.put(S.text(row, "Sub", "0 / 8 levels beaten", { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, "small", 20),
		{ 376, 380, 370, 24 }, { 86, 34, 174, 18 })
	local state = S.put(S.panel(row, "State", { ZIndex = 2 }, { fill = Seq.Go }), { 760, 339, 184, 64 }, { 256, 14, 108, 34 })
	S.put(S.text(state, "Label", "SELECTED", { ZIndex = 3 }, "value", 26), { 768, 347, 168, 48 }, { 3, 6, 102, 22 })
end

return Play
