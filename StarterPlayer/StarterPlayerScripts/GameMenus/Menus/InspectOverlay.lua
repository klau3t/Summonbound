--[[
	InspectOverlay  -  ModuleScript  (GameMenus/Menus)

	Everything about one unit, shown over the other menus.
	  InspectOverlay.show(ctx, unit)    InspectOverlay.hide()

	LAYOUT (StarterGui > GameMenus > InspectOverlay > Panel > Content)
	  Portrait    Icon, Initial, ItemName, RarityText (ItemBase:fillCard), Element,
	              Favorite, LevelText, NextLevel, XPBar, EvolveNote, Evolve
	  Stats       Preview, Slider (Track/Fill, Track/Knob), Stat1..7
	  Traits      Slots, List (Templates/TraitCard, one per slot the unit has)
	  Abilities   All/List (Templates/AbilityRow: abilities, then built-in passives)
	              Detail (Back, Heading, Preview, Number, AbilityName, Kind,
	              Description, Power, Cooldown, Slot1..5)

	Drag the slider to see the stats at a higher level.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")

local PassiveConfig = require(ReplicatedStorage:WaitForChild("PassiveConfig"))
local PassiveStats  = require(ReplicatedStorage:WaitForChild("PassiveStats"))
local RarityFX      = require(script.Parent.Parent:WaitForChild("RarityFX"))

local InspectOverlay = {}

local KEY_SLOTS = { One = 1, Two = 2, Three = 3, Four = 4, Five = 5 }
local ULTIMATE = 5

local view -- built the first time it is shown

local function build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local overlay  = UI.get("InspectOverlay")
	local content  = UI.get("Panel/Content", overlay)
	local portrait = UI.get("Portrait", content)
	local stats    = UI.get("Stats", content)
	local slider   = UI.get("Slider", stats)
	local traits   = UI.get("Traits/List", content)
	local all      = UI.get("Abilities/All", content)
	local detail   = UI.get("Abilities/Detail", content)
	UI.fitGrid(traits, { 1, 62 / 424 }, { 1, 40 / 254 })
	UI.fitGrid(UI.get("List", all), { 1, 104 / 478 }, { 1, 50 / 240 })

	local unit
	local abilities = {}    -- [slot] = ability
	local previewLevel = 0

	local function green(text)
		return string.format('<font color="#%s">%s</font>', C.Green:ToHex(), text)
	end

	------------------------------------------------------------------
	-- UNIT
	------------------------------------------------------------------
	local function renderUnit()
		unit:fillCard(ctx, portrait)
		UI.setText(UI.get("Element", portrait), unit.Element or "Neutral")
		local favorite = unit.Favorite == true
		UI.setText(UI.get("Favorite", portrait), favorite and "★" or "☆")
		UI.setLook(UI.get("Favorite", portrait), favorite and "On" or nil)

		local level, xp, need = unit:getLevel(), unit:getXP(), unit:getXPToNext()
		local maxed = level >= unit.MaxLevel
		UI.get("LevelText", portrait).Text = "Level " .. level .. " / " .. unit.MaxLevel
		UI.get("NextLevel", portrait).Text = maxed and "Highest level" or "XP to level " .. level + 1
		UI.get("XPBar/Fill", portrait).Size = UDim2.fromScale(maxed and 1 or math.clamp(xp / math.max(need, 1), 0, 1), 1)
		UI.setText(UI.get("XPBar", portrait), maxed and "MAX" or ctx.commas(xp) .. " / " .. ctx.commas(need))

		-- which unit it becomes is a surprise, so it is never named here
		local cost = unit:getEvolutionCost()
		local levelOk = cost ~= nil and level >= cost.Level
		UI.get("Evolve", portrait).Visible = levelOk
		UI.get("EvolveNote", portrait).Visible = not levelOk
		UI.get("EvolveNote", portrait).Text = cost and "Evolves at Lv " .. cost.Level or "Can't evolve"
	end

	------------------------------------------------------------------
	-- STATS AT THE PREVIEW LEVEL
	------------------------------------------------------------------
	local function renderStats()
		local level = unit:getLevel()
		local higher = previewLevel > level
		local ratio = previewLevel / math.max(unit.MaxLevel, 1)
		UI.get("Track/Fill", slider).Size = UDim2.fromScale(ratio, 1)
		UI.get("Track/Knob", slider).Position = UDim2.fromScale(ratio, 0.5)
		UI.get("Preview", stats).Text = higher and "Preview level " .. level .. green(" → " .. previewLevel)
			or "Slide to look ahead"

		local power, newPower = unit:getPower(), unit:getStatsAtLevel(previewLevel).Power
		local bonus = PassiveStats.getTotals(unit)
		local xpNeeded = higher and unit:getTotalXpForLevel(previewLevel) - unit:getTotalXpForLevel(level) - unit:getXP() or 0
		local phone = UI.isPhone -- less room for names there
		for i, row in ipairs({
			{ "Power", ctx.commas(power) .. (newPower > power and green(" → " .. ctx.commas(newPower)) or "") },
			{ phone and "Speed" or "Move speed", string.format("+%g", bonus.MoveSpeed) },
			{ "Cooldown", bonus.CooldownReduction > 0 and string.format("-%g%%", bonus.CooldownReduction) or "0%" },
			{ phone and "Crit rate" or "Crit chance", string.format("+%g%%", bonus.CritChance) },
			{ phone and "Crit dmg" or "Crit damage", string.format("+%g%%", bonus.CritDamage) },
			{ "XP gain", string.format("+%g%%", bonus.XPBoost) },
			{ phone and "Needs" or "XP needed", ctx.commas(math.max(0, xpNeeded)) },
		}) do
			local r = UI.get("Stat" .. i, stats)
			r.Key.Text, r.Value.Text = row[1], row[2]
		end
	end

	local dragging = false
	local function dragTo(x)
		local track = slider.Track
		if track.AbsoluteSize.X <= 0 then return end
		local ratio = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		previewLevel = math.max(unit:getLevel(), math.floor(ratio * unit.MaxLevel + 0.5))
		renderStats()
	end
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	slider.InputBegan:Connect(function(input)
		if isPress(input) and unit then
			dragging = true
			dragTo(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if isPress(input) then dragging = false end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and unit and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			dragTo(input.Position.X)
		end
	end)

	------------------------------------------------------------------
	-- TRAITS
	------------------------------------------------------------------
	local function renderTraits()
		UI.clearList(traits)
		local slots = PassiveStats.getSlotCount(unit)
		UI.get("Traits/Slots", content).Text = slots == 0 and "Legendary units and up have traits"
			or slots == 1 and "1 slot" or slots .. " slots"
		local rolled = PassiveStats.getPassives(unit)
		for i = 1, slots do
			local info = PassiveStats.resolve(rolled[i])
			local card = UI.clone("TraitCard", traits, { Name = "Slot" .. i, LayoutOrder = i })
			card.TraitName.Text = info and info.Name or "Empty"
			card.Bonus.Text = info and info.Text or "No trait yet"
			card.Rarity.Text = info and info.Rarity or ""
			UI.setText(card.Grade, info and info.Grade or "")
			if info then
				card.Grade.Label.TextColor3 = PassiveConfig.getGradeColor(info.Grade)
				card.Rarity.TextColor3 = ctx.rarityColor(info.Rarity)
				RarityFX.applyStatic(card.RarityStroke, info.Rarity)
			else
				card.RarityStroke.Color = C.Stroke
			end
		end
	end

	------------------------------------------------------------------
	-- ABILITIES
	------------------------------------------------------------------
	local function showAll()
		detail.Visible = false
		all.Visible = true
	end

	-- slot: 1..5, or nil for a built-in passive
	local function showDetail(def, slot)
		all.Visible = false
		detail.Visible = true
		local count = 0
		for i = 1, ULTIMATE do
			local b = UI.get("Slot" .. i, detail)
			b.Visible = abilities[i] ~= nil
			UI.setSelected(b, i == slot)
			if abilities[i] then count += 1 end
		end
		detail.Heading.Text = not slot and "PASSIVE" or slot == ULTIMATE and "ULTIMATE" or "ABILITY " .. slot .. " OF " .. count
		UI.setText(detail.Number, slot and tostring(slot) or "P")
		detail.AbilityName.Text = def.Name or "?"
		detail.Kind.Text = slot and (def.Element or unit.Element or "") or "Always on"
		detail.Description.Text = def.Description or ""
		detail.Power.Visible = slot ~= nil and def.Power ~= nil
		detail.Power.Value.Text = def.Power and ctx.commas(def.Power) or ""
		detail.Cooldown.Visible = slot ~= nil and def.Cooldown ~= nil
		detail.Cooldown.Value.Text = def.Cooldown and def.Cooldown .. " seconds" or ""
		for _, piece in ipairs({ "Icon", "Initial" }) do
			detail.Preview[piece].Visible = portrait[piece].Visible
		end
		detail.Preview.Icon.Image = portrait.Icon.Image
		detail.Preview.Initial.Text = portrait.Initial.Text
	end

	local function renderAbilities()
		local list = UI.get("List", all)
		UI.clearList(list)
		abilities = {}
		for i, def in ipairs(unit:getAbilities()) do
			abilities[KEY_SLOTS[def.Keybind] or i] = def
		end
		local function addRow(def, slot, order)
			local row = UI.clone("AbilityRow", list, { Name = slot and "Slot" .. slot or "Passive" .. order, LayoutOrder = order })
			UI.setText(row.Number, slot and tostring(slot) or "P")
			UI.setLook(row, slot == ULTIMATE and "Ultimate" or nil)
			row.AbilityName.Text = def.Name or "?"
			row.Summary.Text = def.Description or ""
			row.Cooldown.Text = slot and def.Cooldown and def.Cooldown .. "s" or ""
			row.Activated:Connect(function() showDetail(def, slot) end)
		end
		for slot = 1, ULTIMATE do
			if abilities[slot] then addRow(abilities[slot], slot, slot) end
		end
		for i, def in ipairs(unit:getPassives()) do addRow(def, nil, ULTIMATE + i) end
		all.Hint.Text = (next(abilities) or #unit:getPassives() > 0) and "tap one for more" or "none yet"
		showAll()
	end

	UI.get("Back", detail).Activated:Connect(showAll)
	for i = 1, ULTIMATE do
		UI.get("Slot" .. i, detail).Activated:Connect(function() showDetail(abilities[i], i) end)
	end

	------------------------------------------------------------------
	-- BUTTONS
	------------------------------------------------------------------
	UI.get("Panel/Header/Close", overlay).Activated:Connect(InspectOverlay.hide)
	UI.get("Favorite", portrait).Activated:Connect(function()
		unit.Favorite = not (unit.Favorite == true)
		ctx.fireRemote("ToggleFavorite", unit:getId())
		renderUnit()
	end)
	UI.get("Evolve", portrait).Activated:Connect(function()
		local evolving = unit
		InspectOverlay.hide()
		ctx.openEvolve(evolving)
	end)

	local function show(newUnit)
		unit = newUnit
		previewLevel = unit:getLevel()
		renderUnit()
		renderStats()
		renderTraits()
		renderAbilities()
	end

	-- the server sent new data: the unit may have changed or be gone
	ctx.onInventory(function()
		if not overlay.Visible then return end
		local fresh = ctx.findItem(unit:getId())
		if fresh then show(fresh) else InspectOverlay.hide() end
	end)

	return {
		show = function(newUnit)
			show(newUnit)
			overlay.Visible = true
			ctx.manager.blurOn("inspect")
			local pop = UI.get("Panel/Header/Title/Pop", overlay)
			pop.Scale = 0.4
			TweenService:Create(pop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end,
		hide = function()
			overlay.Visible = false
			dragging = false
			ctx.manager.blurOff("inspect")
		end,
	}
end

function InspectOverlay.show(ctx, unit)
	view = view or build(ctx)
	view.show(unit)
end

function InspectOverlay.hide()
	if view then view.hide() end
end

return InspectOverlay
