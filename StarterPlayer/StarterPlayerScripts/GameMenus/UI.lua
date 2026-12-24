--[[
	UI  -  ModuleScript  (GameMenus/UI)

	The game's UI is a ScreenGui you edit in Studio: StarterGui > GameMenus
	(imported from Assets/UI/GameMenus.rbxmx). This module only FINDS things
	in it and makes them behave. It never builds or styles the UI.

	  UI.get("HUD/Nav/Play")       -> the object (clear error if it's missing)
	  UI.find("HUD/Nav/Play")      -> the object or nil
	  UI.clone("ItemCard", parent) -> a copy of Templates/ItemCard
	  UI.setText(button, "TEXT")   -> a button's "Label" (or its own Text)
	  UI.setSelected(button, true) -> shows its "Selected" look, TextOn/TextOff colours
	  UI.setLook(button, "Equip")  -> shows "Look_Equip", hides the other looks
	  UI.react(button)             -> hover grow + glow, press squish, spring back
	  UI.setRarityStroke(stroke, rarity, ctx) -> rarity gradient on a border

	Naming in the ScreenGui (keep these names when you restyle things):
	  Buttons hold "Label" (text), "Fill" (normal look), "Selected" / "Look_*"
	  (other looks), "Hover" (white overlay the game fades) and a "ReactScale"
	  UIScale (hover / press animation).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds"))

local UI = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- Colours the scripts use for live states (rarity text, ready / claimed...).
-- The look itself lives in the ScreenGui.
UI.Colors = {
	Text     = Color3.new(1, 1, 1),
	SubText  = rgb(205, 205, 215),
	Pale     = rgb(232, 232, 240),
	Cyan     = rgb(60, 175, 255),
	Violet   = rgb(165, 75, 255),
	Pink     = rgb(255, 60, 130),
	Orange   = rgb(255, 122, 61),
	Hot      = rgb(255, 225, 77),
	Gold     = rgb(255, 210, 70),
	Green    = rgb(61, 255, 138),
	Red      = rgb(255, 45, 85),
	Accent   = rgb(255, 60, 130),
	Accent2  = rgb(60, 175, 255),
	Stroke   = rgb(0, 0, 0),
	Panel    = rgb(58, 45, 128), -- indigo steps from tools/UIBuilder/Style.lua (Row1, TabDark, Navy2, Deep)
	Panel2   = rgb(66, 54, 140),
	Bg       = rgb(30, 22, 74),
	BgAccent = rgb(13, 10, 33),
	Black    = Color3.new(0, 0, 0),
	White    = Color3.new(1, 1, 1),
}

UI.Gradients = {
	Neon = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(57, 243, 255)),
		ColorSequenceKeypoint.new(0.5, rgb(122, 92, 255)),
		ColorSequenceKeypoint.new(1, rgb(255, 61, 242)),
	}),
	Rainbow = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, rgb(255, 79, 139)),
		ColorSequenceKeypoint.new(0.2, rgb(255, 216, 74)),
		ColorSequenceKeypoint.new(0.4, rgb(61, 255, 138)),
		ColorSequenceKeypoint.new(0.6, rgb(57, 243, 255)),
		ColorSequenceKeypoint.new(0.8, rgb(181, 77, 255)),
		ColorSequenceKeypoint.new(1.0, rgb(255, 79, 139)),
	}),
}

------------------------------------------------------------------
-- FINDING THINGS
------------------------------------------------------------------
UI.screen = nil

-- Pieces carry Phone_<Property> attributes (Phone_Size, Phone_Visible...) with the
-- value to use on a phone screen. The normal value is kept in Pc_<Property>, so
-- copies of templates can change back too.
local PHONE_HEIGHT = 500 -- px; screens lower than this are phones

function UI.fitScreen()
	local phone = workspace.CurrentCamera.ViewportSize.Y < PHONE_HEIGHT
	if UI.isPhone == phone then return end
	UI.isPhone = phone
	for _, d in ipairs(UI.screen:GetDescendants()) do
		for name, value in pairs(d:GetAttributes()) do
			local prop = name:match("^Phone_(%w+)$")
			if prop then
				if d:GetAttribute("Pc_" .. prop) == nil then d:SetAttribute("Pc_" .. prop, d[prop]) end
				if not phone then value = d:GetAttribute("Pc_" .. prop) end
				d[prop] = value
			end
		end
	end
end

function UI.init(screen)
	UI.screen = screen
	UI.fitScreen()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UI.fitScreen)
	UI.templates = screen:FindFirstChild("Templates")
	if UI.templates and UI.templates:IsA("GuiObject") then
		UI.templates.Visible = false
	end
end

local function walk(from, path)
	local node = from
	for part in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(part)
		if not node then return nil end
	end
	return node
end

function UI.find(path, from)
	return walk(from or UI.screen, path)
end

function UI.get(path, from)
	local base = from or UI.screen
	local node = walk(base, path)
	if not node then
		error(string.format("GameMenus ScreenGui is missing '%s' (looked in %s). "
			.. "Re-import Assets/UI/GameMenus.rbxmx or put it back.", path,
			base and base:GetFullName() or "?"), 2)
	end
	return node
end

function UI.template(name)
	local t = UI.templates and UI.templates:FindFirstChild(name)
	if not t then
		error("GameMenus ScreenGui is missing the template 'Templates/" .. name
			.. "'. Re-import Assets/UI/GameMenus.rbxmx or put it back.", 2)
	end
	return t
end

-- Copy of a template, shown, made reactive, parented last.
function UI.clone(name, parent, props)
	local c = UI.template(name):Clone()
	if c:IsA("GuiObject") then c.Visible = true end
	if props then
		for k, v in pairs(props) do c[k] = v end
	end
	UI.reactTree(c)
	if parent then c.Parent = parent end
	return c
end

-- Sizes a grid's cells so a fixed number of them fills its width.
-- pc / phone: { columns, cell height / width }
function UI.fitGrid(grid, pc, phone)
	local layout = grid:FindFirstChildOfClass("UIGridLayout")
	local menu = grid:FindFirstAncestorWhichIsA("Frame")
	while menu and not menu:FindFirstChild("OpenScale") do menu = menu.Parent end
	local function fit()
		local scale = menu and math.max(menu.OpenScale.Scale, 0.01) or 1 -- the opening animation shrinks the menu
		local columns, ratio = table.unpack(UI.isPhone and phone or pc)
		local gap = UI.isPhone and 6 or 20
		local cell = math.floor((grid.AbsoluteSize.X / scale - 26 - 6 - gap * (columns - 1)) / columns) -- 26 + 6: padding, scrollbar
		if cell <= 0 then return end
		layout.CellPadding = UDim2.fromOffset(gap, gap)
		layout.CellSize = UDim2.fromOffset(cell, math.floor(cell * ratio))
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- Removes a list's items (layouts, paddings and anything with the "Keep"
-- attribute stay).
function UI.clearList(container)
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("GuiObject") and not c:GetAttribute("Keep") then c:Destroy() end
	end
end

-- Only for short-lived effects (sparkles, rings, flashes).
function UI.new(className, props, parent)
	local inst = Instance.new(className)
	if typeof(props) == "Instance" then
		parent = props
		props = nil
	end
	if type(props) == "table" then
		for k, v in pairs(props) do inst[k] = v end
	end
	if parent then inst.Parent = parent end
	return inst
end

------------------------------------------------------------------
-- TEXT AND LOOKS
------------------------------------------------------------------
local function labelOf(obj)
	local l = obj:FindFirstChild("Label")
	if l and (l:IsA("TextLabel") or l:IsA("TextButton")) then return l end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then return obj end
	return nil
end
UI.labelOf = labelOf

function UI.setText(obj, text)
	local l = labelOf(obj)
	if l then l.Text = tostring(text) end
	-- a heading with a drop shadow keeps the shadow in step
	local shadow = obj:FindFirstChild("Shadow")
	if shadow and shadow:IsA("TextLabel") then shadow.Text = tostring(text) end
end

-- A price or amount on a right-aligned label: the currency picture sits just left of the
-- number. Without a picture the currency's name is written after the number.
function UI.setPrice(label, amount, currency, image)
	label.Text = image and amount or (amount .. " " .. string.upper(currency))
	local icon = label:FindFirstChild("PriceIcon")
	if not icon then
		icon = UI.new("ImageLabel", {
			Name = "PriceIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
			ScaleType = Enum.ScaleType.Fit, ZIndex = label.ZIndex,
		}, label)
		local function place()
			local h = label.TextBounds.Y * 1.25
			icon.Size = UDim2.fromOffset(h, h)
			icon.Position = UDim2.new(1, -label.TextBounds.X - 4, 0.5, 0)
		end
		label:GetPropertyChangedSignal("TextBounds"):Connect(place)
		place()
	end
	icon.Image = image or ""
	icon.Visible = image ~= nil
end

-- Fills a reward box (Icon, Glyph, Amount, Kind) from the UI builder. image: currency or
-- item picture; without one a short text (glyph) is shown instead.
function UI.setReward(box, amount, kind, image, glyph)
	UI.get("Icon", box).Image = image or ""
	UI.get("Glyph", box).Text = image and "" or (glyph or kind:sub(1, 1))
	UI.get("Amount", box).Text = amount
	UI.get("Kind", box).Text = kind
end

function UI.setTextColor(obj, color)
	local l = labelOf(obj)
	if l then l.TextColor3 = color end
end

function UI.setSelected(btn, on)
	local sel = btn:FindFirstChild("Selected")
	if sel then sel.Visible = on == true end
	local c = btn:GetAttribute(on and "TextOn" or "TextOff")
	if typeof(c) == "Color3" then UI.setTextColor(btn, c) end
	btn:SetAttribute("IsSelected", on == true)
end

-- ON / OFF switch from the UI builder (Common.toggle)
function UI.setToggle(btn, on)
	UI.setSelected(btn, on)
	UI.setText(btn, on and "ON" or "OFF")
	btn.Knob.Position = UDim2.fromScale(on and 0.78 or 0.22, 0.5)
	labelOf(btn).Position = UDim2.fromScale(on and 0 or 0.38, 0)
end

-- Shows Look_<name> (or the plain "Fill" when name is nil).
function UI.setLook(btn, name)
	local any = false
	for _, c in ipairs(btn:GetChildren()) do
		if c.Name:sub(1, 5) == "Look_" then
			c.Visible = (c.Name == "Look_" .. tostring(name))
			any = any or c.Visible
		end
	end
	local fill = btn:FindFirstChild("Fill")
	if fill then fill.Visible = not any end
end

------------------------------------------------------------------
-- UNIT PICTURES  (models from ReplicatedStorage/UnitPreviews)
------------------------------------------------------------------
-- Returns viewport, aim(angle) or nil when the unit has no preview model.
-- closeUp: head and shoulders instead of the whole body
function UI.unitViewport(name, closeUp)
	local folder = ReplicatedStorage:FindFirstChild("UnitPreviews")
	local src = folder and folder:FindFirstChild(name)
	if not (src and src:IsA("Model")) then return nil end

	local model = src:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Humanoid") or d:IsA("BaseScript") then
			d:Destroy()
		end
	end

	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(215, 215, 222)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.5, -1, -0.8)

	local cam = Instance.new("Camera")
	cam.FieldOfView = 35
	vp.CurrentCamera = cam
	cam.Parent = vp
	model.Parent = vp

	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local front = cf.LookVector
	local height = size.Y * 1.2
	if closeUp then
		center += Vector3.new(0, size.Y * 0.24, 0)
		height = size.Y * 0.62
	end
	local dist = (height / 2) / math.tan(math.rad(cam.FieldOfView / 2)) + size.Z / 2

	local function aim(angle)
		local dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(front)
		cam.CFrame = CFrame.lookAt(center + dir * dist + Vector3.new(0, size.Y * 0.06, 0), center)
	end
	aim(0)

	return vp, aim
end

local turning = {} -- [viewport] = { aim, since }: big 3D models that turn
local breathing = {} -- [icon] = { since }: big pictures that jump in and breathe

-- the part of a unit picture that small cards show (1024x1024, see Assets/UI/Units/make_units.py)
local HEAD_AT, HEAD_SIZE = Vector2.new(190, 40), Vector2.new(620, 460)

-- Shows a unit on a card's Icon: its picture, else its 3D model. False when it has neither.
-- shortcut: one live model per card, set the pictures in AssetIds.Units if big inventories lag
function UI.setUnitPicture(icon, name, image)
	local old = icon:FindFirstChild("Model")
	if old then old:Destroy() end
	icon.Image = image or ""
	local whole = icon:GetAttribute("FullBody")
	local head = image ~= nil and not whole and AssetIds.Units[name] ~= nil -- items show all of their picture
	icon.ImageRectOffset = head and HEAD_AT or Vector2.zero
	icon.ImageRectSize = head and HEAD_SIZE or Vector2.zero
	icon.ScaleType = head and Enum.ScaleType.Crop or Enum.ScaleType.Fit
	breathing[icon] = image and whole and {} or nil
	local vp, aim
	if not image then vp, aim = UI.unitViewport(name, not whole) end
	if vp then
		if whole then turning[vp] = { aim = aim } end
		vp.Name = "Model"
		vp.Size = UDim2.fromScale(1, 1)
		vp.ZIndex = icon.ZIndex
		vp.Parent = icon
	end
	icon.Visible = image ~= nil or vp ~= nil
	return icon.Visible
end

------------------------------------------------------------------
-- RARITY BORDERS
------------------------------------------------------------------
local function buildSequence(colors)
	local n = #colors
	if n == 1 then return ColorSequence.new(colors[1]) end
	local keys = {}
	for i, c in ipairs(colors) do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
	end
	return ColorSequence.new(keys)
end
UI.buildSequence = buildSequence

-- Colours a border (UIStroke) with the rarity's gradient from
-- MenuConfig.RarityOutline (falls back to the rarity colour). Returns a
-- colour to use for that rarity's text.
function UI.setRarityStroke(stroke, rarity, ctx)
	local g = stroke:FindFirstChildOfClass("UIGradient")
	local map = ctx.config and ctx.config.RarityOutline
	local colors = map and rarity and map[rarity]
	if colors and #colors > 0 then
		stroke.Color = Color3.new(1, 1, 1)
		if not g then
			g = Instance.new("UIGradient")
			g.Parent = stroke
		end
		g.Enabled = true
		g.Color = buildSequence(colors)
		g.Rotation = (#colors <= 2) and 90 or 45
		return (#colors <= 2) and colors[1] or Color3.new(1, 1, 1)
	end
	if g then g.Enabled = false end
	local c = (rarity and ctx.rarityColor(rarity)) or UI.Colors.Stroke
	stroke.Color = c
	return c
end

------------------------------------------------------------------
-- REACTIVE BUTTONS
------------------------------------------------------------------
local HOVER_INFO   = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LEAVE_INFO   = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS_INFO   = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FLASH_INFO   = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local reacted = setmetatable({}, { __mode = "k" })

-- Grow on hover (and light up its "Hover" overlay), squish on press, spring
-- back. opts.hoverScale (1.05), opts.pressScale (0.92), opts.baseScale (1)
function UI.react(btn, opts)
	if reacted[btn] then return reacted[btn] end
	opts = opts or {}
	local base  = opts.baseScale or btn:GetAttribute("BaseScale") or 1
	local hover = base * (opts.hoverScale or btn:GetAttribute("HoverScale") or 1.05)
	local press = base * (opts.pressScale or 0.92)

	local scale = btn:FindFirstChild("ReactScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "ReactScale"
		scale.Parent = btn
	end
	scale.Scale = base
	local glow = btn:FindFirstChild("Hover")
	reacted[btn] = scale

	local hovering = false
	btn.MouseEnter:Connect(function()
		hovering = true
		TweenService:Create(scale, HOVER_INFO, { Scale = hover }):Play()
		if glow then TweenService:Create(glow, LEAVE_INFO, { BackgroundTransparency = 0.86 }):Play() end
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(scale, LEAVE_INFO, { Scale = base }):Play()
		if glow then TweenService:Create(glow, LEAVE_INFO, { BackgroundTransparency = 1 }):Play() end
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS_INFO, { Scale = press }):Play()
		if glow then
			glow.BackgroundTransparency = 0.55
			TweenService:Create(glow, FLASH_INFO, { BackgroundTransparency = hovering and 0.86 or 1 }):Play()
		end
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(scale, RELEASE_INFO, { Scale = hovering and hover or base }):Play()
	end)
	return scale
end

-- Puts the pictures from AssetIds.Theme on every piece made with S.texture.
function UI.setTextures(root)
	for _, d in ipairs(root:GetDescendants()) do
		local key = d:GetAttribute("Texture")
		if key then d.Image = AssetIds.Theme[key] or "" end
	end
end

-- Every button below root that carries a ReactScale gets the animations.
function UI.reactTree(root)
	local function try(obj)
		if obj:IsA("GuiButton") and obj:FindFirstChild("ReactScale") then UI.react(obj) end
	end
	try(root)
	for _, d in ipairs(root:GetDescendants()) do try(d) end
end

-- Old name, kept for modules that still call it.
UI.makeReactive = UI.react

------------------------------------------------------------------
-- ANIMATED RARITY SYSTEM
------------------------------------------------------------------
local animatedTargets = {}
local animatedActive = false

local function startAnimator()
	if animatedActive then return end
	animatedActive = true
	RunService.RenderStepped:Connect(function()
		for i = #animatedTargets, 1, -1 do
			local entry = animatedTargets[i]
			local obj = entry.obj
			if not obj or not obj.Parent then
				table.remove(animatedTargets, i)
			else
				local ok, col = pcall(entry.fn)
				if ok and typeof(col) == "Color3" then
					if entry.isText then
						obj.TextColor3 = col
					elseif obj:IsA("GuiObject") then
						obj.BackgroundColor3 = col
					else
						obj.Color = col
					end
				end
			end
		end
		if #animatedTargets == 0 then
			animatedActive = false
		end
	end)
end

function UI.registerAnimated(obj, fn, isText)
	if typeof(fn) ~= "function" then return end
	table.insert(animatedTargets, {
		obj = obj,
		fn = fn,
		isText = isText == true,
	})
	startAnimator()
end

function UI.clearAnimated(obj)
	for i = #animatedTargets, 1, -1 do
		if animatedTargets[i].obj == obj then
			table.remove(animatedTargets, i)
		end
	end
end

function UI.resolveRarityColor(rarityValue)
	if typeof(rarityValue) == "Color3" then
		return rarityValue
	elseif type(rarityValue) == "function" then
		local ok, col = pcall(rarityValue)
		if ok and typeof(col) == "Color3" then return col end
	end
	return nil
end

function UI.isAnimatedRarity(rarityValue)
	return type(rarityValue) == "function"
end

------------------------------------------------------------------
-- CARD GLOW  (spinning gradient border + shine sweep + glow pulse)
------------------------------------------------------------------
-- UI.cardGlow(target) -> handle
-- handle:setStyle(style) where style is nil (effect off) or a table:
--   colors    : array of Color3 for the border gradient (or rainbow = true)
--   spin      : border rotation speed in degrees per second (0 = still)
--   thickness : border thickness in pixels
--   pulse     : true to breathe the border's brightness
--   shine     : true for a glossy sweep across the card every few seconds
-- handle:destroy()
-- Follows the target's rounded corners; skips work while hidden.
local glowTargets = {}
local glowActive = false
local SHINE_PERIOD = 2.4 -- seconds between shine sweeps

local function isShown(gui)
	local node = gui
	while node and not node:IsA("LayerCollector") do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return node ~= nil
end

-- Big unit models spin in when they appear, then sway from side to side.
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for vp, m in pairs(turning) do
		if not vp:IsDescendantOf(game) then
			turning[vp] = nil
		elseif isShown(vp) then
			m.since = m.since or t
			local left = 1 - math.min((t - m.since) / 0.7, 1)
			m.aim(math.sin((t - m.since) * 1.2) * 0.4 - left ^ 3 * math.pi * 2)
		else
			m.since = nil
		end
	end
	for icon, m in pairs(breathing) do
		if not icon:IsDescendantOf(game) then
			breathing[icon] = nil
		elseif isShown(icon) then
			m.since = m.since or t
			m.scale = m.scale or icon:FindFirstChild("Breath") or Instance.new("UIScale")
			m.scale.Name, m.scale.Parent = "Breath", icon
			local age = t - m.since
			m.scale.Scale = 1 + 0.015 * math.sin(age * 2) - 0.3 * (1 - math.min(age / 0.35, 1)) ^ 3
		else
			m.since = nil
		end
	end
end)

-- Cards grow into place one after another, never longer than about half a second in all.
function UI.popIn(cards)
	local gap = math.min(0.035, 0.35 / math.max(#cards, 1))
	for i, card in ipairs(cards) do
		local scale = card:FindFirstChild("ReactScale")
		if scale then
			scale.Scale = 0.55
			TweenService:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i - 1) * gap),
				{ Scale = 1 }):Play()
		end
	end
end

local function colorSeq(colors)
	if #colors == 1 then return ColorSequence.new(colors[1]) end
	local keys = {}
	for k, col in ipairs(colors) do
		keys[k] = ColorSequenceKeypoint.new((k - 1) / (#colors - 1), col)
	end
	return ColorSequence.new(keys)
end

local function startGlowLoop()
	if glowActive then return end
	glowActive = true
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for i = #glowTargets, 1, -1 do
			local g = glowTargets[i]
			if g.dead or not g.target.Parent then
				table.remove(glowTargets, i)
			elseif g.style and isShown(g.target) then
				g.update(t)
			end
		end
	end)
end

function UI.cardGlow(target)
	local handle = { target = target, dead = false }

	-- match the card's corner (the card or its Fill carries the UICorner)
	local fill = target:FindFirstChild("Fill")
	local srcCorner = target:FindFirstChildOfClass("UICorner") or (fill and fill:FindFirstChildOfClass("UICorner"))
	local radius = srcCorner and srcCorner.CornerRadius or UDim.new(0, 6)

	local container = UI.new("Frame", {
		Name = "CardGlow",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = target.ZIndex + 2,
		Visible = false,
		Active = false,
	}, target)
	UI.new("UICorner", { CornerRadius = radius }, container)
	local stroke = UI.new("UIStroke", {
		Color = Color3.new(1, 1, 1),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, container)
	local strokeGrad = UI.new("UIGradient", {}, stroke)

	-- white band that slides diagonally across the card
	local shine = UI.new("Frame", {
		Name = "Shine",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = target.ZIndex + 2,
		Active = false,
	}, container)
	UI.new("UICorner", { CornerRadius = radius }, shine)
	local shineGrad = UI.new("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	handle.update = function(t)
		local s = handle.style
		strokeGrad.Rotation = (t * (s.spin or 0)) % 360
		stroke.Transparency = s.pulse and (0.35 - 0.35 * math.sin(t * 4) ^ 2) or 0
		if s.shine then
			-- sweep for the first 40% of each period, then rest
			local p = (t % SHINE_PERIOD) / SHINE_PERIOD
			shineGrad.Offset = Vector2.new(math.min(p / 0.4, 1) * 2.4 - 1.2, 0)
		end
	end

	function handle:setStyle(style)
		self.style = style
		container.Visible = style ~= nil
		if not style then return end
		strokeGrad.Color = style.rainbow and UI.Gradients.Rainbow or colorSeq(style.colors)
		stroke.Thickness = style.thickness or 3
		shine.Visible = style.shine == true
		self.update(os.clock())
	end
	function handle:destroy()
		self.dead = true
		container:Destroy()
	end

	table.insert(glowTargets, handle)
	startGlowLoop()
	return handle
end


return UI
