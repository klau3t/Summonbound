local ItemBase = require(script.Parent.ItemBase)

local Cosmetic = setmetatable({}, { __index = ItemBase })
Cosmetic.__index = Cosmetic

Cosmetic.className = "Cosmetic"
Cosmetic.tabName = "Cosmetics"
Cosmetic.defaultAction = "Wear"
Cosmetic.toggleEquip = true

function Cosmetic.new(data)
	local self = ItemBase.new(data)
	setmetatable(self, Cosmetic)
	return self
end

function Cosmetic:onConstruct(data)
	self.Slot = data.Slot or "Accessory"
	self.Equipped = data.Equipped == true
	self.Color = data.Color
end

function Cosmetic:renderStats(ctx, setStat)
	local C = ctx.theme.Colors
	setStat("Slot", self.Slot, C.Cyan)
	setStat("Status",
		self.Equipped and "Equipped" or "Stored",
		self.Equipped and C.Green or C.SubText)
	if typeof(self.Color) == "Color3" then
		setStat("Tint", "■", self.Color)
	end
end

return Cosmetic
