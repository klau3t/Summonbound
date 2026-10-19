--[[
	Theme  -  ModuleScript  (GameMenus/Theme)

	MANGA ACTION look: white comic-paper panels, thick black ink outlines,
	hard offset shadows, halftone screentone, yellow action bursts and punchy
	Bangers / Luckiest Guy lettering. Colors, gradients, fonts and UI factory
	helpers shared by every menu.

	Includes:
	  * Ink skin: every text object made through Theme gets the comic fonts
	    (old Gotham fonts are swapped automatically) and a black ink outline
	    whenever its text is light (white, yellow, rarity colours...). Dark
	    text on paper stays clean. Per-label control with attributes:
	      InkAlways = true / InkNever = true / InkThickness = n
	  * Hard comic shadows (Theme.shadow) on panels and buttons. A box inside a
	    list or grid layout skips it (panels) or gets a thin one (buttons).
	    NoShadow = true / Shadow = n in panel / button props.
	  * Animated rarity system (registerAnimated / clearAnimated).
	  * Reactive buttons: every Theme.button grows and tilts on hover, squishes
	    when pressed, springs back on release and flashes a comic "impact"
	    ring. Theme.makeReactive(anyButton) for buttons not made with
	    Theme.button. NoRipple = true in a button's props turns the impact off.
	  * Theme.orbitOutline(frame, opts): comets that circle a frame's outline.
	  * Manga art: Theme.burst, Theme.sunburst, Theme.halftone, Theme.paper,
	    Theme.inkFrame, Theme.cornerTag, Theme.tag, Theme.titleText.
	    Images come from AssetIds.UI (Assets/UI/Manga/*.png). Until an image is
	    uploaded each one either falls back to a code version or is skipped,
	    so the UI always works.
	  * Theme.patternLayer / Theme.texture still exist for anything using them.
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local Theme = {}

local INK   = Color3.fromRGB(17, 17, 17)
local PAPER = Color3.fromRGB(255, 253, 244)
local WHITE = Color3.new(1, 1, 1)

Theme.Colors = {
	Bg        = PAPER,                          -- menu paper
	BgAccent  = Color3.fromRGB(242, 236, 220),  -- recessed areas: lists, slots, bars
	Panel     = Color3.fromRGB(255, 255, 255),
	Panel2    = Color3.fromRGB(250, 247, 238),  -- buttons / boxes inside panels
	PanelHot  = Color3.fromRGB(255, 228, 92),   -- selected / highlighted box
	Stroke    = Color3.fromRGB(42, 40, 48),
	Outline   = INK,
	Accent    = Color3.fromRGB(255, 45, 85),    -- manga red
	Accent2   = Color3.fromRGB(47, 128, 255),   -- action blue (selected tabs)
	Hot       = Color3.fromRGB(255, 214, 10),   -- burst yellow
	Text      = Color3.fromRGB(20, 18, 24),
	SubText   = Color3.fromRGB(92, 88, 102),
	Green     = Color3.fromRGB(46, 204, 113),
	Red       = Color3.fromRGB(232, 32, 52),
	Orange    = Color3.fromRGB(255, 138, 0),
	Gold      = Color3.fromRGB(255, 195, 0),
	Cyan      = Color3.fromRGB(25, 198, 255),
	Purple    = Color3.fromRGB(162, 89, 255),
	Ink       = INK,
	Paper     = PAPER,
	White     = WHITE,
}

Theme.Gradients = {
	Hot = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 236, 90)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 200, 20)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 150, 30)),
	}),
	Soft = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, PAPER),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(240, 233, 214)),
	}),
	Rainbow = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 79, 139)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 216, 74)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(61, 255, 138)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(57, 195, 255)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(181, 77, 255)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 79, 139)),
	}),
}

-- Enum fonts (Font property) and weighted faces (FontFace property).
Theme.Fonts = {
	Title  = Enum.Font.Bangers,       -- menu titles, names, numbers
	Button = Enum.Font.Bangers,       -- tabs and action buttons
	Nav    = Enum.Font.LuckiestGuy,   -- big HUD buttons
}
local NUNITO = "rbxasset://fonts/families/Nunito.json"
Theme.FontFaces = {
	Heavy = Font.new(NUNITO, Enum.FontWeight.Heavy),     -- small caps tags, labels
	Body  = Font.new(NUNITO, Enum.FontWeight.Bold),      -- descriptions, text boxes
	Semi  = Font.new(NUNITO, Enum.FontWeight.SemiBold),
}

-- Art from Assets/UI/Manga (AssetIds.UI). Theme.art(name) -> id or nil.
Theme.Art = AssetIds.UI or {}
function Theme.art(name)
	local id = Theme.Art[name]
	if type(id) == "string" and id ~= "" then return id end
	return nil
end

------------------------------------------------------------------
-- COLOUR HELPERS
------------------------------------------------------------------
local LIGHT_TEXT = 0.55

function Theme.luminance(c)
	return c.R * 0.299 + c.G * 0.587 + c.B * 0.114
end

function Theme.isLight(c)
	return Theme.luminance(c) > LIGHT_TEXT
end

-- Text colour that reads on a background: white (ink-outlined) on strong
-- colours, ink on light ones.
function Theme.textOn(bg)
	return Theme.luminance(bg) < 0.6 and WHITE or Theme.Colors.Text
end

local function near(a, b)
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
end

local function hoverColor(base)
	if Theme.luminance(base) > 0.8 and base.B > 0.5 then
		return base:Lerp(Theme.Colors.Hot, 0.55)   -- paper buttons light up yellow
	end
	return base:Lerp(WHITE, 0.25)                 -- coloured buttons brighten
end

------------------------------------------------------------------
-- FONTS + INK TEXT  (applied to every text object made by Theme.new)
------------------------------------------------------------------
-- Theme.setFont(obj, "Title" | "Button" | "Nav" | "Heavy" | "Body" | "Semi")
function Theme.setFont(obj, kind)
	if Theme.Fonts[kind] then
		obj.Font = Theme.Fonts[kind]
	elseif Theme.FontFaces[kind] then
		obj.FontFace = Theme.FontFaces[kind]
	end
end

local GOTHAM = {}
for name, kind in pairs({
	GothamBlack = "black", GothamBold = "bold",
	Gotham = "reg", GothamMedium = "reg", GothamSemibold = "reg",
}) do
	local ok, font = pcall(function() return Enum.Font[name] end)
	if ok and font then GOTHAM[font] = kind end
end

local function maxTextOf(obj)
	local lim = obj:FindFirstChildOfClass("UITextSizeConstraint")
	if lim then return lim.MaxTextSize end
	return obj.TextScaled and 100 or obj.TextSize
end

-- Old Gotham fonts -> manga fonts. Fonts that aren't Gotham are left alone.
local function remapFont(obj)
	local kind = GOTHAM[obj.Font]
	if not kind then return end
	local big = maxTextOf(obj) >= 15
	if obj:IsA("TextBox") then
		Theme.setFont(obj, kind == "reg" and "Semi" or "Body")
	elseif kind == "black" then
		Theme.setFont(obj, big and "Title" or "Heavy")
	elseif kind == "bold" then
		Theme.setFont(obj, (big and obj:IsA("TextButton")) and "Button" or "Body")
	else
		Theme.setFont(obj, "Semi")
	end
end

local function inkThickness(obj)
	local h = obj.TextSize
	if obj.TextScaled then
		h = obj.AbsoluteSize.Y
		local lim = obj:FindFirstChildOfClass("UITextSizeConstraint")
		if lim then h = math.min(h, lim.MaxTextSize) end
		local tb = obj.TextBounds.Y
		if tb > 0 then h = math.min(h, tb) end
	end
	if h >= 44 then return 3 end
	if h >= 22 then return 2 end
	return 1.5
end

local function refreshInk(obj)
	local st = obj:FindFirstChild("TextInk")
	if not st then return end
	local on
	if obj:GetAttribute("InkNever") then
		on = false
	elseif obj:GetAttribute("InkAlways") then
		on = true
	else
		on = Theme.isLight(obj.TextColor3)
	end
	st.Enabled = on
	st.Transparency = obj.TextTransparency
	if on then
		st.Thickness = obj:GetAttribute("InkThickness") or inkThickness(obj)
	end
end
Theme.refreshInk = refreshInk

local INK_CLASSES  = { TextLabel = true, TextButton = true }
local TEXT_CLASSES = { TextLabel = true, TextButton = true, TextBox = true }

-- Gives a text object the manga skin. Theme.new does this for you; call it
-- yourself only for text made with Instance.new.
function Theme.skinText(obj)
	if INK_CLASSES[obj.ClassName] and not obj:FindFirstChild("TextInk") then
		local st = Instance.new("UIStroke")
		st.Name = "TextInk"
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.Color = INK
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Thickness = 1.5
		st.Enabled = false
		st.Parent = obj
		local function refresh() refreshInk(obj) end
		obj:GetPropertyChangedSignal("TextColor3"):Connect(refresh)
		obj:GetPropertyChangedSignal("TextTransparency"):Connect(refresh)
		obj:GetPropertyChangedSignal("TextBounds"):Connect(refresh)
	end
	obj.TextStrokeTransparency = 1
	refreshInk(obj)
	-- the font choice needs the size limit the caller adds after creating it
	task.defer(function()
		pcall(function()
			remapFont(obj)
			obj.TextStrokeTransparency = 1
			refreshInk(obj)
		end)
	end)
end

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
	if TEXT_CLASSES[className] then
		Theme.skinText(inst)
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
	return Theme.new("UICorner", { CornerRadius = UDim.new(0, 2) }, parent)
end

-- Thick black ink border.
function Theme.outline(parent, thickness)
	return Theme.new("UIStroke", {
		Name = "InkStroke",
		Color = Theme.Colors.Outline,
		Thickness = (thickness or 2) + 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
		Transparency = 0,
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
-- DECORATION FRAMES
-- Shadows, accent rings, corner tags and screentone are child frames placed
-- relative to their box's real edges (its UIPadding can't push them around).
-- They never end up inside a list / grid layout: shadows vanish and accent
-- rings fall back to a plain border when the box gets a layout.
------------------------------------------------------------------
local DECO_ATTR = "ThemeDeco"
local hosts = setmetatable({}, { __mode = "k" })   -- box -> { [frame] = spec }

local function hasLayout(obj)
	return obj:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end

local function autoSized(obj)
	return obj.AutomaticSize ~= Enum.AutomaticSize.None
end

local function padOf(obj)
	local p = obj:FindFirstChildOfClass("UIPadding")
	if not p then return 0, 0, 0, 0 end
	return p.PaddingLeft.Offset, p.PaddingTop.Offset, p.PaddingRight.Offset, p.PaddingBottom.Offset
end

-- spec (px, relative to the box's edges):
--   l, t   left / top edge          (default 0, negative = outside)
--   r, b   right / bottom edge      (0 = the box's edge, positive = outside)
--   w, h   fixed width / height instead of r / b
--   right / bottom = true           anchor a fixed w / h to that side
local function place(obj, f, spec)
	local pl, pt, pr, pb = padOf(obj)
	local l, t, r, b = spec.l or 0, spec.t or 0, spec.r or 0, spec.b or 0
	local px, sx, py, sy
	if spec.w and spec.right then
		px, sx = UDim.new(1, pr + r - spec.w), UDim.new(0, spec.w)
	elseif spec.w then
		px, sx = UDim.new(0, l - pl), UDim.new(0, spec.w)
	else
		px, sx = UDim.new(0, l - pl), UDim.new(1, pl + pr + r - l)
	end
	if spec.h and spec.bottom then
		py, sy = UDim.new(1, pb + b - spec.h), UDim.new(0, spec.h)
	elseif spec.h then
		py, sy = UDim.new(0, t - pt), UDim.new(0, spec.h)
	else
		py, sy = UDim.new(0, t - pt), UDim.new(1, pt + pb + b - t)
	end
	f.Position = UDim2.new(px, py)
	f.Size = UDim2.new(sx, sy)
end

local function watchHost(obj)
	local list = hosts[obj]
	if list then return list end
	list = {}
	hosts[obj] = list
	local function replaceAll()
		for f, spec in pairs(list) do
			if f.Parent == obj then place(obj, f, spec) else list[f] = nil end
		end
	end
	local p = obj:FindFirstChildOfClass("UIPadding")
	if p then p.Changed:Connect(replaceAll) end
	obj.ChildAdded:Connect(function(child)
		if child:IsA("UIPadding") then
			child.Changed:Connect(replaceAll)
			replaceAll()
		elseif child:IsA("UIGridStyleLayout") then
			for f, spec in pairs(list) do
				list[f] = nil
				if spec.onLayout then spec.onLayout(f) else f:Destroy() end
			end
		end
	end)
	obj.ChildRemoved:Connect(function(child)
		if child:IsA("UIPadding") then replaceAll() end
	end)
	return list
end

-- Theme.deco(box, frame, spec): parent a decoration frame to box (see place()).
function Theme.deco(obj, f, spec)
	f:SetAttribute(DECO_ATTR, true)
	if f:IsA("GuiObject") then
		f.Active = false
		f.BorderSizePixel = 0
	end
	place(obj, f, spec)
	f.Parent = obj
	watchHost(obj)[f] = spec
	return f
end
local deco = Theme.deco

------------------------------------------------------------------
-- HARD COMIC SHADOW
------------------------------------------------------------------
local function inkWidth(obj)
	local s = obj:FindFirstChild("InkStroke")
	if s and s:IsA("UIStroke") and s.Enabled then return s.Thickness end
	return 0
end

-- Solid offset shadow hugging the box's right and bottom edges.
-- borderPx: how far the box's border reaches outside it (default: its ink
-- outline), so the shadow starts beyond it.
-- Returns the shadow frame (or nil if the box can't take one).
function Theme.shadow(obj, px, color, borderPx)
	local old = obj:FindFirstChild("InkShadow")
	if old then old:Destroy() end
	px = px or 4
	if px <= 0 or hasLayout(obj) or autoSized(obj) then return nil end

	local bw = borderPx or inkWidth(obj)
	local holder = Instance.new("Frame")
	holder.Name = "InkShadow"
	holder.BackgroundTransparency = 1
	holder.ZIndex = 0
	for i = 1, 2 do
		local s = Instance.new("Frame")
		s.Name = (i == 1) and "Right" or "Bottom"
		s.BackgroundColor3 = color or INK
		s.BorderSizePixel = 0
		s.Active = false
		s.ZIndex = 0
		if i == 1 then
			s.Position = UDim2.new(1, 0, 0, px)
			s.Size = UDim2.new(0, px, 1, 0)
		else
			s.Position = UDim2.new(0, px, 1, 0)
			s.Size = UDim2.new(1, -px, 0, px)
		end
		s.Parent = holder
	end
	return deco(obj, holder, { l = -bw, t = -bw, r = bw, b = bw })
end

function Theme.setShadowColor(obj, color)
	local h = obj:FindFirstChild("InkShadow")
	if not h then return end
	for _, s in ipairs(h:GetChildren()) do
		if s:IsA("Frame") then s.BackgroundColor3 = color end
	end
end

-- Shadow decided once the box is parented: none / thin inside layouts.
local function autoShadow(obj, px, inLayoutPx)
	task.defer(function()
		local parent = obj.Parent
		if not parent or obj.BackgroundTransparency >= 0.9 then return end
		local size = px
		if hasLayout(parent) then size = inLayoutPx or 0 end
		if size > 0 then
			pcall(Theme.shadow, obj, size)
		end
	end)
end

------------------------------------------------------------------
-- ACCENT STROKE
-- On an ink-outlined box the colour sits just inside the ink line (comic
-- double line). Anywhere else it is the box's own border. Returns the UIStroke
-- either way, so Color / Thickness / Transparency can still be changed.
------------------------------------------------------------------
function Theme.stroke(parent, color, thickness, transparency)
	thickness = thickness or 1.5
	local props = {
		Name = "AccentStroke",
		Color = color or Theme.Colors.Stroke,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
		Transparency = transparency or 0,
	}
	if parent:IsA("GuiObject") and parent:FindFirstChild("InkStroke")
		and not hasLayout(parent) and not autoSized(parent) then
		local ring = Instance.new("Frame")
		ring.Name = "AccentRing"
		ring.BackgroundTransparency = 1
		ring.ZIndex = parent.ZIndex + 6
		local st = Theme.new("UIStroke", props, ring)
		local inset = math.ceil(thickness)
		deco(parent, ring, {
			l = inset, t = inset, r = -inset, b = -inset,
			onLayout = function(f)
				st.Parent = parent
				f:Destroy()
			end,
		})
		return st
	end
	return Theme.new("UIStroke", props, parent)
end

------------------------------------------------------------------
-- PATTERNS & TEXTURE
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
Theme.bandColors = bandColors
Theme.bandNumbers = bandNumbers

-- Subtle diagonal sheen on a surface (multiplies its background color).
function Theme.texture(frame)
	local old = frame:FindFirstChild("Texture")
	if old then old:Destroy() end
	return Theme.new("UIGradient", {
		Name = "Texture",
		Rotation = 45,
		Color = bandColors(8, Color3.new(1, 1, 1), Color3.fromRGB(238, 234, 222)), -- 16 keypoints (Roblox max is 20)
	}, frame)
end

-- Repeating pattern behind a frame's contents.
--   opts.kind   : "argyle" (default) | "stripes" | "grid"
--   opts.tile   : tile size in px (default 160)
--   opts.color  : line color (default ink)
--   opts.zIndex : ZIndex of the layer (default 1)
--   opts.maxW / opts.maxH : area to cover in px (default 960 x 730)
function Theme.patternLayer(parent, opts)
	opts = opts or {}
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
		layer(45, 8, opts.color or INK, 0.94, 1, false)
		layer(-45, 8, opts.color or INK, 0.94, 1, false)
	elseif kind == "stripes" then
		layer(0, 8, opts.color or INK, 0.93, 1, true)
	elseif kind == "grid" then
		layer(0, 8, opts.color or INK, 0.93, 1, false)
		layer(90, 8, opts.color or INK, 0.93, 1, false)
	end

	return group
end

------------------------------------------------------------------
-- MANGA ART
------------------------------------------------------------------
-- Dot screentone over a box (behind its contents). Needs AssetIds.UI.Halftone
-- (or HalftoneFade with opts.fade). Returns the ImageLabel or nil.
--   opts.color (ink) / opts.transparency (0.82) / opts.tile (48 px)
--   opts.fade = true : dots fading out of one corner, opts.corner "TR" | "BR" | "BL" | "TL"
--   opts.size : corner fade size in px (default 260)
--   opts.zIndex (0 = behind everything in the box)
function Theme.halftone(parent, opts)
	opts = opts or {}
	local id = Theme.art(opts.fade and "HalftoneFade" or "Halftone")
	if not id or hasLayout(parent) then return nil end
	local img = Instance.new("ImageLabel")
	img.Name = opts.fade and "HalftoneFade" or "Halftone"
	img.BackgroundTransparency = 1
	img.Image = id
	img.ImageColor3 = opts.color or INK
	img.ImageTransparency = opts.transparency or 0.82
	img.ZIndex = opts.zIndex or 0
	if opts.fade then
		local s = opts.size or 260
		local corner = opts.corner or "TR"
		img.ScaleType = Enum.ScaleType.Stretch
		img.Rotation = ({ TR = 0, BR = 90, BL = 180, TL = 270 })[corner] or 0
		deco(parent, img, {
			w = s, h = s,
			right = corner == "TR" or corner == "BR",
			bottom = corner == "BR" or corner == "BL",
		})
	else
		local tile = opts.tile or 48
		img.ScaleType = Enum.ScaleType.Tile
		img.TileSize = UDim2.fromOffset(tile, tile)
		deco(parent, img, {})
	end
	return img
end

-- Paper grain across a box (AssetIds.UI.Paper). Returns the ImageLabel or nil.
function Theme.paper(parent, opts)
	opts = opts or {}
	local id = Theme.art("Paper")
	if not id or hasLayout(parent) then return nil end
	local img = Instance.new("ImageLabel")
	img.Name = "PaperGrain"
	img.BackgroundTransparency = 1
	img.Image = id
	img.ScaleType = Enum.ScaleType.Tile
	img.TileSize = UDim2.fromOffset(256, 256)
	img.ImageTransparency = opts.transparency or 0
	img.ZIndex = opts.zIndex or 0
	return deco(parent, img, {})
end

-- Hand-inked 9-slice border drawn over the box's ink line (AssetIds.UI.InkFrame,
-- or CardFrame with opts.card: its corner tag takes opts.color).
-- Returns the ImageLabel or nil.
function Theme.inkFrame(parent, opts)
	opts = opts or {}
	local id = Theme.art(opts.card and "CardFrame" or "InkFrame")
	if not id or hasLayout(parent) then return nil end
	local img = Instance.new("ImageLabel")
	img.Name = opts.card and "CardFrame" or "InkFrame"
	img.BackgroundTransparency = 1
	img.Image = id
	img.ImageColor3 = opts.color or WHITE
	img.ScaleType = Enum.ScaleType.Slice
	if opts.card then
		img.SliceCenter = Rect.new(64, 64, 128, 128)
	else
		img.SliceCenter = Rect.new(36, 36, 92, 92)
	end
	img.SliceScale = opts.sliceScale or 1
	img.ZIndex = opts.zIndex or (parent.ZIndex + 5)
	local grow = math.floor(10 * (opts.sliceScale or 1) + 0.5)
	return deco(parent, img, { l = -grow, t = -grow, r = grow, b = grow })
end

-- Triangle tag in a card's top-left corner (rarity colour) with an ink edge.
-- Returns the coloured triangle (recolour its BackgroundColor3, or give its
-- UIGradient a Color for rainbow rarities). Skipped inside layouts.
local TRIANGLE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.499, 0),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(1, 1),
})
function Theme.cornerTag(card, color, size, zIndex)
	if hasLayout(card) then return nil end
	size = size or 26
	local z = zIndex or (card.ZIndex + 6)
	local function tri(name, col, px, zz)
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundColor3 = col
		f.ZIndex = zz
		local g = Instance.new("UIGradient")
		g.Rotation = 45
		g.Transparency = TRIANGLE
		g.Parent = f
		return deco(card, f, { w = px, h = px })
	end
	tri("CornerInk", INK, size + 6, z)
	return tri("CornerTag", color or Theme.Colors.Hot, size, z + 1)
end

-- Black tag with coloured lettering (rarity under a unit name).
-- Returns frame, label.
function Theme.tag(parent, text, color, props, maxSize)
	local f = Theme.new("Frame", {
		Name = "Tag",
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0.2),
	})
	Theme.applyProps(f, props)
	f.Parent = parent
	local l = Theme.label(f, text, {
		Name = "Text",
		TextColor3 = color or WHITE,
		ZIndex = f.ZIndex + 1,
	}, maxSize or 12)
	l.FontFace = Theme.FontFaces.Heavy
	l:SetAttribute("InkNever", true)
	refreshInk(l)
	Theme.padding(f, 4, 1)
	return f, l
end

-- Big comic lettering: coloured Bangers, thick ink outline and a hard ink drop
-- shadow. Returns wrap (move / rotate / scale this), label, shade.
--   opts.color, opts.depth (shadow px, 4), opts.ink (outline px, 3), opts.rotation,
--   opts.position, opts.size, opts.anchor, opts.zIndex, opts.align, opts.maxSize, opts.font
function Theme.titleText(parent, text, opts)
	opts = opts or {}
	local z = opts.zIndex or 1
	local depth = opts.depth or 4
	local wrap = Theme.new("Frame", {
		Name = opts.name or "TitleText",
		BackgroundTransparency = 1,
		AnchorPoint = opts.anchor or Vector2.new(0, 0),
		Position = opts.position or UDim2.new(),
		Size = opts.size or UDim2.fromScale(1, 1),
		Rotation = opts.rotation or 0,
		ZIndex = z,
		Active = false,
	}, parent)
	local function make(name, color, zz, offset)
		local l = Theme.new("TextLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = color,
			Font = opts.font or Theme.Fonts.Title,
			TextScaled = true,
			TextXAlignment = opts.align or Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(offset, offset),
			Size = UDim2.fromScale(1, 1),
			ZIndex = zz,
		}, wrap)
		l:SetAttribute("InkAlways", true)
		l:SetAttribute("InkThickness", opts.ink or 3)
		Theme.textLimit(l, opts.maxSize or 60, 10)
		refreshInk(l)
		return l
	end
	local shade = make("Shade", INK, z, depth)
	local label = make("Label", opts.color or Theme.Colors.Accent, z + 1, 0)
	return wrap, label, shade
end

-- Action burst (spiky comic explosion) behind titles and highlights.
--   opts.color (Hot), opts.size, opts.position, opts.anchor (0.5, 0.5),
--   opts.rotation, opts.zIndex, opts.aspect (width / height, for the code
--   fallback), opts.ink (outline px of the code fallback, 5)
-- Uses AssetIds.UI.Burst (or Pow with opts.pow) when uploaded; until then
-- builds a 16-point star from rotated squares. Returns the holder frame.
function Theme.burst(parent, opts)
	opts = opts or {}
	local color = opts.color or Theme.Colors.Hot
	local z = opts.zIndex or 1
	local holder = Theme.new("Frame", {
		Name = opts.name or "Burst",
		BackgroundTransparency = 1,
		AnchorPoint = opts.anchor or Vector2.new(0.5, 0.5),
		Position = opts.position or UDim2.fromScale(0.5, 0.5),
		Size = opts.size or UDim2.fromScale(1, 1),
		Rotation = opts.rotation or 0,
		ZIndex = z,
		Active = false,
	}, parent)

	local id = Theme.art(opts.pow and "Pow" or "Burst")
	if id then
		Theme.new("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = color,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
			Active = false,
		}, holder)
		return holder
	end

	-- Code burst: a row of overlapping 16-point stars (rotated squares, sized
	-- by the burst's height), biggest in the middle. Every ink square sits
	-- under every colour square, so the whole cluster gets one clean ink
	-- outline. Stays one solid blast from square up to ~3.5:1.
	local ink = opts.ink or 5
	local aspect = opts.aspect or 1
	local stars = math.clamp(math.floor(aspect * 1.6 + 0.5), 1, 6)
	-- outer stars end at the box edge when the box is this wide
	local spread = stars > 1 and (2 * math.max(0, 0.5 - 0.42 / math.max(aspect, 1)) / (stars - 1)) or 0
	for s = 1, stars do
		local k = s - (stars + 1) / 2
		local cx = 0.5 + k * spread
		local edge = stars > 1 and math.abs(k) / ((stars - 1) / 2) or 0
		local side = 0.78 - 0.16 * edge
		local cy = 0.5 + ((s % 2 == 0) and 0.05 or -0.04) * (stars > 1 and 1 or 0)
		for q = 0, 3 do
			local rot = q * 22.5 + (s - 1) * 9
			for layer = 1, 2 do
				local sq = Instance.new("Frame")
				sq.Name = (layer == 1) and "Ink" or "Fill"
				sq.BorderSizePixel = 0
				sq.Active = false
				sq.AnchorPoint = Vector2.new(0.5, 0.5)
				sq.Position = UDim2.fromScale(cx, cy)
				sq.SizeConstraint = Enum.SizeConstraint.RelativeYY
				if layer == 1 then
					sq.BackgroundColor3 = INK
					sq.Size = UDim2.new(side, ink * 2, side, ink * 2)
					sq.ZIndex = z
				else
					sq.BackgroundColor3 = color
					sq.Size = UDim2.fromScale(side, side)
					sq.ZIndex = z + 1
				end
				sq.Rotation = rot
				sq.Parent = holder
			end
		end
	end
	return holder
end

function Theme.setBurstColor(holder, color)
	for _, d in ipairs(holder:GetDescendants()) do
		if d.Name == "Art" and d:IsA("ImageLabel") then
			d.ImageColor3 = color
		elseif (d.Name == "Fill" or d.Name == "Ray") and d:IsA("Frame") then
			d.BackgroundColor3 = color
		end
	end
end

-- Rays behind character art (spin the returned holder for motion).
--   opts.lines = true : thin speed lines instead of wide rays
--   opts.color (Hot), opts.transparency (0.35), opts.size, opts.position, opts.zIndex
function Theme.sunburst(parent, opts)
	opts = opts or {}
	local color = opts.color or Theme.Colors.Hot
	local z = opts.zIndex or 1
	local holder = Theme.new("Frame", {
		Name = opts.lines and "SpeedLines" or "Sunburst",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = opts.position or UDim2.fromScale(0.5, 0.5),
		Size = opts.size or UDim2.fromScale(1.6, 1.6),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		ZIndex = z,
		Active = false,
	}, parent)
	local id = Theme.art(opts.lines and "SpeedLines" or "Sunburst")
	if id then
		Theme.new("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = color,
			ImageTransparency = opts.transparency or 0.35,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
			Active = false,
		}, holder)
		return holder
	end
	-- no image yet: thin spokes (they overlap in the middle, so keep them light)
	local n = opts.lines and 16 or 10
	for i = 0, n - 1 do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.BackgroundColor3 = color
		ray.BackgroundTransparency = math.min(0.95, (opts.transparency or 0.35) + 0.35)
		ray.BorderSizePixel = 0
		ray.Active = false
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(opts.lines and 0.008 or 0.05, 1)
		ray.Rotation = i * 180 / n
		ray.ZIndex = z
		ray.Parent = holder
	end
	return holder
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
		Font = Theme.Fonts.Title,
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	})
	if (maxSize or 26) < 15 then
		l.FontFace = Theme.FontFaces.Heavy
	end
	Theme.applyProps(l, props)
	Theme.textLimit(l, maxSize)
	l.Parent = parent
	return l
end

-- props.NoShadow = true / props.Shadow = px
-- (default 5 px, none inside a list / grid; an explicit Shadow always applies)
function Theme.panel(parent, props, color)
	local shadow, inLayout = 5, 0
	if type(props) == "table" then
		if props.NoShadow ~= nil then
			if props.NoShadow == true then shadow = 0 end
			props.NoShadow = nil
		end
		if props.Shadow ~= nil then
			shadow = props.Shadow
			inLayout = props.Shadow
			props.Shadow = nil
		end
	end
	local f = Theme.new("Frame", {
		BackgroundColor3 = color or Theme.Colors.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	})
	Theme.applyProps(f, props)
	Theme.sharpCorner(f)
	Theme.outline(f, 2)
	f.Parent = parent
	if shadow > 0 then autoShadow(f, shadow, inLayout) end
	return f
end

-- Sets a Theme.button's resting colour. Text the theme picked itself (ink on
-- light, white on strong colours) follows the new colour; custom text colours
-- are left alone.
function Theme.setBase(btn, color)
	btn:SetAttribute("Base", color)
	btn.BackgroundColor3 = color
	if btn:IsA("TextButton") and btn:GetAttribute("AutoText") then
		local cur = btn.TextColor3
		if near(cur, WHITE) or near(cur, Theme.Colors.Text) then
			btn.TextColor3 = Theme.textOn(color)
		end
	end
end

------------------------------------------------------------------
-- REACTIVE BUTTONS
------------------------------------------------------------------
local HOVER_INFO   = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LEAVE_INFO   = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS_INFO   = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local IMPACT_INFO  = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Comic impact: a white flash over the button and a yellow ring bursting
-- outward from its edges. (Replaces the old round ripple; nothing is clipped.)
local function playImpact(btn)
	if hasLayout(btn) then return end
	local pl, pt, pr, pb = padOf(btn)
	local pos = UDim2.new(0, -pl, 0, -pt)
	local size = UDim2.new(1, pl + pr, 1, pt + pb)

	local f = Instance.new("Frame")
	f.Name = "Impact"
	f:SetAttribute(DECO_ATTR, true)
	f.BackgroundColor3 = WHITE
	f.BackgroundTransparency = 0.45
	f.BorderSizePixel = 0
	f.Active = false
	f.Position = pos
	f.Size = size
	f.ZIndex = btn.ZIndex + 3
	local st = Instance.new("UIStroke")
	st.Color = Theme.Colors.Hot
	st.Thickness = 4
	st.LineJoinMode = Enum.LineJoinMode.Miter
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = f
	f.Parent = btn

	local grow = 12
	local tw = TweenService:Create(f, IMPACT_INFO, {
		Position = pos + UDim2.fromOffset(-grow, -grow),
		Size = size + UDim2.fromOffset(grow * 2, grow * 2),
		BackgroundTransparency = 1,
	})
	TweenService:Create(st, IMPACT_INFO, { Transparency = 1, Thickness = 1 }):Play()
	tw.Completed:Connect(function() f:Destroy() end)
	tw:Play()
end

-- Rotation would break clipping, so nothing tilts inside scrolling lists or
-- clipped boxes.
local function canTilt(gui)
	if gui.ClipsDescendants then return false end
	local node = gui.Parent
	while node and node:IsA("GuiObject") do
		if node:IsA("ScrollingFrame") or node.ClipsDescendants then return false end
		node = node.Parent
	end
	return true
end

-- Makes any GuiButton grow on hover, squish on press and spring back.
-- opts.baseScale  : resting scale (default 1)
-- opts.hoverScale : multiplier on hover (default 1.05)
-- opts.pressScale : multiplier while held (default 0.92)
-- opts.ripple     : false to disable the impact flash
-- opts.tilt       : degrees to tilt on hover (default 0). The resting angle is
--                   the button's Rotation, or its "RestRotation" attribute.
function Theme.makeReactive(btn, opts)
	opts = opts or {}
	local base  = opts.baseScale or 1
	local hover = base * (opts.hoverScale or 1.05)
	local press = base * (opts.pressScale or 0.92)
	local useImpact = opts.ripple ~= false
	local tilt = opts.tilt or 0
	local restRotation = btn.Rotation

	local scale = btn:FindFirstChild("ReactScale")
	if not scale then
		scale = Theme.new("UIScale", { Name = "ReactScale" }, btn)
	end
	scale.Scale = base

	local function rest()
		return btn:GetAttribute("RestRotation") or restRotation
	end

	local hovering = false
	btn.MouseEnter:Connect(function()
		hovering = true
		TweenService:Create(scale, HOVER_INFO, { Scale = hover }):Play()
		if tilt ~= 0 and canTilt(btn) then
			TweenService:Create(btn, HOVER_INFO, { Rotation = rest() + tilt }):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(scale, LEAVE_INFO, { Scale = base }):Play()
		if tilt ~= 0 then
			TweenService:Create(btn, LEAVE_INFO, { Rotation = rest() }):Play()
		end
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS_INFO, { Scale = press }):Play()
		if useImpact then playImpact(btn) end
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(scale, RELEASE_INFO, { Scale = hovering and hover or base }):Play()
	end)

	return scale
end

-- props.NoRipple = true : no impact flash
-- props.NoShadow = true / props.Shadow = px : shadow size
--   (default 4 px, 3 inside a list / grid; an explicit Shadow always applies)
-- (none of these are real properties)
function Theme.button(parent, text, props, maxSize)
	local noRipple, shadow, inLayout = false, 4, 3
	local explicitText = false
	if type(props) == "table" then
		if props.NoRipple ~= nil then
			noRipple = props.NoRipple == true
			props.NoRipple = nil
		end
		if props.NoShadow ~= nil then
			if props.NoShadow == true then shadow = 0 end
			props.NoShadow = nil
		end
		if props.Shadow ~= nil then
			shadow = props.Shadow
			inLayout = props.Shadow
			props.Shadow = nil
		end
		explicitText = props.TextColor3 ~= nil
	end

	local b = Theme.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Colors.Panel2,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = Theme.Colors.Text,
		Font = Theme.Fonts.Button,
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	})
	Theme.applyProps(b, props)
	b:SetAttribute("Base", b.BackgroundColor3)
	if not explicitText then
		b:SetAttribute("AutoText", true)
		b.TextColor3 = Theme.textOn(b.BackgroundColor3)
	end
	Theme.sharpCorner(b)
	Theme.outline(b, 2)
	Theme.textLimit(b, maxSize)
	Theme.padding(b, 8, 4)

	b.MouseEnter:Connect(function()
		local base = b:GetAttribute("Base") or b.BackgroundColor3
		TweenService:Create(b, TweenInfo.new(0.1),
			{ BackgroundColor3 = hoverColor(base) }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12),
			{ BackgroundColor3 = b:GetAttribute("Base") or b.BackgroundColor3 }):Play()
	end)

	Theme.makeReactive(b, { ripple = not noRipple, tilt = -2 })

	b.Parent = parent
	if shadow > 0 then autoShadow(b, shadow, math.min(shadow, inLayout)) end
	return b
end

function Theme.textBox(parent, placeholder, props)
	local tb = Theme.new("TextBox", {
		BackgroundColor3 = Theme.Colors.Panel,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = placeholder,
		PlaceholderColor3 = Theme.Colors.SubText,
		TextColor3 = Theme.Colors.Text,
		TextScaled = true,
		ClearTextOnFocus = false,
		Size = UDim2.fromScale(1, 1),
	})
	tb.FontFace = Theme.FontFaces.Body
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
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = INK,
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
			Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		}, s)
	end
	Theme.new("UIPadding", {
		PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 9),
		PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 14),
	}, s)
	s.Parent = parent
	return s
end

-- Destroys a container's items (its theme decorations stay).
function Theme.clearList(container)
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("GuiObject") and not c:GetAttribute(DECO_ATTR) then c:Destroy() end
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
		BackgroundColor3 = Theme.Colors.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0.06),
	}, parent)
	Theme.sharpCorner(root)
	Theme.outline(root, 2)
	Theme.applyProps(root, props)

	local fill = Theme.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
	}, root)
	-- cel-shaded blue: light top half, deep bottom half
	Theme.new("UIGradient", {
		Color = bandColors(2, Color3.fromRGB(110, 170, 255), Theme.Colors.Accent2),
		Rotation = 90,
	}, fill)

	local label = Theme.new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		TextColor3 = WHITE,
		Font = Theme.Fonts.Title,
		TextScaled = true,
		ZIndex = 2,
	}, root)
	label:SetAttribute("InkThickness", 1.5)
	Theme.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 8 }, label)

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

function Theme.orbitOutline(target, opts)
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
			local piece = Theme.new("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(headSize, headSize),
				ZIndex = target.ZIndex + 3 + ((s == 1) and 1 or 0),
				Active = false,
			}, container)
			if s == 1 then
				-- inked head so the comet reads on white paper
				Theme.new("UIStroke", {
					Color = INK, Thickness = 1.5,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}, piece)
			end
			pieces[c][s] = piece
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
