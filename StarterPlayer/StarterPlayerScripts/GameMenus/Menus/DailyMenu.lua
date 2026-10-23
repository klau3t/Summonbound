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
	  Each card has a UI.cardGlow border whose look depends on its state: the
	  claimable card spins, pulses and gets a shine sweep (rainbow on day 7),
	  the next one breathes softly, claimed ones stay green, locked ones are plain.

	LAYOUT (StarterGui > GameMenus > DailyMenu)
	  Content/Days/Day1..Day7   Fill (+ Border), Day, RewardIcon, RewardName,
	                            StatusBar/Status
	  Content/TimerBar/Timer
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
	local UI = ctx.ui
	local C = UI.Colors
	local player = ctx.player
	local content, menuFrame = ctx.manager.bind(UI, "Daily")

	local dailyCfg = ctx.asTable(ctx.config.Daily)
	local cooldown = dailyCfg.Cooldown or (24 * 60 * 60)
	local rewardsCfg = ctx.asTable(dailyCfg.Rewards)

	local ItemDatabase     = safeRequire("ItemDatabase")
	local CosmeticDatabase = safeRequire("CosmeticDatabase")
	local InventoryConfig  = safeRequire("InventoryConfig")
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

		-- returns the entry and the inventory tab it lands in
		if ItemDatabase and ItemDatabase.Items then
			for _, e in ipairs(ItemDatabase.Items) do
				if matches(e.Name) then return e, "Items" end
			end
		end
		if CosmeticDatabase and CosmeticDatabase.Cosmetics then
			for _, e in ipairs(CosmeticDatabase.Cosmetics) do
				if matches(e.Name) then return e, "Cosmetics" end
			end
		end
		if UnitDatabase then
			for _, pool in ipairs({ UnitDatabase.GemPool or {}, UnitDatabase.CoinPool or {} }) do
				for _, e in ipairs(pool) do
					if matches(e.Name) then return e, "Units" end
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

		local entry, kind = findEntry(name)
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
			kind = kind, -- inventory tab it lands in, nil for currency
			color = color or C.Panel2, -- neutral if we can't tell
			icon = validIcon(explicitIcon) or (entry and validIcon(entry.Icon)) or currencyIcon or nil,
		}
	end

	------------------------------------------------------------------
	-- STATE
	------------------------------------------------------------------
	local daily = { day = 1, nextTime = 0 }
	local cards = {}

	local grid = UI.get("Days", content)
	local timerLabel = UI.get("TimerBar/Timer", content)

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
	-- GLOW STYLES  (UI.cardGlow; false = no effect)
	------------------------------------------------------------------
	local STYLES = {
		ready = {
			colors = { Color3.fromRGB(255, 255, 230), C.Hot, C.Orange, C.Hot, Color3.fromRGB(255, 255, 230) },
			spin = 200, thickness = 4, pulse = true, shine = true,
		},
		ready7 = { rainbow = true, spin = 240, thickness = 4.5, pulse = true, shine = true },
		next = { colors = { C.Hot, C.Orange }, spin = 60, thickness = 3, pulse = true },
		claimed = { colors = { C.Green }, thickness = 3 },
		locked = false,
		locked7 = { colors = { Color3.fromRGB(240, 150, 255), Color3.fromRGB(110, 40, 180) }, spin = 50, thickness = 3 },
	}

	local function applyGlowStyle(c, key)
		if c.styleKey == key then return end
		c.styleKey = key
		c.glow:setStyle(STYLES[key] or nil)
	end

	------------------------------------------------------------------
	-- REWARD DISPLAY  (normal / silhouette, with reveal animation)
	------------------------------------------------------------------
	local function flash(card, color)
		local f = UI.new("Frame", {
			Name = "RevealFlash",
			BackgroundColor3 = color,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = card.ZIndex + 3,
			Active = false,
		}, card)
		UI.new("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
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
			if c.nameStroke then c.nameStroke.Enabled = revealed end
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
			local s = c.card:FindFirstChild("RevealScale") or UI.new("UIScale", { Name = "RevealScale" }, c.card)
			s.Scale = 0.88
			TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }):Play()
			flash(c.card, r.color:Lerp(WHITE, 0.5))
		end
	end

	local refreshDaily
	local function claimDaily()
		local d = daily.day
		-- storage check (the server enforces this too and refuses the claim)
		local kind = cards[d] and cards[d].reward.kind
		local s = kind and InventoryConfig and InventoryConfig.Storage[kind]
		if s then
			local count = player:GetAttribute(s.Prefix .. "Count")
			local cap = player:GetAttribute(s.Prefix .. "Capacity")
			if type(count) == "number" and type(cap) == "number" and count >= cap then
				ctx.notify(string.format("%s storage full (%d / %d). Make room or expand it in your Inventory.",
					kind:sub(1, -2), count, cap))
				return
			end
		end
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
		local card = UI.get("Day" .. day, grid)
		local fill = UI.get("Fill", card)
		fill.BackgroundColor3 = reward.color:Lerp(C.Bg, 0.68)
		local st = UI.get("Border", fill)
		local status = UI.get("StatusBar/Status", card)
		local name = UI.get("RewardName", card)
		local nameLimit = name:FindFirstChildOfClass("UITextSizeConstraint")
		local nameMaxSize = nameLimit and nameLimit.MaxTextSize or 20
		name.Text = reward.name

		local icon = card:FindFirstChild("RewardIcon")
		if reward.icon and icon then
			icon.Image = reward.icon
			icon.ImageColor3 = WHITE
			icon.Visible = true
			name.Position = name:GetAttribute("IconPosition") or name.Position
			name.Size = name:GetAttribute("IconSize") or name.Size
			if nameLimit then
				nameMaxSize = math.floor(nameMaxSize * 0.75)
				nameLimit.MaxTextSize = nameMaxSize
			end
		else
			if icon then icon.Visible = false end
			icon = nil
		end

		local c = {
			card = card, fill = fill, stroke = st, status = status, glow = UI.cardGlow(card), styleKey = "locked",
			reward = reward, icon = icon, name = name, nameLimit = nameLimit,
			nameStroke = name:FindFirstChildOfClass("UIStroke"),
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
				c.fill.BackgroundColor3 = stateBg(color, "claimed", silhouette)
				c.stroke.Color = C.Green
				c.stroke.Thickness = 2
				c.status.Text = "✓ CLAIMED"
				c.status.TextColor3 = C.Green
				applyGlowStyle(c, "claimed")
			elseif day == daily.day and ready then
				c.fill.BackgroundColor3 = stateBg(color, "ready", silhouette)
				c.stroke.Color = epic and (ctx.rarityColor("Epic") or C.Accent) or C.Accent
				c.stroke.Thickness = 3
				c.status.Text = "★ CLAIM!"
				c.status.TextColor3 = C.Hot
				applyGlowStyle(c, epic and "ready7" or "ready")
			else
				local nextUp = (day == daily.day)
				c.fill.BackgroundColor3 = stateBg(color, nextUp and "next" or "locked", silhouette)
				c.stroke.Color = epic and (ctx.rarityColor("Epic") or C.Stroke) or C.Stroke
				c.stroke.Thickness = 2
				c.status.Text = nextUp and "NEXT" or "LOCKED"
				c.status.TextColor3 = C.SubText
				applyGlowStyle(c, nextUp and "next" or (epic and "locked7" or "locked"))
			end
		end
		if ready then
			timerLabel.Text = "★  REWARD READY — CLICK TO CLAIM!  ★"
			timerLabel.TextColor3 = C.Hot
		else
			timerLabel.Text = "NEXT REWARD IN:  " .. ctx.formatTime(daily.nextTime - os.time())
			timerLabel.TextColor3 = C.Pale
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
