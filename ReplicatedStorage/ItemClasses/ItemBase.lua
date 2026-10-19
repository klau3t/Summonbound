--[[
	ItemBase  -  ModuleScript  (ReplicatedStorage/ItemClasses/ItemBase)

	Shared base class for every inventory item.

	Rendering rules:
		- Every card has ONE permanent rarity outline: a constant color
		  gradient taken from MenuConfig.RarityOutline. It never animates
		  and never changes on click / selection / re-render.
		- Selection is shown WITHOUT touching the outline: brighter
		  background, a soft white overlay, and a slight scale-up.
		- Cards are reactive (UI.reactTree): hover grow, press squish.
		- When an item is equipped, a green dot and an "EQUIPPED" badge
		  are shown on the card.
		- The xN amount badge is NOT drawn on the card.
]]

local ItemBase = {}
ItemBase.__index = ItemBase

ItemBase.className = "Item"
ItemBase.tabName = "Items"
ItemBase.defaultAction = "Use"
ItemBase.toggleEquip = false

local COMMON_FIELDS = {
	"Id", "Class", "Schema",
	"Name", "Rarity", "Description", "Icon", "Amount", "Action",
}

------------------------------------------------------------------
-- RARITY TIERS (kept for other code that reads them)
------------------------------------------------------------------
ItemBase.StaticRarities = {
	Common    = true,
	Uncommon  = true,
	Rare      = true,
	Epic      = true,
}

ItemBase.AnimatedRarities = {
	Legendary = "pulse",
	Mythical  = "pulse",
	Mythic    = "pulse",
	Uber      = "rainbow",
	Unknown   = "glitch",
}

------------------------------------------------------------------
-- CONSTRUCTION
------------------------------------------------------------------
function ItemBase.new(data)
	data = data or {}
	local self = setmetatable({}, ItemBase)

	for _, k in ipairs(COMMON_FIELDS) do
		self[k] = data[k]
	end
	for k, v in pairs(data) do
		if self[k] == nil then
			self[k] = v
		end
	end

	self.Class = self.Class or ItemBase.className
	if self.Action == nil then
		self.Action = self.defaultAction
	end

	self:onConstruct(data)
	return self
end

function ItemBase:onConstruct(data) end
function ItemBase:renderStats(ctx, setStat) end

function ItemBase:getId() return self.Id end
function ItemBase:getClass() return self.Class or ItemBase.className end
function ItemBase:getTabName() return self.tabName end
function ItemBase:getName() return self.Name or "Unnamed" end
function ItemBase:getRarity() return self.Rarity end
function ItemBase:getAction() return self.Action end

function ItemBase:onAction(ctx) end

-- Does this item currently have "equipped" state?
function ItemBase:isEquipped()
	if type(self.EquippedSlot) == "number" then return true end
	if self.Equipped == true then return true end
	return false
end

------------------------------------------------------------------
-- CARD RENDERING
--   Copies StarterGui > GameMenus > Templates > ItemCard and fills it in.
--   The card's look (colours, fonts, layout) is edited in the ScreenGui.
--     Icon / Initial   picture, or the first letter when there is none
--     Level/Label      "LV n" (hidden for things without a level)
--     ItemName, RarityText, RarityStroke (constant MenuConfig.RarityOutline),
--     Glow (rarity tint), Equipped (check badge), SelectedRing
------------------------------------------------------------------
local function validImage(id)
	if type(id) ~= "string" then return nil end
	local n = id:match("^rbxassetid://(%d+)$")
	if n and tonumber(n) > 0 then return id end
	return nil
end

function ItemBase:renderCard(ctx, parent, layoutOrder, isSelected)
	local UI = ctx.ui
	local C = UI.Colors
	local rarity = self.Rarity
	local rarityCol = (rarity and ctx.rarityColor(rarity)) or C.SubText

	local card = UI.clone("ItemCard", nil, {
		Name = tostring(self:getId() or self:getName()),
		LayoutOrder = layoutOrder or 0,
	})

	UI.setRarityStroke(UI.get("RarityStroke", card), rarity, ctx)
	local glow = card:FindFirstChild("Glow")
	if glow then glow.BackgroundColor3 = rarityCol end
	local ring = card:FindFirstChild("SelectedRing")
	if ring then ring.Visible = isSelected == true end

	local image = validImage(self.Icon)
	local icon = card:FindFirstChild("Icon")
	local initial = card:FindFirstChild("Initial")
	if icon then
		icon.Image = image or ""
		icon.Visible = image ~= nil
	end
	if initial then
		initial.Visible = image == nil
		initial.Text = string.upper(string.sub(self:getName(), 1, 1))
	end

	local level = card:FindFirstChild("Level")
	local lv = type(self.getLevel) == "function" and self:getLevel() or nil
	if level then
		level.Visible = lv ~= nil
		if lv then UI.setText(level, "LV " .. tostring(lv)) end
	end

	UI.get("ItemName", card).Text = self:getName()

	local rl = UI.get("RarityText", card)
	rl.Text = string.upper(tostring(rarity or "?"))
	local rv = ctx.rarityValue and ctx.rarityValue(rarity)
	if type(rv) == "function" then
		rl.TextColor3 = Color3.new(1, 1, 1)
		UI.registerAnimated(rl, rv, true)
	else
		rl.TextColor3 = rarityCol
	end

	local eq = card:FindFirstChild("Equipped")
	if eq then eq.Visible = self:isEquipped() end

	card.Parent = parent
	return card
end

------------------------------------------------------------------
-- DETAILS PANEL
--   refs come from InventoryMenu: dClass, dName, dRarity (chip label),
--   dDesc, stats = { {row, key, value}, ... }, actionBtn
------------------------------------------------------------------
function ItemBase:renderDetails(ctx, refs)
	local UI = ctx.ui
	local C = UI.Colors
	local cls = self:getClass()

	refs.dClass.Text = string.upper(cls)
	refs.dClass.TextColor3 = ctx.classTagColor and ctx.classTagColor(cls) or C.SubText
	refs.dName.Text = self:getName()

	local rv = ctx.rarityValue(self.Rarity)
	refs.dRarity.Text = self.Rarity and string.upper(tostring(self.Rarity)) or ""
	-- the chip takes the rarity colour (animated rarities cycle it)
	local chip = refs.dRarityChip
	local chipColors = chip and chip:FindFirstChild("Colors")
	if chip then
		UI.clearAnimated(chip)
		chip.BackgroundColor3 = Color3.new(1, 1, 1)
		if chipColors then chipColors.Enabled = false end
		if type(rv) == "function" then
			UI.registerAnimated(chip, rv, false)
		else
			chip.BackgroundColor3 = ctx.rarityColor(self.Rarity) or C.SubText
		end
	end

	for _, s in ipairs(refs.stats) do
		s.row.Visible = false
	end

	local i = 0
	local function setStat(name, value, color)
		i += 1
		local s = refs.stats[i]
		if not s then return end
		s.key.Text = string.upper(tostring(name))
		s.value.Text = tostring(value)
		s.value.TextColor3 = color or C.Text
		s.row.Visible = true
	end
	self:renderStats(ctx, setStat)

	refs.dDesc.Text = tostring(self.Description or "")
end

return ItemBase
