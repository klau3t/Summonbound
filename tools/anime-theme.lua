-- Studio Command Bar helper (NOT a project script).
-- Restyles StarterGui.GameMenus into a "studs" Roblox look: see-through dark panels with
-- thin black borders, a bright header colour per menu, vivid solid buttons with a Lego
-- stud texture, near-square corners and Fredoka One lettering with a black outline.
-- Only looks change; every name the menu scripts use stays. Undo with Ctrl+Z.
--
-- Re-running: an already themed GUI is first reset from ServerStorage.GameMenus_NeonBackup
-- (so tweak the colours below and run again). A fresh / re-imported GUI becomes the new
-- backup. Manual Studio edits made to the themed GUI are lost on a re-run.

local CHS = game:GetService("ChangeHistoryService")
local AssetIds = require(game.ReplicatedStorage.AssetIds:Clone()) -- clone: Studio caches the module, skip stale ids
local rec = CHS:TryBeginRecording("Studs UI theme")

local gui = game.StarterGui:FindFirstChild("GameMenus")
assert(gui, "StarterGui.GameMenus not found")
local backup = game.ServerStorage:FindFirstChild("GameMenus_NeonBackup")
if gui:GetAttribute("AnimeTheme") and backup then
	gui:Destroy()
	gui = backup:Clone()
	gui.Name = "GameMenus"
	gui.Parent = game.StarterGui
else
	if backup then backup:Destroy() end
	backup = gui:Clone()
	backup.Name = "GameMenus_NeonBackup"
	backup.Parent = game.ServerStorage
end
gui:SetAttribute("AnimeTheme", true)

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function key(c) return string.format("%d,%d,%d", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)) end
local BLACK = rgb(0, 0, 0)
local STUDS = AssetIds.Theme.Studs

-- original Neon Shonen colour -> studs colour
local REMAP = {
	["27,33,84"] = rgb(34, 34, 40),    -- panel body
	["22,15,61"] = rgb(26, 26, 31),
	["42,13,68"] = rgb(22, 22, 27),
	["29,25,80"] = rgb(52, 52, 60),    -- rows / cells
	["20,15,56"] = rgb(40, 40, 47),
	["18,12,51"] = rgb(20, 20, 24),    -- deep wells
	["20,15,53"] = rgb(20, 20, 24),
	["32,24,74"] = rgb(62, 62, 72),    -- dark tabs
	["59,7,80"] = rgb(46, 34, 56),
	["159,168,255"] = rgb(205, 205, 215), -- sub text
	["207,212,255"] = rgb(232, 232, 240), -- pale text
	["255,61,242"] = rgb(255, 60, 130),   -- pink
	["57,243,255"] = rgb(60, 175, 255),   -- cyan -> blue
	["122,92,255"] = rgb(165, 75, 255),   -- violet -> purple
}

-- each menu gets its own header colour; anything else uses Default
local HEADERS = {
	SummonMenu   = { rgb(255, 84, 120), rgb(240, 40, 150) },
	InventoryMenu = { rgb(80, 175, 255), rgb(40, 110, 240) },
	DailyMenu    = { rgb(130, 215, 255), rgb(70, 160, 255) },
	QuestMenu    = { rgb(255, 214, 60), rgb(255, 150, 30) },
	PlayMenu     = { rgb(120, 230, 80), rgb(40, 185, 70) },
	PartyMenu    = { rgb(255, 120, 200), rgb(225, 60, 200) },
	TeleportMenu = { rgb(185, 110, 255), rgb(120, 70, 240) },
	PassivesMenu = { rgb(205, 95, 255), rgb(150, 50, 230) },
	Default      = { rgb(80, 175, 255), rgb(40, 110, 240) },
}

local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

local function remap(c) return REMAP[key(c)] or c end
local function remapSeq(s)
	local kps = {}
	for i, k in s.Keypoints do kps[i] = ColorSequenceKeypoint.new(k.Time, remap(k.Value)) end
	return ColorSequence.new(kps)
end
local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end

local function corner(obj, px)
	if obj:IsA("GuiObject") and not obj:FindFirstChildOfClass("UICorner") then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, px)
		c.Parent = obj
	end
end

local function blackBorder(obj, th)
	local s = Instance.new("UIStroke")
	s.Name = "AnimeBorder"
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = BLACK
	s.Thickness = th
	s.Parent = obj
end

-- Lego stud texture laid over a coloured surface (dark surfaces stay plain)
local function studs(parent, tile, transparency)
	local col = parent.BackgroundColor3
	local grad = parent:FindFirstChildOfClass("UIGradient")
	if grad and grad.Enabled then
		local k = grad.Color.Keypoints
		col = k[#k].Value
	end
	if lum(col) < 0.3 then return end
	local t = Instance.new("ImageLabel")
	t.Name = "Studs"
	t.Image = STUDS
	t.BackgroundTransparency = 1
	t.ScaleType = Enum.ScaleType.Tile
	t.TileSize = UDim2.fromOffset(tile, tile)
	t.ImageTransparency = transparency
	t.Size = UDim2.fromScale(1, 1)
	t.ZIndex = parent.ZIndex
	t.Active = false
	corner(t, 6)
	t.Parent = parent
end

local isPanel = {}
for _, p in gui:GetChildren() do
	if p:IsA("Frame") and p:FindFirstChild("Header") then isPanel[p] = true end
end

local heading = {}
for i, o in gui:GetDescendants() do
	if i % 400 == 0 then task.wait() end

	if o:IsA("GuiObject") then
		o.BackgroundColor3 = remap(o.BackgroundColor3)
	end

	if o:IsA("TextLabel") or o:IsA("TextBox") or o:IsA("TextButton") then
		o.TextColor3 = remap(o.TextColor3)
		if o.Text == "✕" then o.Text = "X" end -- the ✕ glyph renders as a box in these fonts
		if o.FontFace.Family:find("Bangers") then heading[o] = true end
		if not (o.Text:find("[\128-\255]") and utf8.len(o.Text) <= 2) then
			o.FontFace = FONT -- lone icon glyphs like ♥ / ◎ keep the font that has them
		end
		if o.Text ~= "" and not o:FindFirstChildOfClass("UIStroke") and lum(o.TextColor3) > 0.55 then
			local s = Instance.new("UIStroke")
			s.Name = "AnimeStroke"
			s.Color = BLACK
			s.Thickness = 1.5
			s.Parent = o
		end
		for _, a in { "TextOn", "TextOff" } do
			local v = o:GetAttribute(a)
			if typeof(v) == "Color3" then o:SetAttribute(a, remap(v)) end
		end
	end

	if o:IsA("UIStroke") then
		o.Color = remap(o.Color)
		if o.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			-- text outline: solid black, a bit heavier on headings
			o.Color = BLACK
			o.Transparency = 0
			o.Thickness = heading[o.Parent] and 2.5 or 1.5
			for _, g in o:GetChildren() do if g:IsA("UIGradient") then g.Enabled = false end end
		elseif o.Name == "Border" then
			o.Color = BLACK
			o.Thickness = 3
			for _, g in o:GetChildren() do if g:IsA("UIGradient") then g.Enabled = false end end
		end
	end

	if o:IsA("UIGradient") then
		o.Color = remapSeq(o.Color)
		if o.Name == "Cut" or o.Name == "Shape" then
			-- drop the diagonal cut-corner shape, near-square corners instead
			o.Transparency = NumberSequence.new(0)
			local p = o.Parent
			if p:IsA("GuiObject") then corner(p, isPanel[p] and 8 or 6) end
		end
	end
end

for p in isPanel do
	p.BackgroundTransparency = 0.12 -- the world shows faintly through the panel body
	for _, n in { "GlowPink", "GlowCyan" } do
		local g = p:FindFirstChild(n)
		if g then g.Visible = false end
	end
	local h = p.Header
	local c = HEADERS[p.Name] or HEADERS.Default
	local cut = h:FindFirstChild("Cut")
	if cut then
		cut.Color = ColorSequence.new(c[1], c[2])
		cut.Rotation = 90
	end
	if not h:FindFirstChildOfClass("UIStroke") then blackBorder(h, 3) end
	studs(h, 28, 0.5)
end

for _, o in gui:GetDescendants() do
	if o:IsA("UIStroke") and o.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then corner(o.Parent, 6) end
	if o:IsA("UICorner") and o.CornerRadius.Scale == 0 then
		o.CornerRadius = UDim.new(0, math.clamp(o.CornerRadius.Offset, 6, 8))
	end
	if o.Name == "Stripes" and o:IsA("Frame") then
		-- diagonal stripes -> studs
		o.Visible = false
		local holder = o.Parent
		if holder:IsA("GuiObject") and not holder:FindFirstChild("Studs") then studs(holder, 28, 0.5) end
	end
	-- outline button fills that have no border yet (skip unit slots: they have a rarity stroke)
	if (o.Name == "Fill" or o.Name:match("^Look_")) and o:IsA("Frame") and not o:FindFirstChildOfClass("UIStroke")
		and not o.Parent:FindFirstChildOfClass("UIStroke") then
		blackBorder(o, 3)
	end
end

-- buttons: icon colour fills the whole button, studs on top
for _, fill in gui:GetDescendants() do
	if (fill.Name == "Fill" or fill.Name:match("^Look_")) and fill:IsA("Frame") and fill.Parent:IsA("TextButton") then
		local icon = fill.Parent:FindFirstChild("Icon")
		local iconFill = icon and icon:FindFirstChild("Fill")
		local cut = fill:FindFirstChild("Cut")
		if fill.Name == "Fill" and iconFill and iconFill:IsA("UIGradient") and cut then
			cut.Color = iconFill.Color
			cut.Rotation = 90
			if not icon:FindFirstChildOfClass("UIStroke") then blackBorder(icon, 2) end
		end
		if not fill:FindFirstChild("Studs") then studs(fill, 24, 0.5) end
	end
end

-- menu close buttons become a wide "<- BACK" button
for _, b in gui:GetDescendants() do
	local label = b:IsA("TextButton") and b.Name == "Close" and b.Parent.Name == "Header" and b:FindFirstChild("Label")
	if label then
		local ar = b:FindFirstChildOfClass("UIAspectRatioConstraint")
		if ar then ar.AspectRatio = 2.6 end
		b.Size = UDim2.fromScale(0.16, b.Size.Y.Scale)
		label.Text = "BACK"
		label.FontFace = FONT
		local pad = label:FindFirstChildOfClass("UIPadding") or Instance.new("UIPadding", label)
		pad.PaddingLeft = UDim.new(0.36, 0)
		pad.PaddingRight = UDim.new(0.06, 0)
		local arrow = Instance.new("ImageLabel")
		arrow.Name = "Arrow"
		arrow.Image = AssetIds.Theme.BackArrow
		arrow.BackgroundTransparency = 1
		arrow.AnchorPoint = Vector2.new(0, 0.5)
		arrow.Position = UDim2.fromScale(0.08, 0.5)
		arrow.Size = UDim2.fromScale(0.6, 0.6)
		arrow.ZIndex = label.ZIndex
		arrow.Active = false
		local square = Instance.new("UIAspectRatioConstraint")
		square.DominantAxis = Enum.DominantAxis.Height
		square.Parent = arrow
		arrow.Parent = b
		-- the wider button needs room next to the inventory search box
		local search = b.Parent:FindFirstChild("Search")
		if search then
			search.Position = UDim2.new(0.81, 0, search.Position.Y.Scale, search.Position.Y.Offset)
			search.Size = UDim2.new(0.27, 0, search.Size.Y.Scale, search.Size.Y.Offset)
		end
	end
end

-- HUD currencies: a glossy outlined pill per currency with the big icon overlapping its
-- left end and the amount in bold white. MainHUD colours each pill with its currency's colour.
local currencies = gui.HUD.Currencies
local rows = currencies:GetChildren()
table.insert(rows, gui.Templates:FindFirstChild("CurrencyRow"))
for _, row in rows do
	local icon, value = row:FindFirstChild("Icon"), row:FindFirstChild("Value")
	if row:IsA("Frame") and icon and value and not row:FindFirstChild("Pill") then
		row.BackgroundTransparency = 1
		for _, s in row:GetChildren() do if s:IsA("UIStroke") then s.Enabled = false end end
		local name = row:FindFirstChild("CurrencyName")
		if name then name.Visible = false end

		local pill = Instance.new("Frame")
		pill.Name = "Pill"
		pill.BackgroundColor3 = rgb(255, 210, 70) -- MainHUD sets the real colour
		pill.BorderSizePixel = 0
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.fromScale(1, 0.5)
		pill.Size = UDim2.fromScale(0.9, 0.78)
		pill.ZIndex = row.ZIndex
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = pill
		local shade = Instance.new("UIGradient") -- currency colour on top, darker below
		shade.Rotation = 90
		shade.Color = ColorSequence.new(rgb(255, 255, 255), rgb(120, 120, 120))
		shade.Parent = pill
		blackBorder(pill, 3)
		local shine = Instance.new("Frame") -- glossy band across the top
		shine.Name = "Shine"
		shine.BackgroundColor3 = rgb(255, 255, 255)
		shine.BackgroundTransparency = 0.72
		shine.BorderSizePixel = 0
		shine.Position = UDim2.fromScale(0.04, 0.08)
		shine.Size = UDim2.fromScale(0.92, 0.36)
		shine.ZIndex = row.ZIndex
		local shineRound = Instance.new("UICorner")
		shineRound.CornerRadius = UDim.new(0.5, 0)
		shineRound.Parent = shine
		shine.Parent = pill
		pill.Parent = row
		studs(pill, 22, 0.75)
		local studTex = pill:FindFirstChild("Studs")
		if studTex then studTex:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0) end

		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0, 0.5)
		icon.Size = UDim2.fromScale(1, 1.25)
		local square = icon:FindFirstChildOfClass("UIAspectRatioConstraint")
		if square then
			square.AspectRatio = 1
			square.DominantAxis = Enum.DominantAxis.Height
		end
		value.AnchorPoint = Vector2.new(0, 0.5)
		value.Position = UDim2.fromScale(0.28, 0.5)
		value.Size = UDim2.fromScale(0.66, 0.7)
		value.TextXAlignment = Enum.TextXAlignment.Left
		value.TextColor3 = rgb(255, 255, 255)
		local limit = value:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then limit.MaxTextSize = 34 end
		local stroke = value:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Thickness = 3 end
	end
end
currencies.Size = UDim2.fromScale(0.17, 0.22)
local listCap = currencies:FindFirstChildOfClass("UISizeConstraint")
if listCap then listCap.MaxSize = Vector2.new(300, 210) end

-- HUD nav: a 2 x 2 grid of boxless tiles, the icon picture (MainHUD) with its label under it
local nav = gui.HUD.Nav
nav.Size = UDim2.fromScale(0.17, 0.42)
local navCap = nav:FindFirstChildOfClass("UISizeConstraint")
if navCap then navCap.MaxSize = Vector2.new(280, 350) end
local navShape = nav:FindFirstChildOfClass("UIAspectRatioConstraint") or Instance.new("UIAspectRatioConstraint")
navShape.AspectRatio = 0.85 -- tiles a little taller than wide: icon + label
navShape.Parent = nav
local navList = nav:FindFirstChildOfClass("UIListLayout")
if navList then
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -6, 0.5, -6)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.FillDirectionMaxCells = 2
	grid.SortOrder = navList.SortOrder
	navList:Destroy()
	grid.Parent = nav
end
for _, b in nav:GetChildren() do
	local icon, label = b:FindFirstChild("Icon"), b:FindFirstChild("Label")
	if b:IsA("TextButton") and icon and label then
		-- the hover pop (ReactScale) stays; the box and its white hover flash go
		for _, n in { "Fill", "Hover" } do
			local f = b:FindFirstChild(n)
			if f then f.Visible = false end
		end
		-- a square 0.9x the tile's width at the top (sized off the width: an aspect-ratio
		-- constraint would cap it at the tile's height)
		local square = icon:FindFirstChildOfClass("UIAspectRatioConstraint")
		if square then square:Destroy() end
		icon.SizeConstraint = Enum.SizeConstraint.RelativeXX
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.fromScale(0.5, 0)
		icon.Size = UDim2.fromScale(0.9, 0.9)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.fromScale(0.5, 1)
		label.Size = UDim2.fromScale(1.1, 0.24)
		label.TextXAlignment = Enum.TextXAlignment.Center
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Thickness = 3 end
	end
end

-- HUD layout: unit slots in a row at the bottom centre, the currencies in a row just above
-- them, every menu button (nav grid + inventory) down the left side
local function row(frame, gap)
	local list = frame:FindFirstChildOfClass("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(gap, 0)
end
local function keepShape(frame, ratio)
	local shape = frame:FindFirstChildOfClass("UIAspectRatioConstraint") or Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = ratio
	shape.Parent = frame
end

local units = gui.HUD.Units -- "UNITS" caption + Slot1..3, each slot keeping its old size
units.AnchorPoint = Vector2.new(0.5, 1)
units.Position = UDim2.fromScale(0.5, 0.985)
units.Size = UDim2.fromScale(0.46, 0.15)
units:FindFirstChildOfClass("UISizeConstraint").MaxSize = Vector2.new(720, 135)
keepShape(units, 5.47)
row(units, 0.0133)
units.Header.Size = UDim2.fromScale(0.12, 1)
for i = 1, 3 do units["Slot" .. i].Size = UDim2.fromScale(0.28, 1) end

currencies.AnchorPoint = Vector2.new(0.5, 1)
currencies.Position = UDim2.fromScale(0.5, 0.823)
currencies.Size = UDim2.fromScale(0.56, 0.065)
if listCap then listCap.MaxSize = Vector2.new(840, 56) end
keepShape(currencies, 15.2)
row(currencies, 0.035)
for _, r in currencies:GetChildren() do
	if r:IsA("Frame") then r.Size = UDim2.fromScale(0.31, 1) end
end
local template = gui.Templates:FindFirstChild("CurrencyRow")
if template then template.Size = UDim2.fromScale(0.31, 1) end

local invButton = gui.HUD.InventoryButton -- under the nav grid
invButton.AnchorPoint = Vector2.new(0, 0)
invButton.Position = UDim2.fromScale(0.012, 0.68)

-- inventory tab row: a wider storage counter so "COSMETICS 0 / 50" fits on one line
-- (keep TextWrapped on: turning it off also turns TextScaled off)
local tabRow = gui.InventoryMenu.Content.TabRow
tabRow.Tabs.Size = UDim2.fromScale(0.47, 1)
tabRow.Capacity.Position = UDim2.fromScale(0.69, 0.5)
tabRow.Capacity.Size = UDim2.fromScale(0.21, 0.8)
tabRow.Expand.Position = UDim2.fromScale(0.81, 0.5)
tabRow.Expand.Size = UDim2.fromScale(0.11, 0.8)
tabRow.Sort.Size = UDim2.fromScale(0.18, 0.8)
tabRow.SortOptions.Size = UDim2.new(0.18, 0, 0, 148)

if rec then CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit) end
print("Studs UI theme applied (backup: ServerStorage.GameMenus_NeonBackup)")
