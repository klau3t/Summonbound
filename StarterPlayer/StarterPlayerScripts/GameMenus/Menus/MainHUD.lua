--[[
	MainHUD  -  ModuleScript  (GameMenus/Menus)

	Makes the HUD in the GameMenus ScreenGui work (the look is in the
	ScreenGui: StarterGui > GameMenus > HUD).

	  HUD/Nav/Play, Party, Teleport, Quests   open their menus; each Icon shows its
	                                           picture (MenuConfig.NavIcons)
	  HUD/Currencies/<Name>                    live values (a row per currency in
	                                           MenuConfig.Currencies; missing rows are
	                                           copied from Templates/CurrencyRow)
	  HUD/InventoryButton                      opens the inventory
	  HUD/Units/Slot1..3                       equipped units

	UNIT SLOT OUTLINES  (each slot's "RarityStroke")
	  Common, Uncommon : constant gradient outline (MenuConfig.RarityOutline),
	                 or a rarity frame image if MenuConfig.RarityFrames has one.
	  Rare         : blue outline + twinkling sparkles
	  Epic         : purple outline + soft glow
	  Legendary    : shiny metallic gold outline, sweeping shimmer + sheen, glints
	  Mythical     : red flame licks around the slot + rising sparks
	  Uber         : rainbow trails chasing each other around the outline
	  Unknown      : TV glitch (RGB-split ghosts, slices, blocks, scanline)

	The effects live in the shared GameMenus/RarityFX module (also used by the
	passive menu and the inspect overlay). Only slots holding an animated
	rarity run any per-frame work.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityFX = require(script.Parent.Parent:WaitForChild("RarityFX"))

local MainHUD = {}

local DEFAULT_EMOJI = { Gems = "💎", Coins = "🪙", Tickets = "🎟️" }

function MainHUD.build(ctx)
	local UI      = ctx.ui
	local player  = ctx.player
	local manager = ctx.manager
	local config  = ctx.config

	------------------------------------------------------------------
	-- NAV
	------------------------------------------------------------------
	local NAV = { Play = "Play", Party = "Party", Teleport = "Teleport", Quests = "Quest" }
	for buttonName, menu in pairs(NAV) do
		local b = UI.find("HUD/Nav/" .. buttonName)
		if b and b:IsA("GuiButton") then
			b.Activated:Connect(function() manager.toggle(menu) end)
		end
	end

	-- nav icon pictures (config.NavIcons, from AssetIds.MenuIcons) replace the plain glyphs
	local navIcons = ctx.asTable(config.NavIcons)
	for buttonName in pairs(NAV) do
		local id = navIcons[buttonName]
		local icon = UI.find("HUD/Nav/" .. buttonName .. "/Icon")
		if icon and type(id) == "string" and id ~= "" then
			icon.BackgroundTransparency = 1
			for _, c in icon:GetChildren() do
				if c:IsA("UIStroke") or c:IsA("UIGradient") then c.Enabled = false
				elseif c:IsA("GuiObject") then c.Visible = false end -- the old glyph
			end
			UI.new("ImageLabel", {
				Name = "Picture",
				BackgroundTransparency = 1,
				Image = id,
				Size = UDim2.fromScale(1, 1), -- the theme sizes the Icon
				ZIndex = icon.ZIndex + 1,
			}, icon)
		end
	end

	------------------------------------------------------------------
	-- CURRENCIES
	------------------------------------------------------------------
	local stats = UI.get("HUD/Currencies")
	for i, c in ipairs(ctx.asTable(config.Currencies)) do
		local cname = tostring(c.Name or "?")
		local row = stats:FindFirstChild(cname)
		if not row then
			row = UI.clone("CurrencyRow", stats, { Name = cname, LayoutOrder = i }) -- sized like the template
			local n = row:FindFirstChild("CurrencyName")
			if n then n.Text = string.upper(cname) end
		end

		-- icon: c.Icon (AssetIds.Currencies through MenuConfig) or an emoji
		local icon = row:FindFirstChild("Icon")
		local image = icon and icon:FindFirstChild("Image")
		local emoji = icon and icon:FindFirstChild("Emoji")
		local iconId = type(c.Icon) == "string" and c.Icon:match("^rbxassetid://%d+$") and c.Icon or nil
		if image then
			image.Image = iconId or ""
			image.Visible = iconId ~= nil
		end
		if emoji then
			emoji.Visible = iconId == nil
			emoji.Text = tostring(c.Emoji or DEFAULT_EMOJI[cname] or emoji.Text)
		end

		local value = row:FindFirstChild("Value")
		-- the pill behind the amount takes the currency's colour
		local pill = row:FindFirstChild("Pill")
		if pill and typeof(c.Color) == "Color3" then pill.BackgroundColor3 = c.Color end
		local function refresh()
			local v = player:GetAttribute(cname)
			if type(v) ~= "number" then v = 0 end
			if value then value.Text = ctx.commas(v) end
		end
		refresh()
		player:GetAttributeChangedSignal(cname):Connect(refresh)
	end

	------------------------------------------------------------------
	-- INVENTORY BUTTON
	------------------------------------------------------------------
	local inv = UI.get("HUD/InventoryButton")
	inv.Activated:Connect(function()
		ctx.fireRemote("OpenInventory")
		manager.toggle("Inventory")
	end)

	------------------------------------------------------------------
	-- UNIT SLOTS
	------------------------------------------------------------------
	local unitSlots = {}

	-- Returns a usable image id for the rarity, or nil if not set yet.
	local function getFrameImage(rarity)
		local frames = config.RarityFrames
		local id = frames and rarity and frames[rarity]
		if type(id) ~= "string" or id == "" or id == "rbxassetid://0" then
			return nil
		end
		return id
	end

	-- the slot's look when empty (exactly as it is in the ScreenGui)
	local function rememberEmptyLook(slot)
		local g = slot.stroke:FindFirstChildOfClass("UIGradient")
		slot.empty = {
			strokeColor = slot.stroke.Color,
			gradient = g and g.Color,
			gradientRotation = g and g.Rotation,
			glow = slot.glow and slot.glow.BackgroundColor3,
			sub = slot.sub and slot.sub.TextColor3,
		}
	end

	local function applyRarity(slot, rarity)
		-- Don't rebuild (and restart animations) if nothing changed.
		local key = rarity or ""
		if slot.appliedKey == key then return end
		slot.appliedKey = key

		if slot.fxHandle then
			slot.fxHandle:destroy()
			slot.fxHandle = nil
		end

		if not rarity then
			if slot.frameImage then slot.frameImage.Visible = false end
			local g = slot.stroke:FindFirstChildOfClass("UIGradient")
			slot.stroke.Enabled = true
			slot.stroke.Color = slot.empty.strokeColor
			if g then
				g.Enabled = slot.empty.gradient ~= nil
				if slot.empty.gradient then
					g.Color = slot.empty.gradient
					g.Rotation = slot.empty.gradientRotation
				end
			end
			if slot.glow and slot.empty.glow then slot.glow.BackgroundColor3 = slot.empty.glow end
			if slot.sub and slot.empty.sub then slot.sub.TextColor3 = slot.empty.sub end
			return
		end

		local labelColor = UI.setRarityStroke(slot.stroke, rarity, ctx)
		slot.stroke.Enabled = true

		if RarityFX.isAnimated(rarity) then
			-- Animated tier: effects replace images / constant outline
			if slot.frameImage then slot.frameImage.Visible = false end
			slot.fxHandle = RarityFX.attach(slot.card, slot.stroke, rarity, { zIndex = 5 })
		else
			local image = getFrameImage(rarity)
			if image and slot.frameImage then
				slot.frameImage.Image = image
				slot.frameImage.Visible = true
				slot.stroke.Enabled = false
			elseif slot.frameImage then
				slot.frameImage.Visible = false
			end
		end

		local col = ctx.rarityColor(rarity) or labelColor
		if slot.glow then slot.glow.BackgroundColor3 = col end
		if slot.sub then slot.sub.TextColor3 = col end
	end

	local function applySlotData(slot, item, isPending)
		if item then
			local name = "Unnamed"
			if type(item.getName) == "function" then
				name = item:getName()
			end
			slot.name.Text = name
			applyRarity(slot, item.Rarity)
			local level = type(item.getLevel) == "function" and item:getLevel() or nil
			if slot.sub then
				slot.sub.Text = (level and ("LV " .. tostring(level) .. "  ·  ") or "")
					.. string.upper(tostring(item.Rarity or ""))
			end
		else
			slot.name.Text = isPending and "SELECT A UNIT..." or "EMPTY"
			if slot.sub then slot.sub.Text = "EQUIP A UNIT" end
			applyRarity(slot, nil)
		end
		if slot.plus then slot.plus.Visible = item == nil end
		if slot.pending then slot.pending.Visible = isPending == true end
	end

	local function refreshSlotsFromState()
		local pendingSlot = ctx.unitSlots.getPending()
		for i, slot in ipairs(unitSlots) do
			applySlotData(slot, ctx.unitSlots.get(i), pendingSlot == i)
		end
	end

	for i = 1, ctx.numUnitSlots do
		local card = UI.get("HUD/Units/Slot" .. i)
		local slot = {
			card = card,
			stroke = UI.get("RarityStroke", card),
			glow = card:FindFirstChild("Glow"),
			frameImage = card:FindFirstChild("RarityFrame"),
			name = UI.get("UnitName", card),
			sub = card:FindFirstChild("Sub"),
			plus = card:FindFirstChild("Plus"),
			pending = card:FindFirstChild("PendingRing"),
			appliedKey = false,
		}
		rememberEmptyLook(slot)
		unitSlots[i] = slot

		-- Clicking a slot takes you to that unit in your inventory (selected,
		-- scrolled into view, details open). An empty slot just opens the
		-- inventory on the Units tab. Unequipping is done from the details.
		card.Activated:Connect(function()
			local current = ctx.unitSlots.get(i)
			ctx.fireRemote("OpenInventory")
			if type(ctx.inventoryFocusUnit) == "function" then
				local id = current and type(current.getId) == "function" and current:getId() or nil
				ctx.inventoryFocusUnit(id)
			else
				manager.open("Inventory")
			end
		end)
	end

	local function seedFromConfig(units)
		units = ctx.asTable(units)
		for i, u in ipairs(units) do
			ctx.unitSlots.set(i, u)
		end
		refreshSlotsFromState()
	end
	seedFromConfig(config.MainUnits)

	local ItemRegistry = require(ReplicatedStorage:WaitForChild("ItemRegistry"))

	ctx.hookRemote("EquippedSlotsUpdate", function(payload)
		if type(payload) ~= "table" then return end

		for i = 1, ctx.numUnitSlots do
			local raw = payload[i]
			if raw then
				local obj = raw
				if type(raw.getClass) ~= "function" then
					obj = ItemRegistry.wrap(raw)
				end
				if obj then
					ctx.unitSlots.set(i, obj)
				else
					ctx.unitSlots.clear(i)
				end
			else
				ctx.unitSlots.clear(i)
			end
		end
		refreshSlotsFromState()
	end)

	ctx.unitSlots.onChanged(refreshSlotsFromState)
end

return MainHUD
