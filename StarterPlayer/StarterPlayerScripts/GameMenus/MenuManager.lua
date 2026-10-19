--[[
	MenuManager  -  ModuleScript
	Shared registry + transitions for every menu. Each menu module
	registers its frame here, and the HUD / other menus call open/close.

	MANGA SHELL (every menu built with createMenu)
	  * White comic-paper frame, 5px black ink border, a hard 10px offset
	    shadow and halftone dots fading in from the bottom-right corner.
	  * Header: a yellow action burst bursting out of the top-left corner
	    behind a tilted red title (ink outline + drop shadow) that pops in,
	    a light sweep across the title, twinkling ink sparks, and a tilted red
	    close button.
	  * Menus POP open (spring) and shrink away on close; borders, images and
	    text all fade with them.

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
-- Text ink outlines (TextInk) follow their text by themselves.
local function snapshotTransparencies(frame)
	local list, groups, strokes = {}, {}, {}
	for _, d in ipairs(frame:GetDescendants()) do
		if d:IsA("CanvasGroup") then
			groups[#groups + 1] = { obj = d, orig = d.GroupTransparency }
		elseif d:FindFirstAncestorOfClass("CanvasGroup") then
			continue
		elseif d:IsA("GuiObject") then
			list[#list + 1] = {
				obj = d,
				bgOrig = d.BackgroundTransparency,
				textOrig = (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox"))
					and d.TextTransparency or nil,
				imageOrig = (d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("ViewportFrame"))
					and d.ImageTransparency or nil,
			}
		elseif d:IsA("UIStroke") and d.Name ~= "TextInk" then
			strokes[#strokes + 1] = { obj = d, orig = d.Transparency }
		end
	end
	return list, groups, strokes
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
	local entries, groups, strokes = snapshotTransparencies(frame)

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
		if entry.imageOrig and entry.imageOrig < 1 then
			TweenService:Create(entry.obj, FADE_OUT, { ImageTransparency = 1 }):Play()
		end
	end
	for _, st in ipairs(strokes) do
		if st.orig < 1 then
			TweenService:Create(st.obj, FADE_OUT, { Transparency = 1 }):Play()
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
			if entry.imageOrig then entry.obj.ImageTransparency = entry.imageOrig end
		end
		for _, g in ipairs(groups) do
			g.obj.GroupTransparency = g.orig
		end
		for _, st in ipairs(strokes) do
			st.obj.Transparency = st.orig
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
	local entries, groups, strokes = snapshotTransparencies(frame)

	frame.BackgroundTransparency = 1
	scale.Scale = START_SCALE
	for _, g in ipairs(groups) do
		g.obj.GroupTransparency = 1
	end
	for _, entry in ipairs(entries) do
		entry.obj.BackgroundTransparency = 1
		if entry.textOrig then entry.obj.TextTransparency = 1 end
		if entry.imageOrig then entry.obj.ImageTransparency = 1 end
	end
	for _, st in ipairs(strokes) do
		st.obj.Transparency = 1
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
		if entry.imageOrig and entry.imageOrig < 1 then
			TweenService:Create(entry.obj, FADE_IN,
				{ ImageTransparency = entry.imageOrig }):Play()
		end
	end
	for _, st in ipairs(strokes) do
		if st.orig < 1 then
			TweenService:Create(st.obj, FADE_IN, { Transparency = st.orig }):Play()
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
local function easeOutBack(a)
	local c1, c3 = 1.70158, 2.70158
	a = math.clamp(a, 0, 1)
	return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

function MenuManager.createMenu(screen, theme, name, title, aspect)
	local C = theme.Colors
	local INK = C.Ink or C.Outline
	local WHITE = Color3.new(1, 1, 1)
	local TITLE_FONT = (theme.Fonts and theme.Fonts.Title) or Enum.Font.GothamBlack

	-- comic-paper page
	local frame = theme.new("Frame", {
		Name = name .. "Menu",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.78),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
		ClipsDescendants = false,
	}, screen)
	theme.sharpCorner(frame)
	theme.outline(frame, 4)

	theme.new("UIAspectRatioConstraint", { AspectRatio = aspect or 1.4 }, frame)
	theme.new("UISizeConstraint", {
		MaxSize = Vector2.new(950, 720), MinSize = Vector2.new(300, 200),
	}, frame)
	local scale = theme.new("UIScale", { Scale = 1 }, frame)

	if theme.shadow then theme.shadow(frame, 10) end
	if theme.paper then theme.paper(frame) end

	-- halftone dots growing in from the bottom-right corner
	local dots = theme.halftone and theme.halftone(frame, { tile = 40, transparency = 0.8 })
	if dots then
		theme.new("UIGradient", {
			Rotation = 40,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 1),
				NumberSequenceKeypoint.new(0.85, 0.15),
				NumberSequenceKeypoint.new(1, 0),
			}),
		}, dots)
	else
		-- no halftone image yet: light ink hatching in that corner instead
		local hatch = theme.new("Frame", {
			Name = "Hatch",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromScale(0.34, 0.42),
			ClipsDescendants = true,
			ZIndex = 0,
			Active = false,
		}, frame)
		for i = 1, 9 do
			theme.new("Frame", {
				BackgroundColor3 = INK,
				BackgroundTransparency = 0.9,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.35 + i * 0.09, 0.35 + i * 0.09),
				Size = UDim2.new(1.6, 0, 0, 3),
				Rotation = -42,
				ZIndex = 0,
				Active = false,
			}, hatch)
		end
	end
	if theme.inkFrame then theme.inkFrame(frame, { zIndex = 30 }) end

	-- header strip (transparent: the burst + title sit on the paper)
	local header = theme.new("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Position = UDim2.fromScale(0, 0.012),
		Size = UDim2.fromScale(1, 0.11),
		ZIndex = 11,
	}, frame)

	-- yellow action burst, sized to the title once it has been measured
	local burst
	if theme.burst then
		burst = theme.burst(header, {
			name = "TitleBurst",
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.2, 0.08),
			size = UDim2.fromScale(0.36, 6),
			rotation = -3,
			aspect = 3,       -- code fallback: a row of overlapping stars, solid up to ~3.5:1
			zIndex = 12,
		})
		theme.new("UIAspectRatioConstraint", {
			Name = "BurstAspect", AspectRatio = 1.65, DominantAxis = Enum.DominantAxis.Width,
		}, burst)
	end
	local burstScale = burst and theme.new("UIScale", { Scale = 1 }, burst)

	-- twinkling ink sparks around the burst
	local sparks = {}
	if burst then
		for i = 1, 6 do
			local s = theme.new("Frame", {
				Name = "Spark",
				BackgroundColor3 = (i % 2 == 0) and WHITE or C.Hot,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(0, 0),
				Rotation = 45,
				ZIndex = 16,
				Active = false,
			}, burst)
			theme.new("UIStroke", {
				Color = INK, Thickness = 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, s)
			local a = (i / 6) * math.pi * 2 + 0.4
			sparks[i] = {
				frame = s,
				x = 0.5 + math.cos(a) * 0.56,
				y = 0.5 + math.sin(a) * 0.56,
				phase = math.random(),
				speed = 0.6 + math.random() * 0.5,
			}
		end
	end

	-- tilted red title with an ink outline + hard drop shadow
	local titleWrap, titleLabel, titleShade
	local titleText = string.upper(title)
	if theme.titleText then
		titleWrap, titleLabel, titleShade = theme.titleText(header, titleText, {
			name = "TitleWrap",
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromScale(0.04, 0.3),
			size = UDim2.fromScale(0.5, 1.3),
			rotation = -4,
			color = WHITE,                -- coloured by the shimmer gradient
			depth = 5,
			ink = 3,
			align = Enum.TextXAlignment.Left,
			maxSize = 64,
			zIndex = 14,
		})
		titleLabel.Name = "Title"
	else
		titleWrap = theme.new("Frame", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(0.6, 0.8),
			Position = UDim2.fromScale(0.04, 0.1), ZIndex = 14,
		}, header)
		titleLabel = theme.label(titleWrap, titleText, {
			Name = "Title", TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = WHITE, Font = TITLE_FONT, ZIndex = 15,
		}, 46)
	end
	-- red lettering with a light band that sweeps through it
	local RED = C.Accent
	local titleGrad = theme.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, RED),
			ColorSequenceKeypoint.new(0.42, RED),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 205, 215)),
			ColorSequenceKeypoint.new(0.58, RED),
			ColorSequenceKeypoint.new(1.0, RED),
		}),
		Rotation = 10,
		Offset = Vector2.new(1.2, 0),
	}, titleLabel)
	local titleScale = theme.new("UIScale", { Scale = 1 }, titleWrap)

	-- fit the burst around however long the title is (works wherever the
	-- title lives, see MenuManager.moveTitle)
	local function fitBurst()
		if not burst or not burst.Parent then return end
		local parent = burst.Parent
		local pw = parent.AbsoluteSize.X
		local tb = titleLabel.TextBounds.X
		if pw <= 0 or tb <= 0 then return end
		local left = (titleWrap.AbsolutePosition.X - parent.AbsolutePosition.X) / pw
		local textW = tb / pw
		-- as wide as the lettering needs, but never taller than 1.5x the
		-- lettering box: long titles get a wider, flatter burst
		local widthPx = math.clamp(tb * 1.3 + 0.07 * pw, 0.12 * pw, 0.7 * pw)
		local heightPx = math.min(widthPx / 1.65, 1.5 * titleWrap.AbsoluteSize.Y)
		local aspect = burst:FindFirstChild("BurstAspect")
		if aspect and heightPx > 0 then
			aspect.AspectRatio = math.clamp(widthPx / heightPx, 1.65, 4)
		end
		burst.Size = UDim2.fromScale(widthPx / pw, 6)
		burst.Position = UDim2.new(left + textW * 0.5, 0, burst.Position.Y.Scale, burst.Position.Y.Offset)
	end
	titleLabel:GetPropertyChangedSignal("TextBounds"):Connect(fitBurst)
	task.defer(fitBurst)

	-- red close button, tilted, with ink border + shadow
	local close = theme.new("TextButton", {
		Name = "Close",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.985, 0.42),
		Size = UDim2.fromScale(0.09, 0.78),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Text = "✕",
		TextColor3 = WHITE,
		Font = TITLE_FONT,
		TextScaled = true,
		Rotation = 4,
		ZIndex = 15,
	}, header)
	theme.sharpCorner(close)
	theme.outline(close, 3)
	if theme.bevel then theme.bevel(close) end
	theme.new("UIAspectRatioConstraint", {
		AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height,
	}, close)
	theme.textLimit(close, 30)
	close:SetAttribute("InkAlways", true)
	if theme.refreshInk then theme.refreshInk(close) end
	if theme.shadow then theme.shadow(close, 4) end
	if theme.makeReactive then
		theme.makeReactive(close, { hoverScale = 1.12, ripple = false, tilt = -8 })
	end
	close.MouseEnter:Connect(function()
		TweenService:Create(close, TweenInfo.new(0.08),
			{ BackgroundColor3 = C.Accent:Lerp(WHITE, 0.25) }):Play()
	end)
	close.MouseLeave:Connect(function()
		TweenService:Create(close, TweenInfo.new(0.08),
			{ BackgroundColor3 = C.Accent }):Play()
	end)
	close.Activated:Connect(function() MenuManager.close() end)

	local content = theme.new("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.03, 0.14),
		Size = UDim2.fromScale(0.94, 0.83),
	}, frame)

	--------------------------------------------------------------
	-- FX
	--------------------------------------------------------------
	local SHINE_PERIOD = 3.6   -- seconds between title shines
	local SHINE_TIME   = 0.9   -- how long one sweep takes
	local BURST_POP    = 0.5   -- burst spring-in time
	local shineStart = 0
	local shownAt = -10

	local fx = {}

	function fx.onShow()
		-- burst bangs open, the title pops in after it, and a shine sweeps
		shownAt = os.clock()
		if burstScale then burstScale.Scale = 0.2 end
		titleScale.Scale = 0.4
		TweenService:Create(titleScale,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08),
			{ Scale = 1 }):Play()
		shineStart = os.clock() + 0.25
		fitBurst()
	end

	function fx.update(t)
		-- burst: spring in, then breathe and wobble
		if burst then
			local pop = easeOutBack((t - shownAt) / BURST_POP)
			burstScale.Scale = math.max(0.05, pop * (1 + math.sin(t * 2.4) * 0.025))
			burst.Rotation = -3 + math.sin(t * 1.7) * 2
		end

		-- title shine
		local since = t - shineStart
		if since >= SHINE_PERIOD then
			shineStart = t
			since = 0
		end
		if since >= 0 and since <= SHINE_TIME then
			local a = since / SHINE_TIME
			a = a * a * (3 - 2 * a)
			titleGrad.Offset = Vector2.new(-1.2 + 2.4 * a, 0)
		else
			titleGrad.Offset = Vector2.new(1.2, 0)
		end

		-- sparks twinkle in and out around the burst
		for _, s in ipairs(sparks) do
			local life = (t * s.speed + s.phase) % 1
			local size = math.sin(life * math.pi) * 13
			s.frame.Size = UDim2.fromOffset(size, size)
			s.frame.Position = UDim2.fromScale(s.x, s.y)
			s.frame.Rotation = 45 + life * 90
		end
	end

	MenuManager.register(name, frame, scale, 0, fx)
	MenuManager.Menus[name].title = {
		burst = burst, wrap = titleWrap, label = titleLabel, shade = titleShade, fit = fitBurst,
	}
	return content
end

-- Moves a menu's animated title (burst + lettering) into another frame, for
-- menus that build their own top bar instead of using the header.
--   position / size : where the lettering goes inside `parent`
--   opts.burstParent: put the burst somewhere else (e.g. behind a panel)
--   opts.burstY     : vertical centre of the burst in that parent (scale)
--   opts.burstZIndex: ZIndex of the burst among its new siblings
function MenuManager.moveTitle(name, parent, position, size, opts)
	local m = MenuManager.Menus[name]
	local t = m and m.title
	if not t then return end
	opts = type(opts) == "table" and opts or {}
	if t.burst then
		t.burst.Parent = opts.burstParent or parent
		if opts.burstZIndex then t.burst.ZIndex = opts.burstZIndex end
		if opts.burstY then
			t.burst.Position = UDim2.new(t.burst.Position.X.Scale, 0, opts.burstY, 0)
		end
	end
	t.wrap.Parent = parent
	if position then t.wrap.Position = position end
	if size then t.wrap.Size = size end
	task.defer(t.fit)
end

return MenuManager
