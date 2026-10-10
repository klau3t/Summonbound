--[[
	DailyMenu  -  ModuleScript  (GameMenus/Menus)

	Seven reward cards.

	COLORS
	  Each card's background is tinted with the color of its reward:
	    1. reward.Color  (Color3)           - explicit
	    2. reward.Rarity ("Epic", ...)      - uses your rarity colors
	    3. a currency name inside the text  - "100 Coins", "5 Gems" use the
	       color from MenuConfig.Currencies
	    4. a unit / item / cosmetic with that name in UnitDatabase /
	       ItemDatabase / CosmeticDatabase - uses its rarity color
	    5. otherwise a neutral tint
	  The tint brightens when a card is ready, dims when locked, and turns
	  desaturated once claimed.

	DAY 7 SILHOUETTE
	  Until day 7 can be claimed, its reward is shown as a black silhouette
	  (and its name is hidden). When it becomes claimable the silhouette
	  fades into full color with a flash. A real silhouette needs an icon:
	  add a picture for that day in ReplicatedStorage/AssetIds (DailyRewards), or
	  let it come from the unit / item / cosmetic database. Without an icon
	  it shows a big black "?".

	OUTLINES
	  Comets circle each card's outline (Theme.orbitOutline); their look
	  depends on the card's state (ready / next / claimed / locked).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DailyMenu = {}

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

local function safeRequire(name)
	local m = ReplicatedStorage:FindFirstChild(name)
	if m and m:IsA("ModuleScript") then
		local ok, result = pcall(require, m)
		if ok then return result end
	end
	return nil
end

local function validIcon(id)
	if type(id) ~= "string" then return nil end
	local n = id:match("^rbxassetid://(%d+)$")
	if n and tonumber(n) > 0 then return id end
	return nil
end

-- "5x XP Crystal" / "XP Crystal x5" / "100 Coins"  ->  base name
local function stripCount(name)
	local n = name:gsub("^%s*%d[%d,]*%s*[xX]?%s*", "")
	n = n:gsub("%s*[xX]%s*%d+%s*$", "")
	return (n:gsub("^%s+", ""):gsub("%s+$", ""))
end

function DailyMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Daily", "DAILY REWARDS", 1.5)
	local menuFrame = content.Parent

	local dailyCfg = ctx.asTable(ctx.config.Daily)
	local cooldown = dailyCfg.Cooldown or (24 * 60 * 60)
	local rewardsCfg = ctx.asTable(dailyCfg.Rewards)

	local ItemDatabase     = safeRequire("ItemDatabase")
	local CosmeticDatabase = safeRequire("CosmeticDatabase")
	local UnitDatabase     = ctx.unitDatabase

	------------------------------------------------------------------
	-- REWARD LOOKUP
	------------------------------------------------------------------
	local function rewardName(day)
		local r = rewardsCfg[day]
		if type(r) == "table" and r.Name then return tostring(r.Name)
		elseif type(r) == "string" then return r
		end
		return "Not set"
	end

	local function findEntry(name)
		local wanted = { name:lower(), stripCount(name):lower() }

		local function matches(entryName)
			if type(entryName) ~= "string" then return false end
			local lower = entryName:lower()
			for _, w in ipairs(wanted) do
				if w ~= "" and lower == w then return true end
			end
			return false
		end

		if ItemDatabase and ItemDatabase.Items then
			for _, e in ipairs(ItemDatabase.Items) do
				if matches(e.Name) then return e end
			end
		end
		if CosmeticDatabase and CosmeticDatabase.Cosmetics then
			for _, e in ipairs(CosmeticDatabase.Cosmetics) do
				if matches(e.Name) then return e end
			end
		end
		if UnitDatabase then
			for _, pool in ipairs({ UnitDatabase.GemPool or {}, UnitDatabase.CoinPool or {} }) do
				for _, e in ipairs(pool) do
					if matches(e.Name) then return e end
				end
			end
		end
		return nil
	end

	local function resolveReward(day)
		local raw = rewardsCfg[day]
		local name = rewardName(day)

		local explicitColor, explicitRarity, explicitIcon
		if type(raw) == "table" then
			if typeof(raw.Color) == "Color3" then explicitColor = raw.Color end
			explicitRarity = raw.Rarity
			explicitIcon = raw.Icon
		end

		local entry = findEntry(name)
		local color = explicitColor

		if not color and explicitRarity then
			color = ctx.rarityColor(explicitRarity)
		end
		if not color then
			local lowered = name:lower()
			for _, cur in ipairs(ctx.asTable(ctx.config.Currencies)) do
				local cname = tostring(cur.Name or ""):lower()
				if cname ~= "" and lowered:find(cname, 1, true) and typeof(cur.Color) == "Color3" then
					color = cur.Color
					break
				end
			end
		end
		if not color and entry then
			color = ctx.rarityColor(entry.Rarity)
		end

		-- A currency reward ("100 Coins") shows that currency's icon (AssetIds.Currencies,
		-- through MenuConfig.Currencies) when it isn't a unit / item / cosmetic.
		local currencyIcon
		if not entry then
			local lowered = name:lower()
			for _, cur in ipairs(ctx.asTable(ctx.config.Currencies)) do
				local cname = tostring(cur.Name or ""):lower()
				if cname ~= "" and lowered:find(cname, 1, true) then
					currencyIcon = validIcon(cur.Icon)
					break
				end
			end
		end

		return {
			name = name,
			color = color or C.Panel2, -- neutral if we can't tell
			icon = validIcon(explicitIcon) or (entry and validIcon(entry.Icon)) or currencyIcon or nil,
		}
	end

	------------------------------------------------------------------
	-- STATE
	------------------------------------------------------------------
	local daily = { day = 1, nextTime = 0 }
	local cards = {}

	local grid = theme.new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.84),
	}, content)
	local timerLabel = theme.label(content, "NEXT REWARD:  00:00:00", {
		Position = UDim2.fromScale(0, 0.88), Size = UDim2.fromScale(1, 0.11),
		TextColor3 = C.Hot, Font = Enum.Font.GothamBlack,
	}, 22)

	local colW, gapX = 0.235, 0.02
	local rowH, gapY = 0.405, 0.03

	local function cardRect(day)
		if day == 7 then
			return UDim2.fromScale(3 * (colW + gapX), 0),
				UDim2.fromScale(colW, rowH * 2 + gapY)
		end
		local idx = (day - 1) % 3
		local row = day <= 3 and 0 or 1
		return UDim2.fromScale(idx * (colW + gapX), row * (rowH + gapY)),
			UDim2.fromScale(colW, rowH)
	end

	------------------------------------------------------------------
	-- BACKGROUND TINTS
	------------------------------------------------------------------
	local function stateBg(color, state, silhouette)
		if silhouette then
			-- vivid so the black silhouette stands out
			return color:Lerp(C.Bg, 0.2)
		end
		if state == "ready" then
			return color:Lerp(C.Bg, 0.3)
		elseif state == "next" then
			return color:Lerp(C.Bg, 0.5)
		elseif state == "claimed" then
			local g = (color.R + color.G + color.B) / 3
			return color:Lerp(Color3.new(g, g, g), 0.6):Lerp(C.Bg, 0.62)
		end
		return color:Lerp(C.Bg, 0.68) -- locked
	end

	------------------------------------------------------------------
	-- ORBIT STYLES  (colors run head -> tail of each comet)
	------------------------------------------------------------------
	local STYLES = {
		ready = {
			colors = { Color3.fromRGB(255, 255, 220), C.Hot, C.Accent },
			speed = 260, stroke = true,
		},
		ready7 = { rainbow = true, speed = 300, stroke = true },
		next = {
			colors = { Color3.fromRGB(255, 220, 150), C.Accent, Color3.fromRGB(150, 70, 40) },
			speed = 95, stroke = false,
		},
		claimed = {
			colors = { Color3.fromRGB(200, 255, 215), C.Green, Color3.fromRGB(35, 130, 75) },
			speed = 70, stroke = false,
		},
		locked = {
			colors = { Color3.fromRGB(165, 125, 185), Color3.fromRGB(105, 75, 125), Color3.fromRGB(60, 40, 80) },
			speed = 45, stroke = false,
		},
		locked7 = {
			colors = { Color3.fromRGB(240, 150, 255), Color3.fromRGB(170, 80, 220), Color3.fromRGB(80, 30, 130) },
			speed = 80, stroke = false,
		},
	}

	local function applyOrbitStyle(c, key)
		if c.styleKey == key then return end
		c.styleKey = key
		local style = STYLES[key]
		if style.rainbow then
			c.orbit:setRainbow()
		else
			c.orbit:setColors(style.colors)
		end
		c.orbit:setSpeed(style.speed)
		c.orbit:setStroke(style.stroke)
	end

	------------------------------------------------------------------
	-- REWARD DISPLAY  (normal / silhouette, with reveal animation)
	------------------------------------------------------------------
	local function flash(card, color)
		local f = theme.new("Frame", {
			Name = "RevealFlash",
			BackgroundColor3 = color,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 6,
			Active = false,
		}, card)
		theme.sharpCorner(f)
		local tw = TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 })
		tw.Completed:Connect(function() f:Destroy() end)
		tw:Play()
	end

	local function renderReward(c, revealed, animate)
		c.revealed = revealed
		local r = c.reward

		if c.icon then
			-- real icon: black silhouette -> full color
			c.name.Visible = revealed
			if animate then
				TweenService:Create(c.icon, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ ImageColor3 = revealed and WHITE or BLACK }):Play()
			else
				c.icon.ImageColor3 = revealed and WHITE or BLACK
			end
		else
			-- text only: black "?" silhouette -> name
			c.nameLimit.MaxTextSize = revealed and c.nameMaxSize or 72
			c.name.Text = revealed and r.name or "?"
			c.name.TextStrokeTransparency = revealed and 0.75 or 1
			if animate and revealed then
				c.name.TextColor3 = BLACK
				TweenService:Create(c.name, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ TextColor3 = C.Text }):Play()
			else
				c.name.TextColor3 = revealed and C.Text or BLACK
			end
		end

		if animate and revealed then
			-- pop + flash
			local s = c.card:FindFirstChild("RevealScale") or theme.new("UIScale", { Name = "RevealScale" }, c.card)
			s.Scale = 0.88
			TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }):Play()
			flash(c.card, r.color:Lerp(WHITE, 0.5))
		end
	end

	local refreshDaily
	local function claimDaily()
		local d = daily.day
		ctx.fireRemote("ClaimDaily", d)
		ctx.notify("Claimed Day " .. d .. ":  " .. rewardName(d))
		daily.day = (d >= 7) and 1 or (d + 1)
		daily.nextTime = os.time() + cooldown
		refreshDaily()
	end

	------------------------------------------------------------------
	-- CARDS
	------------------------------------------------------------------
	for day = 1, 7 do
		local reward = resolveReward(day)
		local pos, size = cardRect(day)
		local card = theme.new("TextButton", {
			Name = "Day" .. day,
			AutoButtonColor = false,
			BackgroundColor3 = reward.color:Lerp(C.Bg, 0.68),
			BorderSizePixel = 0,
			Text = "",
			Position = pos,
			Size = size,
		}, grid)
		theme.sharpCorner(card)
		theme.outline(card, 3)
		local st = theme.stroke(card, C.Stroke, 2, 0)

		-- soft top-to-bottom shading over the tint
		theme.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(WHITE, Color3.fromRGB(175, 175, 175)),
		}, card)

		-- reactive: grows on hover, squishes on press (no ripple: the comets
		-- travel on the outline and shouldn't be clipped)
		theme.makeReactive(card, { hoverScale = 1.04, pressScale = 0.96, ripple = false })

		theme.label(card, "DAY " .. day, {
			Position = UDim2.fromScale(0.08, 0.05), Size = UDim2.fromScale(0.84, 0.16),
			TextColor3 = C.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBold,
		}, 16)

		local icon, name, nameLimit
		local nameMaxSize = (day == 7) and 28 or 20

		if reward.icon then
			icon = theme.new("ImageLabel", {
				Name = "RewardIcon",
				BackgroundTransparency = 1,
				Image = reward.icon,
				ImageColor3 = WHITE,
				ScaleType = Enum.ScaleType.Fit,
				Position = UDim2.fromScale(0.12, 0.2),
				Size = UDim2.fromScale(0.76, 0.42),
			}, card)
			nameMaxSize = (day == 7) and 22 or 15
			name = theme.label(card, reward.name, {
				Position = UDim2.fromScale(0.08, 0.62), Size = UDim2.fromScale(0.84, 0.13),
				TextWrapped = true, Font = Enum.Font.GothamBlack,
			}, nameMaxSize)
		else
			name = theme.label(card, reward.name, {
				Position = UDim2.fromScale(0.08, 0.25), Size = UDim2.fromScale(0.84, 0.4),
				TextWrapped = true, Font = Enum.Font.GothamBlack,
			}, nameMaxSize)
		end
		nameLimit = name:FindFirstChildOfClass("UITextSizeConstraint")

		local status = theme.label(card, "", {
			Position = UDim2.fromScale(0.08, 0.76), Size = UDim2.fromScale(0.84, 0.18),
			Font = Enum.Font.GothamBlack,
		}, 16)

		-- comets circling the card's outline
		local orbit = theme.orbitOutline(card, {
			colors = STYLES.locked.colors,
			speed = STYLES.locked.speed,
			comets = (day == 7) and 3 or 2,
			segments = (day == 7) and 20 or 16,
			size = (day == 7) and 9 or 7,
			stroke = false,
		})

		local c = {
			card = card, stroke = st, status = status, orbit = orbit, styleKey = "locked",
			reward = reward, icon = icon, name = name, nameLimit = nameLimit,
			nameMaxSize = nameMaxSize,
		}
		cards[day] = c

		-- day 7 starts as a silhouette; everything else is shown normally
		renderReward(c, day ~= 7, false)

		card.Activated:Connect(function()
			local ready = os.time() >= daily.nextTime
			if day < daily.day then ctx.notify("Day " .. day .. " already claimed")
			elseif day == daily.day and ready then claimDaily()
			elseif day == daily.day then ctx.notify("Come back in " .. ctx.formatTime(daily.nextTime - os.time()))
			else ctx.notify("Claim earlier days first")
			end
		end)
	end

	------------------------------------------------------------------
	-- REFRESH
	------------------------------------------------------------------
	refreshDaily = function()
		local ready = os.time() >= daily.nextTime
		for day, c in pairs(cards) do
			local epic = (day == 7)
			local color = c.reward.color

			-- day 7 stays a silhouette until it can be claimed
			local revealed = (not epic) or (day == daily.day and ready)
			if revealed ~= c.revealed then
				renderReward(c, revealed, menuFrame.Visible)
			end
			local silhouette = not revealed

			if day < daily.day then
				c.card.BackgroundColor3 = stateBg(color, "claimed", silhouette)
				c.stroke.Color = C.Green
				c.stroke.Thickness = 2
				c.status.Text = "✓ CLAIMED"
				c.status.TextColor3 = C.Green
				applyOrbitStyle(c, "claimed")
			elseif day == daily.day and ready then
				c.card.BackgroundColor3 = stateBg(color, "ready", silhouette)
				c.stroke.Color = epic and (ctx.rarityColor("Epic") or C.Accent) or C.Accent
				c.stroke.Thickness = 3
				c.status.Text = "★ CLAIM!"
				c.status.TextColor3 = C.Hot
				applyOrbitStyle(c, epic and "ready7" or "ready")
			else
				local nextUp = (day == daily.day)
				c.card.BackgroundColor3 = stateBg(color, nextUp and "next" or "locked", silhouette)
				c.stroke.Color = epic and (ctx.rarityColor("Epic") or C.Stroke) or C.Stroke
				c.stroke.Thickness = 2
				c.status.Text = nextUp and "NEXT" or "LOCKED"
				c.status.TextColor3 = silhouette and BLACK or C.SubText
				applyOrbitStyle(c, nextUp and "next" or (epic and "locked7" or "locked"))
			end
		end
		if ready then
			timerLabel.Text = "★  REWARD READY — CLICK TO CLAIM!  ★"
			timerLabel.TextColor3 = C.Hot
		else
			timerLabel.Text = "NEXT REWARD IN:  " .. ctx.formatTime(daily.nextTime - os.time())
			timerLabel.TextColor3 = C.Text
		end
	end

	local function loadAttributes()
		local d = player:GetAttribute("DailyDay")
		local n = player:GetAttribute("DailyNextTime")
		if type(d) == "number" then daily.day = math.clamp(math.floor(d), 1, 7) end
		if type(n) == "number" then daily.nextTime = n end
		refreshDaily()
	end
	player:GetAttributeChangedSignal("DailyDay"):Connect(loadAttributes)
	player:GetAttributeChangedSignal("DailyNextTime"):Connect(loadAttributes)
	loadAttributes()

	task.spawn(function()
		while ctx.screen.Parent do
			refreshDaily()
			task.wait(1)
		end
	end)
end

return DailyMenu
