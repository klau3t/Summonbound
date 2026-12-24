--[[
	DailyMenu  -  ModuleScript  (GameMenus/Menus)

	Seven reward cards. Tap the one that is ready to claim it. The server gives the
	reward and checks the time (DailyServer).

	Day 7 is a "?" until it can be claimed, then its reward pops in.
	A reward's picture comes from AssetIds.DailyRewards, its currency, or the unit / item /
	cosmetic with that name. Without a picture its first letter shows.

	OUTLINES (UI.cardGlow): the card to claim spins and shines, the next one breathes.

	LAYOUT (StarterGui > GameMenus > DailyMenu)
	  Content/Timer, Note
	  Content/Day1..Day7   Outline, Day, RewardIcon, Glyph, RewardName, Status
	  Content/Day7         also Hint and StatusBar (Ready, Status)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DailyMenu = {}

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

		local entry, kind = findEntry(name)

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
			icon = validIcon(type(raw) == "table" and raw.Icon) or (entry and validIcon(entry.Icon)) or currencyIcon,
		}
	end

	------------------------------------------------------------------
	-- STATE
	------------------------------------------------------------------
	local daily = { day = 1, nextTime = 0 }
	local cards = {}

	local timerLabel = UI.get("Timer/Label", content)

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
	}

	local function applyGlowStyle(c, key)
		if c.styleKey == key then return end
		c.styleKey = key
		c.glow:setStyle(STYLES[key] or nil)
	end

	------------------------------------------------------------------
	-- REWARD DISPLAY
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

	-- revealed = false: a "?" instead of the reward
	local function renderReward(c, revealed, animate)
		local r = c.reward
		c.revealed = revealed
		c.card.RewardIcon.Image = r.icon or ""
		c.card.RewardIcon.Visible = revealed and r.icon ~= nil
		c.card.Glyph.Visible = not (revealed and r.icon)
		c.card.Glyph.Text = revealed and string.upper(string.sub(stripCount(r.name), 1, 1)) or "?"
		c.card.RewardName.Text = revealed and r.name or "BIG REWARD"
		if animate and revealed then
			local s = c.card:FindFirstChild("RevealScale") or UI.new("UIScale", { Name = "RevealScale" }, c.card.RewardIcon)
						s.Scale = 0.6
			TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }):Play()
			flash(c.card, C.Gold)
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
		local card = UI.get("Day" .. day, content)
		local c = {
			card = card, outline = UI.get("Outline", card), glow = UI.cardGlow(card),
			status = UI.get(day == 7 and "StatusBar/Status" or "Status", card),
			reward = resolveReward(day),
		}
		cards[day] = c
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
			local big = day == 7
			local claimable = day == daily.day and ready
			local revealed = not big or claimable
			if revealed ~= c.revealed then renderReward(c, revealed, menuFrame.Visible) end

			local text, color, style = "Locked", C.SubText, nil
			if day < daily.day then
				text, color = "✓ Claimed", C.Green
			elseif claimable then
				text, color, style = "Tap to claim", C.Hot, big and "ready7" or "ready"
			elseif day == daily.day then
				text, color, style = "Next", C.Gold, "next"
			end
			c.outline.Color = (big or day == daily.day) and C.Gold or day < daily.day and C.Green or C.Stroke
			c.status.Text = big and string.upper(text) or text
			c.status.TextColor3 = big and C.Text or color
			applyGlowStyle(c, style)
		end

		local big = cards[7].card
		big.StatusBar.Ready.Visible = daily.day == 7 and ready
		local visits = 8 - daily.day
		big.Hint.Text = visits > 1 and "Come back " .. visits .. " more times to get it"
			or ready and "It's yours!" or "Come back one more time to get it"
		timerLabel.Text = ready and "A reward is ready!" or "Next reward in " .. ctx.formatTime(daily.nextTime - os.time())
		timerLabel.TextColor3 = ready and C.Hot or C.Text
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
