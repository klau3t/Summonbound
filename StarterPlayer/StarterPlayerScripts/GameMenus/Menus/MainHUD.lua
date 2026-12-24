--[[
	MainHUD  -  ModuleScript  (GameMenus/Menus)

	Makes the HUD in the GameMenus ScreenGui work (the look is in the
	ScreenGui: StarterGui > GameMenus > HUD).

	  HUD/Nav/Play, Inventory, Warp, Quests   open their menus
	  HUD/Currencies/<Name>                    live values, one per MenuConfig.Currencies
	  HUD/Units/Slot1..3                       equipped units (ItemCard pieces, filled by
	                                           ItemBase:fillCard), + when empty

	Rare and up have an animated outline from RarityFX. Common and Uncommon have a constant
	one, or a frame picture if MenuConfig.RarityFrames has one.

	The effects live in the shared GameMenus/RarityFX module (also used by the
	passive menu and the inspect overlay). Only slots holding an animated
	rarity run any per-frame work.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityFX = require(script.Parent.Parent:WaitForChild("RarityFX"))

local MainHUD = {}

function MainHUD.build(ctx)
	local UI      = ctx.ui
	local C       = UI.Colors
	local player  = ctx.player
	local manager = ctx.manager
	local config  = ctx.config

	------------------------------------------------------------------
	-- NAV
	------------------------------------------------------------------
	for buttonName, menu in pairs({ Play = "Play", Inventory = "Inventory", Warp = "Teleport", Quests = "Quest" }) do
		UI.get("HUD/Nav/" .. buttonName).Activated:Connect(function()
			if menu == "Inventory" then ctx.fireRemote("OpenInventory") end
			manager.toggle(menu)
		end)
	end

	------------------------------------------------------------------
	-- CURRENCIES
	------------------------------------------------------------------
	for _, c in ipairs(ctx.asTable(config.Currencies)) do
		local row = UI.get("HUD/Currencies/" .. c.Name)
		row.Icon.Image = c.Icon or ""
		local function refresh()
			row.Value.Text = ctx.commas(tonumber(player:GetAttribute(c.Name)) or 0)
		end
		refresh()
		player:GetAttributeChangedSignal(c.Name):Connect(refresh)
	end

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

	local function clearRarity(slot)
		if slot.fx then slot.fx:destroy() end
		slot.fx = nil
		slot.card.RarityFrame.Visible = false
		slot.stroke.Enabled = true
	end

	local function applySlot(slot, item, isPending)
		local card = slot.card
		card.SelectedRing.Visible = isPending
		card.Plus.Visible = item == nil
		if not item then
			slot.key = nil
			clearRarity(slot)
			local gradient = slot.stroke:FindFirstChildOfClass("UIGradient")
			if gradient then gradient:Destroy() end
			slot.stroke.Color = C.Stroke
			card.Glow.BackgroundColor3 = C.Stroke
			card.Icon.Visible, card.Initial.Visible, card.Level.Visible = false, false, false
			card.ItemName.Text = isPending and "PICK A UNIT" or "EMPTY"
			card.RarityText.Text = ""
			UI.clearAnimated(card.RarityText)
			return
		end

		-- only redo it (and restart its animation) when something changed
		local key = table.concat({ tostring(item:getId()), tostring(item:getLevel()), tostring(item.Rarity), item:getName() }, "/")
		if slot.key == key then return end
		slot.key = key
		clearRarity(slot)
		item:fillCard(ctx, card)
		card.Equipped.Visible = false
		if RarityFX.isAnimated(item.Rarity) then
			slot.fx = RarityFX.attach(card, slot.stroke, item.Rarity, { zIndex = 5 })
		else
			local image = getFrameImage(item.Rarity)
			card.RarityFrame.Image = image or ""
			card.RarityFrame.Visible = image ~= nil
			slot.stroke.Enabled = image == nil
		end
	end

	local function refreshSlotsFromState()
		local pendingSlot = ctx.unitSlots.getPending()
		for i, slot in ipairs(unitSlots) do
			applySlot(slot, ctx.unitSlots.get(i), pendingSlot == i)
		end
	end

	for i = 1, ctx.numUnitSlots do
		local card = UI.get("HUD/Units/Slot" .. i)
		unitSlots[i] = { card = card, stroke = UI.get("RarityStroke", card) }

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
