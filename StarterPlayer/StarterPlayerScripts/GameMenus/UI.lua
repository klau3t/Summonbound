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

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local UI = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- Colours the scripts use for live states (rarity text, ready / claimed...).
-- The look itself lives in the ScreenGui.
UI.Colors = {
	Text     = Color3.new(1, 1, 1),
	SubText  = rgb(159, 168, 255),
	Pale     = rgb(207, 212, 255),
	Cyan     = rgb(57, 243, 255),
	Violet   = rgb(122, 92, 255),
	Pink     = rgb(255, 61, 242),
	Orange   = rgb(255, 122, 61),
	Hot      = rgb(255, 225, 77),
	Gold     = rgb(255, 210, 70),
	Green    = rgb(61, 255, 138),
	Red      = rgb(255, 45, 85),
	Accent   = rgb(255, 61, 242),
	Accent2  = rgb(57, 243, 255),
	Stroke   = rgb(122, 92, 255),
	Panel    = rgb(29, 25, 80),
	Panel2   = rgb(32, 24, 74),
	Bg       = rgb(22, 15, 61),
	BgAccent = rgb(18, 12, 51),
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

function UI.init(screen)
	UI.screen = screen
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
-- ORBIT OUTLINE  (comets circling a frame's outline)
------------------------------------------------------------------
-- UI.orbitOutline(target, opts) -> handle
--   opts.colors    : array of Color3 (head -> tail). Default: yellow -> red.
--   opts.rainbow   : true for shifting rainbow comets
--   opts.comets    : how many comets chase each other (default 2)
--   opts.segments  : trail length in pieces (default 16)
--   opts.speed     : pixels per second around the outline (default 140)
--   opts.size      : head size in pixels (default 7)
--   opts.stroke    : true (default) adds a softly rotating gradient outline
-- handle:setColors(colorsArray), handle:setRainbow(), handle:setSpeed(n),
-- handle:setStroke(bool), handle:destroy()
-- Stops automatically when the target is destroyed; skips work while hidden.
local orbitTargets = {}
local orbitActive = false

local function perimeterPoint(s, W, H)
	local P = 2 * (W + H)
	s = ((s % P) + P) % P
	if s < W then
		return s, 0
	elseif s < W + H then
		return W, s - W
	elseif s < 2 * W + H then
		return W - (s - W - H), H
	else
		return 0, H - (s - 2 * W - H)
	end
end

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

local function sampleColors(colors, a)
	local n = #colors
	if n == 1 then return colors[1] end
	local x = a * (n - 1)
	local i = math.clamp(math.floor(x) + 1, 1, n - 1)
	return colors[i]:Lerp(colors[i + 1], x - (i - 1))
end

local function startOrbitLoop()
	if orbitActive then return end
	orbitActive = true
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for i = #orbitTargets, 1, -1 do
			local o = orbitTargets[i]
			if o.dead or not o.target.Parent then
				table.remove(orbitTargets, i)
			elseif isShown(o.target) then
				o.update(t)
			end
		end
	end)
end

function UI.orbitOutline(target, opts)
	opts = opts or {}
	local handle = {
		colors   = opts.colors or {
			Color3.fromRGB(255, 240, 120),
			Color3.fromRGB(255, 190, 0),
			Color3.fromRGB(255, 45, 85),
		},
		rainbow  = opts.rainbow == true,
		speed    = opts.speed or 140,
		dead     = false,
	}
	local comets   = opts.comets or 2
	local segments = opts.segments or 16
	local headSize = opts.size or 7
	local spacing  = math.max(3, headSize * 0.8)

	local container = UI.new("Frame", {
		Name = "OrbitOutline",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = target.ZIndex + 2,
		Active = false,
	}, target)

	-- Rotating gradient outline under the comets. Always created so it can be
	-- toggled later with handle:setStroke(bool).
	local stroke = UI.new("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 2,
		Transparency = 0.25,
		Enabled = opts.stroke ~= false,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, container)
	local strokeGrad = UI.new("UIGradient", {}, stroke)

	local pieces = {}
	for c = 1, comets do
		pieces[c] = {}
		for s = 1, segments do
			local piece = UI.new("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(headSize, headSize),
				ZIndex = target.ZIndex + 3 + ((s == 1) and 1 or 0),
				Active = false,
			}, container)
			if s == 1 then
				-- inked head so the comet reads on white paper
				UI.new("UIStroke", {
					Color = Color3.new(0, 0, 0), Thickness = 1.5,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}, piece)
			end
			pieces[c][s] = piece
		end
	end

	local function refreshStrokeColors()
		if handle.rainbow then
			strokeGrad.Color = UI.Gradients.Rainbow
		else
			local keys = {}
			local n = #handle.colors
			for k, col in ipairs(handle.colors) do
				keys[k] = ColorSequenceKeypoint.new(n == 1 and 0 or (k - 1) / (n - 1), col)
			end
			if n == 1 then keys[2] = ColorSequenceKeypoint.new(1, handle.colors[1]) end
			strokeGrad.Color = ColorSequence.new(keys)
		end
	end
	refreshStrokeColors()

	handle.target = target
	handle.update = function(t)
		strokeGrad.Rotation = (t * 70) % 360

		local W, H = container.AbsoluteSize.X, container.AbsoluteSize.Y
		if W <= 0 or H <= 0 then return end
		local P = 2 * (W + H)
		local head = (t * handle.speed) % P

		for c = 1, comets do
			local hs = head + (c - 1) * P / comets
			for s = 1, segments do
				local piece = pieces[c][s]
				local a = (s - 1) / math.max(segments - 1, 1)
				local x, y = perimeterPoint(hs - (s - 1) * spacing, W, H)
				piece.Position = UDim2.fromOffset(x, y)
				local size = headSize * (1 - a * 0.7)
				piece.Size = UDim2.fromOffset(size, size)
				piece.BackgroundTransparency = (a ^ 1.2) * 0.9
				if handle.rainbow then
					piece.BackgroundColor3 = Color3.fromHSV((t * 0.3 - a * 0.25 + c * 0.5) % 1, 0.8, 1)
				else
					piece.BackgroundColor3 = sampleColors(handle.colors, a)
				end
			end
		end
	end

	function handle:setColors(colors)
		self.colors = colors
		self.rainbow = false
		refreshStrokeColors()
	end
	function handle:setRainbow()
		self.rainbow = true
		refreshStrokeColors()
	end
	function handle:setSpeed(speed)
		self.speed = speed
	end
	function handle:setStroke(visible)
		stroke.Enabled = visible == true
	end
	function handle:destroy()
		self.dead = true
		container:Destroy()
	end

	table.insert(orbitTargets, handle)
	startOrbitLoop()
	return handle
end


return UI
