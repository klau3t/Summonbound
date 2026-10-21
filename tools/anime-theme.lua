-- Studio Command Bar helper (NOT a project script).
-- Restyles StarterGui.GameMenus into a Roblox-anime look: dark panels with orange/red
-- neon accents, rounded corners, thick black outlines, 3D button lips, a quiet halftone
-- panel background, Builder Sans lettering with a light black outline.
-- Only looks change; every name the menu scripts use stays. Undo with Ctrl+Z.
--
-- Re-running: an already themed GUI is first reset from ServerStorage.GameMenus_NeonBackup
-- (so tweak REMAP below and run again). A fresh / re-imported GUI becomes the new backup.
-- Manual Studio edits made to the themed GUI are lost on a re-run.

local CHS = game:GetService("ChangeHistoryService")
local AssetIds = require(game.ReplicatedStorage.AssetIds:Clone()) -- clone: Studio caches the module, skip stale ids
local rec = CHS:TryBeginRecording("Anime UI theme")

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

-- original Neon Shonen colour -> anime colour
local REMAP = {
	["27,33,84"] = rgb(40, 34, 46),    -- panel top
	["22,15,61"] = rgb(24, 21, 30),    -- panel mid / Bg
	["42,13,68"] = rgb(36, 18, 24),    -- panel bottom
	["29,25,80"] = rgb(46, 40, 54),    -- rows
	["20,15,56"] = rgb(32, 28, 38),
	["18,12,51"] = rgb(16, 14, 20),    -- deep wells
	["20,15,53"] = rgb(16, 14, 20),
	["32,24,74"] = rgb(52, 45, 60),    -- dark tabs
	["59,7,80"] = rgb(44, 20, 26),
	["159,168,255"] = rgb(255, 205, 165), -- sub text
	["207,212,255"] = rgb(255, 228, 205), -- pale text
	["255,61,242"] = rgb(255, 64, 88),    -- pink -> neon red
	["57,243,255"] = rgb(255, 184, 36),   -- cyan -> neon amber
	["122,92,255"] = rgb(255, 92, 40),    -- violet -> neon orange
}
local HEADER = ColorSequence.new(rgb(255, 156, 30), rgb(232, 36, 52))

-- one friendly family everywhere, weight sets the hierarchy
local SANS = "rbxasset://fonts/families/BuilderSans.json"
local HEADING = Font.new(SANS, Enum.FontWeight.ExtraBold)
local BOLD = Font.new(SANS, Enum.FontWeight.Bold)
local BODY = Font.new(SANS, Enum.FontWeight.Medium)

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

local function texture(parent, name, image, props)
	local t = Instance.new("ImageLabel")
	t.Name = name
	t.Image = image
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Active = false
	for k, v in props do t[k] = v end
	corner(t, 18)
	t.Parent = parent
end

local isPanel = {}
for _, p in gui:GetChildren() do
	if p:IsA("Frame") and p:FindFirstChild("Header") then isPanel[p] = true end
end

for i, o in gui:GetDescendants() do
	if i % 400 == 0 then task.wait() end

	if o:IsA("GuiObject") then
		o.BackgroundColor3 = remap(o.BackgroundColor3)
	end

	if o:IsA("TextLabel") or o:IsA("TextBox") or o:IsA("TextButton") then
		o.TextColor3 = remap(o.TextColor3)
		if o.Text == "✕" then o.Text = "X" end -- the ✕ glyph renders as a box in these fonts
		local fam = o.FontFace.Family
		if o.Text == "X" and o.Parent.Name == "Close" then
			o.FontFace = HEADING
		elseif o.Text:find("[\128-\255]") and utf8.len(o.Text) <= 2 then
			-- lone icon glyphs like ♥ / ◎: keep the font that has them
		elseif fam:find("Bangers") then
			o.FontFace = HEADING
		elseif o.FontFace.Weight.Value >= Enum.FontWeight.Bold.Value then
			o.FontFace = BOLD
		else
			o.FontFace = BODY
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
			-- text outline: solid black, chunkier on headings
			o.Color = BLACK
			o.Transparency = 0
			local p = o.Parent
			local heading = p:IsA("TextLabel") and p.FontFace.Weight == Enum.FontWeight.ExtraBold
			o.Thickness = heading and 2.5 or 1.5
			for _, g in o:GetChildren() do if g:IsA("UIGradient") then g.Enabled = false end end
		elseif o.Name == "Border" then
			o.Color = BLACK
			o.Thickness = math.max(o.Thickness, 4)
			o.LineJoinMode = Enum.LineJoinMode.Round
			for _, g in o:GetChildren() do if g:IsA("UIGradient") then g.Enabled = false end end
		end
	end

	if o:IsA("UIGradient") then
		o.Color = remapSeq(o.Color)
		if o.Name == "Cut" or o.Name == "Shape" then
			-- drop the diagonal cut-corner shape, round the corners instead
			o.Transparency = NumberSequence.new(0)
			local p = o.Parent
			if p:IsA("GuiObject") then corner(p, isPanel[p] and 18 or 10) end
			if p.Name == "Header" then o.Color = HEADER end
		end
	end
end

for p in isPanel do
	for _, n in { "GlowPink", "GlowCyan" } do
		local g = p:FindFirstChild(n)
		if g then g.Visible = false end
	end
	-- quiet manga screentone behind the content (glows used ZIndex 10)
	texture(p, "Halftone", AssetIds.Theme.Halftone, {
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(40, 40),
		ImageTransparency = 0.92, ZIndex = 10,
	})
	texture(p, "HalftoneFade", AssetIds.Theme.HalftoneFade, {
		ScaleType = Enum.ScaleType.Stretch, ImageColor3 = rgb(255, 120, 40),
		ImageTransparency = 0.85, ZIndex = 10,
	})
	local h = p.Header
	if not h:FindFirstChildOfClass("UIStroke") then blackBorder(h, 4) end
	for _, n in { "Stripes", "Shine" } do
		local f = h:FindFirstChild(n)
		if f then corner(f, 10) end
	end
end

for _, o in gui:GetDescendants() do
	if o:IsA("UIStroke") and o.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then corner(o.Parent, 10) end
	if o:IsA("UICorner") and o.CornerRadius.Scale == 0 and o.CornerRadius.Offset < 10 then
		o.CornerRadius = UDim.new(0, 10)
	end
	-- outline button fills that have no border yet (skip unit slots: they have a rarity stroke)
	if o.Name == "Fill" and o:IsA("Frame") and not o:FindFirstChildOfClass("UIStroke")
		and not o.Parent:FindFirstChildOfClass("UIStroke") then
		blackBorder(o, 3.5)
	end
end

-- 3D lip: a darker, outlined slab of the button's own colour peeking out underneath
for _, fill in gui:GetDescendants() do
	if fill.Name == "Fill" and fill:IsA("Frame") and fill.Parent:IsA("TextButton")
		and fill:FindFirstChildOfClass("UIStroke") and not fill.Parent:FindFirstChild("Lip") then
		local base = fill.BackgroundColor3
		local grad = fill:FindFirstChildOfClass("UIGradient")
		if grad and grad.Enabled then
			local k = grad.Color.Keypoints
			base = k[#k].Value
		end
		local h, s, v = base:ToHSV()
		local lip = Instance.new("Frame")
		lip.Name = "Lip"
		lip.BackgroundColor3 = Color3.fromHSV(h, math.min(1, s * 1.1), v * 0.45)
		lip.BorderSizePixel = 0
		lip.AnchorPoint = fill.AnchorPoint
		lip.Size = fill.Size
		lip.Position = fill.Position + UDim2.fromOffset(0, 6)
		lip.ZIndex = fill.ZIndex - 1
		lip.Active = false
		corner(lip, 10)
		blackBorder(lip, 3.5)
		lip.Parent = fill.Parent
	end
end

if rec then CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit) end
print("Anime UI theme applied (backup: ServerStorage.GameMenus_NeonBackup)")
