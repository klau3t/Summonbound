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

	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player

	currentGui = theme.new("Frame", {
		Name = "InspectOverlay",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 50,
	}, ctx.screen)

	local panel = theme.new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.82, 0.87),
		BackgroundColor3 = C.Bg,
		BorderSizePixel = 0,
		ZIndex = 51,
	}, currentGui)
	theme.sharpCorner(panel)
	theme.outline(panel, 4)
	theme.shadow(panel, 10)
	local dots = theme.halftone(panel, { fade = true, corner = "BR", size = 320, transparency = 0.8 })
	if dots then dots.ZIndex = 51 end

	local header = theme.new("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 0.1),
		ZIndex = 52,
	}, panel)
	-- yellow action burst behind a tilted red comic title
	theme.burst(header, {
		name = "TitleBurst",
		position = UDim2.fromScale(0.11, 0.38),
		size = UDim2.fromScale(0.22, 1.75),
		rotation = -3,
		aspect = 2.6,
		zIndex = 52,
	})
	theme.titleText(header, "INSPECT", {
		name = "Title",
		anchor = Vector2.new(0, 0.5),
		position = UDim2.fromScale(0.03, 0.42),
		size = UDim2.fromScale(0.18, 1),
		rotation = -4,
		color = C.Accent,
		depth = 5,
		align = Enum.TextXAlignment.Left,
		maxSize = 56,
		zIndex = 53,
	})

	local closeBtn = theme.new("TextButton", {
		Name = "Close",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(0.975, 0.5),
		Size = UDim2.fromScale(0.055, 0.7),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Text = "✕",
		TextColor3 = Color3.new(1, 1, 1),
		Font = theme.Fonts.Title,
		TextScaled = true,
		Rotation = 4,
		ZIndex = 53,
	}, header)
	theme.sharpCorner(closeBtn)
	theme.outline(closeBtn, 3)
	theme.new("UIAspectRatioConstraint", {
		AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height,
	}, closeBtn)
	theme.textLimit(closeBtn, 30)
	closeBtn:SetAttribute("InkAlways", true)
	theme.refreshInk(closeBtn)
	theme.shadow(closeBtn, 4)
	theme.makeReactive(closeBtn, { hoverScale = 1.12, ripple = false, tilt = -8 })

	local portraitPanel = theme.panel(panel, {
		Position = UDim2.fromScale(0.03, 0.13),
		Size = UDim2.fromScale(0.4, 0.84),
	})
	portraitPanel.BackgroundColor3 = C.Panel
	portraitPanel.ClipsDescendants = true
	-- rarity-coloured rays behind the portrait
	local portraitRays = theme.sunburst(portraitPanel, {
		position = UDim2.fromScale(0.5, 0.32),
		size = UDim2.fromScale(1.15, 1.15),
		transparency = 0.55,
		zIndex = 52,
	})

	local portrait = theme.new("ImageLabel", {
		Name = "Portrait",
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromScale(0.06, 0.04),
		Size = UDim2.fromScale(0.88, 0.56),
		ZIndex = 53,
	}, portraitPanel)

	local portraitPlaceholder = theme.label(portraitPanel, "?", {
		Position = UDim2.fromScale(0.06, 0.04),
		Size = UDim2.fromScale(0.88, 0.56),
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBlack,
	}, 110)

	local nameLabel = theme.label(portraitPanel, "", {
		Position = UDim2.fromScale(0.06, 0.62),
		Size = UDim2.fromScale(0.88, 0.1),
		TextWrapped = true,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
		ZIndex = 53,
	}, 30)

	local rarityLabel = theme.label(portraitPanel, "", {
		Position = UDim2.fromScale(0.06, 0.73),
		Size = UDim2.fromScale(0.88, 0.06),
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.6,
		ZIndex = 53,
	}, 18)

	local sliderTrack = theme.new("Frame", {
		Name = "SliderTrack",
		BackgroundColor3 = C.BgAccent,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.06, 0.82),
		Size = UDim2.fromScale(0.88, 0.045),
		ZIndex = 53,
	}, portraitPanel)
	theme.sharpCorner(sliderTrack)
	theme.outline(sliderTrack, 2)

	local sliderFill = theme.new("Frame", {
		Name = "SliderFill",
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
	}, sliderTrack)
	theme.sharpCorner(sliderFill)
	theme.new("UIGradient", { Color = theme.Gradients.Hot }, sliderFill)

	local sliderKnob = theme.new("Frame", {
		Name = "SliderKnob",
		BackgroundColor3 = C.Hot,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 14, 0, 22),
		ZIndex = 55,
	}, sliderTrack)
	theme.sharpCorner(sliderKnob)
	theme.outline(sliderKnob, 2)

	local evolveBtn = theme.button(portraitPanel, "EVOLVE", {
		Name = "EvolveButton",
		Position = UDim2.fromScale(0.06, 0.89),
		Size = UDim2.fromScale(0.88, 0.08),
		BackgroundColor3 = C.Accent2,
		TextColor3 = C.Text,
		ZIndex = 55,
		Visible = false,
	}, 18)

	local rightPanel = theme.panel(panel, {
		Position = UDim2.fromScale(0.45, 0.13),
		Size = UDim2.fromScale(0.52, 0.84),
	})
	rightPanel.BackgroundColor3 = C.Panel

	theme.label(rightPanel, "STATS PREVIEW", {
		Position = UDim2.fromScale(0.04, 0.02),
		Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
		ZIndex = 53,
	}, 20)

	local levelReadout = theme.label(rightPanel, "LEVEL: 0", {
		Position = UDim2.fromScale(0.04, 0.085),
		Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Gold,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.6,
		ZIndex = 53,
	}, 22)

	local statLinesLeft = {}
	local statLinesRight = {}
	for i = 1, 3 do
		statLinesLeft[i] = theme.label(rightPanel, "", {
			Position = UDim2.fromScale(0.04, 0.155 + (i - 1) * 0.055),
			Size = UDim2.fromScale(0.44, 0.05),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.SubText,
			Font = Enum.Font.GothamBold,
			TextStrokeTransparency = 0.75,
			ZIndex = 53,
		}, 16)
		statLinesRight[i] = theme.label(rightPanel, "", {
			Position = UDim2.fromScale(0.52, 0.155 + (i - 1) * 0.055),
			Size = UDim2.fromScale(0.44, 0.05),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.SubText,
			Font = Enum.Font.GothamBold,
			TextStrokeTransparency = 0.75,
			ZIndex = 53,
		}, 16)
	end

	theme.label(rightPanel, "TRAITS", {
		Position = UDim2.fromScale(0.04, 0.35),
		Size = UDim2.fromScale(0.92, 0.06),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
		ZIndex = 53,
	}, 20)

	local passiveGrid = theme.new("ScrollingFrame", {
		Name = "PassiveGrid",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.04, 0.42),
		Size = UDim2.fromScale(0.92, 0.55),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.Accent,
		ZIndex = 53,
	}, rightPanel)
	theme.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(120, 68),
		CellPadding = UDim2.fromOffset(14, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, passiveGrid)
	theme.padding(passiveGrid, 10, 10) -- room for outline effects at the edges

	local passiveDetail = theme.new("Frame", {
		Name = "PassiveDetail",
		BackgroundColor3 = C.BgAccent,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.04, 0.42),
		Size = UDim2.fromScale(0.92, 0.55),
		Visible = false,
		ZIndex = 54,
	}, rightPanel)
	theme.sharpCorner(passiveDetail)
	theme.outline(passiveDetail, 2)

	local detailBack = theme.button(passiveDetail, "◀  BACK", {
		Position = UDim2.fromScale(0.03, 0.03),
		Size = UDim2.fromScale(0.25, 0.13),
		BackgroundColor3 = C.Panel2,
		TextColor3 = C.Hot,
		ZIndex = 55,
	}, 16)

	local detailName = theme.label(passiveDetail, "", {
		Position = UDim2.fromScale(0.03, 0.18),
		Size = UDim2.fromScale(0.94, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
		ZIndex = 55,
	}, 24)

	local detailHook = theme.label(passiveDetail, "", {
		Position = UDim2.fromScale(0.03, 0.29),
		Size = UDim2.fromScale(0.94, 0.055),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Cyan,
		Font = Enum.Font.GothamBold,
		TextStrokeTransparency = 0.7,
		ZIndex = 55,
	}, 16)

	local detailDesc = theme.label(passiveDetail, "", {
		Position = UDim2.fromScale(0.03, 0.36),
		Size = UDim2.fromScale(0.94, 0.14),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamMedium,
		ZIndex = 55,
	}, 15)

	local detailValuesHeader = theme.label(passiveDetail, "VALUES", {
		Position = UDim2.fromScale(0.03, 0.51),
		Size = UDim2.fromScale(0.94, 0.055),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
		ZIndex = 55,
	}, 16)

	local detailValues = theme.label(passiveDetail, "", {
		Position = UDim2.fromScale(0.03, 0.58),
		Size = UDim2.fromScale(0.94, 0.38),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = C.Gold,
		Font = Enum.Font.GothamBold,
		TextStrokeTransparency = 0.75,
		ZIndex = 55,
	}, 15)

	detailBack.Activated:Connect(function()
		passiveDetail.Visible = false
		passiveGrid.Visible = true
	end)

	-- EVOLUTION DIALOG
	local evolveDialog = theme.new("Frame", {
		Name = "EvolveDialog",
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 60,
	}, panel)
	theme.sharpCorner(evolveDialog)
	theme.outline(evolveDialog, 4)
	theme.stroke(evolveDialog, C.Accent, 2, 0)

	theme.label(evolveDialog, "EVOLVE UNIT", {
		Position = UDim2.fromScale(0.04, 0.03),
		Size = UDim2.fromScale(0.7, 0.07),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextStrokeTransparency = 0.5,
		ZIndex = 61,
	}, 22)

	local cancelTop = theme.button(evolveDialog, "X", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.97, 0.025),
		Size = UDim2.fromScale(0.05, 0.07),
		BackgroundColor3 = C.Red,
		TextColor3 = C.Text,
		ZIndex = 61,
	}, 22)

	theme.label(evolveDialog, "INTO", {
		Position = UDim2.fromScale(0.04, 0.12),
		Size = UDim2.fromScale(0.9, 0.04),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
		ZIndex = 61,
	}, 12)

	local targetLabel = theme.label(evolveDialog, "", {
		Position = UDim2.fromScale(0.04, 0.16),
		Size = UDim2.fromScale(0.9, 0.07),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		ZIndex = 61,
	}, 24)

	theme.label(evolveDialog, "REQUIREMENTS", {
		Position = UDim2.fromScale(0.04, 0.25),
		Size = UDim2.fromScale(0.9, 0.04),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
		ZIndex = 61,
	}, 12)

	local reqList = theme.scroller(evolveDialog, {
		Position = UDim2.fromScale(0.04, 0.30),
		Size = UDim2.fromScale(0.92, 0.53),
		ZIndex = 61,
	})

	local cancelBtn = theme.button(evolveDialog, "CANCEL", {
		Position = UDim2.fromScale(0.04, 0.86),
		Size = UDim2.fromScale(0.44, 0.1),
		BackgroundColor3 = C.Panel2,
		TextColor3 = C.Text,
		ZIndex = 61,
	}, 18)

	local confirmBtn = theme.button(evolveDialog, "EVOLVE", {
		Position = UDim2.fromScale(0.52, 0.86),
		Size = UDim2.fromScale(0.44, 0.1),
		BackgroundColor3 = C.Accent2,
		TextColor3 = C.Text,
		ZIndex = 61,
	}, 18)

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
		theme.clearList(reqList)
		if not unit or type(unit.getEvolutionCost) ~= "function" then return end
		local cost = unit:getEvolutionCost()
		if not cost then return end

		targetLabel.Text = "→ " .. tostring(cost.ToTemplate or "?")

		local rowIndex = 0
		local function addRow(label, have, need)
			rowIndex += 1
			local ok = have >= need
			local row = theme.new("Frame", {
				BackgroundColor3 = ok and Color3.fromRGB(214, 247, 224) or Color3.fromRGB(255, 220, 226),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 32),
				LayoutOrder = rowIndex,
			}, reqList)
			theme.sharpCorner(row)
			theme.outline(row, 2)

			theme.label(row, label, {
				Position = UDim2.fromScale(0.05, 0.1),
				Size = UDim2.fromScale(0.55, 0.8),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = C.Text,
				Font = Enum.Font.GothamBold,
				ZIndex = 62,
			}, 14)

			theme.label(row, tostring(have) .. " / " .. tostring(need), {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(0.95, 0.5),
				Size = UDim2.fromScale(0.4, 0.8),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = ok and C.Green or C.Red,
				Font = Enum.Font.GothamBlack,
				ZIndex = 62,
			}, 14)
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
			theme.label(reqList, "No requirements", {
				Size = UDim2.new(1, 0, 0, 30),
				TextColor3 = C.SubText,
				Font = Enum.Font.GothamBold,
			}, 13)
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
			evolveBtn.Text = "LEVEL " .. tostring(cost.Level)
			theme.setBase(evolveBtn, C.Panel2)
			evolveBtn.TextColor3 = C.SubText
		elseif coinsOk and gemsOk and unitsOk and itemsOk then
			evolveBtn.Text = "EVOLVE"
			theme.setBase(evolveBtn, C.Green)
			evolveBtn.TextColor3 = C.Bg
		else
			evolveBtn.Text = "INSUFFICIENT"
			theme.setBase(evolveBtn, C.Red)
			evolveBtn.TextColor3 = C.Text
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
		theme.clearList(passiveGrid)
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
			theme.label(passiveGrid, "No traits", {
				Size = UDim2.new(1, 0, 0, 30),
				TextColor3 = C.SubText,
				Font = Enum.Font.GothamBold,
			}, 16)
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

				local box = theme.button(passiveGrid,
					string.format('%s\n<font color="#%s">GRADE %s</font>',
						info.Name, gradeColor:ToHex(), info.Grade), {
						BackgroundColor3 = C.Panel2,
						TextColor3 = C.Text,
						Font = Enum.Font.GothamBlack,
						RichText = true,
						LayoutOrder = order,
						ZIndex = 54,
						NoRipple = true, -- don't clip the rarity effect
					}, 16)
				local boxStroke = theme.stroke(box, rarityCol, 2, 0)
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
				local box = theme.button(passiveGrid, "EMPTY SLOT", {
					BackgroundColor3 = C.BgAccent,
					TextColor3 = C.SubText,
					Font = Enum.Font.GothamBold,
					LayoutOrder = order,
					ZIndex = 54,
				}, 14)
				theme.stroke(box, C.Stroke, 2, 0.4)
			end
		end

		-- Template passives (combat hooks)
		local rarityColor = C.Accent
		if currentUnit.Rarity then
			rarityColor = ctx.rarityColor(currentUnit.Rarity) or C.Accent
		end

		for _, def in ipairs(passives) do
			order += 1
			local box = theme.button(passiveGrid,
				tostring(def.Name or def.Id or "Trait"), {
					BackgroundColor3 = C.Panel2,
					TextColor3 = C.Text,
					Font = Enum.Font.GothamBlack,
					LayoutOrder = order,
					ZIndex = 54,
				}, 18)
			theme.stroke(box, rarityColor, 2, 0)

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
		theme.setBurstColor(portraitRays, ctx.rarityColor(unit.Rarity) or C.Hot)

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
