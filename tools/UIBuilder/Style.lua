--[[
	Style  -  "Anime Arcade" building blocks  (UI BUILDER ONLY)

	This code never runs in the game. tools/UIBuilder/dev/tool.py (gen) runs it once to
	produce Assets/UI/GameMenus.rbxmx, the ScreenGui you import into StarterGui.
	After that, the ScreenGui is edited in Studio like any other GUI.

	Look ("studs"): dark grey windows with a black outline and a full-width coloured
	title bar, square corners, solid bright buttons, and Fredoka One lettering with a
	black outline. Surfaces with a "Studs" attribute get the Lego stud texture from
	tools/anime-theme.lua (asset ids live in AssetIds only, so it can't be added here).

	Sizes: the layouts use the pixel numbers of the 1920x1080 design pictures.
	  S.put(piece, { x, y, w, h }, { x, y, w, h })
	places a piece by its spot in the picture (turned into scale, so it fits every
	screen). The second box is for phones, in px inside the parent on an 844x390
	screen; it is saved as Phone_* attributes that UI.fitScreen applies in the game.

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
-- changed (Navy* is now dark grey, Plum is the black ink, Cyan is blue...).
S.C = {
	Navy1    = rgb(34, 35, 42),    -- window
	Navy2    = rgb(32, 33, 40),
	Navy3    = rgb(30, 31, 37),
	Row1     = rgb(52, 52, 60),    -- rows / cells
	Row2     = rgb(44, 44, 52),
	Deep     = rgb(24, 24, 29),    -- wells, scroll areas
	Store    = rgb(44, 44, 52),
	TabDark  = rgb(62, 62, 72),
	Cyan     = rgb(60, 175, 255),
	Violet   = rgb(146, 98, 255),
	Pink     = rgb(255, 76, 168),
	Orange   = rgb(255, 140, 44),
	Red      = rgb(255, 60, 76),
	Green    = rgb(96, 238, 104),
	Green2   = rgb(28, 186, 88),
	Yellow   = rgb(255, 216, 64),
	Amber    = rgb(255, 150, 24),
	Blue     = rgb(44, 140, 255),
	Lavender = rgb(205, 205, 215), -- secondary text
	Pale     = rgb(232, 232, 240), -- body text
	Plum     = rgb(0, 0, 0),       -- ink: outlines and text strokes
	DarkInk  = rgb(0, 0, 0),
	Black    = rgb(0, 0, 0),
	White    = WHITE,
}
local C = S.C
local INK = C.Plum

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
	Cool      = seq(rgb(80, 175, 255), rgb(40, 110, 240)),
	Hot       = seq(rgb(255, 122, 190), rgb(232, 40, 120)),
	Gold      = seq(rgb(255, 236, 120), C.Amber),
	Go        = seq(rgb(120, 230, 80), rgb(40, 185, 70)),
	Play      = seq(rgb(120, 230, 80), rgb(40, 185, 70)),
	Party     = seq(rgb(255, 130, 200), rgb(214, 50, 170)),
	Warp      = seq(rgb(185, 110, 255), rgb(120, 70, 240)),
	Quest     = seq(rgb(255, 214, 60), rgb(255, 150, 30)),
	Stop      = seq(rgb(255, 110, 110), rgb(220, 30, 60)),
	Purple    = seq(rgb(185, 110, 255), rgb(120, 70, 240)),
	Dark      = seq(rgb(84, 84, 96), rgb(56, 56, 66)),
	Rainbow   = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, rgb(255, 79, 139)),
		ColorSequenceKeypoint.new(0.2, rgb(255, 216, 74)),
		ColorSequenceKeypoint.new(0.4, rgb(61, 255, 138)),
		ColorSequenceKeypoint.new(0.6, rgb(57, 243, 255)),
		ColorSequenceKeypoint.new(0.8, rgb(181, 77, 255)),
		ColorSequenceKeypoint.new(1.0, rgb(255, 79, 139)),
	}),
}

-- title bar colour per menu key (S.menu)
S.Ribbon = {
	Summon    = S.Seq.Purple,
	Inventory = S.Seq.Cool,
	Inspect   = S.Seq.Cool,
	Upgrade   = S.Seq.Go,
	Evolve    = seq(rgb(255, 170, 60), rgb(240, 110, 30)),
	Play      = S.Seq.Go,
	Party     = seq(rgb(255, 120, 200), rgb(225, 60, 200)),
	Quest     = S.Seq.Quest,
	Daily     = seq(rgb(255, 170, 60), rgb(240, 110, 30)),
	Teleport  = S.Seq.Purple,
	Passives  = S.Seq.Cool,
	Default   = S.Seq.Cool,
}

-- NEON LOOK: S.menu(..., { neon = true }) switches every piece built after it to near-black
-- panels, glowing borders in the menu's own colour and buttons without studs.
-- Build.lua switches it off again before the next layout.
S.accent = nil -- { light colour, deep colour } of the menu being built
local NEON = {
	[S.Seq.Panel] = seq(rgb(19, 18, 27), rgb(9, 9, 13)),
	[S.Seq.Row]   = seq(rgb(33, 32, 44), rgb(22, 21, 30)),
	[S.Seq.Dark]  = seq(rgb(66, 66, 80), rgb(36, 36, 46)),
}
local function paint(colors)
	return S.accent and NEON[colors] or colors
end
local function edge() -- outline of the pieces inside a neon window
	return S.accent and S.accent[2]:Lerp(rgb(20, 20, 28), 0.45) or INK
end

local FAMILY = "rbxasset://fonts/families/"
-- keys kept from the old kit: Bangers = display face, Black = names / numbers
S.Font = {
	Bangers = Font.new(FAMILY .. "FredokaOne.json", Enum.FontWeight.Regular),
	Black   = Font.new(FAMILY .. "FredokaOne.json", Enum.FontWeight.Regular),
	Bold    = Font.new(FAMILY .. "FredokaOne.json", Enum.FontWeight.Regular),
	Medium  = Font.new(FAMILY .. "FredokaOne.json", Enum.FontWeight.Regular),
	Slant   = Font.new(FAMILY .. "Montserrat.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic), -- neon buttons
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

-- PLACING  (see the header comment)
local WINDOW = { 170, 110, 1580, 900 }   -- the window in the design pictures
local BAR = 85                           -- its title bar
local PHONE_W, PHONE_H, PHONE_BAR = 760, 326, 46 -- the window on an 844x390 phone
local boxes = setmetatable({}, { __mode = "k" }) -- piece -> { pc = {x,y,w,h}, phone = {w,h} }

-- tells S.put how big a piece is in the picture and on the phone
function S.box(o, pc, phone)
	boxes[o] = { pc = pc, phone = phone }
	return o
end

-- pc: { x, y, w, h } in the picture. phone: { x, y, w, h } in px inside the parent,
-- false = hidden on phones, nil = same proportions as on the PC.
function S.put(o, pc, phone)
	local p = assert(boxes[o.Parent], "S.put: the parent has no box")
	local a, b = p.pc, p.phone
	-- buttons hang from their middle, so they grow evenly when hovered
	local m = (o:IsA("GuiButton") or o:GetAttribute("Centered")) and 0.5 or 0
	o.AnchorPoint = Vector2.new(m, m)
	o.Position = UDim2.fromScale((pc[1] + m * pc[3] - a[1]) / a[3], (pc[2] + m * pc[4] - a[2]) / a[4])
	o.Size = UDim2.fromScale(pc[3] / a[3], pc[4] / a[4])
	if phone then
		o:SetAttribute("Phone_Position", UDim2.fromScale((phone[1] + m * phone[3]) / b[1], (phone[2] + m * phone[4]) / b[2]))
		o:SetAttribute("Phone_Size", UDim2.fromScale(phone[3] / b[1], phone[4] / b[2]))
	elseif phone == false then
		o:SetAttribute("Phone_Visible", false)
	end
	return S.box(o, pc, phone and { phone[3], phone[4] } or { pc[3] / a[3] * b[1], pc[4] / a[4] * b[2] })
end

-- plain transparent frame
function S.frame(parent, name, props)
	return new("Frame", apply({
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
end

-- A see-through picture laid over a surface. key = its name in AssetIds.Theme; UI.setTextures
-- fills it in, and until the id is set nothing shows.
function S.texture(parent, key, props)
	local t = new("ImageLabel", apply({
		Name = key, BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1),
	}, props), parent)
	t:SetAttribute("Texture", key)
	return t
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
	S.corner(f, 8)
	new("UIGradient", { Name = "Paint", Color = paint(opts.fill or S.Seq.Panel), Rotation = opts.rotation or 90 }, f)
	if opts.border ~= false then
		local st = ink(f, S.accent and 2 or opts.thickness or 3)
		st.Color = edge()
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

-- Neon border: a bright line in the menu's colour with soft light around it.
function S.glow(f)
	local border = f:FindFirstChild("Border")
	border.Color = S.accent[1]
	border.Thickness = 3
	for i, size in ipairs({ 8, 15, 24 }) do
		local halo = S.frame(f, "Halo" .. i, { ZIndex = f.ZIndex, Active = false })
		S.corner(halo, 8)
		local light = ink(halo, size)
		light.Color = S.accent[2]
		light.Transparency = 0.72 + i * 0.07
	end
end

-- A shape cut off at a slant. parts: { from, to, ... } = where it is solid, 0..1 left to right
function S.slash(parent, name, colors, parts, z)
	local f = new("Frame", {
		Name = name, BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, Active = false,
	}, parent)
	local kps = { NumberSequenceKeypoint.new(0, 0) }
	for i = 2, #parts do
		local before = i % 2 == 0 and 0 or 1
		kps[#kps + 1] = NumberSequenceKeypoint.new(parts[i], before)
		kps[#kps + 1] = NumberSequenceKeypoint.new(parts[i] + 0.002, 1 - before)
	end
	kps[#kps + 1] = NumberSequenceKeypoint.new(1, 1)
	new("UIGradient", { Name = "Cut", Color = colors, Rotation = 14, Transparency = NumberSequence.new(kps) }, f)
	return f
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
-- TextButton (transparent) > Lip (black, carries the outline) + Fill (gradient)
-- [+ Selected / Look_*] + Hover + Label
------------------------------------------------------------------
-- opts.fill (ColorSequence), opts.border (false = no outline), opts.corner (px),
-- opts.textColor, opts.font ("Bangers" | "Black" | "Bold"), opts.maxSize,
-- opts.align, opts.selected (ColorSequence for a "Selected" look),
-- opts.textOn / opts.textOff (Color3 per selected state), opts.looks ({ Name = ColorSequence }),
-- opts.studs (false = no stud texture)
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
	local radius = S.accent and 10 or 8
	local faceSize = UDim2.fromScale(1, 1)

	-- the base under the face; it carries the outline for the whole button
	local base = new("Frame", {
		Name = "Lip",
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
		Active = false,
	}, b)
	S.corner(base, radius)
	if opts.border ~= false then ink(base, S.accent and 4 or opts.thickness or 3) end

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
		colors = paint(colors)
		new("UIGradient", { Name = "Fill", Color = colors, Rotation = 90 }, f)
		if S.accent then
			S.topLight(f, z, 0.78)
			ink(f, 2).Color = colors.Keypoints[1].Value:Lerp(WHITE, 0.35)
		elseif opts.studs ~= false then
			f:SetAttribute("Studs", 38)
		end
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

	local fontKey = opts.font or (S.accent and utf8.len(text or "") > 1 and "Slant") or "Bangers"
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

-- "Selected" outline around a button or card (UI.setSelected shows it).
function S.ring(b, color)
	local ring = S.frame(b, "Selected", { ZIndex = b.ZIndex + 1, Visible = false })
	S.corner(ring, 8)
	ink(ring, 5).Color = color
	return ring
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
	S.corner(box, 8)
	local st = ink(box, 2.5)
	st.Color = edge()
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
		ScrollBarImageColor3 = rgb(110, 110, 124),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromScale(1, 1),
	}, props), parent)
	S.corner(s, 8)
	new("UIStroke", {
		Name = "Border", Color = edge(), Thickness = S.accent and 2 or 3,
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
	S.corner(f, 8)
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
--   Header   coloured title bar: Shine (animated), Title, Close (square)
--   Content  everything below the title bar; place pieces in it with S.put
------------------------------------------------------------------
-- opts.name, opts.visible; opts.box = { x, y, w, h } of the window in the picture
-- and opts.phone = { w, h } of the window on a phone, when not the usual size.
-- opts.phoneX = middle of the window on a phone, in px.
-- opts.exact = never wider than in the picture (for windows with a panel beside them)
-- opts.neon = the neon look (see S.accent); opts.phoneBanner = title width on a phone, in px.
function S.menu(screen, key, title, opts)
	opts = opts or {}
	local box = opts.box or WINDOW
	local ribbon = opts.color or S.Ribbon[key] or S.Ribbon.Default
	if opts.neon then S.accent = { ribbon.Keypoints[1].Value, ribbon.Keypoints[#ribbon.Keypoints].Value } end
	local pw, ph = table.unpack(opts.phone or { PHONE_W, PHONE_H })
	-- As big as in the picture on a 1920x1080 screen, never bigger. On phones it fills
	-- the space under Roblox's top-bar buttons (58 px).
	local frame = new("Frame", {
		Name = opts.name or (key .. "Menu"),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale((box[1] + box[3] / 2) / 1920, 0.52),
		Size = UDim2.fromScale(0.9 * box[3] / WINDOW[3], 0.84 * box[4] / WINDOW[4]),
		Visible = opts.visible == true,
		ZIndex = 10,
	}, screen)
	frame:SetAttribute("Phone_Position", UDim2.new((opts.phoneX or 422) / 844, 0, 1, -4 - ph / 2))
	frame:SetAttribute("Phone_Size", UDim2.new(pw / 844, 0, ph / 390, 0))
	S.box(frame, box, { pw, ph })
	if opts.exact then frame.Size = UDim2.fromScale(box[3] / 1920, frame.Size.Y.Scale) end
	new("UISizeConstraint", { MaxSize = Vector2.new(box[3], box[4]), MinSize = Vector2.new(300, 200) }, frame)
	new("UIScale", { Name = "OpenScale", Scale = 1 }, frame)
	S.dress(frame, { thickness = 4 })
	if S.accent then
		frame:SetAttribute("Neon", true) -- MenuManager opens these faster
		S.glow(frame)
		for i = 0, 1 do -- dots fading in from the top right and bottom left corners
			local dots = S.texture(frame, "Halftone", {
				Position = UDim2.fromScale(1 - i, i), AnchorPoint = Vector2.new(1 - i, i), Size = UDim2.fromScale(0.6, 0.6),
				Rotation = i * 180, ImageColor3 = S.accent[2], ImageTransparency = 0.72, ZIndex = 10,
			})
			new("UIAspectRatioConstraint", {}, dots)
			S.corner(dots, 8)
		end
		-- small lights that drift up behind everything (MenuManager moves them)
		local sparks = S.frame(frame, "Sparks", { ZIndex = 11, ClipsDescendants = true, Active = false })
		for i = 1, 14 do
			local size = 3 + i % 4 * 2
			S.frame(sparks, "Spark", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((i * 0.382) % 1, 1), Size = UDim2.fromOffset(size, size),
				Rotation = 45, BackgroundColor3 = S.accent[1],
			})
		end
	end

	local bar = BAR / box[4]
	local header = new("Frame", {
		Name = "Header",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, bar),
		ZIndex = 11,
	}, frame)
	header:SetAttribute("Phone_Size", UDim2.fromScale(1, PHONE_BAR / ph))
	S.box(header, { box[1], box[2], box[3], BAR }, { pw, PHONE_BAR })
	S.corner(header, 8)
	local banner = header
	if S.accent then
		header.BackgroundTransparency = 1
		banner = S.put(S.frame(header, "Banner", { ZIndex = 11 }),
			{ box[1] - 24, box[2] - 30, 640, 104 }, { -6, -6, opts.phoneBanner or 220, 50 })
		local deep = S.accent[2]:Lerp(INK, 0.62)
		local back = S.slash(banner, "Back", seq(deep, deep), { 0, 0.93 }, 11)
		back.Position = UDim2.fromScale(0.012, 0.13)
		local shape = { 0, 0.8, 0.825, 0.86, 0.885, 0.9 }
		S.slash(banner, "Front", seq(S.accent[2], S.accent[1]), shape, 12)
		S.slash(banner, "Flash", seq(WHITE), shape, 13).BackgroundTransparency = 1
	else
		header:SetAttribute("Studs", 44)
		new("UIGradient", { Name = "Fill", Color = ribbon, Rotation = 90 }, header)
		ink(header, 4)
	end

	local shine = new("Frame", {
		Name = "Shine",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 12,
		Active = false,
	}, banner)
	if S.accent then
		shine.Size = UDim2.fromScale(0.68, 1) -- the part of the title that isn't cut off
	else
		S.corner(shine, 8)
	end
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

	local titleHolder = S.heading(header, "Title", title, { ZIndex = 13 }, { maxSize = 54, depth = 0 })
	S.put(titleHolder, { box[1] + 32, box[2] + (S.accent and -8 or 14), box[3] * 0.6, 60 },
		{ 14, S.accent and 4 or 8, pw * 0.3, 30 })
	new("UIScale", { Name = "Pop", Scale = 1 }, titleHolder)

	local close = S.button(header, "Close", "X", { ZIndex = 14 },
		{ fill = S.accent and ribbon or S.Seq.Stop, maxSize = 40, padX = 2, padY = 4, studs = false })
	if S.accent then -- an eight-pointed spark behind the X
		for i, turn in ipairs({ 22.5, 67.5 }) do
			S.frame(close, "Spark" .. i, {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.16, 1.16),
				Rotation = turn, BackgroundTransparency = 0.45, BackgroundColor3 = S.accent[1], ZIndex = close.ZIndex - 1,
			})
		end
	end
	S.put(close, { box[1] + box[3] - 80, box[2] + 15, 58, 58 }, { pw - 47, 1, 44, 44 })

	local content = S.frame(frame, "Content", {
		Position = UDim2.fromScale(0, bar),
		Size = UDim2.fromScale(1, 1 - bar),
		ZIndex = 12,
	})
	content:SetAttribute("Phone_Position", UDim2.fromScale(0, PHONE_BAR / ph))
	content:SetAttribute("Phone_Size", UDim2.fromScale(1, 1 - PHONE_BAR / ph))
	S.box(content, { box[1], box[2] + BAR, box[3], box[4] - BAR }, { pw, ph - PHONE_BAR })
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
