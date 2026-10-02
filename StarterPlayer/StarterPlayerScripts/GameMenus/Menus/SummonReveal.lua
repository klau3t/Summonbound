--[[
	SummonReveal  -  ModuleScript  (GameMenus/Menus)

	CS:GO-style case-opening animation for summons.

	Plays ONE reel per rolled unit, sequentially, but caps the number of
	animated reels so large summons (x50) don't take minutes. After the
	animated reels finish (or the player presses SKIP), a results grid
	shows every unit that was rolled.

	Card outlines use the constant gradients from MenuConfig.RarityOutline
	(same as inventory cards). Nothing on the cards animates.

	Public API:
		SummonReveal.play(ctx, unitTemplates, onDone)
			unitTemplates : array of unit template tables (in roll order)
			onDone        : optional callback fired after results are closed
]]

local TweenService = game:GetService("TweenService")

local SummonReveal = {}

-- ---------------------------------------------------------------
-- TUNING
-- ---------------------------------------------------------------
local FILLER_LEFT   = 40          -- cards before the target
local FILLER_RIGHT  = 8           -- cards after the target
local CARD_W        = 120
local CARD_H        = 170
local CARD_GAP      = 10
local SCROLL_TIME   = 2.4         -- seconds per reel
local PAUSE_BETWEEN = 0.35        -- seconds between reels

-- Cap on the number of reels actually animated. For rolls larger than
-- this, the remaining units still appear in the results grid, but we
-- skip playing a separate reel for each one.
local MAX_REELS_TO_ANIMATE = 6

-- ---------------------------------------------------------------
-- STATE
-- ---------------------------------------------------------------
local gui                       -- the overlay Frame (built once)
local currentSession            -- active play session, nil when idle

-- ---------------------------------------------------------------
-- CONSTANT RARITY OUTLINE HELPERS  (MenuConfig.RarityOutline)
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

-- Adds a permanent gradient outline to `card`. Returns a label color
-- matching the rarity.
local function addRarityOutline(ctx, card, rarity)
	local theme = ctx.theme
	local C = theme.Colors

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

	local fallback = (rarity and ctx.rarityColor(rarity)) or C.Stroke
	stroke.Color = fallback
	return fallback
end

-- ---------------------------------------------------------------
-- BUILD OVERLAY (once)
-- ---------------------------------------------------------------
local function buildOnce(ctx)
	if gui then return end
	local theme = ctx.theme
	local C = theme.Colors

	gui = theme.new("Frame", {
		Name = "SummonReveal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 500,
	}, ctx.screen)

	-- header text
	SummonReveal._header = theme.label(gui, "SUMMONING...", {
		Position = UDim2.fromScale(0, 0.06),
		Size = UDim2.fromScale(1, 0.06),
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
	}, 26)

	-- reel frame (clips horizontally)
	local reelFrame = theme.new("Frame", {
		Name = "ReelFrame",
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.new(1, 0, 0, CARD_H + 40),
		ClipsDescendants = true,
		ZIndex = 501,
	}, gui)
	theme.outline(reelFrame, 3)

	local reel = theme.new("Frame", {
		Name = "Reel",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ZIndex = 502,
	}, reelFrame)

	-- center marker
	theme.new("Frame", {
		Name = "Marker",
		BackgroundColor3 = C.Hot,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 3, 1, 0),
		ZIndex = 510,
	}, reelFrame)

	-- progress label ("3 / 10")
	SummonReveal._progress = theme.label(gui, "", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.4, 0.05),
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
	}, 16)

	-- skip button
	SummonReveal._skipBtn = theme.button(gui, "SKIP  ▶", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.94),
		Size = UDim2.fromScale(0.14, 0.06),
		BackgroundColor3 = C.Accent2,
		TextColor3 = C.Text,
		ZIndex = 600,
	}, 18)

	-- results panel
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
	theme.stroke(results, C.Accent, 2, 0)

	theme.label(results, "RESULTS", {
		Position = UDim2.fromScale(0, 0.02),
		Size = UDim2.fromScale(1, 0.08),
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
	}, 26)

	local grid = theme.scroller(results, {
		Position = UDim2.fromScale(0.04, 0.12),
		Size = UDim2.fromScale(0.92, 0.76),
	}, true)
	theme.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(110, 140),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local continueBtn = theme.button(results, "CONTINUE", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = UDim2.fromScale(0.4, 0.09),
		BackgroundColor3 = C.Green,
		TextColor3 = C.Bg,
		ZIndex = 560,
	}, 20)

	SummonReveal._reel      = reel
	SummonReveal._reelFrame = reelFrame
	SummonReveal._results   = results
	SummonReveal._grid      = grid
	SummonReveal._continue  = continueBtn
end

-- ---------------------------------------------------------------
-- CARD BUILDERS
-- ---------------------------------------------------------------
local function makeReelCard(ctx, template, layoutOrder, parentReel)
	local theme = ctx.theme
	local C = theme.Colors

	local card = theme.new("Frame", {
		Name = "Card",
		BackgroundColor3 = C.Panel,
		BorderSizePixel = 0,
		Size = UDim2.new(0, CARD_W, 0, CARD_H),
		Position = UDim2.new(0, layoutOrder * (CARD_W + CARD_GAP), 0, 20),
		ZIndex = 503,
	}, parentReel)
	theme.sharpCorner(card)

	local rarityCol = addRarityOutline(ctx, card, template.Rarity)

	local hasIcon = type(template.Icon) == "string" and template.Icon ~= ""
	local portrait = theme.new("ImageLabel", {
		BackgroundColor3 = C.BgAccent,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Image = hasIcon and template.Icon or "",
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.07, 0.06),
		Size = UDim2.fromScale(0.86, 0.62),
		ZIndex = 504,
	}, card)
	theme.sharpCorner(portrait)
	theme.outline(portrait, 2)

	if not hasIcon then
		theme.label(portrait, string.sub(tostring(template.Name or "?"), 1, 1), {
			Size = UDim2.fromScale(1, 1),
			TextColor3 = C.SubText,
			Font = Enum.Font.GothamBlack,
		}, 60)
	end

	theme.label(card, tostring(template.Name or "?"), {
		Position = UDim2.fromScale(0.05, 0.7),
		Size = UDim2.fromScale(0.9, 0.15),
		TextWrapped = true,
		Font = Enum.Font.GothamBlack,
	}, 14)
	theme.label(card, string.upper(tostring(template.Rarity or "?")), {
		Position = UDim2.fromScale(0.05, 0.86),
		Size = UDim2.fromScale(0.9, 0.11),
		TextColor3 = rarityCol,
		Font = Enum.Font.GothamBold,
	}, 11)

	return card
end

local function makeResultCard(ctx, template, layoutOrder)
	local theme = ctx.theme
	local C = theme.Colors

	local card = theme.new("Frame", {
		Name = "ResultCard",
		BackgroundColor3 = C.Panel,
		BorderSizePixel = 0,
		LayoutOrder = layoutOrder,
	}, SummonReveal._grid)
	theme.sharpCorner(card)

	local rarityCol = addRarityOutline(ctx, card, template.Rarity)

	local hasIcon = type(template.Icon) == "string" and template.Icon ~= ""
	local portrait = theme.new("ImageLabel", {
		BackgroundColor3 = C.BgAccent,
		BackgroundTransparency = 0.15,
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
			TextColor3 = C.SubText,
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

	for i, t in ipairs(templates) do
		makeReelCard(ctx, t, i - 1, SummonReveal._reel)
	end

	local totalW = #templates * (CARD_W + CARD_GAP)
	SummonReveal._reel.Size = UDim2.new(0, totalW, 1, 0)

	local reelFrameW = SummonReveal._reelFrame.AbsoluteSize.X
	if reelFrameW <= 0 then reelFrameW = 900 end
	local targetCenter = (targetIndex - 1) * (CARD_W + CARD_GAP) + CARD_W / 2
	local finalX = reelFrameW / 2 - targetCenter

	return finalX
end

-- Plays a single reel scroll. Returns "completed" or "cancelled".
local function playOneReel(ctx, target, fillerPool, cancelState)
	local finalX = buildReelFor(ctx, target, fillerPool)

	local startX = SummonReveal._reelFrame.AbsoluteSize.X
	SummonReveal._reel.Position = UDim2.new(0, startX, 0, 0)

	local tween = TweenService:Create(
		SummonReveal._reel,
		TweenInfo.new(SCROLL_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0, finalX, 0, 0) }
	)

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

	-- watch for cancel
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
	return result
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

	-- If a session is already running, cancel it.
	if currentSession then
		currentSession.cancelled = true
		task.wait(0.05)
	end

	local session = {
		cancelled = false,
		templates = templates,
	}
	currentSession = session

	gui.Visible = true
	SummonReveal._results.Visible = false
	SummonReveal._skipBtn.Visible = true
	SummonReveal._reelFrame.Visible = true
	SummonReveal._header.Visible = true
	SummonReveal._header.Text = "SUMMONING..."
	SummonReveal._progress.Visible = true

	-- skip button sets the cancel flag
	local skipConn
	skipConn = SummonReveal._skipBtn.Activated:Connect(function()
		if currentSession == session then
			session.cancelled = true
		end
	end)

	-- filler pool from the last summon tab
	local tabKey = ctx._lastSummonTab or "Gems"
	local fillerPool = ctx.summonRotation.getCurrentPool(tabKey)
	if #fillerPool == 0 then fillerPool = templates end

	-- animate at most MAX_REELS_TO_ANIMATE reels
	local total = #templates
	local animatedCount = math.min(total, MAX_REELS_TO_ANIMATE)

	for i = 1, animatedCount do
		if session.cancelled then break end
		SummonReveal._progress.Text = i .. " / " .. total
		SummonReveal._header.Text = "SUMMONING  " .. i .. " / " .. total
		local outcome = playOneReel(ctx, templates[i], fillerPool, session)
		if outcome == "cancelled" then break end
		if i < animatedCount then
			task.wait(PAUSE_BETWEEN)
		end
	end

	skipConn:Disconnect()

	-- show results — always, whether we finished or skipped
	showResults(ctx, templates)

	-- wait for CONTINUE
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
