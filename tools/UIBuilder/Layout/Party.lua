-- PARTY: player search + list (left), party members + commands (right),
-- and the incoming invite pop-up (top of the screen).
-- Templates: PlayerRow, MemberRow.
local Common = require(script.Parent.Common)

local Party = {}

local function face(S, parent, size, z)
	local img = S.new("ImageLabel", {
		Name = "Face",
		BackgroundColor3 = S.C.Deep,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(size, size),
		Image = "",
		ZIndex = z,
	}, parent)
	S.corner(img, 6)
	S.new("UIStroke", { Color = S.C.Cyan, Thickness = 1.5, Transparency = 0.3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, img)
	return img
end

function Party.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Party", "PARTY", 1.4)

	-- left
	S.textBox(content, "Search", "Search players...", {
		Size = UDim2.fromScale(0.33, 0.1),
		ZIndex = 13,
	})
	S.button(content, "FriendsOnly", "FRIENDS ONLY", {
		Position = UDim2.fromScale(0.34, 0),
		Size = UDim2.fromScale(0.16, 0.1),
		ZIndex = 13,
	}, S.btnOpts("dark", { cut = 10, maxSize = 20, looks = { On = Seq.Go },
		textColor = C.Pale }))
	S.scroller(content, "Players", {
		Position = UDim2.fromScale(0, 0.14),
		Size = UDim2.fromScale(0.5, 0.86),
		ZIndex = 12,
	})

	-- right: members
	local box = S.panel(content, "Members", {
		Position = UDim2.fromScale(0.53, 0),
		Size = UDim2.fromScale(0.47, 0.72),
		ZIndex = 12,
	}, { cut = 14, thickness = 2 })
	S.text(box, "Title", "PARTY  (1/4)", {
		Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Yellow, ZIndex = 13,
	}, "head", 28)
	local pl = S.new("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromScale(0.05, 0.15), Size = UDim2.fromScale(0.9, 0.82),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.Pink, ZIndex = 13,
	}, box)
	S.list(pl, UDim.new(0, 6))

	-- right: commands
	local cmds = S.panel(content, "Commands", {
		Position = UDim2.fromScale(0.53, 0.76),
		Size = UDim2.fromScale(0.47, 0.24),
		ZIndex = 12,
	}, { cut = 12, thickness = 2 })
	local grid = S.frame(cmds, "Buttons", {
		Position = UDim2.fromScale(0.04, 0.17),
		Size = UDim2.fromScale(0.92, 0.66),
		ZIndex = 13,
	})
	S.new("UIGridLayout", {
		CellSize = UDim2.fromScale(0.31, 1),
		CellPadding = UDim2.fromScale(0.035, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	S.button(grid, "Kick", "KICK", { LayoutOrder = 1, ZIndex = 13 },
		S.btnOpts("stop", { cut = 10, maxSize = 26, looks = { Cancel = Seq.Dark } }))
	S.button(grid, "Leave", "LEAVE", { LayoutOrder = 2, ZIndex = 13 },
		S.btnOpts("hot", { cut = 10, maxSize = 26 }))
	S.button(grid, "Ready", "READY", { LayoutOrder = 3, ZIndex = 13 },
		S.btnOpts("primary", { cut = 10, maxSize = 26, looks = { On = Seq.Go } }))

	-- incoming invite pop-up
	local pop = S.panel(screen, "PartyInvitePopup", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 24),
		Size = UDim2.fromOffset(440, 100),
		Visible = false,
		ZIndex = 180,
	}, { cut = 14, thickness = 3, border = Seq.Gold })
	local pf = face(S, pop, 56, 181)
	pf.AnchorPoint = Vector2.new(0, 0)
	pf.Position = UDim2.fromOffset(14, 14)
	S.text(pop, "Message", "Someone invited you to a party", {
		Position = UDim2.fromOffset(82, 10), Size = UDim2.new(1, -96, 0, 38),
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 181,
	}, "name", 18)
	S.button(pop, "Accept", "ACCEPT", {
		Position = UDim2.new(0, 82, 1, -44), Size = UDim2.fromOffset(150, 34), ZIndex = 182,
	}, S.btnOpts("go", { cut = 9, maxSize = 22 }))
	S.button(pop, "Decline", "DECLINE", {
		Position = UDim2.new(0, 244, 1, -44), Size = UDim2.fromOffset(150, 34), ZIndex = 182,
	}, S.btnOpts("stop", { cut = 9, maxSize = 22 }))

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- PlayerRow: Face, PlayerName, Action (Look_Off when it can't be pressed)
	local pr = S.frame(templates, "PlayerRow", {
		Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 0, ZIndex = 13,
	})
	S.dress(pr, { cut = 8, thickness = 2, fill = Seq.Row, border = S.seq(C.Violet, C.Violet) })
	face(S, pr, 40, 14)
	S.text(pr, "PlayerName", "PlayerName", {
		Position = UDim2.new(0, 58, 0, 0), Size = UDim2.new(1, -190, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 14,
	}, "name", 18)
	pr:FindFirstChild("PlayerName"):SetAttribute("FriendColor", C.Yellow)
	S.button(pr, "Action", "INVITE", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(120, 38), ZIndex = 14,
	}, S.btnOpts("go", { cut = 8, maxSize = 20, looks = { Off = Seq.Dark } }))

	-- MemberRow: Face, PlayerName, Status, Kick (shown while kicking)
	local mr = S.frame(templates, "MemberRow", {
		Size = UDim2.new(1, -10, 0, 56), BackgroundTransparency = 0, ZIndex = 13,
	})
	S.dress(mr, { cut = 8, thickness = 2, fill = Seq.Row, border = Seq.Neon })
	face(S, mr, 40, 14)
	S.text(mr, "PlayerName", "PlayerName", {
		Position = UDim2.new(0, 58, 0, 5), Size = UDim2.new(1, -170, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 14,
	}, "name", 18)
	S.text(mr, "Status", "NOT READY", {
		Position = UDim2.new(0, 58, 0, 30), Size = UDim2.new(1, -170, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
	}, "label", 18)
	S.button(mr, "Kick", "KICK", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(90, 38), Visible = false, ZIndex = 14,
	}, S.btnOpts("stop", { cut = 8, maxSize = 20 }))
end

return Party
