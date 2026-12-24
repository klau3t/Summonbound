--[[
	MenuManager  -  ModuleScript
	Shared registry + transitions for every menu. Each menu module
	registers its frame here, and the HUD / other menus call open/close.

	MENUS
	  Every menu is a frame in the GameMenus ScreenGui (StarterGui), named
	  <Key>Menu, e.g. InventoryMenu. MenuManager.bind(UI, key) finds it, hooks
	  its close button and header animations, and registers it.
	  Menus POP open (spring) and shrink away on close; borders, images and
	  text all fade with them.

	BACKGROUND BLUR
	  Whenever any menu / overlay is open the 3D world is blurred and dimmed
	  (the UI itself stays sharp). The HUD hides, so nothing sits behind the window.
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

-- menus with the neon look open quicker
local NEON_FADE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local NEON_POP  = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
	if MenuManager.hud then MenuManager.hud.Visible = not on end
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

	-- every fade is in this list: finish() must run after all of them, or a late one hides its piece again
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
			tweenList[#tweenList + 1] = TweenService:Create(entry.obj, FADE_OUT, { ImageTransparency = 1 })
		end
	end
	for _, st in ipairs(strokes) do
		if st.orig < 1 then
			tweenList[#tweenList + 1] = TweenService:Create(st.obj, FADE_OUT, { Transparency = 1 })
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
	local neon = frame:GetAttribute("Neon")
	local fadeIn = neon and NEON_FADE or FADE_IN

	frame.BackgroundTransparency = 1
	scale.Scale = neon and 0.94 or START_SCALE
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

	TweenService:Create(frame, fadeIn,
		{ BackgroundTransparency = m.origBgTransparency }):Play()
	TweenService:Create(scale, neon and NEON_POP or POP_IN, { Scale = 1 }):Play()
	for _, g in ipairs(groups) do
		TweenService:Create(g.obj, fadeIn, { GroupTransparency = g.orig }):Play()
	end
	for _, entry in ipairs(entries) do
		if entry.textOrig then
			TweenService:Create(entry.obj, fadeIn,
				{ TextTransparency = entry.textOrig }):Play()
		end
		if entry.bgOrig < 1 then
			TweenService:Create(entry.obj, fadeIn,
				{ BackgroundTransparency = entry.bgOrig }):Play()
		end
		if entry.imageOrig and entry.imageOrig < 1 then
			TweenService:Create(entry.obj, fadeIn,
				{ ImageTransparency = entry.imageOrig }):Play()
		end
	end
	for _, st in ipairs(strokes) do
		if st.orig < 1 then
			TweenService:Create(st.obj, fadeIn, { Transparency = st.orig }):Play()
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
-- BIND A MENU  (every menu's frame lives in the GameMenus ScreenGui)
------------------------------------------------------------------
-- MenuManager.bind(UI, "Inventory") finds <Key>Menu in the ScreenGui, wires
-- its close button and header animations, registers it, and returns its
-- Content frame and the menu frame.
--   Header/Title (with a "Pop" UIScale)        pops in when the menu opens
--   Header/Shine/ShineGradient                 sweeps across every few seconds
--   Header/Close                               closes the menu
function MenuManager.bind(UI, key)
	local frame = UI.get(key .. "Menu")
	frame.Visible = false

	local scale = frame:FindFirstChild("OpenScale") or frame:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "OpenScale"
		scale.Parent = frame
	end
	scale.Scale = 1

	local header = frame:FindFirstChild("Header")
	local title = header and header:FindFirstChild("Title")
	local pop = title and title:FindFirstChild("Pop")
	local shine = header and header:FindFirstChild("Shine", true)
	local flash = header and header:FindFirstChild("Flash", true) -- neon title: white for a moment
	local shineGrad = shine and shine:FindFirstChildOfClass("UIGradient")
	local close = header and header:FindFirstChild("Close")
	if close and close:IsA("GuiButton") then
		close.Activated:Connect(function() MenuManager.close() end)
	end

	local SHINE_PERIOD = 3.6   -- seconds between header shines
	local SHINE_TIME   = 0.9   -- how long one sweep takes
	local shineStart = 0

	local fx = {}
	function fx.onShow()
		if flash then
			flash.BackgroundTransparency = 0
			TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		end
		if pop then
			pop.Scale = 0.4
			TweenService:Create(pop,
				TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.06),
				{ Scale = 1 }):Play()
		end
		shineStart = os.clock() + 0.15
	end
	local halo = frame:FindFirstChild("Halo1")
	local sparks = frame:FindFirstChild("Sparks")
	function fx.update(t)
		if halo then halo.Border.Transparency = 0.76 + 0.09 * math.sin(t * 2.2) end
		if sparks then
			for i, spark in ipairs(sparks:GetChildren()) do
				local up = (t * (0.05 + i % 5 * 0.014) + i * 0.618) % 1
				spark.Position = UDim2.fromScale((i * 0.382) % 1 + 0.012 * math.sin(t + i), 1 - up)
				spark.BackgroundTransparency = 0.35 + 0.65 * up
			end
		end
		if not shineGrad then return end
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
	end

	MenuManager.register(key, frame, scale, frame.BackgroundTransparency, fx)
	return frame:FindFirstChild("Content") or frame, frame
end

return MenuManager
