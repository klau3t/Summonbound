-- QUEST LOG: tabs + DAILY REWARDS shortcut, quest list, rewards box,
-- requirements box. Templates: QuestRow, RewardRow.
local Common = require(script.Parent.Common)

local Quest = {}

function Quest.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Quest", "QUEST LOG", 1.45)

	local top = S.frame(content, "TopBar", { Size = UDim2.fromScale(1, 0.1), ZIndex = 13 })
	S.tabBar(top, "Tabs", { Size = UDim2.fromScale(0.62, 1), ZIndex = 13 })
	S.button(top, "DailyRewards", "★  DAILY REWARDS  ▶", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.34, 1),
		ZIndex = 13,
	}, S.btnOpts("gold", { cut = 12, maxSize = 26 }))

	S.scroller(content, "List", {
		Position = UDim2.fromScale(0, 0.13),
		Size = UDim2.fromScale(0.6, 0.87),
		ZIndex = 12,
	})

	-- rewards
	local rp = S.panel(content, "Rewards", {
		Position = UDim2.fromScale(0.62, 0.13),
		Size = UDim2.fromScale(0.38, 0.425),
		ZIndex = 12,
	}, { cut = 14, thickness = 2, border = Seq.Quest })
	S.text(rp, "Heading", "★  REWARDS", {
		Position = UDim2.fromScale(0.06, 0.05), Size = UDim2.fromScale(0.88, 0.13),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 26)
	local rl = S.new("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromScale(0.05, 0.21), Size = UDim2.fromScale(0.9, 0.75),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.Yellow, ZIndex = 13,
	}, rp)
	S.list(rl, UDim.new(0, 5))

	-- requirements
	local qp = S.panel(content, "Requirements", {
		Position = UDim2.fromScale(0.62, 0.575),
		Size = UDim2.fromScale(0.38, 0.425),
		ZIndex = 12,
	}, { cut = 14, thickness = 2 })
	S.text(qp, "Heading", "REQUIREMENTS", {
		Position = UDim2.fromScale(0.06, 0.05), Size = UDim2.fromScale(0.88, 0.13),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Cyan, ZIndex = 13,
	}, "head", 26)
	local rs = S.new("ScrollingFrame", {
		Name = "Scroll",
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromScale(0.06, 0.21), Size = UDim2.fromScale(0.88, 0.75),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.Cyan, ZIndex = 13,
	}, qp)
	S.new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.new(1, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "",
		TextColor3 = S.White,
		FontFace = S.Font.Bold,
		TextSize = 22,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 13,
	}, rs)

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- QuestRow: Selected look + Stripe when picked, Title, Progress, Bar/Fill,
	-- Claim (Look_Ready when it can be claimed)
	local row = S.button(templates, "QuestRow", "", { Size = UDim2.new(1, 0, 0, 78) }, {
		fill = Seq.Row, border = Seq.Neon, selected = S.seq(Color3.fromRGB(64, 30, 110), Color3.fromRGB(30, 20, 80)),
		cut = 10, thickness = 2, textStroke = false,
	})
	S.frame(row, "Stripe", {
		Position = UDim2.fromScale(0, 0.12), Size = UDim2.new(0, 5, 0.76, 0),
		BackgroundTransparency = 0, BackgroundColor3 = S.White, Visible = false, ZIndex = row.ZIndex + 3,
	})
	S.new("UIGradient", { Name = "Colors", Color = Seq.Hot, Rotation = 90 }, row:FindFirstChild("Stripe"))
	S.text(row, "Title", "Defeat 10 enemies", {
		Position = UDim2.new(0, 18, 0.1, 0), Size = UDim2.new(0.62, -18, 0.42, 0),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = row.ZIndex + 3,
	}, "name", 19)
	S.text(row, "Progress", "PROGRESS  3 / 10", {
		Position = UDim2.new(0, 18, 0.55, 0), Size = UDim2.new(0.3, -18, 0.24, 0),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = row.ZIndex + 3,
	}, "label", 16)
	local bar = S.frame(row, "Bar", {
		Position = UDim2.new(0.31, 0, 0.6, 0), Size = UDim2.new(0.31, 0, 0.14, 0),
		BackgroundTransparency = 0, BackgroundColor3 = C.Deep, ZIndex = row.ZIndex + 3,
	})
	S.corner(bar, 4)
	local bf = S.frame(bar, "Fill", {
		Size = UDim2.fromScale(0.3, 1), BackgroundTransparency = 0, BackgroundColor3 = S.White,
		ZIndex = row.ZIndex + 4,
	})
	S.corner(bf, 4)
	S.new("UIGradient", { Name = "Colors", Color = Seq.Cool }, bf)
	local claim = S.button(row, "Claim", "LOCKED", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromScale(0.3, 0.62),
		ZIndex = row.ZIndex + 3,
	}, { fill = Seq.Dark, looks = { Ready = Seq.Go }, cut = 9, maxSize = 22, textStroke = false,
		textColor = C.Lavender })
	claim:SetAttribute("TextReady", C.DarkInk)
	claim:SetAttribute("TextIdle", C.Lavender)

	-- RewardRow: Label + Icon (Image / Emoji)
	local rr = S.frame(templates, "RewardRow", {
		Size = UDim2.new(1, -4, 0, 42),
		BackgroundTransparency = 0.3, BackgroundColor3 = C.Deep,
	})
	S.corner(rr, 5)
	S.text(rr, "Label", "500  Coins", {
		Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -62, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 2,
	}, "value", 18)
	local ic = S.frame(rr, "Icon", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0),
		Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 0, BackgroundColor3 = C.TabDark, ZIndex = 2,
	})
	S.corner(ic, 6)
	S.new("ImageLabel", {
		Name = "Image", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3,
	}, ic)
	S.text(ic, "Emoji", "★", { TextColor3 = C.Yellow, ZIndex = 3 }, "value", 22)
end

return Quest
