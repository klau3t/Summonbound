--[[
	InspectOverlay  -  ModuleScript  (GameMenus/Menus)

	Overlay with EVOLVE button + confirmation dialog.

	The TRAITS area shows two kinds of boxes:
	  * Rolled traits (from the trait altar): one box per slot, with the
	    letter grade and the animated rarity outline (shared RarityFX).
	    Empty slots show as "EMPTY SLOT".
	  * The unit's built-in traits (combat hooks), as before.
	Click any box for details.

	Registers ctx.refreshInspectIfOpen so the InventoryMenu can tell
	the overlay to update in place when the underlying unit changes
	(evolves, gets rerolled, ...) without closing and reopening.

	LAYOUT (StarterGui > GameMenus > InspectOverlay > Panel)
	  Header/Title, Close
	  Content/Portrait/Rays, Image, Placeholder, UnitName, Rarity,
	                   SliderTrack (SliderFill, SliderKnob), Evolve
	  Content/Stats/Level, Left1..3, Right1..3, Traits (Templates/TraitBox),
	                TraitDetail (Back, TraitName, Sub, Description, ValuesHeading, Values)
	  EvolveDialog/Target, List (Templates/ReqRow), Close, Cancel, Confirm
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PassiveConfig = require(ReplicatedStorage:WaitForChild("PassiveConfig"))
local PassiveStats  = require(ReplicatedStorage:WaitForChild("PassiveStats"))
local RarityFX      = require(script.Parent.Parent:WaitForChild("RarityFX"))

local InspectOverlay = {}

-- Prints what the overlay sees for the unit's passive slots (set to false to silence).
local DEBUG_PASSIVES = true

local currentGui
local currentUnit
local slider

local function buildOnce(ctx)
	if currentGui then return end
	InspectOverlay._manager = ctx.manager

	local UI = ctx.ui
	local C = UI.Colors
	local player = ctx.player

	currentGui = UI.get("InspectOverlay")
	currentGui.Visible = false
	local panel = UI.get("Panel", currentGui)
	local content = UI.get("Content", panel)
	local closeBtn = UI.get("Header/Close", panel)
	local titlePop = panel:FindFirstChild("Header") and panel.Header:FindFirstChild("Title")
		and panel.Header.Title:FindFirstChild("Pop")
	InspectOverlay._titlePop = titlePop

	local portraitPanel       = UI.get("Portrait", content)
	local portraitRays        = portraitPanel:FindFirstChild("Rays")
	local portrait            = UI.get("Image", portraitPanel)
	local portraitPlaceholder = UI.get("Placeholder", portraitPanel)
	local nameLabel           = UI.get("UnitName", portraitPanel)
	local rarityLabel         = UI.get("Rarity", portraitPanel)
	local sliderTrack         = UI.get("SliderTrack", portraitPanel)
	local sliderFill          = UI.get("SliderFill", sliderTrack)
	local sliderKnob          = UI.get("SliderKnob", sliderTrack)
	local evolveBtn           = UI.get("Evolve", portraitPanel)

	local rightPanel   = UI.get("Stats", content)
	local levelReadout = UI.get("Level", rightPanel)
	local statLinesLeft, statLinesRight = {}, {}
	for i = 1, 3 do
		statLinesLeft[i] = UI.get("Left" .. i, rightPanel)
		statLinesRight[i] = UI.get("Right" .. i, rightPanel)
	end
	local passiveGrid   = UI.get("Traits", rightPanel)
	local passiveDetail = UI.get("TraitDetail", rightPanel)
	local detailBack    = UI.get("Back", passiveDetail)
	local detailName    = UI.get("TraitName", passiveDetail)
	local detailHook    = UI.get("Sub", passiveDetail)
	local detailDesc    = UI.get("Description", passiveDetail)
	local detailValuesHeader = UI.get("ValuesHeading", passiveDetail)
	local detailValues  = UI.get("Values", passiveDetail)

	detailBack.Activated:Connect(function()
		passiveDetail.Visible = false
		passiveGrid.Visible = true
	end)

	-- EVOLUTION DIALOG
	local evolveDialog = UI.get("EvolveDialog", panel)
	local targetLabel  = UI.get("Target", evolveDialog)
	local reqList      = UI.get("List", evolveDialog)
	local cancelTop    = UI.get("Close", evolveDialog)
	local cancelBtn    = UI.get("Cancel", evolveDialog)
	local confirmBtn   = UI.get("Confirm", evolveDialog)
	evolveDialog.Visible = false

	cancelTop.Activated:Connect(function() evolveDialog.Visible = false end)
	cancelBtn.Activated:Connect(function() evolveDialog.Visible = false end)

	confirmBtn.Activated:Connect(function()
		if not currentUnit then return end
		if type(currentUnit.getId) ~= "function" then return end
		ctx.fireRemote("EvolveUnit", currentUnit:getId())
	end)

	local function countMaterial(kind, name, excludeId)
		if type(ctx.getClientInventoryCount) == "function" then
			return ctx.getClientInventoryCount(kind, name, excludeId) or 0
		end
		return 0
	end

	local function populateEvolveDialog(unit)
		UI.clearList(reqList)
		if not unit or type(unit.getEvolutionCost) ~= "function" then return end
		local cost = unit:getEvolutionCost()
		if not cost then return end

		targetLabel.Text = "→ " .. tostring(cost.ToTemplate or "?")

		local rowIndex = 0
		local function addRow(label, have, need)
			rowIndex += 1
			local ok = have >= need
			local row = UI.clone("ReqRow", reqList, { LayoutOrder = rowIndex })
			local tint = row:GetAttribute(ok and "OkColor" or "MissingColor")
			if typeof(tint) == "Color3" then row.BackgroundColor3 = tint end
			UI.get("Label", row).Text = label
			local count = UI.get("Count", row)
			count.Text = tostring(have) .. " / " .. tostring(need)
			count.TextColor3 = ok and C.Green or C.Red
		end

		if (cost.Level or 0) > 0 then
			addRow("Level", unit:getLevel() or 0, cost.Level)
		end
		if (cost.Coins or 0) > 0 then
			addRow("Coins", player:GetAttribute("Coins") or 0, cost.Coins)
		end
		if (cost.Gems or 0) > 0 then
			addRow("Gems", player:GetAttribute("Gems") or 0, cost.Gems)
		end
		for _, entry in ipairs(cost.Units) do
			addRow("Unit: " .. entry.Name,
				countMaterial("Unit", entry.Name, unit:getId()),
				entry.Count)
		end
		for _, entry in ipairs(cost.Items) do
			addRow("Item: " .. entry.Name,
				countMaterial("Item", entry.Name),
				entry.Count)
		end

		if rowIndex == 0 then
			local e = UI.clone("EmptyText", reqList)
			e.Text = "No requirements"
		end
	end

	local function refreshEvolveButton()
		local unit = currentUnit
		if not unit or type(unit.getEvolutionCost) ~= "function" then
			evolveBtn.Visible = false
			return
		end
		local cost = unit:getEvolutionCost()
		if not cost then
			evolveBtn.Visible = false
			return
		end

		evolveBtn.Visible = true

		local lvlOk = (unit:getLevel() or 0) >= (cost.Level or 0)
		local coinsOk = (player:GetAttribute("Coins") or 0) >= (cost.Coins or 0)
		local gemsOk  = (player:GetAttribute("Gems")  or 0) >= (cost.Gems  or 0)

		local unitsOk = true
		for _, entry in ipairs(cost.Units) do
			if countMaterial("Unit", entry.Name, unit:getId()) < entry.Count then
				unitsOk = false
				break
			end
		end
		local itemsOk = true
		for _, entry in ipairs(cost.Items) do
			if countMaterial("Item", entry.Name) < entry.Count then
				itemsOk = false
				break
			end
		end

		if not lvlOk then
			UI.setText(evolveBtn, "LEVEL " .. tostring(cost.Level))
			UI.setLook(evolveBtn, "Locked")
			UI.setTextColor(evolveBtn, C.SubText)
		elseif coinsOk and gemsOk and unitsOk and itemsOk then
			UI.setText(evolveBtn, "EVOLVE")
			UI.setLook(evolveBtn, nil)
			UI.setTextColor(evolveBtn, Color3.fromRGB(6, 42, 23))
		else
			UI.setText(evolveBtn, "INSUFFICIENT")
			UI.setLook(evolveBtn, "Short")
			UI.setTextColor(evolveBtn, C.Text)
		end
	end

	evolveBtn.Activated:Connect(function()
		if not currentUnit then return end
		local cost = currentUnit.getEvolutionCost and currentUnit:getEvolutionCost()
		if not cost then return end
		populateEvolveDialog(currentUnit)
		evolveDialog.Visible = true
	end)

	local dragging = false
	local minLevel, maxLevel = 0, 100

	local function safeCall(unit, methodName, default, ...)
		if not unit then return default end
		local fn = unit[methodName]
		if type(fn) ~= "function" then return default end
		local ok, res = pcall(fn, unit, ...)
		if not ok or res == nil then return default end
		return res
	end

	local function setSliderRatio(ratio, updateUnit)
		ratio = math.clamp(ratio, 0, 1)
		sliderFill.Size = UDim2.fromScale(ratio, 1)
		sliderKnob.Position = UDim2.fromScale(ratio, 0.5)
		local shownLevel = math.floor(minLevel + ratio * (maxLevel - minLevel) + 0.5)
		levelReadout.Text = "LEVEL:  " .. shownLevel .. "  /  " .. maxLevel

		if not updateUnit or not currentUnit then return end

		local stats
		if type(currentUnit.getStatsAtLevel) == "function" then
			local ok, res = pcall(currentUnit.getStatsAtLevel, currentUnit, shownLevel)
			if ok then stats = res end
		end
		stats = stats or {
			BasePower = currentUnit.BasePower or 0,
			PowerPerLevel = currentUnit.PowerPerLevel or 0,
			Power = currentUnit.BasePower or 0,
			Element = currentUnit.Element,
		}

		local totalXpAtLevel = 0
		if type(currentUnit.getTotalXpForLevel) == "function" then
			totalXpAtLevel = safeCall(currentUnit, "getTotalXpForLevel", 0, shownLevel) or 0
		end

		local currentXp = safeCall(currentUnit, "getXP", 0) or 0
		local xpToNext  = safeCall(currentUnit, "getXPToNext", 1) or 1

		local leftLines = {
			"Base Power:  " .. tostring(stats.BasePower or 0),
			"Per Level:  +" .. tostring(stats.PowerPerLevel or 0),
			"Element:  " .. tostring(stats.Element or "—"),
		}
		local rightLines = {
			"Total Power:  " .. ctx.commas(stats.Power or 0),
			"Total XP at Lv " .. shownLevel .. ":  " .. ctx.commas(totalXpAtLevel),
			"Current XP:  " .. ctx.commas(currentXp) .. " / " .. ctx.commas(xpToNext),
		}
		for i = 1, 3 do
			statLinesLeft[i].Text = leftLines[i] or ""
			statLinesRight[i].Text = rightLines[i] or ""
		end
	end

	------------------------------------------------------------------
	-- PASSIVES  (rolled passives first, then the unit's template passives)
	------------------------------------------------------------------
	local function showPassiveDetail(name, subtitle, subtitleColor, description, valuesHeader, valuesText)
		detailName.Text = name
		detailHook.Text = subtitle
		detailHook.TextColor3 = subtitleColor or C.Cyan
		detailDesc.Text = description
		detailValuesHeader.Text = valuesHeader
		detailValues.Text = valuesText

		passiveGrid.Visible = false
		passiveDetail.Visible = true
	end

	local function refreshPassives()
		UI.clearList(passiveGrid)
		passiveDetail.Visible = false
		passiveGrid.Visible = true

		if not currentUnit then return end

		-- template passives (combat hooks)
		local passives = {}
		if type(currentUnit.getPassives) == "function" then
			local ok, res = pcall(currentUnit.getPassives, currentUnit)
			if ok and type(res) == "table" then passives = res end
		end

		-- rolled passive slots
		local slotCount = PassiveStats.getSlotCount(currentUnit)
		local rolled = PassiveStats.getPassives(currentUnit)

		if DEBUG_PASSIVES then
			local valid = 0
			for i = 1, slotCount do
				if PassiveStats.resolve(rolled[i]) then valid += 1 end
			end
			print(string.format("[Inspect] %s (%s): slots=%d, stored=%d, valid=%d, templatePassives=%d",
				tostring(currentUnit.Name), tostring(currentUnit.Rarity),
				slotCount, #rolled, valid, #passives))
		end

		if #passives == 0 and slotCount == 0 then
			local e = UI.clone("EmptyText", passiveGrid)
			e.Text = "No traits"
			return
		end

		local order = 0

		-- Rolled passives (one box per slot)
		for slotIndex = 1, slotCount do
			order += 1
			local info = PassiveStats.resolve(rolled[slotIndex])

			if info then
				local gradeColor = PassiveConfig.getGradeColor(info.Grade)
				local rarityCol = ctx.rarityColor(info.Rarity) or C.Accent

				local box = UI.clone("TraitBox", passiveGrid, { LayoutOrder = order })
				UI.setText(box, string.format('%s\n<font color="#%s">GRADE %s</font>',
					info.Name, gradeColor:ToHex(), info.Grade))
				local boxStroke = UI.get("RarityStroke", box)
				boxStroke.Color = rarityCol
				RarityFX.attach(box, boxStroke, info.Rarity, { scale = 0.6 })

				box.Activated:Connect(function()
					showPassiveDetail(
						info.Name,
						string.format("ROLLED TRAIT  •  SLOT %d  •  %s", slotIndex, string.upper(info.Rarity)),
						rarityCol,
						string.format("Increases %s. Rolled at the trait altar.", info.Label),
						"BONUS",
						string.format("%s\nGrade:  %s\nRarity:  %s", info.Text, info.Grade, info.Rarity)
					)
				end)
			else
				local box = UI.clone("TraitBox", passiveGrid, { LayoutOrder = order })
				UI.setText(box, "EMPTY SLOT")
				UI.setLook(box, "Empty")
				UI.setTextColor(box, C.SubText)
				local st = UI.get("RarityStroke", box)
				st.Color = C.Stroke
				st.Transparency = 0.4
			end
		end

		-- Template passives (combat hooks)
		local rarityColor = C.Accent
		if currentUnit.Rarity then
			rarityColor = ctx.rarityColor(currentUnit.Rarity) or C.Accent
		end

		for _, def in ipairs(passives) do
			order += 1
			local box = UI.clone("TraitBox", passiveGrid, { LayoutOrder = order })
			UI.setText(box, tostring(def.Name or def.Id or "Trait"))
			UI.get("RarityStroke", box).Color = rarityColor

			box.Activated:Connect(function()
				local valueLines = {}
				if type(def.Values) == "table" then
					local keys = {}
					for k in pairs(def.Values) do
						table.insert(keys, k)
					end
					table.sort(keys, function(a, b)
						return tostring(a) < tostring(b)
					end)
					for _, k in ipairs(keys) do
						table.insert(valueLines,
							tostring(k) .. ":  " .. tostring(def.Values[k]))
					end
				end

				showPassiveDetail(
					tostring(def.Name or def.Id or "Trait"),
					"HOOK:  " .. tostring(def.Hook or "—"),
					C.Cyan,
					tostring(def.Description or ""),
					"VALUES",
					#valueLines > 0 and table.concat(valueLines, "\n") or "—"
				)
			end)
		end
	end

	local function refreshOverlayFromUnit(unit)
		currentUnit = unit
		local maxLevel = unit.MaxLevel or 100
		InspectOverlay._minMax(0, maxLevel)

		local icon = unit.Icon
		if type(icon) == "string" and icon ~= "" then
			portrait.Image = icon
			portrait.Visible = true
			portraitPlaceholder.Visible = false
		else
			portrait.Visible = false
			portraitPlaceholder.Visible = true
			portraitPlaceholder.Text = string.sub(unit:getName() or "?", 1, 1)
		end

		nameLabel.Text = unit:getName()
		nameLabel.TextColor3 = ctx.rarityColor(unit.Rarity) or C.Hot
		if portraitRays then portraitRays.BackgroundColor3 = ctx.rarityColor(unit.Rarity) or C.Hot end

		local col = ctx.rarityColor(unit.Rarity) or C.SubText
		rarityLabel.Text = unit.Rarity and
			("◆ " .. string.upper(tostring(unit.Rarity)) .. " ◆") or ""
		rarityLabel.TextColor3 = col

		refreshPassives()
		refreshEvolveButton()

		local lvl = unit:getLevel() or 0
		local ratio = lvl / math.max(maxLevel, 1)
		setSliderRatio(ratio, true)
	end

	local UserInputService = game:GetService("UserInputService")
	local function trackToRatio(x)
		local abs = sliderTrack.AbsolutePosition.X
		local w = sliderTrack.AbsoluteSize.X
		if w <= 0 then return 0 end
		return (x - abs) / w
	end

	sliderTrack.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setSliderRatio(trackToRatio(input.Position.X), true)
		end
	end)
	sliderTrack.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			setSliderRatio(trackToRatio(input.Position.X), true)
		end
	end)

	closeBtn.Activated:Connect(function()
		InspectOverlay.hide()
	end)

	ctx.hookRemote("EvolveResult", function(success, reason, detail)
		if success then
			evolveDialog.Visible = false
			ctx.notify("Evolved into " .. tostring(detail or "a new form") .. "!")
			return
		end

		local messages = {
			cooldown         = "Please wait before evolving again.",
			not_found        = "That unit no longer exists.",
			no_evolution     = "This unit has no evolution.",
			level            = "Insufficient level. Need Lv " .. tostring(detail or "?"),
			coins            = "Insufficient coins. Need " .. tostring(detail or "?"),
			gems             = "Insufficient gems. Need " .. tostring(detail or "?"),
			units            = "Insufficient units. Need more " .. tostring(detail or "?"),
			items            = "Insufficient items. Need more " .. tostring(detail or "?"),
			template_missing = "Evolution target not configured: " .. tostring(detail or "?"),
			ok               = "Evolution succeeded.",
		}
		local msg = messages[reason] or ("Evolution failed: " .. tostring(reason))
		ctx.notify(msg)
	end)

	-- Expose so the InventoryMenu can nudge us to refresh after a push.
	ctx.refreshInspectIfOpen = function(unit)
		if not currentGui or not currentGui.Visible then return end
		if not currentUnit or not unit then return end
		if currentUnit:getId() ~= unit:getId() then return end

		-- Repoint at the fresh instance and redraw.
		refreshOverlayFromUnit(unit)
	end

	InspectOverlay._refs = {
		panel = panel,
		portrait = portrait,
		portraitPlaceholder = portraitPlaceholder,
		nameLabel = nameLabel,
		rarityLabel = rarityLabel,
		levelReadout = levelReadout,
		setSliderRatio = setSliderRatio,
		refreshPassives = refreshPassives,
		refreshEvolveButton = refreshEvolveButton,
		populateEvolveDialog = populateEvolveDialog,
		refreshOverlayFromUnit = refreshOverlayFromUnit,
		evolveBtn = evolveBtn,
	}
	InspectOverlay._minMax = function(min, max)
		minLevel, maxLevel = min, max
	end
end

function InspectOverlay.show(ctx, unit)
	buildOnce(ctx)

	if type(unit) ~= "table" then return end
	if type(unit.getName) ~= "function" then return end
	if type(unit.getLevel) ~= "function" then return end

	InspectOverlay._refs.refreshOverlayFromUnit(unit)

	currentGui.Visible = true
	local pop = InspectOverlay._titlePop
	if pop then
		pop.Scale = 0.4
		game:GetService("TweenService"):Create(pop,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	if ctx.manager and ctx.manager.blurOn then
		ctx.manager.blurOn("inspect")
	end
end

function InspectOverlay.hide()
	if currentGui then currentGui.Visible = false end
	if InspectOverlay._manager and InspectOverlay._manager.blurOff then
		InspectOverlay._manager.blurOff("inspect")
	end
	currentUnit = nil
end

return InspectOverlay
