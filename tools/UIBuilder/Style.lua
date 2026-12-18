--[[
	Style  -  "Anime Arcade" building blocks  (UI BUILDER ONLY)

	This code never runs in the game. tools/UIBuilder/dev/tool.py (gen) runs it once to
	produce Assets/UI/GameMenus.rbxmx, the ScreenGui you import into StarterGui.
	After that, the ScreenGui is edited in Studio like any other GUI.

	Look:
	  * deep indigo windows with a thick black "ink" outline, a thin light inner rim
	    and faint diagonal speed lines
	  * a slanted title ribbon in the menu's own colour that sticks out over the
	    window's top edge, and a round red close button on the top-right corner
	  * chunky buttons: bright top-lit gradient, black outline and a dark "lip" under
	    them so they look pressable
	  * Luckiest Guy lettering for titles and buttons, Fredoka One for names and
	    numbers, Builder Sans for small text. Light text always has a black outline.

	Naming rules the game scripts rely on (keep these names if you restyle):
	  * buttons are TextButtons with a "Label" TextLabel inside (text goes there)
	  * "Fill" is a button's normal background, "Selected" its selected look
	  * "Look_<Name>" frames are alternative looks a script switches between
	  * text colour per state: attributes TextOn / TextOff on the button
	  * menu shells: <Key>Menu > Header > Title (Pop UIScale), Shine, Close; Content
]]

local S = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local WHITE = Color3.new(1, 1, 1)
S.White = WHITE

-- The key names are shared with the layouts, so they stay even where the colour
-- changed (Navy* is now indigo, Plum is now the black ink, Cyan is sky blue...).
S.C = {
	Navy1    = rgb(44, 32, 104),   -- window top
	Navy2    = rgb(30, 22, 74),
	Navy3    = rgb(19, 14, 48),    -- window bottom
	Row1     = rgb(58, 45, 128),   -- rows / cells
	Row2     = rgb(40, 31, 94),
	Deep     = rgb(13, 10, 33),    -- wells, scroll areas
	Store    = rgb(18, 14, 44),
	TabDark  = rgb(66, 54, 140),
	Cyan     = rgb(70, 205, 255),
	Violet   = rgb(146, 98, 255),
	Pink     = rgb(255, 76, 168),
	Orange   = rgb(255, 140, 44),
	Red      = rgb(255, 60, 76),
	Green    = rgb(96, 238, 104),
	Green2   = rgb(28, 186, 88),
	Yellow   = rgb(255, 216, 64),
	Amber    = rgb(255, 150, 24),
	Blue     = rgb(44, 140, 255),
	Lavender = rgb(198, 190, 255), -- secondary text
	Pale     = rgb(238, 234, 255), -- body text
	Plum     = rgb(10, 8, 24),     -- ink: outlines and text strokes
	DarkInk  = rgb(10, 8, 24),
	Black    = rgb(0, 0, 0),
	White    = WHITE,
}
local C = S.C
local INK = C.Plum
local LIP = 4 -- px of dark "lip" under a button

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
	Neon      = seq(INK),                          -- default border: plain ink
	Panel     = seq(C.Navy1, C.Navy2, C.Navy3),
	Row       = seq(C.Row1, C.Row2),
	Header    = seq(C.Yellow, C.Amber),
	Cool      = seq(rgb(110, 222, 255), C.Blue),
	Hot       = seq(rgb(255, 122, 190), rgb(232, 40, 120)),
	Gold      = seq(rgb(255, 236, 120), C.Amber),
	Go        = seq(rgb(150, 255, 130), C.Green2),
	Play      = seq(rgb(150, 255, 130), C.Green2),
	Party     = seq(rgb(255, 130, 200), rgb(214, 50, 170)),
	Warp      = seq(rgb(186, 140, 255), rgb(110, 60, 235)),
	Quest     = seq(rgb(255, 236, 120), C.Amber),
	Stop      = seq(rgb(255, 110, 110), rgb(220, 30, 60)),
	Purple    = seq(rgb(200, 130, 255), rgb(130, 60, 230)),
	Dark      = seq(rgb(82, 68, 166), rgb(56, 44, 120)),
	Rainbow   = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, rgb(255, 79, 139)),
		ColorSequenceKeypoint.new(0.2, rgb(255, 216, 74)),
		ColorSequenceKeypoint.new(0.4, rgb(61, 255, 138)),
		ColorSequenceKeypoint.new(0.6, rgb(57, 243, 255)),
		ColorSequenceKeypoint.new(0.8, rgb(181, 77, 255)),
		ColorSequenceKeypoint.new(1.0, rgb(255, 79, 139)),
	}),
}

-- title ribbon colour per menu key (S.menu)
S.Ribbon = {
	Summon    = seq(rgb(255, 130, 200), rgb(230, 40, 130)),
	Inventory = seq(rgb(110, 222, 255), C.Blue),
	Play      = seq(rgb(150, 255, 130), C.Green2),
	Party     = seq(rgb(255, 130, 200), rgb(214, 50, 170)),
	Quest     = seq(rgb(255, 236, 120), C.Amber),
	Daily     = seq(rgb(255, 236, 120), C.Amber),
	Teleport  = seq(rgb(186, 140, 255), rgb(110, 60, 235)),
	Passives  = seq(rgb(200, 130, 255), rgb(130, 60, 230)),
	Default   = seq(rgb(255, 236, 120), C.Amber),
}

local FAMILY = "rbxasset://fonts/families/"
-- keys kept from the old kit: Bangers = display face, Black = names / numbers
S.Font = {
	Bangers = Font.new(FAMILY .. "LuckiestGuy.json", Enum.FontWeight.Regular),
	Black   = Font.new(FAMILY .. "FredokaOne.json", Enum.FontWeight.Regular),
	Bold    = Font.new(FAMILY .. "BuilderSans.json", Enum.FontWeight.Bold),
	Medium  = Font.new(FAMILY .. "BuilderSans.json", Enum.FontWeight.Medium),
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
	local c = parent:FindFirstChildOfClass("UICorner") or new("UICorner", {}, parent)
	c.CornerRadius = UDim.new(0, px or 10)
	return c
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

local function ink(parent, thickness, name)
	return new("UIStroke", {
		Name = name or "Border",
		Color = INK,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, parent)
end
S.ink = ink

-- Old kit compatibility: was the diagonal cut-corner shape. Now a plain top-lit
-- gradient plus rounded corners on its parent.
function S.cutGradient(obj, cutPx, colors)
	if obj:IsA("GuiObject") then S.corner(obj, math.max(cutPx or 10, 8)) end
	return new("UIGradient", { Name = "Cut", Color = colors or seq(WHITE), Rotation = 90 }, obj)
end

------------------------------------------------------------------
-- PANELS
------------------------------------------------------------------
-- Gives an existing frame the panel look.
-- opts.fill (ColorSequence), opts.border (ColorSequence or false: Seq.Neon / nil =
-- black ink, anything else = that colour), opts.thickness, opts.corner (px; old
-- opts.cut also rounds), opts.rotation, opts.transparency
function S.dress(f, opts)
	opts = opts or {}
	f.BackgroundColor3 = WHITE
	f.BackgroundTransparency = opts.transparency or 0
	f.BorderSizePixel = 0
	S.corner(f, opts.corner or math.max(opts.cut or 12, 8))
	new("UIGradient", { Name = "Fill", Color = opts.fill or S.Seq.Panel, Rotation = opts.rotation or 90 }, f)
	if opts.border ~= false then
		local st = ink(f, opts.thickness or 3)
		if opts.border and opts.border ~= S.Seq.Neon then
			st.Color = WHITE
			new("UIGradient", { Name = "Colors", Color = opts.border, Rotation = 45 }, st)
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

-- Diagonal light stripes over a surface (speed lines; one gradient, no image).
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
	local c = parent:FindFirstChildOfClass("UICorner")
	if c then new("UICorner", { CornerRadius = c.CornerRadius }, f) end
	return f
end

-- soft white light over the top part of a surface
local function topLight(parent, z, strength)
	local f = new("Frame", {
		Name = "TopLight",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0.5),
		ZIndex = z,
		Active = false,
	}, parent)
	local c = parent:FindFirstChildOfClass("UICorner")
	if c then new("UICorner", { CornerRadius = c.CornerRadius }, f) end
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, strength or 0.7), NumberSequenceKeypoint.new(1, 1),
	}) }, f)
	return f
end
S.topLight = topLight

------------------------------------------------------------------
-- TEXT
------------------------------------------------------------------
local TEXT_STYLES = {
	title = { font = "Bangers", color = WHITE, stroke = INK, thickness = 3 },
	head  = { font = "Bangers", color = WHITE, stroke = INK, thickness = 2 },
	label = { font = "Bangers", color = C.Lavender, stroke = INK, thickness = 1.5 },
	value = { font = "Black", color = WHITE, stroke = INK, thickness = 1.5 },
	name  = { font = "Black", color = WHITE, stroke = INK, thickness = 1.5 },
	body  = { font = "Bold", color = C.Pale },
	small = { font = "Bold", color = C.Lavender },
	glow  = { font = "Bangers", color = WHITE, stroke = INK, thickness = 2.5 },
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
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, l)
	end
	S.limit(l, maxSize or 24, 8)
	return l
end

-- Big heading with a hard ink drop shadow (a copy of the text behind it).
-- Returns the holder frame and the main label (named "Label").
function S.heading(parent, name, text, props, opts)
	opts = opts or {}
	local holder = S.frame(parent, name, props)
	local z = holder.ZIndex
	local depth = opts.depth or 3
	local main
	for _, which in ipairs({ "Shadow", "Label" }) do
		local l = S.text(holder, which, text, {
			Position = which == "Shadow" and UDim2.fromOffset(depth, depth) or UDim2.new(),
			TextXAlignment = opts.align or Enum.TextXAlignment.Left,
			ZIndex = which == "Shadow" and z or z + 1,
		}, opts.style or "title", opts.maxSize or 56)
		if which == "Shadow" then
			l.TextColor3 = INK
			l.TextStroke.Color = INK
		else
			main = l
		end
	end
	return holder, main
end

------------------------------------------------------------------
-- BUTTONS
-- TextButton (transparent) > Lip (dark, outlined) + Fill (top-lit gradient)
-- [+ Selected / Look_*] + Hover + Label
------------------------------------------------------------------
-- opts.fill (ColorSequence), opts.border (false = no outline), opts.corner (px),
-- opts.textColor, opts.font ("Bangers" | "Black" | "Bold"), opts.maxSize,
-- opts.align, opts.selected (ColorSequence for a "Selected" look),
-- opts.textOn / opts.textOff (Color3 per selected state), opts.looks ({ Name = ColorSequence }),
-- opts.lip (px, default 4; 0 = flat)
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
	local radius = opts.corner or 10
	local lip = opts.lip or LIP
	local faceSize = UDim2.new(1, 0, 1, -lip)

	-- the dark base under the face; it carries the outline for the whole button
	local base = new("Frame", {
		Name = "Lip",
		BackgroundColor3 = rgb(8, 6, 22),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
		Active = false,
	}, b)
	S.corner(base, radius)
	if opts.border ~= false then ink(base, opts.thickness or 2.5) end

	local function face(fname, colors, visible)
		local f = new("Frame", {
			Name = fname,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Size = faceSize,
			ZIndex = z,
			Visible = visible ~= false,
			Active = false,
		}, b)
		S.corner(f, radius)
		new("UIGradient", { Name = "Fill", Color = colors, Rotation = 90 }, f)
		-- glossy highlight on the top half
		local gloss = new("Frame", {
			Name = "Gloss",
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(3, 2),
			Size = UDim2.new(1, -6, 0.45, 0),
			ZIndex = z,
			Active = false,
		}, f)
		S.corner(gloss, math.max(radius - 2, 2))
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.95),
		}) }, gloss)
		return f
	end

	face("Fill", opts.fill or S.Seq.Cool)
	if opts.selected then face("Selected", opts.selected, false) end
	for lookName, colors in pairs(opts.looks or {}) do
		face("Look_" .. lookName, colors, lookName == opts.defaultLook)
	end
	if opts.looks then
		b:FindFirstChild("Fill").Visible = opts.defaultLook == nil
	end
	local hover = S.hover(b, radius, z + 1)
	hover.Size = faceSize

	local fontKey = opts.font or "Bangers"
	local label = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text or "",
		TextColor3 = opts.textColor or WHITE,
		FontFace = S.Font[fontKey],
		TextScaled = true,
		TextXAlignment = opts.align or Enum.TextXAlignment.Center,
		Size = faceSize,
		ZIndex = z + 2,
	}, b)
	S.limit(label, opts.maxSize or 24, 8)
	S.pad(label, opts.padX or 6, opts.padY or 2) -- small: phone buttons are narrow
	if opts.textStroke ~= false then
		new("UIStroke", {
			Name = "TextStroke",
			Color = INK,
			Thickness = opts.textStrokeThickness or 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, label)
	end
	if opts.textOn then b:SetAttribute("TextOn", opts.textOn) end
	if opts.textOff then b:SetAttribute("TextOff", opts.textOff) end
	new("UIScale", { Name = "ReactScale", Scale = 1 }, b)
	return b, label
end

-- White overlay the game fades in on hover / flashes on press.
function S.hover(b, radius, z)
	local h = new("Frame", {
		Name = "Hover",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z or b.ZIndex + 1,
		Active = false,
	}, b)
	if radius and radius > 0 then S.corner(h, radius) end
	return h
end

-- Makes a non-standard clickable (a card, a slot) react like the buttons.
function S.reactive(b, radius)
	S.hover(b, (radius and radius > 0) and radius or 10, b.ZIndex + 1)
	new("UIScale", { Name = "ReactScale", Scale = 1 }, b)
end

-- Common button looks (every one has white lettering with a black outline)
S.Btn = {
	primary = { fill = S.Seq.Cool },
	hot     = { fill = S.Seq.Hot },
	go      = { fill = S.Seq.Go },
	stop    = { fill = S.Seq.Stop },
	purple  = { fill = S.Seq.Purple },
	gold    = { fill = S.Seq.Gold },
	dark    = { fill = S.Seq.Dark, textColor = C.Pale },
}

-- the old kit gave some buttons dark lettering without an outline; here every
-- button keeps white lettering with an ink outline
local DROP = { textStroke = true, textColor = true }
function S.btnOpts(kind, extra)
	local o = {}
	for k, v in pairs(S.Btn[kind] or {}) do o[k] = v end
	for k, v in pairs(extra or {}) do
		if not (DROP[k] and (v == false or v == C.DarkInk)) then o[k] = v end
	end
	return o
end

------------------------------------------------------------------
-- INPUTS / LISTS
------------------------------------------------------------------
function S.textBox(parent, name, placeholder, props)
	local box = new("TextBox", apply({
		Name = name,
		BackgroundColor3 = C.Deep,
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
	S.corner(box, 10)
	local st = ink(box, 2.5)
	S.limit(box, 18, 8)
	S.pad(box, 12, 4)
	return box, st
end

-- Scrolling list area (dark well). layout: "list" (default) | "grid" | "none"
function S.scroller(parent, name, props, layout, layoutProps)
	local s = new("ScrollingFrame", apply({
		Name = name,
		BackgroundColor3 = C.Deep,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Yellow,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	S.corner(s, 12)
	new("UIStroke", {
		Name = "Border", Color = rgb(96, 76, 200), Thickness = 2, Transparency = 0.25,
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
-- ICON BADGE  (rounded gradient square with a glyph and an ink outline)
------------------------------------------------------------------
function S.badge(parent, name, glyph, colors, props, glyphColor)
	local f = new("Frame", apply({
		Name = name,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Size = UDim2.fromScale(0.72, 0.72),
	}, props), parent)
	S.corner(f, 12)
	new("UIGradient", { Name = "Fill", Color = colors, Rotation = 90 }, f)
	ink(f, 2.5)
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
--   Rim, Stripes, TopLight   window decoration
--   Header   transparent strip over the top edge:
--            Ribbon (slanted, menu colour), Shine (animated), Title, Close (round)
--   Content  where the menu's own boxes go
------------------------------------------------------------------
-- opts.name / opts.size / opts.maxSize override the defaults.
function S.menu(screen, key, title, aspect, opts)
	opts = opts or {}
	local frame = new("Frame", {
		Name = opts.name or (key .. "Menu"),
		-- pinned near the bottom: on a phone that keeps the title ribbon below Roblox's
		-- top-bar buttons (58 px); big on phones (height-bound), capped by MaxSize on monitors
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = opts.size or UDim2.fromScale(0.9, 0.78),
		Visible = opts.visible == true,
		ZIndex = 10,
	}, screen)
	new("UIAspectRatioConstraint", { AspectRatio = aspect or 1.4 }, frame)
	new("UISizeConstraint", { MaxSize = opts.maxSize or Vector2.new(1000, 720), MinSize = Vector2.new(300, 200) }, frame)
	new("UIScale", { Name = "OpenScale", Scale = 1 }, frame)
	S.dress(frame, { corner = 20, thickness = 4 })

	-- thin light rim just inside the ink outline
	local rim = S.frame(frame, "Rim", {
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -10, 1, -10),
		ZIndex = 10,
	})
	S.corner(rim, 16)
	new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.8 }, rim)
	S.stripes(frame, "Stripes", 0.965, 10, 9) -- 9 bands max: a NumberSequence holds 20 points
	topLight(frame, 10, 0.88)

	-- header: hangs over the window's top edge
	local header = S.frame(frame, "Header", {
		Position = UDim2.fromScale(0, -0.055),
		Size = UDim2.fromScale(1, 0.13),
		ZIndex = 11,
	})

	local ribbon = new("Frame", {
		Name = "Ribbon",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.025, 0),
		Size = UDim2.fromScale(0.4, 1),
		Rotation = -2,
		ZIndex = 11,
	}, header)
	S.corner(ribbon, 12)
	new("UIGradient", { Name = "Fill", Color = S.Ribbon[key] or S.Ribbon.Default, Rotation = 90 }, ribbon)
	ink(ribbon, 3.5)
	S.stripes(ribbon, "Stripes", 0.88, 11, 8)
	topLight(ribbon, 11, 0.6)

	local shine = new("Frame", {
		Name = "Shine",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = ribbon.Position,
		Size = ribbon.Size,
		Rotation = ribbon.Rotation,
		ZIndex = 12,
		Active = false,
	}, header)
	S.corner(shine, 12)
	new("UIGradient", {
		Name = "ShineGradient",
		Rotation = 20,
		Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.44, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.56, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	local titleHolder = S.heading(header, "Title", title, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.05, 0.5),
		Size = UDim2.fromScale(0.35, 0.7),
		Rotation = -2,
		ZIndex = 13,
	}, { maxSize = 54, depth = 3 })
	new("UIScale", { Name = "Pop", Scale = 1 }, titleHolder)

	-- round close button sitting on the window's top-right corner
	local close = S.button(header, "Close", "X", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -8, 0.42, 0),
		Size = UDim2.fromScale(0.1, 0.9),
		ZIndex = 14,
	}, { fill = S.Seq.Stop, corner = 100, maxSize = 34, padX = 2, padY = 6 })
	new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, close)

	local content = S.frame(frame, "Content", {
		Position = UDim2.fromScale(0.03, 0.1),
		Size = UDim2.fromScale(0.94, 0.86),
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
