-- DAILY REWARDS: seven day cards (day 7 is the tall one on the right) + timer.
-- Each card: Fill (tinted by the game with the reward's colour), Border,
-- Day, RewardIcon, RewardName, Status. RewardName moves to its
-- IconPosition / IconSize attributes when the reward has a picture.
local Daily = {}

function Daily.build(S, screen, templates, env)
	local C = S.C
	local _, content = S.menu(screen, "Daily", "DAILY REWARDS", 1.5)

	local grid = S.frame(content, "Days", { Size = UDim2.fromScale(1, 0.84), ZIndex = 12 })

	local colW, gapX = 0.235, 0.02
	local rowH, gapY = 0.485, 0.03
	for day = 1, 7 do
		local pos, size
		if day == 7 then
			pos = UDim2.fromScale(3 * (colW + gapX), 0)
			size = UDim2.fromScale(colW, rowH * 2 + gapY)
		else
			local idx = (day - 1) % 3
			local row = day <= 3 and 0 or 1
			pos = UDim2.fromScale(idx * (colW + gapX), row * (rowH + gapY))
			size = UDim2.fromScale(colW, rowH)
		end
		local big = day == 7

		local card = S.new("TextButton", {
			Name = "Day" .. day,
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = pos,
			Size = size,
			ZIndex = 12,
		}, grid)
		local fill = S.frame(card, "Fill", {
			BackgroundTransparency = 0,
			BackgroundColor3 = C.Row1,
			ZIndex = 12,
		})
		S.corner(fill, 8)
		S.new("UIGradient", { Name = "Shade", Rotation = 90,
			Color = S.seq(S.White, Color3.fromRGB(150, 150, 175)) }, fill)
		S.new("UIStroke", { Name = "Border", Color = C.Violet, Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, fill)
		S.corner(S.stripes(fill, "Stripes", 0.94, 12), 8)

		S.text(card, "Day", "DAY " .. day, {
			Position = UDim2.fromScale(0.08, 0.05), Size = UDim2.fromScale(0.84, big and 0.08 or 0.16),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 13,
		}, "head", big and 34 or 26)
		S.new("ImageLabel", {
			Name = "RewardIcon", BackgroundTransparency = 1, Image = "",
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromScale(0.12, 0.2), Size = UDim2.fromScale(0.76, 0.42),
			Visible = false, ZIndex = 13,
		}, card)
		local name = S.text(card, "RewardName", big and "?" or "100 Coins", {
			Position = UDim2.fromScale(0.08, 0.25), Size = UDim2.fromScale(0.84, 0.4),
			TextWrapped = true, ZIndex = 13,
		}, "name", big and 30 or 22)
		name:SetAttribute("IconPosition", UDim2.fromScale(0.08, 0.62))
		name:SetAttribute("IconSize", UDim2.fromScale(0.84, 0.13))
		local status = S.frame(card, "StatusBar", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.fromScale(0.8, big and 0.08 or 0.17),
			BackgroundTransparency = 0.45, BackgroundColor3 = C.Black, ZIndex = 13,
		})
		S.cutGradient(status, 6).Name = "Shape"
		S.text(status, "Status", "LOCKED", { ZIndex = 14, TextColor3 = C.Lavender }, "head", big and 28 or 22)
		S.reactive(card, 0)
	end

	local timer = S.frame(content, "TimerBar", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.885),
		Size = UDim2.fromScale(0.7, 0.1),
		ZIndex = 12,
	})
	S.dress(timer, { cut = 10, thickness = 2, fill = S.Seq.Row })
	S.text(timer, "Timer", "NEXT REWARD IN:  00:00:00", { ZIndex = 13, TextColor3 = C.Yellow }, "head", 28)
end

return Daily
