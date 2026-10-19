-- WARP menu: a list of destinations (copies of Templates/ListButton).
local Common = require(script.Parent.Common)

local Teleport = {}

function Teleport.build(S, screen, templates, env)
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Teleport", "WARP", 0.95)

	S.scroller(content, "List", { Size = UDim2.fromScale(1, 1), ZIndex = 12 })
	S.text(content, "Empty", "No teleport locations configured", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.07),
		Visible = false,
		ZIndex = 13,
	}, "small", 18)
end

return Teleport
