-- Notification list (bottom-right) and the Toast template the game copies.
local Toasts = {}

function Toasts.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local stack = S.frame(screen, "Toasts", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(320, 160),
		ZIndex = 200,
	})
	-- phones: in the free strip above the open menu, so it never covers a button
	stack:SetAttribute("Phone_Position", UDim2.new(1, -16, 0, 54))
	S.list(stack, UDim.new(0, 8), {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	})

	local toast = S.panel(templates, "Toast", {
		Size = UDim2.fromOffset(320, 46),
		ZIndex = 201,
	}, { fill = Seq.Row, cut = 10, thickness = 2.5 })
	S.badge(toast, "Icon", "★", Seq.Quest, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromScale(0.66, 0.66),
		ZIndex = 202,
	})
	S.text(toast, "Label", "Message", {
		Position = UDim2.new(0, 46, 0, 4),
		Size = UDim2.new(1, -56, 1, -8),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextColor3 = S.White,
		ZIndex = 202,
	}, "body", 17)
end

return Toasts
