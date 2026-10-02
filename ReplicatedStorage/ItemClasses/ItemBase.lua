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
-- CARD RENDERING
------------------------------------------------------------------
function ItemBase:renderCard(ctx, parent, layoutOrder, isSelected)
	local theme = ctx.theme
	local C = theme.Colors

	local card = theme.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = isSelected and C.PanelHot or C.Panel2,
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
		Transparency = 0,
	}, card)
	applyConstantOutline(ctx, outline, self.Rarity)

	-- === Selection look (does NOT touch the outline) ================
	if isSelected then
		theme.new("Frame", {
			Name = "SelectionGlow",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			Active = false,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
		}, card)
	end

	-- === Class tag ==================================================
	local cls = self:getClass()
	theme.label(card, string.upper(cls), {
		Position = UDim2.fromScale(0.06, 0.02),
		Size = UDim2.fromScale(0.88, 0.12),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = ctx.classTagColor and ctx.classTagColor(cls) or C.SubText,
		Font = Enum.Font.GothamBold,
	}, 14)

	-- === Portrait + name ============================================
	local hasIcon = self.Icon ~= nil and self.Icon ~= ""
	if hasIcon then
		theme.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = tostring(self.Icon),
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromScale(0.15, 0.14),
			Size = UDim2.fromScale(0.7, 0.5),
		}, card)
		theme.label(card, self:getName(), {
			Position = UDim2.fromScale(0.05, 0.68),
			Size = UDim2.fromScale(0.9, 0.26),
			TextWrapped = true,
			Font = Enum.Font.GothamBold,
		}, 18)
	else
		theme.label(card, self:getName(), {
			Position = UDim2.fromScale(0.06, 0.24),
			Size = UDim2.fromScale(0.88, 0.62),
			TextWrapped = true,
			Font = Enum.Font.GothamBold,
		}, 22)
	end

	-- === Equipped badge (dot + label) ===============================
	if self:isEquipped() then
		local equippedBadge = theme.new("Frame", {
			Name = "EquippedBadge",
			BackgroundColor3 = C.Green,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.96, 0.02),
			Size = UDim2.new(0.55, 0, 0, 22),
			ZIndex = 3,
		}, card)
		theme.sharpCorner(equippedBadge)
		theme.outline(equippedBadge, 2)

		theme.label(equippedBadge, "EQUIPPED", {
			Size = UDim2.fromScale(1, 1),
			TextColor3 = C.Bg,
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextStrokeTransparency = 0.7,
		}, 14)

		local dot = theme.new("Frame", {
			BackgroundColor3 = C.Green,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(0.95, 0.95),
			Size = UDim2.new(0, 18, 0, 18),
			ZIndex = 3,
		}, card)
		theme.sharpCorner(dot)
		theme.outline(dot, 2)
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
	refs.dName.TextColor3 = C.Text

	local rv = ctx.rarityValue(self.Rarity)
	refs.dRarity.Text = self.Rarity and ("◆ " .. string.upper(tostring(self.Rarity)) .. " ◆") or ""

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
		l.Text = string.format("%s:  %s", name, tostring(value))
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
