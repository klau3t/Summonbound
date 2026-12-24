-- WARP: one wide row per place (copies of Templates/WarpRow, one Look_ per place).
local Common = require(script.Parent.Common)

local Teleport = {}

function Teleport.build(S, screen, templates, env)
	Common.templates(S, templates)
	local rgb, seq = Color3.fromRGB, S.seq
	local _, content = S.menu(screen, "Teleport", "WARP", { box = { 490, 110, 940, 900 }, phone = { 440, 326 } })
	S.put(S.scroller(content, "List", { ZIndex = 12 }, "grid"), { 516, 216, 888, 768 }, { 8, 6, 424, 268 })

	local row = S.box(S.button(templates, "WarpRow", "SUMMON", { ZIndex = 13 }, {
		studs = false, maxSize = 38, looks = {
			Summon = seq(rgb(62, 28, 122), rgb(200, 72, 255), rgb(255, 140, 220)),
			Play = seq(rgb(30, 106, 58), rgb(88, 208, 106), rgb(196, 240, 138)),
			Raids = seq(rgb(74, 12, 18), rgb(216, 48, 44), rgb(255, 154, 60)),
			Traits = seq(rgb(22, 28, 92), rgb(62, 120, 255), rgb(138, 222, 255)),
			Evolve = seq(rgb(106, 56, 8), rgb(255, 160, 28), rgb(255, 232, 138)),
		},
	}), { 0, 0, 836, 132 }, { 392, 70 })
	for _, face in ipairs(row:GetChildren()) do
		if face.Name:find("^Look_") then face.Fill.Rotation = 8 end
	end
	S.put(S.panel(row, "Plate", { BackgroundTransparency = 0.2, ZIndex = 14 }, { fill = S.Seq.Panel }),
		{ 486, 30, 330, 70 }, { 196, 11, 184, 48 })
	S.put(row.Label, { 496, 36, 310, 58 }, { 202, 14, 172, 42 })
end

return Teleport
