--[[
	SummonReveal  -  ModuleScript  (GameMenus/Menus)

	CS:GO-style case-opening animation for summons.

	Plays ONE reel per rolled unit (capped), then a results grid.

	REACTIVE REEL
	  * Cards near the marker grow and rise; the nearest card is drawn on top.
	  * The marker and the reel's background glow take the color of the card
	    currently under the marker.
	  * A quiet tick plays as each card passes the marker.
	  * Cards have rarity-colored gradients, a gloss sheen and the constant
	    gradient outline from MenuConfig.RarityOutline.

	LANDING
	  * The landed card pops, the reel flashes (and shakes / rings out for
	    higher rarities), and a rarity-specific sound plays
	    (ReplicatedStorage/SummonSoundConfig).
	  * The unit's 3D model appears for half a second in a ViewportFrame.
	    Models come from ReplicatedStorage/UnitPreviews, which
	    ServerScriptService/UnitPreviewServer fills from ServerStorage/UnitModels.
	    Units without a model show their name instead.

	Public API:
		SummonReveal.play(ctx, unitTemplates, onDone)
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local SoundConfig = require(ReplicatedStorage:WaitForChild("SummonSoundConfig"))

local SummonReveal = {}

-- ---------------------------------------------------------------
-- TUNING
-- ---------------------------------------------------------------
local FILLER_LEFT   = 40
local FILLER_RIGHT  = 8
local CARD_W        = 130
local CARD_H        = 180
local CARD_GAP      = 12
local REEL_H        = CARD_H + 70
local SCROLL_TIME   = 2.8
local PAUSE_BETWEEN = 0.25
local MODEL_TIME    = 0.5       -- how long the unit model is shown

local MAX_REELS_TO_ANIMATE = 6

local RANK = {
	Common = 1, Uncommon = 2, Rare = 3, Epic = 4,
	Legendary = 5, Mythical = 6, Mythic = 6, Uber = 7, Unknown = 8,
}

-- ---------------------------------------------------------------
-- STATE
-- ---------------------------------------------------------------
local gui
local currentSession

-- ---------------------------------------------------------------
-- SOUND
-- ---------------------------------------------------------------
local lastTick = 0

local function playSound(id, volume, pitch)
	if type(id) ~= "string" or id == "" then return end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.5
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundService
	s:Play()
	s.Ended:Connect(function() s:Destroy() end)
	Debris:AddItem(s, 6)
end

local function playTick()
	local now = os.clock()
	if now - lastTick < 0.05 then return end
	lastTick = now
	local t = SoundConfig.Tick
	playSound(t.Id, t.Volume, (t.Pitch or 1) * (0.95 + math.random() * 0.1))
end

local function playRevealSound(rarity)
	local def = SoundConfig.Default
	local cfg = SoundConfig.Reveal[rarity] or {}
	local id = cfg.Id or def.Id
	local volume = cfg.Volume or def.Volume
	local pitch = cfg.Pitch or def.Pitch
	local layers = cfg.Layers or def.Layers
	local step = cfg.Step or def.Step
	for i = 1, layers do
		task.delay((i - 1) * 0.07, function()
			playSound(id, volume, pitch * (step ^ (i - 1)))
		end)
	end
end

-- ---------------------------------------------------------------
-- COLOR / OUTLINE HELPERS
-- ---------------------------------------------------------------
local function buildSequence(colors)
	local n = #colors
	if n == 1 then return ColorSequence.new(colors[1]) end
	local keys = {}
	for i, c in ipairs(colors) do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
	end
	return ColorSequence.new(keys)
end

local function glowColor(ctx, rarity)
	local map = ctx.config and ctx.config.RarityOutline
	local colors = map and rarity and map[rarity]
	if colors and #colors > 0 then return colors[1] end
	return (rarity and ctx.rarityColor(rarity)) or Color3.fromRGB(200, 200, 210)
end

-- Permanent gradient outline. Returns a label color for the rarity.
local function addRarityOutline(ctx, card, rarity)
	local theme = ctx.theme
	local stroke = theme.new("UIStroke", {
		Name = "RarityStroke",
		Color = Color3.new(1, 1, 1),
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 0,
	}, card)

	local map = ctx.config and ctx.config.RarityOutline
	local colors = map and rarity and map[rarity]
	if colors and #colors > 0 then
		local g = Instance.new("UIGradient")
		g.Color = buildSequence(colors)
		g.Rotation = (#colors <= 2) and 90 or 45
		g.Parent = stroke
		return (#colors <= 2) and colors[1] or Color3.new(1, 1, 1)
	end
	local fallback = (rarity and ctx.rarityColor(rarity)) or theme.Colors.Stroke
	stroke.Color = fallback
	return fallback
end

-- ---------------------------------------------------------------
-- UNIT MODEL PREVIEW  (ViewportFrame)
-- ---------------------------------------------------------------
-- Returns viewport, aim(angle) or nil when the unit has no preview model.
local function buildViewport(name)
	local folder = ReplicatedStorage:FindFirstChild("UnitPreviews")
	local src = folder and folder:FindFirstChild(name)
	if not (src and src:IsA("Model")) then return nil end

	local model = src:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Humanoid") or d:IsA("BaseScript") then
			d:Destroy()
		end
	end

	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(190, 190, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.5, -1, -0.8)
	vp.ImageTransparency = 1

	local cam = Instance.new("Camera")
	cam.FieldOfView = 35
	vp.CurrentCamera = cam
	cam.Parent = vp
	model.Parent = vp

	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local front = cf.LookVector
	local dist = (size.Y / 2 * 1.2) / math.tan(math.rad(cam.FieldOfView / 2)) + size.Z / 2

	local function aim(angle)
		local dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(front)
		cam.CFrame = CFrame.lookAt(center + dir * dist + Vector3.new(0, size.Y * 0.06, 0), center)
	end
	aim(0)

	return vp, aim
end

-- Shows the unit model (or its name) for MODEL_TIME seconds, blocking.
local function showModel(ctx, template, color, rank)
	local theme = ctx.theme
	local C = theme.Colors

	local holder = theme.new("Frame", {
		Name = "ModelReveal",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(340, 430),
		ZIndex = 530,
	}, gui)
	local scale = theme.new("UIScale", { Scale = 0.55 }, holder)

	local halo = theme.new("Frame", {
		BackgroundColor3 = color,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.85),
		ZIndex = 530,
	}, holder)
	theme.new("UICorner", { CornerRadius = UDim.new(1, 0) }, halo)

	local vp, aim = buildViewport(tostring(template.Name))
	local nameLabel
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
		vp.ZIndex = 531
		vp.Parent = holder
	else
		nameLabel = theme.label(holder, tostring(template.Name or "?"), {
			Size = UDim2.fromScale(1, 0.3),
			Position = UDim2.fromScale(0, 0.35),
			TextColor3 = color,
			TextTransparency = 1,
			TextStrokeTransparency = 1,
			Font = Enum.Font.GothamBlack,
			TextWrapped = true,
			ZIndex = 531,
		}, 54)
	end

	local appear = 0.12
	local outT = 0.1
	TweenService:Create(scale, TweenInfo.new(appear, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(halo, TweenInfo.new(appear), { BackgroundTransparency = 0.7 }):Play()
	if vp then
		TweenService:Create(vp, TweenInfo.new(appear), { ImageTransparency = 0 }):Play()
	else
		TweenService:Create(nameLabel, TweenInfo.new(appear), { TextTransparency = 0 }):Play()
	end

	-- gentle turn while it is visible
	local startT = os.clock()
	local conn
	if aim then
		conn = RunService.RenderStepped:Connect(function()
			local a = math.clamp((os.clock() - startT) / MODEL_TIME, 0, 1)
			aim(-0.6 + 1.2 * a)
		end)
	end

	task.wait(MODEL_TIME - outT)

	TweenService:Create(scale, TweenInfo.new(outT), { Scale = 1.12 }):Play()
	TweenService:Create(halo, TweenInfo.new(outT), { BackgroundTransparency = 1 }):Play()
	if vp then
		TweenService:Create(vp, TweenInfo.new(outT), { ImageTransparency = 1 }):Play()
	else
		TweenService:Create(nameLabel, TweenInfo.new(outT), { TextTransparency = 1 }):Play()
	end
	task.wait(outT)

	if conn then conn:Disconnect() end
	holder:Destroy()
end

-- ---------------------------------------------------------------
-- BUILD OVERLAY (once)
-- ---------------------------------------------------------------
local function edgeFade(theme, parent, leftSide)
	local f = theme.new("Frame", {
		BackgroundColor3 = theme.Colors.Bg,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(leftSide and 0 or 1, 0),
		Position = UDim2.fromScale(leftSide and 0 or 1, 0),
		Size = UDim2.new(0.22, 0, 1, 0),
		ZIndex = 508,
		Active = false,
	}, parent)
	theme.new("UIGradient", {
		Rotation = leftSide and 0 or 180,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, f)
end

local function buildOnce(ctx)
	if gui then return end
	local theme = ctx.theme
	local C = theme.Colors

	gui = theme.new("Frame", {
		Name = "SummonReveal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Ink or Color3.new(0, 0, 0),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 500,
	}, ctx.screen)

	-- white manga speed lines rushing at the reel (spun slowly while open)
	SummonReveal._speed = theme.sunburst(gui, {
		lines = true,
		color = Color3.new(1, 1, 1),
		transparency = 0.55,
		position = UDim2.fromScale(0.5, 0.42),
		size = UDim2.fromScale(1.5, 1.5),
		zIndex = 500,
	})

	-- big yellow comic header with an ink outline and drop shadow
	local headerWrap, headerLabel, headerShade = theme.titleText(gui, "SUMMONING...", {
		name = "Header",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.fromScale(0.5, 0.05),
		size = UDim2.fromScale(0.6, 0.09),
		rotation = -2,
		color = C.Hot,
		depth = 5,
		maxSize = 64,
		zIndex = 501,
	})
	SummonReveal._header = headerLabel
	RunService.RenderStepped:Connect(function(dt)
		if gui.Visible and SummonReveal._speed then
			SummonReveal._speed.Rotation = (SummonReveal._speed.Rotation + dt * 8) % 360
		end
	end)
	-- keep the drop shadow's text in step with the header
	headerLabel:GetPropertyChangedSignal("Text"):Connect(function()
		headerShade.Text = headerLabel.Text
	end)

	local reelFrame = theme.new("Frame", {
		Name = "ReelFrame",
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.new(1, 0, 0, REEL_H),
		ClipsDescendants = true,
		ZIndex = 501,
	}, gui)
	theme.outline(reelFrame, 3)

	-- background glow that takes on the color of the card under the marker
	local glow = theme.new("Frame", {
		Name = "Glow",
		BackgroundColor3 = C.Accent,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 501,
		Active = false,
	}, reelFrame)
	theme.new("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, glow)

	local reel = theme.new("Frame", {
		Name = "Reel",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ZIndex = 502,
	}, reelFrame)

	edgeFade(theme, reelFrame, true)
	edgeFade(theme, reelFrame, false)

	-- marker: red line with an ink edge + inked triangles
	local marker = theme.new("Frame", {
		Name = "Marker",
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 4, 1, 0),
		ZIndex = 510,
	}, reelFrame)
	theme.new("UIStroke", {
		Color = C.Ink, Thickness = 1.5, Transparency = 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, marker)
	local topTri = theme.label(reelFrame, "▼", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(38, 26),
		TextColor3 = C.Accent,
		ZIndex = 511,
	}, 26)
	local botTri = theme.label(reelFrame, "▲", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(38, 26),
		TextColor3 = C.Accent,
		ZIndex = 511,
	}, 26)
	topTri:SetAttribute("InkAlways", true)
	botTri:SetAttribute("InkAlways", true)
	theme.refreshInk(topTri)
	theme.refreshInk(botTri)

	SummonReveal._progress = theme.label(gui, "", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.4, 0.05),
		TextColor3 = Color3.new(1, 1, 1),
		Font = theme.Fonts.Title,
	}, 22)

	SummonReveal._skipBtn = theme.button(gui, "SKIP  ▶", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.94),
		Size = UDim2.fromScale(0.14, 0.06),
		BackgroundColor3 = C.Accent2,
		ZIndex = 600,
	}, 24)

	local results = theme.new("Frame", {
		Name = "Results",
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.85, 0.8),
		Visible = false,
		ZIndex = 550,
	}, gui)
	theme.sharpCorner(results)
	theme.outline(results, 4)
	theme.shadow(results, 10)
	local resultDots = theme.halftone(results, { fade = true, corner = "BR", size = 300, transparency = 0.8 })
	if resultDots then resultDots.ZIndex = 550 end

	-- tilted red comic title in a yellow burst
	theme.burst(results, {
		name = "TitleBurst",
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.03),
		size = UDim2.fromScale(0.3, 0.16),
		rotation = -2,
		aspect = 2.6,
		zIndex = 551,
	})
	theme.titleText(results, "RESULTS", {
		name = "Title",
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.035),
		size = UDim2.fromScale(0.3, 0.09),
		rotation = -3,
		color = C.Accent,
		depth = 5,
		maxSize = 56,
		zIndex = 553,
	})

	local grid = theme.scroller(results, {
		Position = UDim2.fromScale(0.04, 0.12),
		Size = UDim2.fromScale(0.92, 0.76),
	}, true)
	theme.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(110, 140),
		CellPadding = UDim2.fromOffset(14, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local continueBtn = theme.button(results, "CONTINUE", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = UDim2.fromScale(0.4, 0.09),
		BackgroundColor3 = C.Green,
		ZIndex = 560,
		Shadow = 5,
	}, 28)

	SummonReveal._reel      = reel
	SummonReveal._reelFrame = reelFrame
	SummonReveal._glow      = glow
	SummonReveal._marker    = marker
	SummonReveal._tris      = { topTri, botTri }
	SummonReveal._results   = results
	SummonReveal._grid      = grid
	SummonReveal._continue  = continueBtn
end

-- ---------------------------------------------------------------
-- CARD BUILDERS
-- ---------------------------------------------------------------
-- Manga card dressing: ink rim outside the rarity outline, hard shadow,
-- rarity-tinted screentone.
local function inkCard(theme, card, col)
	local INK = theme.Colors.Ink
	local rim = theme.new("Frame", { Name = "InkRim", BackgroundTransparency = 1, ZIndex = card.ZIndex })
	theme.new("UIStroke", {
		Color = INK, Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
	}, rim)
	theme.deco(card, rim, { l = -3, t = -3, r = 3, b = 3 })
	theme.shadow(card, 5, INK, 5)
	local dots = theme.halftone(card, { color = col, tile = 18, transparency = 0.55 })
	if dots then dots.ZIndex = card.ZIndex end
end
-- Returns the card and a record the reactive loop animates.
local function makeReelCard(ctx, template, index, parentReel)
	local theme = ctx.theme
	local C = theme.Colors
	local col = glowColor(ctx, template.Rarity)

	local card = theme.new("Frame", {
		Name = "Card",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5), -- scale grows from the card's center
		Size = UDim2.new(0, CARD_W, 0, CARD_H),
		Position = UDim2.new(0, index * (CARD_W + CARD_GAP) + CARD_W / 2, 0.5, 0),
		ZIndex = 503,
	}, parentReel)
	theme.sharpCorner(card)
	theme.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(col:Lerp(C.Panel, 0.55), C.Bg),
	}, card)
	local scale = theme.new("UIScale", { Scale = 1 }, card)

	local rarityCol = addRarityOutline(ctx, card, template.Rarity)
	inkCard(theme, card, col)

	local hasIcon = type(template.Icon) == "string" and template.Icon ~= ""
	local portrait = theme.new("ImageLabel", {
		BackgroundColor3 = col:Lerp(C.Bg, 0.7),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Image = hasIcon and template.Icon or "",
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.07, 0.06),
		Size = UDim2.fromScale(0.86, 0.6),
		ZIndex = 504,
	}, card)
	theme.sharpCorner(portrait)
	theme.outline(portrait, 2)

	if not hasIcon then
		theme.label(portrait, string.sub(tostring(template.Name or "?"), 1, 1), {
			Size = UDim2.fromScale(1, 1),
			TextColor3 = col,
			Font = Enum.Font.GothamBlack,
			ZIndex = 505,
		}, 64)
	end

	theme.label(card, tostring(template.Name or "?"), {
		Position = UDim2.fromScale(0.05, 0.69),
		Size = UDim2.fromScale(0.9, 0.15),
		TextWrapped = true,
		Font = Enum.Font.GothamBlack,
		ZIndex = 505,
	}, 14)
	theme.label(card, string.upper(tostring(template.Rarity or "?")), {
		Position = UDim2.fromScale(0.05, 0.86),
		Size = UDim2.fromScale(0.9, 0.1),
		TextColor3 = rarityCol,
		Font = Enum.Font.GothamBold,
		ZIndex = 505,
	}, 11)

	-- gloss sheen across the top half
	local gloss = theme.new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0.5),
		ZIndex = 506,
		Active = false,
	}, card)
	theme.sharpCorner(gloss)
	theme.new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.82),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, gloss)

	return { card = card, scale = scale, glow = col, rarity = template.Rarity, template = template }
end

local function makeResultCard(ctx, template, layoutOrder)
	local theme = ctx.theme
	local C = theme.Colors
	local col = glowColor(ctx, template.Rarity)

	local card = theme.new("Frame", {
		Name = "ResultCard",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		LayoutOrder = layoutOrder,
	}, SummonReveal._grid)
	theme.sharpCorner(card)
	theme.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(col:Lerp(C.Panel, 0.55), C.Bg),
	}, card)

	local rarityCol = addRarityOutline(ctx, card, template.Rarity)
	inkCard(theme, card, col)

	local hasIcon = type(template.Icon) == "string" and template.Icon ~= ""
	local portrait = theme.new("ImageLabel", {
		BackgroundColor3 = col:Lerp(C.Bg, 0.7),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Image = hasIcon and template.Icon or "",
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.08, 0.06),
		Size = UDim2.fromScale(0.84, 0.6),
		ZIndex = 551,
	}, card)
	theme.sharpCorner(portrait)
	theme.outline(portrait, 2)

	if not hasIcon then
		theme.label(portrait, string.sub(tostring(template.Name or "?"), 1, 1), {
			Size = UDim2.fromScale(1, 1),
			TextColor3 = col,
			Font = Enum.Font.GothamBlack,
		}, 44)
	end

	theme.label(card, tostring(template.Name or "?"), {
		Position = UDim2.fromScale(0.05, 0.68),
		Size = UDim2.fromScale(0.9, 0.16),
		TextWrapped = true,
		Font = Enum.Font.GothamBlack,
	}, 13)
	theme.label(card, string.upper(tostring(template.Rarity or "?")), {
		Position = UDim2.fromScale(0.05, 0.85),
		Size = UDim2.fromScale(0.9, 0.11),
		TextColor3 = rarityCol,
		Font = Enum.Font.GothamBold,
	}, 10)

	-- pop in, staggered
	local s = theme.new("UIScale", { Scale = 0 }, card)
	TweenService:Create(s,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, math.min(layoutOrder * 0.025, 0.6)),
		{ Scale = 1 }):Play()

	return card
end

-- ---------------------------------------------------------------
-- CLEANERS
-- ---------------------------------------------------------------
local function clearReel()
	for _, c in ipairs(SummonReveal._reel:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

local function clearResults()
	for _, c in ipairs(SummonReveal._grid:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

-- ---------------------------------------------------------------
-- SINGLE REEL
-- ---------------------------------------------------------------
-- Returns finalX, records, targetIndex
local function buildReelFor(ctx, target, fillerPool)
	clearReel()

	local templates = {}
	for _ = 1, FILLER_LEFT do
		templates[#templates + 1] = fillerPool[math.random(1, #fillerPool)]
	end
	templates[#templates + 1] = target
	local targetIndex = #templates
	for _ = 1, FILLER_RIGHT do
		templates[#templates + 1] = fillerPool[math.random(1, #fillerPool)]
	end

	local records = {}
	for i, t in ipairs(templates) do
		records[i] = makeReelCard(ctx, t, i - 1, SummonReveal._reel)
	end

	local totalW = #templates * (CARD_W + CARD_GAP)
	SummonReveal._reel.Size = UDim2.new(0, totalW, 1, 0)

	local reelFrameW = SummonReveal._reelFrame.AbsoluteSize.X
	if reelFrameW <= 0 then reelFrameW = 900 end
	local targetCenter = (targetIndex - 1) * (CARD_W + CARD_GAP) + CARD_W / 2
	return reelFrameW / 2 - targetCenter, records, targetIndex
end

-- Plays a single reel scroll. Returns outcome ("completed"/"cancelled"), record of the target.
local function playOneReel(ctx, target, fillerPool, cancelState)
	local C = ctx.theme.Colors
	local finalX, records, targetIndex = buildReelFor(ctx, target, fillerPool)

	local reel, reelFrame = SummonReveal._reel, SummonReveal._reelFrame
	local startX = reelFrame.AbsoluteSize.X
	reel.Position = UDim2.new(0, startX, 0, 0)
	SummonReveal._glow.BackgroundColor3 = C.Accent
	SummonReveal._glow.BackgroundTransparency = 0.88

	local tween = TweenService:Create(
		reel,
		TweenInfo.new(SCROLL_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0, finalX, 0, 0) }
	)

	-- reactive loop: grow cards near the marker, tint glow/marker, tick sound
	local nearest = 0
	local reactive = RunService.RenderStepped:Connect(function()
		local reelX = reel.AbsolutePosition.X - reelFrame.AbsolutePosition.X
		local markerX = reelFrame.AbsoluteSize.X / 2
		local bestI, bestD = 1, math.huge
		for i, r in ipairs(records) do
			local cx = reelX + (i - 1) * (CARD_W + CARD_GAP) + CARD_W / 2
			local d = math.abs(cx - markerX)
			if d < bestD then bestI, bestD = i, d end
			local k = math.clamp(1 - d / (CARD_W * 1.6), 0, 1)
			r.scale.Scale = 1 + 0.2 * k * k
		end

		if bestI ~= nearest then
			if records[nearest] then records[nearest].card.ZIndex = 503 end
			nearest = bestI
			records[nearest].card.ZIndex = 520
			playTick()
		end

		local r = records[nearest]
		local k = math.clamp(1 - bestD / CARD_W, 0, 1)
		SummonReveal._glow.BackgroundColor3 = SummonReveal._glow.BackgroundColor3:Lerp(r.glow, 0.25)
		SummonReveal._glow.BackgroundTransparency = 0.88 - 0.25 * k
		SummonReveal._marker.BackgroundColor3 = SummonReveal._marker.BackgroundColor3:Lerp(r.glow:Lerp(C.Hot, 0.4), 0.3)
		for _, tri in ipairs(SummonReveal._tris) do
			tri.TextColor3 = SummonReveal._marker.BackgroundColor3
		end
	end)

	local done = false
	local result = "completed"
	local thread = coroutine.running()

	local function finish(res)
		if done then return end
		done = true
		result = res
		tween:Cancel()
		task.spawn(thread, result)
	end

	tween.Completed:Connect(function() finish("completed") end)
	tween:Play()

	task.spawn(function()
		while not done do
			if cancelState and cancelState.cancelled then
				finish("cancelled")
				return
			end
			task.wait()
		end
	end)

	coroutine.yield()
	reactive:Disconnect()
	return result, records[targetIndex], records
end

-- ---------------------------------------------------------------
-- LANDING: pop, flash, shake, rings, rarity sound, model
-- ---------------------------------------------------------------
local function ring(ctx, color, delay, thickness)
	local theme = ctx.theme
	task.delay(delay, function()
		if not gui then return end
		local f = theme.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(120, 120),
			ZIndex = 525,
		}, gui)
		theme.new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		local st = theme.new("UIStroke", {
			Color = color, Thickness = thickness, Transparency = 0.1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, f)
		local tw = TweenService:Create(f, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(760, 760) })
		TweenService:Create(st, TweenInfo.new(0.55), { Transparency = 1, Thickness = 1 }):Play()
		tw.Completed:Connect(function() f:Destroy() end)
		tw:Play()
	end)
end

local function landing(ctx, rec, template)
	local theme = ctx.theme
	local rank = RANK[template.Rarity] or 1
	local col = rec.glow

	playRevealSound(template.Rarity)

	-- card pop
	rec.card.ZIndex = 540
	TweenService:Create(rec.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1.3 }):Play()

	-- flash over the reel
	local flash = theme.new("Frame", {
		BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.5),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 515,
		Active = false,
	}, SummonReveal._reelFrame)
	local ftw = TweenService:Create(flash, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 })
	ftw.Completed:Connect(function() flash:Destroy() end)
	ftw:Play()

	-- rings for Rare and up (more for higher rarity)
	if rank >= 3 then
		ring(ctx, col, 0, 5)
		if rank >= 5 then ring(ctx, col:Lerp(Color3.new(1, 1, 1), 0.5), 0.12, 3) end
		if rank >= 7 then ring(ctx, col, 0.24, 6) end
	end

	-- shake for Epic and up
	if rank >= 4 then
		task.spawn(function()
			local frame = SummonReveal._reelFrame
			local base = UDim2.fromScale(0.5, 0.42)
			local amp = rank * 1.2
			local t0 = os.clock()
			while os.clock() - t0 < 0.3 do
				local fall = 1 - (os.clock() - t0) / 0.3
				frame.Position = base + UDim2.fromOffset(
					(math.random() - 0.5) * 2 * amp * fall,
					(math.random() - 0.5) * 2 * amp * fall)
				task.wait()
			end
			frame.Position = base
		end)
	end

	showModel(ctx, template, col, rank)
end

-- ---------------------------------------------------------------
-- RESULTS
-- ---------------------------------------------------------------
local function showResults(ctx, templates)
	clearResults()
	for i, t in ipairs(templates) do
		makeResultCard(ctx, t, i)
	end
	SummonReveal._results.Visible = true
	SummonReveal._skipBtn.Visible = false
	SummonReveal._reelFrame.Visible = false
	SummonReveal._header.Visible = false
	SummonReveal._progress.Visible = false
end

-- ---------------------------------------------------------------
-- PUBLIC: play the full reveal
-- ---------------------------------------------------------------
function SummonReveal.play(ctx, templates, onDone)
	buildOnce(ctx)
	if type(templates) ~= "table" or #templates == 0 then
		if onDone then onDone() end
		return
	end

	if ctx.manager and ctx.manager.blurOn then
		ctx.manager.blurOn("reveal")
	end

	if currentSession then
		currentSession.cancelled = true
		task.wait(0.05)
	end

	local session = { cancelled = false, templates = templates }
	currentSession = session

	gui.Visible = true
	SummonReveal._results.Visible = false
	SummonReveal._skipBtn.Visible = true
	SummonReveal._reelFrame.Visible = true
	SummonReveal._header.Visible = true
	SummonReveal._header.Text = "SUMMONING..."
	SummonReveal._progress.Visible = true

	local skipConn
	skipConn = SummonReveal._skipBtn.Activated:Connect(function()
		if currentSession == session then
			session.cancelled = true
		end
	end)

	local tabKey = ctx._lastSummonTab or "Gems"
	local fillerPool = ctx.summonRotation.getCurrentPool(tabKey)
	if #fillerPool == 0 then fillerPool = templates end

	local total = #templates
	local animatedCount = math.min(total, MAX_REELS_TO_ANIMATE)

	for i = 1, animatedCount do
		if session.cancelled then break end
		SummonReveal._progress.Text = i .. " / " .. total
		SummonReveal._header.Text = "SUMMONING  " .. i .. " / " .. total
		local outcome, rec = playOneReel(ctx, templates[i], fillerPool, session)
		if outcome == "cancelled" then break end

		landing(ctx, rec, templates[i])

		if i < animatedCount and not session.cancelled then
			task.wait(PAUSE_BETWEEN)
		end
	end

	skipConn:Disconnect()

	showResults(ctx, templates)

	local conn
	conn = SummonReveal._continue.Activated:Connect(function()
		conn:Disconnect()
		gui.Visible = false
		if ctx.manager and ctx.manager.blurOff then
			ctx.manager.blurOff("reveal")
		end
		clearResults()
		clearReel()
		if currentSession == session then
			currentSession = nil
		end
		if onDone then onDone() end
	end)
end

return SummonReveal
