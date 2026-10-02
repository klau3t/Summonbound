--[[
	MenuManager  -  ModuleScript
	Shared registry + transitions for every menu. Each menu module
	registers its frame here, and the HUD / other menus call open/close.

	MEDIEVAL SHELL (every menu built with createMenu)
	  * Dark oak frame with a diamond-lattice pattern filling all empty space,
	    a polished-gold border that slowly shifts, an inner bronze border,
	    gold corner brackets with gems, and brass rivets.
	  * Crimson banner header with gold pinstripes, a fleur-de-lis, a
	    blackletter title with a gold shimmer, a glossy shine, drifting
	    embers and a gold trim line.
	  * Menus POP open (spring) and shrink away on close.

	BACKGROUND BLUR
	  Whenever any menu / overlay is open the 3D world is blurred and dimmed
	  (the UI itself stays sharp).
	    MenuManager.blurOn(key) / MenuManager.blurOff(key)
	  Menus handle this automatically. Overlays outside the manager (inspect,
	  summon reveal) call blurOn/blurOff with their own key.

	CALLBACKS
	  MenuManager.setOpenCallback(name, fn)   -- fires when the menu opens
	  MenuManager.setCloseCallback(name, fn)  -- fires after it has closed
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local MenuManager = {}

MenuManager.Menus = {}
MenuManager.currentMenu = nil
MenuManager.transitioning = false

local FADE_OUT = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FADE_IN  = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP_IN   = TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SHRINK   = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.In)

-- kept for any module that reads them
local TRANSITION_OUT = FADE_OUT
local TRANSITION_IN  = FADE_IN

local START_SCALE = 0.8

------------------------------------------------------------------
-- BACKGROUND BLUR
------------------------------------------------------------------
local BLUR_SIZE = 22
local DIM_BRIGHTNESS = -0.08
local DIM_SATURATION = -0.12

local blur = Lighting:FindFirstChild("MenuBlur")
if not (blur and blur:IsA("BlurEffect")) then
	blur = Instance.new("BlurEffect")
	blur.Name = "MenuBlur"
	blur.Parent = Lighting
end
blur.Size = 0

local dim = Lighting:FindFirstChild("MenuDim")
if not (dim and dim:IsA("ColorCorrectionEffect")) then
	dim = Instance.new("ColorCorrectionEffect")
	dim.Name = "MenuDim"
	dim.Parent = Lighting
end
dim.Brightness = 0
dim.Saturation = 0

local blurKeys = {}

local function applyBlur()
	local on = next(blurKeys) ~= nil
	local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(blur, info, { Size = on and BLUR_SIZE or 0 }):Play()
	TweenService:Create(dim, info, {
		Brightness = on and DIM_BRIGHTNESS or 0,
		Saturation = on and DIM_SATURATION or 0,
	}):Play()
end

function MenuManager.blurOn(key)
	blurKeys[key or "default"] = true
	applyBlur()
end

function MenuManager.blurOff(key)
	blurKeys[key or "default"] = nil
	applyBlur()
end

------------------------------------------------------------------
-- REGISTRATION
------------------------------------------------------------------
function MenuManager.register(name, frame, scale, origBgTransparency, fx)
	MenuManager.Menus[name] = {
		frame = frame,
		scale = scale,
		token = 0,
		onOpen = nil,
		onClose = nil,
		fx = fx,
		origBgTransparency = origBgTransparency or 0.05,
	}
end

function MenuManager.setOpenCallback(name, fn)
	local m = MenuManager.Menus[name]
	if m then m.onOpen = fn end
end

function MenuManager.setCloseCallback(name, fn)
	local m = MenuManager.Menus[name]
	if m then m.onClose = fn end
end

------------------------------------------------------------------
-- PER-FRAME FX  (only the open menu animates)
------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local name = MenuManager.currentMenu
	if not name then return end
	local m = MenuManager.Menus[name]
	if m and m.fx and m.fx.update and m.frame.Visible then
		m.fx.update(os.clock())
	end
end)

------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------
-- Everything inside a CanvasGroup (the big patterns) is faded as ONE object
-- through GroupTransparency instead of tweening hundreds of tiles.
local function snapshotTransparencies(frame)
	local list, groups = {}, {}
	for _, d in ipairs(frame:GetDescendants()) do
		if d:IsA("CanvasGroup") then
			groups[#groups + 1] = { obj = d, orig = d.GroupTransparency }
		elseif d:IsA("GuiObject") and not d:FindFirstAncestorOfClass("CanvasGroup") then
			list[#list + 1] = {
				obj = d,
				bgOrig = d.BackgroundTransparency,
				textOrig = (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox"))
					and d.TextTransparency or nil,
			}
		end
	end
	return list, groups
end

local function playHide(name, done)
	local m = MenuManager.Menus[name]
	if not m then
		if done then done() end
		return
	end
	m.token += 1
	local my = m.token

	local frame = m.frame
	local scale = m.scale
	local entries, groups = snapshotTransparencies(frame)

	local tweenList = {
		TweenService:Create(scale, SHRINK, { Scale = START_SCALE }),
		TweenService:Create(frame, FADE_OUT, { BackgroundTransparency = 1 }),
	}
	for _, g in ipairs(groups) do
		tweenList[#tweenList + 1] = TweenService:Create(g.obj, FADE_OUT, { GroupTransparency = 1 })
	end
	for _, entry in ipairs(entries) do
		if entry.textOrig then
			tweenList[#tweenList + 1] = TweenService:Create(entry.obj, FADE_OUT,
				{ TextTransparency = 1 })
		elseif entry.bgOrig < 1 then
			tweenList[#tweenList + 1] = TweenService:Create(entry.obj, FADE_OUT,
				{ BackgroundTransparency = 1 })
		end
	end

	local finished = 0
	local total = #tweenList
	local completed = false
	local function finish()
		completed = true
		frame.Visible = false
		for _, entry in ipairs(entries) do
			entry.obj.BackgroundTransparency = entry.bgOrig
			if entry.textOrig then entry.obj.TextTransparency = entry.textOrig end
		end
		for _, g in ipairs(groups) do
			g.obj.GroupTransparency = g.orig
		end
		frame.BackgroundTransparency = m.origBgTransparency
		scale.Scale = START_SCALE
		if m.onClose then m.onClose() end
		if done then done() end
	end
	local function onDone()
		finished += 1
		if finished >= total and not completed and m.token == my then
			finish()
		end
	end
	for _, tw in ipairs(tweenList) do
		tw.Completed:Connect(onDone)
		tw:Play()
	end

	-- hard fallback in case a tween callback is missed
	task.delay(math.max(FADE_OUT.Time, SHRINK.Time) + 0.08, function()
		if not completed and m.token == my then
			finish()
		end
	end)
end

local function playShow(name)
	local m = MenuManager.Menus[name]
	if not m then return end
	m.token += 1

	local frame = m.frame
	local scale = m.scale
	local entries, groups = snapshotTransparencies(frame)

	frame.BackgroundTransparency = 1
	scale.Scale = START_SCALE
	for _, g in ipairs(groups) do
		g.obj.GroupTransparency = 1
	end
	for _, entry in ipairs(entries) do
		entry.obj.BackgroundTransparency = 1
		if entry.textOrig then entry.obj.TextTransparency = 1 end
	end

	frame.Visible = true

	TweenService:Create(frame, FADE_IN,
		{ BackgroundTransparency = m.origBgTransparency }):Play()
	TweenService:Create(scale, POP_IN, { Scale = 1 }):Play()
	for _, g in ipairs(groups) do
		TweenService:Create(g.obj, FADE_IN, { GroupTransparency = g.orig }):Play()
	end
	for _, entry in ipairs(entries) do
		if entry.textOrig then
			TweenService:Create(entry.obj, FADE_IN,
				{ TextTransparency = entry.textOrig }):Play()
		end
		if entry.bgOrig < 1 then
			TweenService:Create(entry.obj, FADE_IN,
				{ BackgroundTransparency = entry.bgOrig }):Play()
		end
	end

	if m.fx and m.fx.onShow then m.fx.onShow() end
	if m.onOpen then m.onOpen() end
end

------------------------------------------------------------------
-- PUBLIC API
------------------------------------------------------------------
function MenuManager.open(name)
	if not MenuManager.Menus[name] then return end
	if MenuManager.currentMenu == name then return end
	if MenuManager.transitioning then return end

	MenuManager.transitioning = true
	MenuManager.blurOn("menu")

	local function showNew()
		MenuManager.currentMenu = name
		playShow(name)
		task.delay(FADE_IN.Time, function()
			MenuManager.transitioning = false
		end)
	end

	if MenuManager.currentMenu then
		local old = MenuManager.currentMenu
		MenuManager.currentMenu = nil
		playHide(old, showNew)
	else
		showNew()
	end
end

function MenuManager.close()
	if not MenuManager.currentMenu then return end
	if MenuManager.transitioning then return end
	MenuManager.transitioning = true
	MenuManager.blurOff("menu")
	local old = MenuManager.currentMenu
	MenuManager.currentMenu = nil
	playHide(old, function()
		MenuManager.transitioning = false
	end)
end

function MenuManager.toggle(name)
	if MenuManager.currentMenu == name then
		MenuManager.close()
	else
		MenuManager.open(name)
	end
end

------------------------------------------------------------------
-- CREATE A MENU SHELL  (used by every menu module)
------------------------------------------------------------------
function MenuManager.createMenu(screen, theme, name, title, aspect)
	local C = theme.Colors
	local WHITE = Color3.new(1, 1, 1)

	-- Works with BOTH Theme versions: the medieval one (pattern layers,
	-- bevels, rivets, brackets, fonts, gold gradient) and the plain one.
	-- Anything the Theme doesn't have is simply skipped.
	local MEDIEVAL    = theme.patternLayer ~= nil
	local GOLD        = (theme.Gradients and (theme.Gradients.Gold or theme.Gradients.Hot))
	local TITLE_FONT  = (theme.Fonts and theme.Fonts.Title) or Enum.Font.GothamBlack

	local frame = theme.new("Frame", {
		Name = name .. "Menu",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.78),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
		ClipsDescendants = false,
	}, screen)
	theme.sharpCorner(frame)
	theme.outline(frame, 4)

	-- polished-gold border that slowly shifts
	local border = theme.stroke(frame, WHITE, 3, 0)
	local borderGrad = theme.new("UIGradient", {
		Color = GOLD,
	}, border)

	theme.new("UIAspectRatioConstraint", { AspectRatio = aspect or 1.4 }, frame)
	theme.new("UISizeConstraint", {
		MaxSize = Vector2.new(950, 720), MinSize = Vector2.new(300, 200),
	}, frame)
	local scale = theme.new("UIScale", { Scale = 1 }, frame)

	if MEDIEVAL then
		-- diamond lattice filling all empty space (behind everything)
		theme.patternLayer(frame, { kind = "argyle", zIndex = 1 })

		-- inner bronze border
		local inner = theme.new("Frame", {
			Name = "InnerBorder",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 7, 0, 7),
			Size = UDim2.new(1, -14, 1, -14),
			ZIndex = 2,
			Active = false,
		}, frame)
		theme.stroke(inner, C.Stroke, 1.5, 0.25)
	end

	-- top accent stripe (flowing gold)
	local stripe = theme.new("Frame", {
		Name = "TopStripe",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 0.012),
		ZIndex = 12,
	}, frame)
	local stripeGrad = theme.new("UIGradient", {
		Color = GOLD,
		Rotation = 0,
	}, stripe)

	-- crimson banner header
	local header = theme.new("Frame", {
		Name = "Header",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Position = UDim2.fromScale(0, 0.012),
		Size = UDim2.fromScale(1, 0.11),
		ZIndex = 11,
	}, frame)
	theme.new("UIGradient", { Color = theme.Gradients.Soft, Rotation = 90 }, header)
	if theme.patternLayer then
		theme.patternLayer(header, { kind = "stripes", tile = 96, zIndex = 11 })
	end

	-- drifting embers behind the title
	local sparks = {}
	for i = 1, 8 do
		local s = theme.new("Frame", {
			Name = "Spark",
			BackgroundColor3 = (i % 2 == 0) and C.Hot or C.Orange,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(3, 3),
			ZIndex = 12,
		}, header)
		sparks[i] = {
			frame = s,
			x = math.random(),
			speed = 0.25 + math.random() * 0.35,
			phase = math.random(),
		}
	end

	local titleLabel = theme.label(header, title, {
		Name = "Title",
		Position = UDim2.fromScale(0.075, 0.1),
		Size = UDim2.fromScale(0.62, 0.8),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = WHITE,
		Font = TITLE_FONT,
		TextStrokeTransparency = 0.45,
		ZIndex = 13,
	}, 38)
	-- gold shimmer band that sweeps through the title text
	local titleGrad = theme.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, C.Hot),
			ColorSequenceKeypoint.new(0.42, C.Hot),
			ColorSequenceKeypoint.new(0.5, WHITE),
			ColorSequenceKeypoint.new(0.58, C.Accent),
			ColorSequenceKeypoint.new(1.0, C.Hot),
		}),
		Rotation = 10,
	}, titleLabel)
	local titleScale = theme.new("UIScale", { Scale = 1 }, titleLabel)

	local crest = theme.label(header, theme.Fonts and "⚜" or "▶", {
		Name = "Crest",
		Position = UDim2.fromScale(0.012, 0.12),
		Size = UDim2.fromScale(0.05, 0.76),
		TextColor3 = C.Hot,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 13,
	}, 30)

	-- gold trim under the banner
	local trim = theme.new("Frame", {
		Name = "HeaderTrim",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0.122),
		Size = UDim2.new(1, 0, 0, 3),
		ZIndex = 13,
	}, frame)
	theme.new("UIGradient", { Color = GOLD, Rotation = 0 }, trim)

	-- glossy shine sweeping across the header
	local shine = theme.new("Frame", {
		Name = "Shine",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 14,
		Active = false,
	}, header)
	local shineGrad = theme.new("UIGradient", {
		Rotation = 20,
		Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.44, 1),
			NumberSequenceKeypoint.new(0.5, 0.78),
			NumberSequenceKeypoint.new(0.56, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	local close = theme.new("TextButton", {
		Name = "Close",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.975, 0.5),
		Size = UDim2.fromScale(0.09, 0.7),
		BackgroundColor3 = C.Red,
		BorderSizePixel = 0,
		Text = "✕",
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextStrokeTransparency = 0.6,
		ZIndex = 15,
	}, header)
	theme.sharpCorner(close)
	theme.outline(close, 2)
	theme.stroke(close, C.Hot, 1.5, 0.3)
	if theme.bevel then theme.bevel(close) end
	theme.new("UIAspectRatioConstraint", {
		AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height,
	}, close)
	theme.textLimit(close, 24)
	if theme.makeReactive then
		theme.makeReactive(close, { hoverScale = 1.12, ripple = false })
	end
	close.MouseEnter:Connect(function()
		TweenService:Create(close, TweenInfo.new(0.08),
			{ BackgroundColor3 = Color3.fromRGB(240, 110, 100) }):Play()
	end)
	close.MouseLeave:Connect(function()
		TweenService:Create(close, TweenInfo.new(0.08),
			{ BackgroundColor3 = C.Red }):Play()
	end)
	close.Activated:Connect(function() MenuManager.close() end)

	local content = theme.new("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.03, 0.14),
		Size = UDim2.fromScale(0.94, 0.83),
	}, frame)

	-- corner brackets + brass rivets on top of everything
	if theme.cornerBrackets then
		theme.cornerBrackets(frame, { len = 36, thick = 4, inset = 3, zIndex = 30 })
	end
	if theme.rivets then
		theme.rivets(frame, 18, 8, 32)
	end

	--------------------------------------------------------------
	-- FX
	--------------------------------------------------------------
	local SHINE_PERIOD = 3.6   -- seconds between header shines
	local SHINE_TIME   = 0.9   -- how long one sweep takes
	local shineStart = 0

	local fx = {}

	function fx.onShow()
		-- title pops in, and a shine sweeps right away
		titleScale.Scale = 0.4
		TweenService:Create(titleScale,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.06),
			{ Scale = 1 }):Play()
		shineStart = os.clock() + 0.15
	end

	function fx.update(t)
		borderGrad.Rotation = (t * 40) % 360
		stripeGrad.Offset = Vector2.new(math.sin(t * 1.4) * 0.5, 0)
		titleGrad.Offset = Vector2.new(((t * 0.45) % 2.4) - 1.2, 0)
		crest.Rotation = math.sin(t * 2.2) * 6

		-- header shine
		local since = t - shineStart
		if since >= SHINE_PERIOD then
			shineStart = t
			since = 0
		end
		if since >= 0 and since <= SHINE_TIME then
			local a = since / SHINE_TIME
			a = a * a * (3 - 2 * a)
			shineGrad.Offset = Vector2.new(-1.2 + 2.4 * a, 0)
		else
			shineGrad.Offset = Vector2.new(1.2, 0)
		end

		-- embers drifting upward
		for _, s in ipairs(sparks) do
			local life = ((t * s.speed + s.phase) % 1)
			local y = 1.05 - life * 1.1
			s.frame.Position = UDim2.fromScale(s.x + math.sin(t * 2 + s.phase * 6) * 0.01, y)
			s.frame.BackgroundTransparency = 0.25 + life * 0.75
			if life < 0.02 then
				s.x = 0.1 + math.random() * 0.6
			end
		end
	end

	MenuManager.register(name, frame, scale, 0.03, fx)
	return content
end

return MenuManager
