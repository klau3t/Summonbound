-- SUMMON: Gems / Coins tabs, rotation timer, 6 showcase cards, summon buttons
-- (copies of Templates/SummonButton; Look_Coins is the pink/orange variant).
local Common = require(script.Parent.Common)

local Summon = {}

function Summon.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Summon", "SUMMON", 1.35)

	local top = S.frame(content, "TopBar", { Size = UDim2.fromScale(1, 0.1), ZIndex = 13 })
	local tabs = S.frame(top, "Tabs", { Size = UDim2.fromScale(0.55, 1), ZIndex = 13 })
	local tabCfg = env.summonConfig and env.summonConfig.Tabs or {}
	for i, key in ipairs({ "Gems", "Coins" }) do
		local title = tabCfg[key] and tabCfg[key].Title or string.upper(key)
		Common.tab(S, tabs, key, string.upper(title), {
			Position = UDim2.fromScale((i - 1) * 0.5, 0),
			Size = UDim2.new(0.48, 0, 1, 0),
			ZIndex = 13,
		})
	end
	S.text(top, "RotationTimer", "ROTATES IN:  00:42:17", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.4, 0.62),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.Cyan,
		ZIndex = 13,
	}, "label", 22)

	-- showcase
	local showcase = S.frame(content, "Showcase", {
		Position = UDim2.fromScale(0, 0.13),
		Size = UDim2.fromScale(1, 0.56),
		ZIndex = 12,
	})
	S.list(showcase, UDim.new(0.012, 0), {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	for i = 1, 6 do
		local card = S.frame(showcase, "Slot" .. i, {
			Size = UDim2.fromScale(0.155, 1),
			LayoutOrder = i,
			BackgroundTransparency = 0,
			BackgroundColor3 = S.White,
			ZIndex = 12,
		})
		S.corner(card, 6)
		S.new("UIGradient", { Name = "Fill", Color = S.seq(C.Row1, C.Deep), Rotation = 80 }, card)
		local rs = S.new("UIStroke", {
			Name = "RarityStroke", Color = C.Violet, Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, card)
		S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Violet, C.Violet), Rotation = 90 }, rs)
		local glow = S.frame(card, "Glow", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.05),
			Size = UDim2.fromScale(0.9, 0.56), BackgroundTransparency = 0, BackgroundColor3 = C.Violet, ZIndex = 12,
		})
		S.corner(glow, 30)
		S.new("UIGradient", { Name = "Shape", Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1),
		}) }, glow)
		S.new("ImageLabel", {
			Name = "Portrait", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.88, 0.55), ZIndex = 13,
		}, card)
		S.text(card, "Placeholder", "?", {
			Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.45), ZIndex = 13,
		}, "glow", 64)
		S.text(card, "RarityText", "LEGENDARY", {
			Position = UDim2.fromScale(0.05, 0.63), Size = UDim2.fromScale(0.9, 0.09),
			TextColor3 = C.Yellow, ZIndex = 13,
		}, "label", 18)
		S.text(card, "UnitName", "Unit Name", {
			Position = UDim2.fromScale(0.05, 0.73), Size = UDim2.fromScale(0.9, 0.12),
			TextWrapped = true, ZIndex = 13,
		}, "name", 16)
		local pct = S.frame(card, "Chance", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.87),
			Size = UDim2.fromScale(0.7, 0.09), BackgroundTransparency = 0, BackgroundColor3 = C.Black, ZIndex = 13,
		})
		S.cutGradient(pct, 5).Name = "Shape"
		pct.BackgroundTransparency = 0.4
		S.text(pct, "Label", "1.00%", { TextColor3 = C.Yellow, ZIndex = 14 }, "head", 18)
	end

	-- summon buttons
	local bar = S.frame(content, "Buttons", {
		Position = UDim2.fromScale(0, 0.74),
		Size = UDim2.fromScale(1, 0.24),
		ZIndex = 12,
	})
	S.list(bar, UDim.new(0.02, 0), {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
	local sb = S.button(templates, "SummonButton", "SUMMON x1", {
		Size = UDim2.fromScale(0.3, 0.8),
	}, { fill = Seq.Cool, looks = { Coins = Seq.Hot }, cut = 14, maxSize = 30 })
	S.text(sb, "Cost", "50 GEMS", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -4),
		Size = UDim2.fromScale(0.8, 0.28),
		TextColor3 = C.Pale,
		ZIndex = sb.ZIndex + 2,
	}, "value", 16)
	local lbl = sb:FindFirstChild("Label")
	lbl.Size = UDim2.fromScale(1, 0.66)
end

return Summon
