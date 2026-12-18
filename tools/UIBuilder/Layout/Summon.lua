-- SUMMON (banner layout): Gems / Coins tabs + rotation timer across the top,
-- 6 showcase cards in a 3 x 2 grid on the left (each shows its odds), the summon
-- buttons stacked on the right (copies of Templates/SummonButton; Look_Coins is
-- the variant for the Coins tab).
local Common = require(script.Parent.Common)

local Summon = {}

function Summon.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Summon", "SUMMON", 1.45)

	local top = S.frame(content, "TopBar", { Size = UDim2.fromScale(1, 0.1), ZIndex = 13 })
	local tabs = S.frame(top, "Tabs", { Size = UDim2.fromScale(0.5, 1), ZIndex = 13 })
	local tabCfg = env.summonConfig and env.summonConfig.Tabs or {}
	for i, key in ipairs({ "Gems", "Coins" }) do
		local title = tabCfg[key] and tabCfg[key].Title or string.upper(key)
		Common.tab(S, tabs, key, string.upper(title), {
			Position = UDim2.fromScale((i - 1) * 0.5, 0),
			Size = UDim2.new(0.48, 0, 1, 0),
			ZIndex = 13,
		})
	end
	S.text(top, "RotationTimer", "NEW UNITS IN  00:42:17", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.44, 0.6),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.Yellow,
		ZIndex = 13,
	}, "head", 22)

	-- showcase: 3 x 2 cards
	local showcase = S.frame(content, "Showcase", {
		Position = UDim2.fromScale(0, 0.13),
		Size = UDim2.fromScale(0.64, 0.87),
		ZIndex = 12,
	})
	S.new("UIGridLayout", {
		CellSize = UDim2.fromScale(0.315, 0.48),
		CellPadding = UDim2.fromScale(0.0275, 0.04),
		FillDirectionMaxCells = 3,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, showcase)
	for i = 1, 6 do
		local card = S.frame(showcase, "Slot" .. i, {
			LayoutOrder = i,
			BackgroundTransparency = 0,
			BackgroundColor3 = S.White,
			ZIndex = 12,
		})
		S.corner(card, 14)
		S.new("UIGradient", { Name = "Fill", Color = S.seq(C.Row1, C.Deep), Rotation = 90 }, card)
		local rs = S.new("UIStroke", {
			Name = "RarityStroke", Color = S.White, Thickness = 3.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
		}, card)
		S.new("UIGradient", { Name = "RarityGradient", Color = S.seq(C.Violet, C.Violet), Rotation = 90 }, rs)
		-- rarity light behind the portrait
		local glow = S.frame(card, "Glow", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04),
			Size = UDim2.fromScale(0.92, 0.6), BackgroundTransparency = 0, BackgroundColor3 = C.Violet, ZIndex = 12,
		})
		S.corner(glow, 12)
		S.new("UIGradient", { Name = "Shape", Rotation = -90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 1),
		}) }, glow)
		S.new("ImageLabel", {
			Name = "Portrait", BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromScale(0.08, 0.05), Size = UDim2.fromScale(0.84, 0.56), ZIndex = 13,
		}, card)
		S.text(card, "Placeholder", "?", {
			Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.7, 0.45), ZIndex = 13,
		}, "glow", 64)
		S.text(card, "RarityText", "LEGENDARY", {
			Position = UDim2.fromScale(0.05, 0.62), Size = UDim2.fromScale(0.9, 0.1),
			TextColor3 = C.Yellow, ZIndex = 13,
		}, "label", 18)
		S.text(card, "UnitName", "Unit Name", {
			Position = UDim2.fromScale(0.05, 0.72), Size = UDim2.fromScale(0.9, 0.12),
			ZIndex = 13,
		}, "name", 18)
		-- odds pill along the bottom
		local pct = S.frame(card, "Chance", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.fromScale(0.72, 0.12), BackgroundTransparency = 0, BackgroundColor3 = C.Deep, ZIndex = 13,
		})
		S.corner(pct, 100)
		S.ink(pct, 2)
		S.text(pct, "Label", "1.00%", { TextColor3 = C.Yellow, ZIndex = 14 }, "value", 18)
	end

	-- summon buttons stacked on the right
	local bar = S.frame(content, "Buttons", {
		Position = UDim2.fromScale(0.67, 0.13),
		Size = UDim2.fromScale(0.33, 0.87),
		ZIndex = 12,
	})
	S.list(bar, UDim.new(0.04, 0), {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
	})
	local sb = S.button(templates, "SummonButton", "SUMMON x1", {
		Size = UDim2.fromScale(1, 0.29),
	}, { fill = Seq.Cool, looks = { Coins = Seq.Gold }, corner = 16, maxSize = 34, lip = 6 })
	local lbl = sb:FindFirstChild("Label")
	lbl.Size = UDim2.new(1, 0, 0.6, -6)
	S.text(sb, "Cost", "50 GEMS", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromScale(0.8, 0.3),
		ZIndex = sb.ZIndex + 2,
	}, "value", 22)
end

return Summon
