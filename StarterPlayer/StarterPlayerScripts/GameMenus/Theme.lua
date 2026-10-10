--[[
	Theme  -  ModuleScript  (GameMenus/Theme)

	Colors, gradients, and UI factory helpers shared by every menu.
	(The original purple/orange look, NOT the medieval one.)

	Includes:
	  * Animated rarity system (registerAnimated / clearAnimated).
	  * Reactive buttons: every Theme.button grows on hover, squishes when
	    pressed, springs back on release, and shows a ripple. Use
	    Theme.makeReactive(anyButton) for buttons not made with Theme.button.
	    Pass NoRipple = true in a button's props to keep it from clipping.
	  * Theme.orbitOutline(frame, opts): glowing comets that circle a frame's
	    outline (used for daily reward cards, usable anywhere).
	  * Fill for dead space:
	      Theme.patternLayer(frame, opts) - diamond lattice ("argyle"),
	        pinstripes ("stripes") or a fine grid ("grid"), built from
	        gradients inside one CanvasGroup (MenuManager fades it as one
	        object). Every menu gets an argyle background + striped header.
	      Theme.texture(frame) - subtle diagonal sheen, only if you call it
	        yourself (panels no longer get it).
	      Panels and scrolling lists are solid: the pattern shows ONLY in
	        the menu's background, never inside boxes.
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Theme = {}

Theme.Colors = {
	Bg        = Color3.fromRGB(38, 22, 46),
	BgAccent  = Color3.fromRGB(56, 30, 60),
	Panel     = Color3.fromRGB(66, 38, 68),
	Panel2    = Color3.fromRGB(88, 50, 82),
	PanelHot  = Color3.fromRGB(120, 58, 74),
	Stroke    = Color3.fromRGB(150, 90, 120),
	Outline   = Color3.fromRGB(20, 8, 20),
	Accent    = Color3.fromRGB(255, 140, 60),
	Accent2   = Color3.fromRGB(255, 80, 110),
	Hot       = Color3.fromRGB(255, 235, 130),
	Text      = Color3.fromRGB(255, 250, 245),
	SubText   = Color3.fromRGB(230, 205, 215),
	Green     = Color3.fromRGB(110, 240, 140),
	Red       = Color3.fromRGB(255, 90, 100),
	Orange    = Color3.fromRGB(255, 160, 70),
	Gold      = Color3.fromRGB(255, 220, 110),
	Cyan      = Color3.fromRGB(120, 230, 255),
}

Theme.Gradients = {
	Hot = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 100, 60)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 170, 60)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 230, 120)),
	}),
	Soft = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(70, 40, 80)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(40, 22, 48)),
	}),
	Rainbow = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 90, 90)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 230, 90)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(90, 255, 140)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 210, 255)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(200, 120, 255)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 90, 90)),
	}),
}

------------------------------------------------------------------
-- INSTANCE HELPERS
------------------------------------------------------------------
function Theme.new(className, props, parent)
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

function Theme.applyProps(inst, props)
	if type(props) == "table" then
		for k, v in pairs(props) do inst[k] = v end
	end
end

function Theme.sharpCorner(parent)
	return Theme.new("UICorner", { CornerRadius = UDim.new(0, 3) }, parent)
end

function Theme.stroke(parent, color, thickness, transparency)
	return Theme.new("UIStroke", {
		Color = color or Theme.Colors.Stroke,
		Thickness = thickness or 1.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = transparency or 0,
	}, parent)
end

function Theme.outline(parent, thickness)
	return Theme.new("UIStroke", {
		Color = Theme.Colors.Outline,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 0.45,
	}, parent)
end

function Theme.textLimit(inst, maxSize, minSize)
	return Theme.new("UITextSizeConstraint", {
		MaxTextSize = maxSize or 26, MinTextSize = minSize or 8,
	}, inst)
end

function Theme.padding(parent, px, py)
	py = py or px
	return Theme.new("UIPadding", {
		PaddingTop = UDim.new(0, py), PaddingBottom = UDim.new(0, py),
		PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px),
	}, parent)
end

------------------------------------------------------------------
-- PATTERNS & TEXTURE  (fill dead space)
------------------------------------------------------------------
-- Alternating hard-edged bands: a, b, a, b ... (n bands)
-- A sequence holds at most 20 keypoints and this makes 2n, so n must be <= 10.
local function bandNumbers(n, a, b)
	local kps = { NumberSequenceKeypoint.new(0, a) }
	for i = 1, n - 1 do
		local t = i / n
		local before = (i % 2 == 1) and a or b
		local after  = (i % 2 == 1) and b or a
		kps[#kps + 1] = NumberSequenceKeypoint.new(t - 0.0005, before)
		kps[#kps + 1] = NumberSequenceKeypoint.new(t, after)
	end
	kps[#kps + 1] = NumberSequenceKeypoint.new(1, (n % 2 == 1) and a or b)
	return NumberSequence.new(kps)
end

local function bandColors(n, a, b)
	local kps = { ColorSequenceKeypoint.new(0, a) }
	for i = 1, n - 1 do
		local t = i / n
		local before = (i % 2 == 1) and a or b
		local after  = (i % 2 == 1) and b or a
		kps[#kps + 1] = ColorSequenceKeypoint.new(t - 0.0005, before)
		kps[#kps + 1] = ColorSequenceKeypoint.new(t, after)
	end
	kps[#kps + 1] = ColorSequenceKeypoint.new(1, (n % 2 == 1) and a or b)
	return ColorSequence.new(kps)
end

-- Subtle diagonal sheen on a surface (multiplies its background color).
function Theme.texture(frame)
	local old = frame:FindFirstChild("Texture")
	if old then old:Destroy() end
	return Theme.new("UIGradient", {
		Name = "Texture",
		Rotation = 45,
		Color = bandColors(8, Color3.new(1, 1, 1), Color3.fromRGB(228, 222, 232)), -- 16 keypoints (Roblox max is 20)
	}, frame)
end

-- Repeating pattern behind a frame's contents.
--   opts.kind   : "argyle" (default) | "stripes" | "grid"
--   opts.tile   : tile size in px (default 160)
--   opts.color  : line color (default Accent2 / Hot for stripes)
--   opts.zIndex : ZIndex of the layer (default 1)
--   opts.maxW / opts.maxH : area to cover in px (default 960 x 730)
function Theme.patternLayer(parent, opts)
	opts = opts or {}
	local C = Theme.Colors
	local kind = opts.kind or "argyle"
	local tile = opts.tile or 160
	local cols = math.ceil((opts.maxW or 960) / tile)
	local rows = math.ceil((opts.maxH or 730) / tile)

	local group = Theme.new("CanvasGroup", {
		Name = "PatternLayer",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = opts.zIndex or 1,
		Active = false,
	}, parent)

	local function layer(angle, n, color, tOn, tOff, fullHeight)
		local seq = bandNumbers(n, tOn, tOff)
		for r = 0, (fullHeight and 0 or rows - 1) do
			for c = 0, cols - 1 do
				local f = Instance.new("Frame")
				f.BackgroundColor3 = color
				f.BorderSizePixel = 0
				f.Active = false
				f.Position = UDim2.fromOffset(c * tile, fullHeight and 0 or r * tile)
				f.Size = fullHeight and UDim2.new(0, tile, 1, 0) or UDim2.fromOffset(tile, tile)
				local g = Instance.new("UIGradient")
				g.Rotation = angle
				g.Transparency = seq
				g.Parent = f
				f.Parent = group
			end
		end
	end

	if kind == "argyle" then
		-- n must be a multiple of 4 so tiles line up seamlessly
		layer(45, 8, opts.color or C.Accent2, 0.9, 1, false)
		layer(-45, 8, Color3.new(0, 0, 0), 0.8, 1, false)
	elseif kind == "stripes" then
		layer(0, 8, opts.color or C.Hot, 0.9, 1, true)
	elseif kind == "grid" then
		layer(0, 8, opts.color or C.Stroke, 0.88, 1, false)
		layer(90, 8, opts.color or C.Stroke, 0.88, 1, false)
	end

	return group
end

------------------------------------------------------------------
-- BASIC WIDGETS
------------------------------------------------------------------
function Theme.label(parent, text, props, maxSize)
	local l = Theme.new("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = Theme.Colors.Text,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
		TextStrokeTransparency = 0.75,
		TextStrokeColor3 = Color3.new(0, 0, 0),
	})
	Theme.applyProps(l, props)
	Theme.textLimit(l, maxSize)
	l.Parent = parent
	return l
end

function Theme.panel(parent, props, color)
	local f = Theme.new("Frame", {
		BackgroundColor3 = color or Theme.Colors.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	})
	Theme.applyProps(f, props)
	Theme.sharpCorner(f)
	Theme.outline(f, 2)
	-- No texture / pattern on boxes: the lattice lives only in the menu's background.
	f.Parent = parent
	return f
end

function Theme.setBase(btn, color)
	btn:SetAttribute("Base", color)
	btn.BackgroundColor3 = color
end

------------------------------------------------------------------
-- REACTIVE BUTTONS
------------------------------------------------------------------
local HOVER_INFO   = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LEAVE_INFO   = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS_INFO   = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local RIPPLE_INFO  = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function playRipple(btn)
	local size = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.2
	local ripple = Instance.new("Frame")
	ripple.Name = "Ripple"
	ripple.BackgroundColor3 = Color3.new(1, 1, 1)
	ripple.BackgroundTransparency = 0.65
	ripple.BorderSizePixel = 0
	ripple.AnchorPoint = Vector2.new(0.5, 0.5)
	ripple.Position = UDim2.fromScale(0.5, 0.5)
	ripple.Size = UDim2.fromOffset(0, 0)
	ripple.ZIndex = btn.ZIndex + 1
	ripple.Active = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ripple
	ripple.Parent = btn

	local tw = TweenService:Create(ripple, RIPPLE_INFO, {
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	})
	tw.Completed:Connect(function() ripple:Destroy() end)
	tw:Play()
end

-- Makes any GuiButton grow on hover, squish on press and spring back.
-- opts.baseScale  : resting scale (default 1)
-- opts.hoverScale : multiplier on hover (default 1.05)
-- opts.pressScale : multiplier while held (default 0.92)
-- opts.ripple     : false to disable the ripple (it needs ClipsDescendants,
--                   so turn it off for buttons with children outside them)
function Theme.makeReactive(btn, opts)
	opts = opts or {}
	local base  = opts.baseScale or 1
	local hover = base * (opts.hoverScale or 1.05)
	local press = base * (opts.pressScale or 0.92)
	local useRipple = opts.ripple ~= false

	local scale = btn:FindFirstChild("ReactScale")
	if not scale then
		scale = Theme.new("UIScale", { Name = "ReactScale" }, btn)
	end
	scale.Scale = base

	if useRipple then
		btn.ClipsDescendants = true
	end

	local hovering = false
	btn.MouseEnter:Connect(function()
		hovering = true
		TweenService:Create(scale, HOVER_INFO, { Scale = hover }):Play()
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(scale, LEAVE_INFO, { Scale = base }):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS_INFO, { Scale = press }):Play()
		if useRipple then playRipple(btn) end
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(scale, RELEASE_INFO, { Scale = hovering and hover or base }):Play()
	end)

	return scale
end

function Theme.button(parent, text, props, maxSize)
	-- props.NoRipple = true keeps ClipsDescendants off (for buttons that
	-- carry effects reaching outside them). It's not a real property.
	local noRipple = false
	if type(props) == "table" and props.NoRipple ~= nil then
		noRipple = props.NoRipple == true
		props.NoRipple = nil
	end

	local b = Theme.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Colors.Panel2,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = Theme.Colors.Text,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
		TextStrokeTransparency = 0.75,
		TextStrokeColor3 = Color3.new(0, 0, 0),
	})
	Theme.applyProps(b, props)
	b:SetAttribute("Base", b.BackgroundColor3)
	Theme.sharpCorner(b)
	Theme.outline(b, 2)
	Theme.textLimit(b, maxSize)
	Theme.padding(b, 8, 4)

	b.MouseEnter:Connect(function()
		local base = b:GetAttribute("Base")
		TweenService:Create(b, TweenInfo.new(0.1),
			{ BackgroundColor3 = base:Lerp(Theme.Colors.Accent, 0.5) }):Play()
		TweenService:Create(b, TweenInfo.new(0.1),
			{ TextColor3 = Theme.Colors.Hot }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12),
			{ BackgroundColor3 = b:GetAttribute("Base") }):Play()
		TweenService:Create(b, TweenInfo.new(0.12),
			{ TextColor3 = Theme.Colors.Text }):Play()
	end)

	Theme.makeReactive(b, { ripple = not noRipple })

	b.Parent = parent
	return b
end

function Theme.textBox(parent, placeholder, props)
	local tb = Theme.new("TextBox", {
		BackgroundColor3 = Theme.Colors.BgAccent,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = placeholder,
		PlaceholderColor3 = Theme.Colors.SubText,
		TextColor3 = Theme.Colors.Hot,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		ClearTextOnFocus = false,
		Size = UDim2.fromScale(1, 1),
		TextStrokeTransparency = 0.75,
	})
	Theme.applyProps(tb, props)
	Theme.sharpCorner(tb)
	Theme.outline(tb, 2)
	Theme.textLimit(tb, 18)
	Theme.padding(tb, 8, 4)
	tb.Parent = parent
	return tb
end

function Theme.scroller(parent, props, noListLayout)
	local s = Theme.new("ScrollingFrame", {
		BackgroundColor3 = Theme.Colors.BgAccent,
		BackgroundTransparency = 0, -- solid, so the background lattice doesn't show inside boxes
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Colors.Accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromScale(1, 1),
	})
	Theme.applyProps(s, props)
	Theme.sharpCorner(s)
	Theme.outline(s, 2)
	if not noListLayout then
		Theme.new("UIListLayout", {
			Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
		}, s)
	end
	Theme.new("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12),
	}, s)
	s.Parent = parent
	return s
end

function Theme.clearList(container)
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

function Theme.tabGeometry(n, area, maxW, gap)
	local w = math.min(maxW, (area - gap * math.max(n - 1, 0)) / math.max(n, 1))
	return w, w + gap
end

------------------------------------------------------------------
-- XP BAR  (persistent widget, with immediate snap + tween)
------------------------------------------------------------------
-- Returns an api table with:
--   root       : the container frame
--   set(cur,max): updates the fill and the numeric readout
--   label      : the numeric text label (cur / max XP)
function Theme.xpBar(parent, props)
	local root = Theme.new("Frame", {
		BackgroundColor3 = Theme.Colors.BgAccent,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0.06),
	}, parent)
	Theme.sharpCorner(root)
	Theme.outline(root, 2)
	Theme.applyProps(root, props)

	local fill = Theme.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = Theme.Colors.Accent,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
	}, root)
	Theme.sharpCorner(fill)
	Theme.new("UIGradient", {
		Color = Theme.Gradients.Hot,
		Rotation = 0,
	}, fill)

	local label = Theme.new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		TextColor3 = Theme.Colors.Text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextStrokeTransparency = 0.75,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		ZIndex = 2,
	}, root)
	Theme.new("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 8 }, label)

	local api = {
		root = root,
		fill = fill,
		label = label,
	}

	function api.set(current, max)
		current = math.max(0, math.floor(current or 0))
		max = math.max(1, math.floor(max or 1))
		local pct = math.clamp(current / max, 0, 1)

		fill.Size = UDim2.fromScale(pct, 1)
		TweenService:Create(fill, TweenInfo.new(0.25),
			{ Size = UDim2.fromScale(pct, 1) }):Play()

		label.Text = current .. " / " .. max .. " XP"
	end

	return api
end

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

function Theme.registerAnimated(obj, fn, isText)
	if typeof(fn) ~= "function" then return end
	table.insert(animatedTargets, {
		obj = obj,
		fn = fn,
		isText = isText == true,
	})
	startAnimator()
end

function Theme.clearAnimated(obj)
	for i = #animatedTargets, 1, -1 do
		if animatedTargets[i].obj == obj then
			table.remove(animatedTargets, i)
		end
	end
end

function Theme.resolveRarityColor(rarityValue)
	if typeof(rarityValue) == "Color3" then
		return rarityValue
	elseif type(rarityValue) == "function" then
		local ok, col = pcall(rarityValue)
		if ok and typeof(col) == "Color3" then return col end
	end
	return nil
end

function Theme.isAnimatedRarity(rarityValue)
	return type(rarityValue) == "function"
end

------------------------------------------------------------------
-- ORBIT OUTLINE  (comets circling a frame's outline)
------------------------------------------------------------------
-- Theme.orbitOutline(target, opts) -> handle
--   opts.colors    : array of Color3 (head -> tail). Default: Hot gradient.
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

function Theme.orbitOutline(target, opts)
	opts = opts or {}
	local handle = {
		colors   = opts.colors or {
			Color3.fromRGB(255, 245, 190),
			Color3.fromRGB(255, 170, 60),
			Color3.fromRGB(255, 90, 110),
		},
		rainbow  = opts.rainbow == true,
		speed    = opts.speed or 140,
		dead     = false,
	}
	local comets   = opts.comets or 2
	local segments = opts.segments or 16
	local headSize = opts.size or 7
	local spacing  = math.max(3, headSize * 0.8)

	local container = Theme.new("Frame", {
		Name = "OrbitOutline",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = target.ZIndex + 2,
		Active = false,
	}, target)

	-- Rotating gradient outline under the comets. Always created so it can be
	-- toggled later with handle:setStroke(bool).
	local stroke = Theme.new("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 2,
		Transparency = 0.25,
		Enabled = opts.stroke ~= false,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, container)
	local strokeGrad = Theme.new("UIGradient", {}, stroke)

	local pieces = {}
	for c = 1, comets do
		pieces[c] = {}
		for s = 1, segments do
			pieces[c][s] = Theme.new("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(headSize, headSize),
				ZIndex = target.ZIndex + 3,
				Active = false,
			}, container)
		end
	end

	local function refreshStrokeColors()
		if handle.rainbow then
			strokeGrad.Color = Theme.Gradients.Rainbow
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

return Theme
