-- DAILY REWARDS: timer, six small day cards and the big day 7 on the right.
-- Each card: Outline (the script colours it), Day, RewardIcon or Glyph, RewardName, Status.
-- Day 7 has a Hint and shows its Status on a bar.
local Common = require(script.Parent.Common)

local Daily = {}

function Daily.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local _, content = S.menu(screen, "Daily", "DAILY REWARDS")
	Common.chip(S, content, "Timer", "Next reward in 00:00:00", { 197, 215, 340, 60 }, { 8, 6, 216, 26 })
	S.put(S.text(content, "Note", "Missing a day does not reset you.", {
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13,
	}, "small", 24), { 1200, 230, 527, 32 }, { 400, 8, 352, 20 })

	for day = 1, 7 do
		local big = day == 7
		local col, row = (day - 1) % 3, (day - 1) // 3
		local x, y = 197 + col * 336, 295 + row * 354
		local card = S.new("TextButton", {
			Name = "Day" .. day, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12,
		}, content)
		if big then
			S.put(card, { 1205, 295, 522, 690 }, { 524, 38, 228, 236 })
		else
			S.put(card, { x, y, 318, 336 }, { 8 + col * 171, 38 + row * 120, 165, 116 })
		end
		S.panel(card, "Fill", { ZIndex = 12 }, {
			fill = big and S.seq(Color3.fromRGB(150, 98, 22), Color3.fromRGB(50, 34, 18)) or Seq.Row, border = false,
		})
		S.corner(card, 8)
		S.new("UIStroke", { Name = "Outline", Color = C.Black, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		S.reactive(card, 8)

		local icon = S.new("ImageLabel", {
			Name = "RewardIcon", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, Visible = false, ZIndex = 13,
		}, card)
		if big then
			S.put(S.text(card, "Day", "DAY 7", { ZIndex = 13 }, "title", 74), { 1235, 330, 462, 84 }, { 8, 6, 212, 36 })
			S.put(icon, { 1346, 460, 240, 240 }, { 64, 46, 100, 78 })
			S.put(S.text(card, "Glyph", "?", { TextColor3 = C.Yellow, ZIndex = 13 }, "glow", 260), { 1346, 450, 240, 260 }, { 64, 46, 100, 78 })
			S.put(S.text(card, "RewardName", "BIG REWARD", { ZIndex = 13 }, "head", 46), { 1235, 746, 462, 60 }, { 8, 122, 212, 28 })
			S.put(S.text(card, "Hint", "Come back 6 more times to get it", { TextWrapped = true, ZIndex = 13 }, "body", 24), { 1235, 806, 462, 32 }, { 14, 150, 200, 33 })
			local bar = S.put(S.panel(card, "StatusBar", { ZIndex = 13 }, { fill = Seq.Dark }), { 1236, 866, 460, 88 }, { 8, 184, 212, 44 })
			S.panel(bar, "Ready", { Visible = false, ZIndex = 13 }, { fill = Seq.Go })
			S.put(S.text(bar, "Status", "LOCKED", { ZIndex = 14 }, "head", 36), { 1246, 880, 440, 60 }, { 6, 8, 200, 28 })
		else
			S.put(S.text(card, "Day", "DAY " .. day, { ZIndex = 13 }, "head", 38), { x + 20, y + 36, 278, 48 }, { 4, 4, 157, 24 })
			S.put(icon, { x + 90, y + 92, 138, 122 }, { 54, 30, 57, 42 })
			S.put(S.text(card, "Glyph", "?", { ZIndex = 13 }, "glow", 90), { x + 90, y + 100, 138, 106 }, { 54, 30, 57, 42 })
			S.put(S.text(card, "RewardName", "100 Coins", { ZIndex = 13 }, "name", 28), { x + 14, y + 224, 290, 36 }, { 4, 73, 157, 20 })
			S.put(S.text(card, "Status", "Locked", { ZIndex = 13 }, "value", 24), { x + 14, y + 266, 290, 34 }, { 4, 93, 157, 20 })
		end
	end
end

return Daily
