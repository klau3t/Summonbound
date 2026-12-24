local ItemBase = require(script.Parent.ItemBase)

local Item = setmetatable({}, { __index = ItemBase })
Item.__index = Item

Item.className = "Item"
Item.tabName = "Items"
Item.defaultAction = "Use"
Item.toggleEquip = false

function Item.new(data)
	local self = ItemBase.new(data)
	setmetatable(self, Item)
	return self
end

function Item:onConstruct(data)
	self.Consumable = data.Consumable ~= false
	self.Uses = data.Uses or 1
	self.Effect = data.Effect
	self.FeedXP = data.FeedXP or 0
end

-- XP for feeding this item; a stack is fed as a whole
function Item:getXpValue()
	return (self.FeedXP or 0) * (self.Amount or 1)
end

function Item:renderStats(ctx, setStat)
	local C = ctx.ui.Colors
	if self.Amount then setStat("Owned", ctx.commas(self.Amount), C.Gold) end
	setStat("Uses", self.Uses, C.SubText)
	if self.Effect then setStat("Effect", self.Effect, C.Cyan) end
	setStat("Type",
		self.Consumable and "Consumable" or "Permanent",
		self.Consumable and C.Orange or C.SubText)
end

return Item
