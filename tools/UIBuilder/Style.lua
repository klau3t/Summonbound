--[[
	Style  -  Sketch A "Neon Shonen" building blocks  (UI BUILDER ONLY)

	This code never runs in the game. tools/UIBuilder/dev/tool.py (gen) runs it once to
	produce Assets/UI/GameMenus.rbxmx, the ScreenGui you import into StarterGui.
	After that, the ScreenGui is edited in Studio like any other GUI.

	Look:
	  * navy panels with a cyan -> violet -> pink neon border
	  * the top-left and bottom-right corners cut off diagonally (a transparency
	    UIGradient on the panel and on its border)
	  * pink -> orange headers with light diagonal stripes
	  * Bangers lettering for headings, Gotham Black for numbers / names

	Naming rules the game scripts rely on (keep these names if you restyle):
	  * buttons are TextButtons with a "Label" TextLabel inside (text goes there)
	  * "Fill" is a button's normal background, "Selected" its selected look
	  * "Look_<Name>" frames are alternative looks a script switches between
	  * text colour per state: attributes TextOn / TextOff on the button
]]

local S = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local WHITE = Color3.new(1, 1, 1)
S.White = WHITE

S.C = {
	Navy1    = rgb(27, 33, 84),
	Navy2    = rgb(22, 15, 61),
	Navy3    = rgb(42, 13, 68),
	Row1     = rgb(29, 25, 80),
	Row2     = rgb(20, 15, 56),
	Deep     = rgb(18, 12, 51),
	Store    = rgb(20, 15, 53),
	TabDark  = rgb(32, 24, 74),
	Cyan     = rgb(57, 243, 255),
	Violet   = rgb(122, 92, 255),
	Pink     = rgb(255, 61, 242),
	Orange   = rgb(255, 122, 61),
	Red      = rgb(255, 45, 85),
	Green    = rgb(61, 255, 138),
	Green2   = rgb(24, 201, 106),
	Yellow   = rgb(255, 225, 77),
	Amber    = rgb(255, 138, 0),
	Blue     = rgb(24, 184, 255),
	Lavender = rgb(159, 168, 255),
	Pale     = rgb(207, 212, 255),
	Plum     = rgb(59, 7, 80),
	DarkInk  = rgb(6, 42, 23),
	Black    = rgb(0, 0, 0),
	White    = WHITE,
}
local C = S.C

local function seq(...)
	local cols = { ... }
	local kps = {}
	for i, c in ipairs(cols) do
		kps[i] = ColorSequenceKeypoint.new((i - 1) / math.max(#cols - 1, 1), c)
	end
	if #cols == 1 then kps[2] = ColorSequenceKeypoint.new(1, cols[1]) end
	return ColorSequence.new(kps)
end
S.seq = seq

S.Seq = {
	Neon      = seq(C.Cyan, C.Violet, C.Pink),
	Panel     = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.Navy1),
		ColorSequenceKeypoint.new(0.6, C.Navy2),
		ColorSequenceKeypoint.new(1, C.Navy3),
	}),
	Row       = seq(C.Row1, C.Row2),
	Header    = seq(C.Pink, C.Orange),
	Cool      = seq(C.Cyan, C.Violet),
	Hot       = seq(C.Pink, C.Orange),
	Gold      = seq(C.Yellow, C.Pink),
	Go        = seq(C.Green, C.Green2),
	Play      = seq(C.Green, C.Blue),
	Party     = seq(C.Pink, C.Orange),
	Warp      = seq(C.Cyan, C.Violet),
	Quest     = seq(C.Yellow, C.Amber),
	Stop      = seq(rgb(255, 77, 109), rgb(214, 20, 60)),
	Purple    = seq(rgb(181, 77, 255), rgb(122, 92, 255)),
	Dark      = seq(C.TabDark, C.TabDark),
	Rainbow   = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, rgb(255, 79, 139)),
		ColorSequenceKeypoint.new(0.2, rgb(255, 216, 74)),
		ColorSequenceKeypoint.new(0.4, rgb(61, 255, 138)),
		ColorSequenceKeypoint.new(0.6, rgb(57, 243, 255)),
		ColorSequenceKeypoint.new(0.8, rgb(181, 77, 255)),
		ColorSequenceKeypoint.new(1.0, rgb(255, 79, 139)),
	}),
}

local FAMILY = "rbxasset://fonts/families/"
S.Font = {
	Bangers = Font.new(FAMILY .. "Bangers.json", Enum.FontWeight.Regular),
	Black   = Font.new(FAMILY .. "GothamSSm.json", Enum.FontWeight.Heavy),
	Bold    = Font.new(FAMILY .. "GothamSSm.json", Enum.FontWeight.Bold),
	Medium  = Font.new(FAMILY .. "GothamSSm.json", Enum.FontWeight.Medium),
}

------------------------------------------------------------------
-- BASICS
------------------------------------------------------------------
function S.new(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do inst[k] = v end
	if parent then inst.Parent = parent end
	return inst
end
local new = S.new

local function apply(inst, props)
	for k, v in pairs(props or {}) do inst[k] = v end
	return inst
end
S.apply = apply

-- plain transparent frame
function S.frame(parent, name, props)
	return new("Frame", apply({
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
end

function S.corner(parent, px)
	return new("UICorner", { CornerRadius = UDim.new(0, px or 6) }, parent)
end

function S.pad(parent, l, t, r, b)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0), PaddingTop = UDim.new(0, t or l or 0),
		PaddingRight = UDim.new(0, r or l or 0), PaddingBottom = UDim.new(0, b or t or l or 0),
	}, parent)
end

function S.list(parent, padding, props)
	return new("UIListLayout", apply({
		Padding = padding or UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, props), parent)
end

function S.limit(parent, maxSize, minSize)
	return new("UITextSizeConstraint", { MaxTextSize = maxSize or 24, MinTextSize = minSize or 8 }, parent)
end

------------------------------------------------------------------
-- CUT CORNERS
-- A UIGradient's Transparency cuts the top-left and bottom-right corners off.
-- The rotation follows the box's shape so the cut is a true 45 degree slant,
-- `cutPx` pixels long, at the design resolution (1920 x 1080).
------------------------------------------------------------------
local function boxSize(obj)
	local s = obj.AbsoluteSize
	if s.X <= 0 or s.Y <= 0 then return 200, 60 end
	return s.X, s.Y
end

local function cutGradient(obj, cutPx, colors)
	local w, h = boxSize(obj)
	local theta = math.atan2(h, w)
	local t = (cutPx / w) * math.cos(theta) / (math.cos(theta) + math.sin(theta))
	t = math.clamp(t, 0.004, 0.2)
	return new("UIGradient", {
		Name = "Cut",
		Color = colors or seq(WHITE),
		Rotation = math.deg(theta),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(t, 1),
			NumberSequenceKeypoint.new(t + 0.0005, 0),
			NumberSequenceKeypoint.new(1 - t - 0.0005, 0),
			NumberSequenceKeypoint.new(1 - t, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, obj)
end
S.cutGradient = cutGradient

------------------------------------------------------------------
-- PANELS
------------------------------------------------------------------
-- Gives an existing frame the panel look.
-- opts.fill (ColorSequence), opts.border (ColorSequence or false),
-- opts.thickness, opts.cut (px, 0 = square corners), opts.corner (px)
function S.dress(f, opts)
	opts = opts or {}
	f.BackgroundColor3 = WHITE
	f.BackgroundTransparency = opts.transparency or 0
	f.BorderSizePixel = 0
	local cut = opts.cut or 14
	if opts.corner then S.corner(f, opts.corner) end
	if cut > 0 then
		cutGradient(f, cut, opts.fill or S.Seq.Panel)
	else
		new("UIGradient", { Name = "Fill", Color = opts.fill or S.Seq.Panel, Rotation = opts.rotation or 45 }, f)
	end
	if opts.border ~= false then
		local st = new("UIStroke", {
			Name = "Border",
			Color = WHITE,
			Thickness = opts.thickness or 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Miter,
		}, f)
		if cut > 0 then
			cutGradient(f, math.max(cut - 3, 1), opts.border or S.Seq.Neon).Parent = st
		else
			new("UIGradient", { Name = "Colors", Color = opts.border or S.Seq.Neon, Rotation = 45 }, st)
		end
	end
	return f
end

function S.panel(parent, name, props, opts)
	local f = new("Frame", apply({
		Name = name,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	return S.dress(f, opts)
end

-- Diagonal light stripes over a surface (cheap repeating pattern: one gradient).
function S.stripes(parent, name, transparency, zIndex, bands)
	local f = new("Frame", {
		Name = name or "Stripes",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = zIndex or 1,
		Active = false,
	}, parent)
	local n = bands or 10
	local on, off = transparency or 0.9, 1
	local kps = { NumberSequenceKeypoint.new(0, off) }
	for i = 1, n - 1 do
		local t = i / n
		local a = (i % 2 == 1) and off or on
		local b = (i % 2 == 1) and on or off
		kps[#kps + 1] = NumberSequenceKeypoint.new(t - 0.0005, a)
		kps[#kps + 1] = NumberSequenceKeypoint.new(t, b)
	end
	kps[#kps + 1] = NumberSequenceKeypoint.new(1, (n % 2 == 1) and off or on)
	new("UIGradient", { Name = "Bands", Rotation = 25, Transparency = NumberSequence.new(kps) }, f)
	return f
end

------------------------------------------------------------------
-- TEXT
------------------------------------------------------------------
local TEXT_STYLES = {
	title = { font = "Bangers", color = WHITE, stroke = C.Plum, thickness = 3 },
	head  = { font = "Bangers", color = WHITE, stroke = C.Black, thickness = 2 },
	label = { font = "Bangers", color = C.Lavender },
	value = { font = "Black", color = WHITE },
	name  = { font = "Black", color = WHITE },
	body  = { font = "Bold", color = C.Pale },
	small = { font = "Bold", color = C.Lavender },
	glow  = { font = "Bangers", color = WHITE, stroke = C.Cyan, thickness = 3, strokeT = 0.35 },
}

-- S.text(parent, name, text, props, styleName, maxSize)
function S.text(parent, name, text, props, style, maxSize)
	local st = TEXT_STYLES[style or "body"] or TEXT_STYLES.body
	local l = new("TextLabel", apply({
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text or "",
		TextColor3 = st.color,
		FontFace = S.Font[st.font],
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	if st.stroke then
		new("UIStroke", {
			Name = "TextStroke",
			Color = st.stroke,
			Thickness = st.thickness or 2,
			Transparency = st.strokeT or 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, l)
	end
	S.limit(l, maxSize or 24, 8)
	return l
end

-- Big heading with a hard drop shadow (a copy of the text behind it).
-- Returns the holder frame and the main label (named "Label").
function S.heading(parent, name, text, props, opts)
	opts = opts or {}
	local holder = S.frame(parent, name, props)
	local z = holder.ZIndex
	local depth = opts.depth or 4
	local shade = S.text(holder, "Shadow", text, {
		Position = UDim2.fromOffset(depth, depth),
		TextColor3 = opts.shadow or C.Plum,
		TextXAlignment = opts.align or Enum.TextXAlignment.Left,
		ZIndex = z,
	}, "label", opts.maxSize or 64)
	shade.TextColor3 = opts.shadow or C.Plum
	local main = S.text(holder, "Label", text, {
		TextXAlignment = opts.align or Enum.TextXAlignment.Left,
		ZIndex = z + 1,
	}, opts.style or "title", opts.maxSize or 64)
	return holder, main
end

------------------------------------------------------------------
-- BUTTONS
-- TextButton (transparent) > Fill (gradient) [+ Selected / Look_*] > Label
------------------------------------------------------------------
-- opts.fill (ColorSequence), opts.border (ColorSequence | false), opts.cut (px),
-- opts.textColor, opts.font ("Bangers" | "Black" | "Bold"), opts.maxSize,
-- opts.align, opts.selected (ColorSequence for a "Selected" look),
-- opts.textOn / opts.textOff (Color3 per selected state), opts.looks ({ Name = ColorSequence })
function S.button(parent, name, text, props, opts)
	opts = opts or {}
	local b = new("TextButton", apply({
		Name = name,
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	local z = b.ZIndex
	local cut = opts.cut or 10

	local function fillFrame(fname, colors, visible)
		local f = new("Frame", {
			Name = fname,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
			Visible = visible ~= false,
			Active = false,
		}, b)
		if cut > 0 then
			cutGradient(f, cut, colors)
		else
			new("UIGradient", { Name = "Fill", Color = colors, Rotation = opts.rotation or 0 }, f)
			if opts.corner then S.corner(f, opts.corner) end
		end
		if opts.border ~= false and opts.border ~= nil then
			local st = new("UIStroke", {
				Name = "Border",
				Color = WHITE,
				Thickness = opts.thickness or 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				LineJoinMode = Enum.LineJoinMode.Miter,
			}, f)
			if cut > 0 then
				local g = cutGradient(f, math.max(cut - 2, 1), opts.border)
				g.Parent = st
			else
				new("UIGradient", { Name = "Colors", Color = opts.border, Rotation = 45 }, st)
			end
		end
		return f
	end

	fillFrame("Fill", opts.fill or S.Seq.Cool)
	if opts.selected then
		fillFrame("Selected", opts.selected, false)
	end
	S.hover(b, cut, z + 1)
	for lookName, colors in pairs(opts.looks or {}) do
		fillFrame("Look_" .. lookName, colors, lookName == opts.defaultLook)
	end
	if opts.looks then
		local fill = b:FindFirstChild("Fill")
		fill.Visible = opts.defaultLook == nil
	end

	local fontKey = opts.font or "Bangers"
	local label = S.new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text or "",
		TextColor3 = opts.textColor or WHITE,
		FontFace = S.Font[fontKey],
		TextScaled = true,
		TextXAlignment = opts.align or Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 2,
	}, b)
	S.limit(label, opts.maxSize or 24, 8)
	S.pad(label, opts.padX or 12, opts.padY or 4)
	if opts.textStroke ~= false then
		new("UIStroke", {
			Name = "TextStroke",
			Color = opts.textStroke or C.Plum,
			Thickness = opts.textStrokeThickness or 1.5,
			Transparency = opts.textStrokeT or 0.2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}, label)
	end
	if opts.textOn then b:SetAttribute("TextOn", opts.textOn) end
	if opts.textOff then b:SetAttribute("TextOff", opts.textOff) end
	new("UIScale", { Name = "ReactScale", Scale = 1 }, b)
	return b, label
end

-- White overlay the game fades in on hover / flashes on press. Same corner
-- cut as the button so it never shows outside the shape.
function S.hover(b, cut, z)
	local h = new("Frame", {
		Name = "Hover",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z or b.ZIndex + 1,
		Active = false,
	}, b)
	if cut and cut > 0 then
		local g = cutGradient(h, cut)
		g.Name = "Shape"
	end
	return h
end

-- Makes a non-standard clickable (a card, a slot) react like the buttons.
function S.reactive(b, cut)
	S.hover(b, cut or 0, b.ZIndex + 1)
	new("UIScale", { Name = "ReactScale", Scale = 1 }, b)
end

-- Common button looks
S.Btn = {
	primary = { fill = S.Seq.Cool },
	hot     = { fill = S.Seq.Hot },
	go      = { fill = S.Seq.Go, textColor = C.DarkInk, textStroke = false },
	stop    = { fill = S.Seq.Stop },
	purple  = { fill = S.Seq.Purple },
	gold    = { fill = S.Seq.Quest, textColor = rgb(58, 26, 0), textStroke = false },
	dark    = { fill = S.Seq.Dark, textColor = C.Pale, textStroke = false },
}

function S.btnOpts(kind, extra)
	local o = {}
	for k, v in pairs(S.Btn[kind] or {}) do o[k] = v end
	for k, v in pairs(extra or {}) do o[k] = v end
	return o
end

------------------------------------------------------------------
-- INPUTS / LISTS
------------------------------------------------------------------
function S.textBox(parent, name, placeholder, props)
	local box = new("TextBox", apply({
		Name = name,
		BackgroundColor3 = C.Store,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = C.Lavender,
		TextColor3 = WHITE,
		FontFace = S.Font.Bold,
		TextScaled = true,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	S.corner(box, 4)
	local st = new("UIStroke", {
		Name = "Border",
		Color = C.Cyan,
		Thickness = 2,
		Transparency = 0.6,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, box)
	S.limit(box, 18, 8)
	S.pad(box, 12, 4)
	return box, st
end

-- Scrolling list area (dark well). layout: "list" (default) | "grid" | "none"
function S.scroller(parent, name, props, layout, layoutProps)
	local s = new("ScrollingFrame", apply({
		Name = name,
		BackgroundColor3 = C.Deep,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Cyan,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	S.corner(s, 6)
	new("UIStroke", {
		Name = "Border", Color = C.Violet, Thickness = 1.5, Transparency = 0.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, s)
	if layout == "grid" then
		new("UIGridLayout", apply({
			CellSize = UDim2.fromOffset(150, 190),
			CellPadding = UDim2.fromOffset(14, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, layoutProps), s)
	elseif layout ~= "none" then
		S.list(s, UDim.new(0, 8), layoutProps)
	end
	S.pad(s, 10, 10, 16, 10)
	return s
end

------------------------------------------------------------------
-- ICON BADGE  (rounded gradient square with a glyph)
------------------------------------------------------------------
function S.badge(parent, name, glyph, colors, props, glyphColor)
	local f = new("Frame", apply({
		Name = name,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Size = UDim2.fromScale(0.72, 0.72),
	}, props), parent)
	S.corner(f, 10)
	new("UIGradient", { Name = "Fill", Color = colors, Rotation = 45 }, f)
	S.text(f, "Glyph", glyph, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		TextColor3 = glyphColor or WHITE,
		ZIndex = f.ZIndex + 1,
	}, "head", 26)
	return f
end

------------------------------------------------------------------
-- MENU SHELL
-- <Key>Menu (hidden)
--   Header   pink -> orange strip: Stripes, Shine (animated), Title, Close
--   Content  where the menu's own boxes go
------------------------------------------------------------------
-- opts.name / opts.size / opts.maxSize override the defaults.
function S.menu(screen, key, title, aspect, opts)
	opts = opts or {}
	local frame = new("Frame", {
		Name = opts.name or (key .. "Menu"),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = opts.size or UDim2.fromScale(0.6, 0.78),
		Visible = opts.visible == true,
		ZIndex = 10,
	}, screen)
	new("UIAspectRatioConstraint", { AspectRatio = aspect or 1.4 }, frame)
	new("UISizeConstraint", { MaxSize = opts.maxSize or Vector2.new(950, 720), MinSize = Vector2.new(300, 200) }, frame)
	new("UIScale", { Name = "OpenScale", Scale = 1 }, frame)
	S.dress(frame, { cut = 22, thickness = 3 })

	-- soft neon light in two corners
	local pinkGlow = S.frame(frame, "GlowPink", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.55, 0.6), BackgroundTransparency = 0,
		BackgroundColor3 = C.Pink, ZIndex = 10,
	})
	new("UIGradient", { Rotation = 135, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1),
	}) }, pinkGlow)
	local cyanGlow = S.frame(frame, "GlowCyan", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(0.55, 0.6), BackgroundTransparency = 0,
		BackgroundColor3 = C.Cyan, ZIndex = 10,
	})
	new("UIGradient", { Rotation = -45, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1),
	}) }, cyanGlow)

	-- header strip: square on the left, slanted at the right end
	local header = new("Frame", {
		Name = "Header",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 0.115),
		ZIndex = 11,
	}, frame)
	do
		local w, h = boxSize(header)
		local theta = math.atan2(h, w)
		local k = math.cos(theta) / (math.cos(theta) + math.sin(theta))
		local tl = math.clamp((20 / w) * k, 0.004, 0.2)
		local br = math.clamp((0.04 * w + 0) / w * k * 1.6, 0.004, 0.3)
		new("UIGradient", {
			Name = "Cut",
			Color = S.Seq.Header,
			Rotation = math.deg(theta),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(tl, 1),
				NumberSequenceKeypoint.new(tl + 0.0005, 0),
				NumberSequenceKeypoint.new(1 - br - 0.0005, 0),
				NumberSequenceKeypoint.new(1 - br, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, header)
	end
	local stripes = S.stripes(header, "Stripes", 0.84, 11, 10)
	stripes.Size = UDim2.fromScale(0.94, 1)
	local shine = new("Frame", {
		Name = "Shine",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0.94, 1),
		ZIndex = 12,
		Active = false,
	}, header)
	new("UIGradient", {
		Name = "ShineGradient",
		Rotation = 20,
		Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.44, 1),
			NumberSequenceKeypoint.new(0.5, 0.6),
			NumberSequenceKeypoint.new(0.56, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	local titleHolder = S.heading(header, "Title", title, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.035, 0.52),
		Size = UDim2.fromScale(0.6, 0.86),
		ZIndex = 13,
	}, { maxSize = 64, depth = 4 })
	new("UIScale", { Name = "Pop", Scale = 1 }, titleHolder)

	local close = S.button(header, "Close", "✕", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.985, 0.5),
		Size = UDim2.fromScale(0.08, 0.72),
		ZIndex = 14,
	}, { fill = S.seq(C.Red, rgb(214, 20, 60)), cut = 9, maxSize = 30, font = "Black", textStroke = false })
	new("UIAspectRatioConstraint", { AspectRatio = 1.25, DominantAxis = Enum.DominantAxis.Height }, close)

	local content = S.frame(frame, "Content", {
		Position = UDim2.fromScale(0.03, 0.145),
		Size = UDim2.fromScale(0.94, 0.825),
		ZIndex = 12,
	})
	return frame, content, header
end

-- A row of tabs is built from the "Tab" template at runtime; this is the bar.
function S.tabBar(parent, name, props)
	local bar = S.frame(parent, name, props)
	S.list(bar, UDim.new(0, 10), {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
	return bar
end

return S
