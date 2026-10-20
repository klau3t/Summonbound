-- STAGE SELECT: tabs (worlds), stage list, stage details + BEGIN, rewards box.
local Common = require(script.Parent.Common)

local Play = {}

function Play.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Play", "STAGE SELECT", 1.4)

	S.tabBar(content, "Tabs", { Size = UDim2.fromScale(1, 0.1), ZIndex = 13 })

	S.scroller(content, "Stages", {
		Position = UDim2.fromScale(0, 0.14),
		Size = UDim2.fromScale(0.5, 0.86),
		ZIndex = 12,
	})

	-- details
	local d = S.panel(content, "Details", {
		Position = UDim2.fromScale(0.53, 0.14),
		Size = UDim2.fromScale(0.47, 0.54),
		ZIndex = 12,
	}, { cut = 16, thickness = 2 })
	S.heading(d, "StageName", "No stage selected", {
		Position = UDim2.fromScale(0.06, 0.06),
		Size = UDim2.fromScale(0.88, 0.17),
		ZIndex = 13,
	}, { maxSize = 36, depth = 3 })
	S.text(d, "Difficulty", "⚡ NORMAL", {
		Position = UDim2.fromScale(0.06, 0.25),
		Size = UDim2.fromScale(0.88, 0.09),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Yellow,
		ZIndex = 13,
	}, "label", 22)
	S.text(d, "Description", "", {
		Position = UDim2.fromScale(0.06, 0.37),
		Size = UDim2.fromScale(0.88, 0.34),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		ZIndex = 13,
	}, "body", 17)
	S.button(d, "Begin", "⚔  BEGIN STAGE", {
		Position = UDim2.fromScale(0.06, 0.76),
		Size = UDim2.fromScale(0.88, 0.18),
		ZIndex = 13,
	}, S.btnOpts("go", { fill = Seq.Play, textColor = S.White, textStroke = C.DarkInk, cut = 12, maxSize = 30 }))

	-- rewards
	local r = S.panel(content, "Rewards", {
		Position = UDim2.fromScale(0.53, 0.71),
		Size = UDim2.fromScale(0.47, 0.29),
		ZIndex = 12,
	}, { cut = 12, thickness = 2, border = Seq.Quest })
	S.text(r, "Heading", "★  REWARDS", {
		Position = UDim2.fromScale(0.06, 0.07),
		Size = UDim2.fromScale(0.88, 0.22),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Yellow,
		ZIndex = 13,
	}, "head", 24)
	S.text(r, "List", "", {
		Position = UDim2.fromScale(0.06, 0.33),
		Size = UDim2.fromScale(0.88, 0.6),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		ZIndex = 13,
	}, "body", 17)
end

return Play
