-- NPC dialogue box (bottom of the screen) + quest tracker (top-right of the HUD).
-- Templates: Choice, TrackerCard, TrackerLine.
local NpcDialogue = {}

local BOX_H = 220

function NpcDialogue.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq

	------------------------------------------------------------------
	-- DIALOGUE BOX
	------------------------------------------------------------------
	local box = S.panel(screen, "NpcDialogue", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.new(0.62, 0, 0, BOX_H),
		Visible = false,
		ZIndex = 400,
	}, { cut = 18, thickness = 3 })
	S.new("UISizeConstraint", { MinSize = Vector2.new(560, BOX_H), MaxSize = Vector2.new(1100, BOX_H) }, box)
	box:SetAttribute("HiddenOffset", BOX_H + 60)

	-- name tag (grows with the name)
	local tag = S.frame(box, "NameTag", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 22, 0, 8),
		Size = UDim2.new(0, 0, 0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = S.White,
		ZIndex = 401,
	})
	S.new("UIGradient", { Name = "Fill", Color = Seq.Hot }, tag)
	S.corner(tag, 4)
	local nl = S.new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "Old Sage",
		TextColor3 = S.White,
		FontFace = S.Font.Bangers,
		TextSize = 30,
		ZIndex = 402,
	}, tag)
	S.pad(nl, 16, 0)
	S.new("UIStroke", { Name = "TextStroke", Color = C.Plum, Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, nl)

	local area = S.frame(box, "TextArea", {
		Position = UDim2.new(0, 22, 0, 18),
		Size = UDim2.new(0.7, 0, 0, 132),
		ZIndex = 401,
	})
	S.new("TextButton", {
		Name = "Dialogue",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -40, 0, 72),
		Text = "Hello, traveler!",
		TextColor3 = S.White,
		FontFace = S.Font.Bold,
		TextSize = 21,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 402,
	}, area)
	S.new("TextLabel", {
		Name = "Detail",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 76),
		Size = UDim2.new(1, -10, 0, 56),
		Text = "",
		RichText = true,
		TextColor3 = C.Lavender,
		FontFace = S.Font.Bold,
		TextSize = 16,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 402,
	}, area)
	S.button(area, "Close", "✕", {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(32, 32),
		Position = UDim2.new(1, 0, 0, 0),
		ZIndex = 403,
	}, { fill = S.seq(C.Red, Color3.fromRGB(214, 20, 60)), cut = 6, maxSize = 20, font = "Black", textStroke = false })

	local choices = S.new("ScrollingFrame", {
		Name = "Choices",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 22, 1, -62),
		Size = UDim2.new(0.7, 0, 0, 46),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Cyan,
		ZIndex = 401,
	}, box)
	S.list(choices, UDim.new(0, 8), {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})

	S.frame(box, "Portrait", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, 0),
		Size = UDim2.fromOffset(250, 320),
		ZIndex = 401,
	})

	------------------------------------------------------------------
	-- QUEST TRACKER (in the HUD, top-right, below the currency pills' row)
	------------------------------------------------------------------
	local hud = screen:FindFirstChild("HUD") or screen
	local tracker = S.frame(hud, "QuestTracker", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.988, 0, 0, 70),
		Size = UDim2.fromOffset(260, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 5,
	})
	S.list(tracker, UDim.new(0, 6), { HorizontalAlignment = Enum.HorizontalAlignment.Right })

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- Choice: Look_Accept (green), Look_TurnIn (pink/orange)
	S.button(templates, "Choice", "CHOICE", { Size = UDim2.new(0, 160, 1, -4), ZIndex = 402 }, {
		fill = Seq.Dark, border = Seq.Neon, thickness = 1.5,
		looks = { Accept = Seq.Go, TurnIn = Seq.Hot }, cut = 8, maxSize = 20, textStroke = false,
	})

	-- TrackerCard: Title + one TrackerLine per objective; Border turns green when ready
	local card = S.frame(templates, "TrackerCard", {
		Size = UDim2.fromOffset(260, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 0.1,
		BackgroundColor3 = C.Navy2,
		ZIndex = 5,
	})
	S.corner(card, 6)
	local st = S.new("UIStroke", { Name = "Border", Color = C.Violet, Thickness = 2, Transparency = 0.1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	st:SetAttribute("ReadyColor", C.Green)
	S.pad(card, 10, 7)
	S.list(card, UDim.new(0, 2))
	S.new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		Text = "Quest name",
		TextColor3 = C.Yellow,
		FontFace = S.Font.Bangers,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 6,
	}, card)
	S.new("TextLabel", {
		Name = "TrackerLine",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 17),
		Text = "Slimes  3/10",
		TextColor3 = C.Lavender,
		FontFace = S.Font.Bold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 6,
	}, templates)
end

return NpcDialogue
