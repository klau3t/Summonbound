--[[
	RarityFX  -  ModuleScript  (StarterPlayerScripts/GameMenus/RarityFX)

	The animated rarity outlines, shared by every place that wants them:
	  * MainHUD unit slots
	  * PassiveMenu passive slots
	  * InspectOverlay rolled-passive boxes

	  Common, Uncommon : constant gradient outline (MenuConfig.RarityOutline)
	  Rare             : outline + twinkling sparkles
	  Epic             : outline + soft purple glow
	  Legendary        : shiny metallic gold, sweeping shimmer + sheen, glints
	  Mythical         : red flame licks + rising sparks
	  Uber             : rainbow comets chasing around the outline
	  Unknown          : TV glitch (RGB-split ghosts, slices, blocks, scanline)

	API
	  RarityFX.attach(target, stroke, rarity, opts) -> handle
	      target : the GuiObject to decorate (effects may extend past it)
	      stroke : the target's main UIStroke (the effect drives it)
	      opts.scale  : size multiplier for flames/sparkles/glow (default 1)
	      opts.zIndex : ZIndex of the effect layer inside target (default 5)
	    handle:destroy()   -- stops it and removes the effect layer
	    Effects clean themselves up when the target is destroyed, and pause
	    while the target is hidden.
	  RarityFX.isAnimated(rarity) -> bool
	  RarityFX.applyStatic(stroke, rarity)  -- constant gradient only
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local theme  = require(script.Parent:WaitForChild("UI"))   -- only for theme.new (effect instances)
local config = require(script.Parent:WaitForChild("MenuConfig"))
local C = theme.Colors

local RarityFX = {}

------------------------------------------------------------------
-- STATIC OUTLINE HELPERS
------------------------------------------------------------------
local function buildSequence(colors)
	local n = #colors
	if n == 1 then return ColorSequence.new(colors[1]) end
	local keys = {}
	for i, c in ipairs(colors) do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
	end
	return ColorSequence.new(keys)
end

local function rarityColor(rarity)
	local v = config.RarityColors and config.RarityColors[rarity]
	if typeof(v) == "Color3" then return v end
	if type(v) == "function" then
		local ok, col = pcall(v)
		if ok and typeof(col) == "Color3" then return col end
	end
	return nil
end

local function applyFallbackOutline(stroke, rarity)
	local old = stroke:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end

	local map = config.RarityOutline
	local colors = map and rarity and map[rarity]
	if colors and #colors > 0 then
		stroke.Color = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = buildSequence(colors)
		g.Rotation = (#colors <= 2) and 90 or 45
		g.Parent = stroke
		return colors
	end

	stroke.Color = (rarity and rarityColor(rarity)) or C.Stroke
	return nil
end

------------------------------------------------------------------
-- ANIMATED SLOT EFFECTS
-- Each builder creates its visuals inside slot.fx and returns an
-- update(t) function that the shared RenderStepped loop calls.
-- slot = { card = target, fx = container, stroke = UIStroke, scale = n }
------------------------------------------------------------------
local FX_Z = 5

-- Point on the perimeter of a W x H rectangle at distance s.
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

---------------- shared sparkle helper --------------------------
-- Little 4-point twinkles placed along the slot outline.
-- maxGap > 0 makes them appear intermittently instead of constantly.
local function makeSparkles(slot, count, color, sizeMin, sizeMax, lifeMin, lifeMax, maxGap)
	local list = {}

	local function respawn(sp, t)
		sp.s    = math.random()
		sp.ox   = math.random(-6, 6)
		sp.oy   = math.random(-6, 6)
		sp.size = sizeMin + math.random() * (sizeMax - sizeMin)
		sp.life = lifeMin + math.random() * (lifeMax - lifeMin)
		sp.born = t + math.random() * maxGap
		sp.rot  = (math.random() < 0.5) and 0 or 45
	end

	local now = os.clock()
	for i = 1, count do
		local root = theme.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(14, 14),
			ZIndex = FX_Z + 1,
			Visible = false,
		}, slot.fx)
		local scale = theme.new("UIScale", { Scale = 1 }, root)

		local function bar(size, col)
			return theme.new("Frame", {
				BackgroundColor3 = col,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = size,
				ZIndex = FX_Z + 1,
			}, root)
		end
		local parts = {
			bar(UDim2.new(1, 0, 0, 2), color),
			bar(UDim2.new(0, 2, 1, 0), color),
			bar(UDim2.fromOffset(4, 4), Color3.new(1, 1, 1)),
		}

		local sp = { root = root, scale = scale, parts = parts }
		respawn(sp, now)
		if maxGap <= 0 then
			sp.born = now - math.random() * sp.life -- desync start
		end
		list[i] = sp
	end

	return function(t)
		local W, H = slot.card.AbsoluteSize.X, slot.card.AbsoluteSize.Y
		if W <= 0 or H <= 0 then return end
		local P = 2 * (W + H)

		for _, sp in ipairs(list) do
			local age = t - sp.born
			if age >= sp.life then
				respawn(sp, t)
				age = t - sp.born
			end

			if age < 0 then
				sp.root.Visible = false
			else
				local a = age / sp.life
				local k = math.sin(math.pi * a) -- 0 -> 1 -> 0 twinkle
				local x, y = perimeterPoint(sp.s * P, W, H)
				sp.root.Visible = true
				sp.root.Position = UDim2.fromOffset(x + sp.ox, y + sp.oy)
				sp.root.Rotation = sp.rot + a * 40
				sp.scale.Scale = sp.size * (0.25 + 0.95 * k) * slot.scale
				local tr = 1 - k
				for _, p in ipairs(sp.parts) do
					p.BackgroundTransparency = tr
				end
			end
		end
	end
end

---------------- EPIC: soft purple glow -------------------------
local function buildEpic(slot)
	applyFallbackOutline(slot.stroke, "Epic")
	slot.stroke.Thickness = 3

	local PURPLE = Color3.fromRGB(175, 70, 255)
	local layers = {}
	for i, cfg in ipairs({ { 3, 0.55 }, { 7, 0.78 }, { 12, 0.9 } }) do
		local fr = theme.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 6, 1, 6),
			ZIndex = FX_Z,
		}, slot.fx)
		local s = theme.new("UIStroke", {
			Color = PURPLE,
			Thickness = cfg[1] * slot.scale,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = cfg[2],
		}, fr)
		layers[i] = { stroke = s, base = cfg[2] }
	end

	return function(t)
		-- very gentle breathing so the glow feels alive, not pulsing
		local b = (math.sin(t * 1.1) + 1) * 0.5
		for _, l in ipairs(layers) do
			l.stroke.Transparency = math.clamp(l.base - 0.05 + b * 0.08, 0, 1)
		end
	end
end

---------------- RARE: sparkle ----------------------------------
local function buildRare(slot)
	applyFallbackOutline(slot.stroke, "Rare")
	slot.stroke.Thickness = 3

	local sparkle = makeSparkles(slot, 10, Color3.fromRGB(200, 235, 255), 0.7, 1.5, 0.7, 1.5, 0)
	return function(t)
		sparkle(t)
	end
end

---------------- LEGENDARY: shiny gold shimmer ------------------
local function buildLegendary(slot)
	local st = slot.stroke
	st.Color = Color3.new(1, 1, 1)
	st.Thickness = 3.5

	local base   = Color3.fromRGB(235, 160, 0)
	local bright = Color3.fromRGB(255, 208, 55)
	local shine  = Color3.fromRGB(255, 250, 215)
	local softShine = Color3.fromRGB(255, 236, 160)

	-- Metallic gold outline: two highlight bands that sweep across it
	local strokeGrad = theme.new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0,    base),
			ColorSequenceKeypoint.new(0.18, bright),
			ColorSequenceKeypoint.new(0.26, shine),
			ColorSequenceKeypoint.new(0.34, bright),
			ColorSequenceKeypoint.new(0.5,  base),
			ColorSequenceKeypoint.new(0.68, bright),
			ColorSequenceKeypoint.new(0.74, softShine),
			ColorSequenceKeypoint.new(0.8,  bright),
			ColorSequenceKeypoint.new(1,    base),
		}),
		Rotation = 35,
	}, st)

	-- Faint constant glow (no pulsing)
	local glow = theme.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 6, 1, 6),
		ZIndex = FX_Z,
	}, slot.fx)
	theme.new("UIStroke", {
		Color = Color3.fromRGB(255, 196, 40),
		Thickness = 6,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 0.86,
	}, glow)

	-- Glossy sheen band that glides across the whole slot
	local sheen = theme.new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = FX_Z,
	}, slot.fx)
	local sheenGrad = theme.new("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0,    1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5,  0.72),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1,    1),
		}),
	}, sheen)

	-- Occasional gold-white glints on the outline
	local glints = makeSparkles(slot, 4, Color3.fromRGB(255, 240, 170), 0.55, 1.0, 0.45, 0.85, 1.4)

	local PERIOD, SWEEP = 2.8, 0.6
	local function sweep(t)
		local p = (t % PERIOD) / PERIOD
		if p >= SWEEP then return 1.2 end
		local q = p / SWEEP
		return -1.1 + 2.3 * (q * q * (3 - 2 * q)) -- smoothstep
	end

	return function(t)
		strokeGrad.Offset = Vector2.new(sweep(t), 0)
		sheenGrad.Offset  = Vector2.new(sweep(t - 0.15), 0)
		glints(t)
	end
end

---------------- MYTHICAL: flames + sparks ----------------------
local function buildMythical(slot)
	slot.stroke.Color = Color3.fromRGB(200, 20, 20)

	local flameColor = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(190, 0, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 70, 0)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 175, 40)),
	})
	local flameAlpha = NumberSequence.new({
		NumberSequenceKeypoint.new(0,   1),
		NumberSequenceKeypoint.new(0.4, 0.55),
		NumberSequenceKeypoint.new(1,   0.1),
	})

	local EDGES = {
		{ name = "top",    n = 8, base = 22, rot = 90  },
		{ name = "bottom", n = 8, base = 10, rot = 270 },
		{ name = "left",   n = 5, base = 14, rot = 0   },
		{ name = "right",  n = 5, base = 14, rot = 180 },
	}

	local tongues = {}
	for ei, e in ipairs(EDGES) do
		for i = 1, e.n do
			local f = theme.new("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = FX_Z,
			}, slot.fx)
			local frac = (i - 0.5) / e.n
			if e.name == "top" then
				f.AnchorPoint = Vector2.new(0.5, 1)
				f.Position = UDim2.new(frac, 0, 0, 3)
			elseif e.name == "bottom" then
				f.AnchorPoint = Vector2.new(0.5, 0)
				f.Position = UDim2.new(frac, 0, 1, -3)
			elseif e.name == "left" then
				f.AnchorPoint = Vector2.new(1, 0.5)
				f.Position = UDim2.new(0, 3, frac, 0)
			else
				f.AnchorPoint = Vector2.new(0, 0.5)
				f.Position = UDim2.new(1, -3, frac, 0)
			end
			theme.new("UIGradient", {
				Color = flameColor, Transparency = flameAlpha, Rotation = e.rot,
			}, f)
			tongues[#tongues + 1] = {
				f = f, e = e, seed = ei * 3.17 + i * 1.93 + 0.31,
			}
		end
	end

	-- sparks
	local sparks = {}
	local function respawn(sp, t)
		local edge = math.random(1, 3)
		if edge == 1 then
			sp.x0, sp.y0 = math.random(), 0
		elseif edge == 2 then
			sp.x0, sp.y0 = 0, math.random() * 0.7
		else
			sp.x0, sp.y0 = 1, math.random() * 0.7
		end
		sp.vx = math.random(-22, 22) + (edge == 2 and -10 or (edge == 3 and 10 or 0))
		sp.vy = -math.random(40, 90)
		sp.life = 0.5 + math.random() * 0.7
		sp.born = t
		sp.f.BackgroundColor3 = (math.random() < 0.5)
			and Color3.fromRGB(255, 190, 60) or Color3.fromRGB(255, 90, 20)
	end
	local now = os.clock()
	for i = 1, 16 do
		local f = theme.new("Frame", {
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(3, 3),
			ZIndex = FX_Z + 1,
		}, slot.fx)
		local sp = { f = f }
		respawn(sp, now)
		sp.born = now - math.random() * sp.life -- desync start
		sparks[i] = sp
	end

	return function(t)
		-- outline flicker
		local n = math.noise(t * 6 + 0.3, 7.7, 0.5)
		local k = math.clamp(0.5 + n * 1.5, 0, 1)
		slot.stroke.Color = Color3.fromRGB(190, 15, 15):Lerp(Color3.fromRGB(255, 110, 20), k)
		slot.stroke.Thickness = 3 + k * 1.5

		-- flames
		for _, tg in ipairs(tongues) do
			local n1 = math.noise(tg.seed, t * 5 + tg.seed * 0.13, 0.5)
			local fl = math.clamp(0.6 + n1 * 1.6 + math.sin(t * 11 + tg.seed * 5) * 0.12, 0.15, 1.15)
			local len = tg.e.base * fl * slot.scale
			local span = 1.25 / tg.e.n
			if tg.e.name == "top" or tg.e.name == "bottom" then
				tg.f.Size = UDim2.new(span, 0, 0, len)
			else
				tg.f.Size = UDim2.new(0, len, span, 0)
			end
		end

		-- sparks
		for _, sp in ipairs(sparks) do
			local age = t - sp.born
			if age >= sp.life then
				respawn(sp, t)
				age = 0
			end
			local a = age / sp.life
			sp.f.Position = UDim2.new(sp.x0, sp.vx * age, sp.y0, sp.vy * age)
			local px = (1 + 3.5 * (1 - a)) * slot.scale
			sp.f.Size = UDim2.fromOffset(px, px)
			sp.f.BackgroundTransparency = a * a
		end
	end
end

---------------- UBER: rainbow trails around the outline --------
local function buildUber(slot)
	local st = slot.stroke
	st.Color = Color3.new(1, 1, 1)
	st.Transparency = 0.3
	local grad = theme.new("UIGradient", { Color = theme.Gradients.Rainbow }, st)

	local HEADS, SEG = 2, 26
	local SPEED, SPACING = 260, 6 -- px/sec, px between trail segments

	local segs = {}
	for h = 1, HEADS do
		segs[h] = {}
		for j = 1, SEG do
			segs[h][j] = theme.new("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(8, 8),
				ZIndex = FX_Z,
			}, slot.fx)
		end
	end

	return function(t)
		grad.Rotation = (t * 80) % 360

		local W, H = slot.card.AbsoluteSize.X, slot.card.AbsoluteSize.Y
		if W <= 0 or H <= 0 then return end
		local P = 2 * (W + H)
		local head = (t * SPEED) % P

		for h = 1, HEADS do
			local hs = head + (h - 1) * P / HEADS
			for j = 1, SEG do
				local f = segs[h][j]
				local x, y = perimeterPoint(hs - (j - 1) * SPACING, W, H)
				f.Position = UDim2.fromOffset(x, y)
				local a = (j - 1) / (SEG - 1)
				local size = 9 * (1 - a * 0.65) * slot.scale
				f.Size = UDim2.fromOffset(size, size)
				f.BackgroundTransparency = (a ^ 1.2) * 0.92
				f.BackgroundColor3 = Color3.fromHSV(
					(t * 0.35 - (j - 1) * 0.014 + (h - 1) * 0.5) % 1, 0.85, 1
				)
			end
		end
	end
end

---------------- UNKNOWN: TV glitch -----------------------------
local GLITCH = {
	Color3.fromRGB(0, 255, 60),
	Color3.fromRGB(140, 0, 255),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(10, 10, 10),
	Color3.fromRGB(0, 180, 40),
	Color3.fromRGB(90, 0, 180),
}
local function gcol() return GLITCH[math.random(1, #GLITCH)] end

local function buildUnknown(slot)
	local fx = slot.fx

	-- RGB-split ghost outlines
	local ghosts = {}
	for i, col in ipairs({ Color3.fromRGB(0, 255, 60), Color3.fromRGB(140, 0, 255) }) do
		local fr = theme.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			ZIndex = FX_Z,
		}, fx)
		local gs = theme.new("UIStroke", {
			Color = col, Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = 1,
		}, fr)
		ghosts[i] = { frame = fr, stroke = gs }
	end

	-- signal dropout overlay
	local dropout = theme.new("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = FX_Z,
	}, fx)

	-- torn horizontal slices (extend past the slot)
	local bars = {}
	for i = 1, 5 do
		bars[i] = theme.new("Frame", {
			BackgroundColor3 = gcol(),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(0.5, 0, 0, 4),
			ZIndex = FX_Z + 1,
		}, fx)
	end

	-- static blocks around / on the slot
	local blocks = {}
	for i = 1, 9 do
		blocks[i] = theme.new("Frame", {
			BackgroundColor3 = gcol(),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(8, 8),
			ZIndex = FX_Z + 1,
		}, fx)
	end

	-- constant TV scanline
	local scan = theme.new("Frame", {
		BackgroundColor3 = Color3.fromRGB(180, 255, 200),
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 2),
		ZIndex = FX_Z,
	}, fx)

	local function hideBurst()
		for _, g in ipairs(ghosts) do
			g.stroke.Transparency = 1
			g.frame.Position = UDim2.fromScale(0.5, 0.5)
		end
		for _, b in ipairs(bars) do b.BackgroundTransparency = 1 end
		for _, b in ipairs(blocks) do b.BackgroundTransparency = 1 end
		dropout.BackgroundTransparency = 1
		slot.stroke.Thickness = 3
	end

	local function jitter()
		for _, g in ipairs(ghosts) do
			local off = math.random(3, 9) * ((math.random() < 0.5) and -1 or 1)
			g.frame.Position = UDim2.new(0.5, off, 0.5, math.random(-2, 2))
			g.stroke.Transparency = 0.15 + math.random() * 0.3
		end
		for _, b in ipairs(bars) do
			b.Position = UDim2.new(math.random() * 0.4 - 0.15, 0, math.random() * 1.2 - 0.1, 0)
			b.Size = UDim2.new(0.3 + math.random() * 0.9, 0, 0, math.random(2, 8))
			b.BackgroundColor3 = gcol()
			b.BackgroundTransparency = 0.1 + math.random() * 0.35
		end
		for _, b in ipairs(blocks) do
			if math.random() < 0.6 then
				local s = math.random(4, 14)
				b.Size = UDim2.fromOffset(s, math.random(3, 10))
				b.Position = UDim2.fromScale(math.random() * 1.3 - 0.15, math.random() * 1.3 - 0.15)
				b.BackgroundColor3 = gcol()
				b.BackgroundTransparency = 0.1 + math.random() * 0.4
			else
				b.BackgroundTransparency = 1
			end
		end
		dropout.BackgroundTransparency = (math.random() < 0.25) and 0.55 or 1
		slot.stroke.Color = gcol()
		slot.stroke.Thickness = math.random(2, 5)
	end

	hideBurst()
	local bursting = false
	local nextBurst = os.clock() + 0.3 + math.random()
	local burstEnd = 0
	local lastJitter = 0

	return function(t)
		scan.Position = UDim2.new(0, 0, (t * 0.45) % 1, 0)

		if not bursting then
			local base = Color3.fromRGB(90, 0, 180):Lerp(
				Color3.fromRGB(0, 200, 50), (math.sin(t * 1.5) + 1) * 0.5
			)
			slot.stroke.Color = (math.random() < 0.04) and gcol() or base
			if t >= nextBurst then
				bursting = true
				burstEnd = t + 0.12 + math.random() * 0.2
				lastJitter = 0
			end
		end

		if bursting then
			if t >= burstEnd then
				bursting = false
				nextBurst = t + 0.4 + math.random() * 1.4
				hideBurst()
			elseif t - lastJitter > 0.045 then
				lastJitter = t
				jitter()
			end
		end
	end
end

local Builders = {
	Rare      = buildRare,
	Epic      = buildEpic,
	Legendary = buildLegendary,
	Mythical  = buildMythical,
	Mythic    = buildMythical,
	Uber      = buildUber,
	Unknown   = buildUnknown,
}

------------------------------------------------------------------
-- SHARED LOOP
------------------------------------------------------------------
local active = {}
local looping = false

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

local function startLoop()
	if looping then return end
	looping = true
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for i = #active, 1, -1 do
			local h = active[i]
			if h.dead or not h.target.Parent then
				table.remove(active, i)
			elseif h.update and isShown(h.target) then
				h.update(t)
			end
		end
	end)
end

------------------------------------------------------------------
-- PUBLIC API
------------------------------------------------------------------
function RarityFX.isAnimated(rarity)
	return rarity ~= nil and Builders[rarity] ~= nil
end

function RarityFX.applyStatic(stroke, rarity)
	stroke.Enabled = true
	stroke.Transparency = 0
	stroke.Thickness = 3
	applyFallbackOutline(stroke, rarity)
end

function RarityFX.attach(target, stroke, rarity, opts)
	opts = opts or {}

	local old = stroke:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end
	stroke.Enabled = true
	stroke.Transparency = 0
	stroke.Thickness = 3

	local handle = { dead = false, target = target }

	local builder = rarity and Builders[rarity]
	if not builder then
		applyFallbackOutline(stroke, rarity)
		function handle:destroy() self.dead = true end
		return handle
	end

	local container = theme.new("Frame", {
		Name = "RarityFX",
		BackgroundTransparency = 1,
		Active = false,
		Size = UDim2.fromScale(1, 1),
		ZIndex = opts.zIndex or FX_Z,
	}, target)

	local slot = { card = target, fx = container, stroke = stroke, scale = opts.scale or 1 }
	handle.update = builder(slot)

	function handle:destroy()
		if self.dead then return end
		self.dead = true
		container:Destroy()
		local g = stroke:FindFirstChildOfClass("UIGradient")
		if g then g:Destroy() end
		stroke.Transparency = 0
		stroke.Thickness = 3
	end

	table.insert(active, handle)
	startLoop()
	return handle
end

return RarityFX
