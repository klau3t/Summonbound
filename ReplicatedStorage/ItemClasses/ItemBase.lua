--[[
	ItemBase  -  ModuleScript  (ReplicatedStorage/ItemClasses/ItemBase)

	Shared base class for every inventory item.

	Rendering rules:
		- Every card has ONE permanent rarity outline: a constant color
		  gradient taken from MenuConfig.RarityOutline. It never animates
		  and never changes on click / selection / re-render.
		- Selection is shown WITHOUT touching the outline: brighter
		  background, a soft white overlay, and a slight scale-up.
		- Cards are reactive (Theme.makeReactive): hover grow, press squish.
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
-- CONSTANT OUTLINE HELPERS
------------------------------------------------------------------
local function buildSequence(colors)
	local n = #colors
	if n == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for i, c in ipairs(colors) do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
	end
	return ColorSequence.new(keys)
end

-- Gives `stroke` a fixed gradient for the rarity. Never animated.
local function applyConstantOutline(ctx, stroke, rarity)
	local old = stroke:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end

	local map = ctx.config and ctx.config.RarityOutline
	local colors = map and rarity and map[rarity]

	if colors and #colors > 0 then
		stroke.Color = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = buildSequence(colors)
		g.Rotation = (#colors <= 2) and 90 or 45
		g.Parent = stroke
	else
		-- Fallback: flat color from the theme
		local fallback = rarity and ctx.rarityColor(rarity)
		stroke.Color = fallback or ctx.theme.Colors.Stroke
	end
end

------------------------------------------------------------------
-- CARD RENDERING  (manga trading card)
--   rarity-coloured corner tag with the level, rarity screentone, constant
--   rarity outline wrapped in an ink rim, hard shadow (red when selected),
--   name in comic lettering and a black rarity tag along the bottom.
------------------------------------------------------------------
local SELECTED_TINT = Color3.fromRGB(255, 243, 190)

function ItemBase:renderCard(ctx, parent, layoutOrder, isSelected)
	local theme = ctx.theme
	local C = theme.Colors
	local INK = C.Ink or C.Outline
	local WHITE = Color3.new(1, 1, 1)
	local rarityCol = (self.Rarity and ctx.rarityColor(self.Rarity)) or C.SubText

	local card = theme.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = isSelected and SELECTED_TINT or C.Panel,
		BorderSizePixel = 0,
		Text = "",
		LayoutOrder = layoutOrder,
		ZIndex = isSelected and 2 or 1, -- selected card draws above neighbors
	}, parent)
	theme.sharpCorner(card)

	-- Reactive: grows on hover, squishes on press. Selected cards rest larger.
	if theme.makeReactive then
		theme.makeReactive(card, { baseScale = isSelected and 1.05 or 1 })
	end

	-- === Permanent rarity outline (constant, never touched again) ===
	local outline = theme.new("UIStroke", {
		Name = "RarityStroke",
		Color = Color3.new(1, 1, 1),
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
		Transparency = 0,
	}, card)
	applyConstantOutline(ctx, outline, self.Rarity)

	-- ink rim around the rarity outline + hard comic shadow
	if theme.deco then
		local rim = theme.new("Frame", { Name = "InkRim", BackgroundTransparency = 1, ZIndex = 1 })
		theme.new("UIStroke", {
			Color = INK, Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Miter,
		}, rim)
		theme.deco(card, rim, { l = -3, t = -3, r = 3, b = 3 })
		theme.shadow(card, isSelected and 7 or 5, isSelected and C.Accent or INK, 5)
	end

	-- rarity-tinted screentone (needs AssetIds.UI.Halftone)
	if theme.halftone then
		theme.halftone(card, { color = rarityCol, tile = 20, transparency = 0.5 })
	end

	-- === Corner tag: rarity triangle + level / amount / class ========
	local cls = self:getClass()
	local tagText = string.upper(cls)
	if cls == "Unit" and self.Level ~= nil then
		tagText = "LV " .. tostring(self.Level)
	elseif cls == "Item" and type(self.Amount) == "number" and self.Amount > 1 then
		tagText = "x" .. tostring(self.Amount)
	end
	local corner = theme.cornerTag and theme.cornerTag(card, rarityCol, 40, card.ZIndex + 6)
	if corner and self.Rarity == "Uber" then
		local g = corner:FindFirstChildOfClass("UIGradient")
		if g then g.Color = theme.Gradients.Rainbow end
	end
	local tagLabel = theme.label(card, tagText, {
		Name = "ClassTag",
		Position = UDim2.fromScale(0.05, 0.025),
		Size = UDim2.fromScale(0.6, 0.13),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = WHITE,
		Font = theme.Fonts and theme.Fonts.Title or Enum.Font.GothamBlack,
		ZIndex = card.ZIndex + 8,
	}, 18)
	tagLabel:SetAttribute("InkAlways", true)
	if theme.refreshInk then theme.refreshInk(tagLabel) end

	-- === Portrait + name ============================================
	local hasIcon = self.Icon ~= nil and self.Icon ~= ""
	local nameProps
	if hasIcon then
		theme.new("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = tostring(self.Icon),
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromScale(0.12, 0.13),
			Size = UDim2.fromScale(0.76, 0.52),
			ZIndex = 2,
		}, card)
		nameProps = { Position = UDim2.fromScale(0.05, 0.66), Size = UDim2.fromScale(0.9, 0.16) }
	else
		nameProps = { Position = UDim2.fromScale(0.07, 0.2), Size = UDim2.fromScale(0.86, 0.58), TextWrapped = true }
	end
	nameProps.Name = "ItemName"
	nameProps.TextColor3 = C.Text
	nameProps.Font = theme.Fonts and theme.Fonts.Title or Enum.Font.GothamBlack
	nameProps.ZIndex = 3
	local nameLabel = theme.label(card, self:getName(), nameProps, hasIcon and 20 or 28)
	nameLabel:SetAttribute("InkNever", true)
	if theme.refreshInk then theme.refreshInk(nameLabel) end

	-- === Rarity tag along the bottom =================================
	if theme.tag then
		local _, rl = theme.tag(card, string.upper(tostring(self.Rarity or "?")), rarityCol, {
			Name = "RarityTag",
			Position = UDim2.fromScale(0.05, 0.84),
			Size = UDim2.fromScale(0.9, 0.12),
			ZIndex = 3,
		}, 12)
		local rv = ctx.rarityValue and ctx.rarityValue(self.Rarity)
		if type(rv) == "function" then
			rl.TextColor3 = WHITE
			theme.registerAnimated(rl, rv, true)
		end
	end

	-- === Equipped badge: yellow inked check ==========================
	if self:isEquipped() then
		local equippedBadge = theme.new("Frame", {
			Name = "EquippedBadge",
			BackgroundColor3 = C.Hot,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(0.97, 0, 0, 5),
			Size = UDim2.new(0.2, 0, 0.2, 0),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			ZIndex = card.ZIndex + 8,
		}, card)
		theme.new("UICorner", { CornerRadius = UDim.new(1, 0) }, equippedBadge)
		theme.outline(equippedBadge, 1)

		local check = theme.label(equippedBadge, "✓", {
			Name = "Check",
			Size = UDim2.fromScale(1, 1),
			TextColor3 = INK,
			Font = theme.Fonts and theme.Fonts.Title or Enum.Font.GothamBlack,
			ZIndex = card.ZIndex + 9,
		}, 18)
		check:SetAttribute("InkNever", true)
		if theme.refreshInk then theme.refreshInk(check) end
	end

	return card
end

------------------------------------------------------------------
-- DETAILS PANEL
------------------------------------------------------------------
function ItemBase:renderDetails(ctx, refs)
	local C = ctx.theme.Colors
	local cls = self:getClass()

	refs.dClass.Text = string.upper(cls)
	refs.dClass.TextColor3 = ctx.classTagColor and ctx.classTagColor(cls) or C.SubText
	refs.dName.Text = self:getName()
	refs.dName.TextColor3 = C.Accent

	local rv = ctx.rarityValue(self.Rarity)
	refs.dRarity.Text = self.Rarity and string.upper(tostring(self.Rarity)) or ""

	ctx.theme.clearAnimated(refs.dRarity)
	if type(rv) == "function" then
		refs.dRarity.TextColor3 = Color3.new(1, 1, 1)
		ctx.theme.registerAnimated(refs.dRarity, rv, true)
	else
		refs.dRarity.TextColor3 = ctx.rarityColor(self.Rarity) or C.SubText
	end

	for _, l in ipairs(refs.statLabels) do
		l.Text = ""
		l.Visible = false
	end

	local i = 0
	local function setStat(name, value, color)
		i += 1
		local l = refs.statLabels[i]
		if not l then return end
		l.Text = string.upper(tostring(name)) .. "   " .. tostring(value)
		l.TextColor3 = color or C.SubText
		l.Visible = true
	end
	self:renderStats(ctx, setStat)

	refs.dDesc.Text = tostring(self.Description or "")
	if self.Action then
		refs.actionBtn.Text = string.upper(tostring(self.Action))
		refs.actionBtn.Visible = true
	else
		refs.actionBtn.Visible = false
	end
end

return ItemBase
