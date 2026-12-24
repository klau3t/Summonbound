--[[
	PassiveMenu  -  ModuleScript  (StarterPlayerScripts/GameMenus/Menus/PassiveMenu)

	Opened by the PassivePad watcher in GameMenus. Lets the player pick a
	Legendary+ unit and roll its passive slots with Gems.

	Layout:   [ unit picker ] [ slots + roll ] [ rarity safeguards ]

	  * Every passive is unique (own rarity + own stat) and rolls with a
	    letter grade D..S that decides how strong its bonus is.
	  * Slots can be LOCKED so they are kept and not charged.
	  * SAFEGUARD buttons (right): pick rarities. If a roll would replace a
	    passive of a selected rarity, an "are you sure?" popup appears first.
	    (Session-only setting, not saved.)

	  * Passive slot outlines use the same animated rarity effects as the
	    HUD unit slots (shared RarityFX module).
	  * Rolling plays a slot-machine animation per slot: passives scroll
	    down, slow down, and the real result clunks into place, then the
	    grade letter slams in. Reels stop one after another.

	Pure view layer: it shows what the server pushes and fires RollPassives.

	LAYOUT (StarterGui > GameMenus > PassivesMenu)
	  Content/Units/Grid, Empty            unit cards (Templates/ItemCard)
	  Content/Detail/UnitName, Sub, SlotRow (Templates/TraitSlot), Totals,
	                 Legend, Balance, Roll, Empty
	  Content/Safeguard/List/<Rarity>      one toggle per PassiveConfig.RarityOrder
	  Content/ConfirmDialog/Box/List, Cancel, Go
	The spinning reels are short-lived effects made in code.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local RarityFX = require(script.Parent.Parent:WaitForChild("RarityFX"))
local SoundConfig = require(ReplicatedStorage:WaitForChild("SummonSoundConfig"))

local PassiveMenu = {}

local FAIL_MESSAGES = {
	cooldown   = "Slow down!",
	restricted = "Trait rolls aren't available for your account. Nothing was spent.",
	policy_error = "We couldn't check if you can roll. Nothing was spent. Try again soon.",
	not_found  = "Unit not found.",
	too_far    = "Move closer to the altar.",
	no_slots   = "This unit has no trait slots.",
	all_locked = "Unlock at least one slot to roll.",
}

function PassiveMenu.build(ctx)
	local UI      = ctx.ui
	local C       = UI.Colors
	local player  = ctx.player
	local manager = ctx.manager

	local PassiveConfig = require(ReplicatedStorage:WaitForChild("PassiveConfig"))
	local PassiveStats  = require(ReplicatedStorage:WaitForChild("PassiveStats"))
	local ItemRegistry  = require(ReplicatedStorage:WaitForChild("ItemRegistry"))

	local content = manager.bind(UI, "Passives")

	-- plain text label for the reel effect
	local function label(parent, text, props, maxSize)
		local l = UI.new("TextLabel", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = text or "",
			TextColor3 = C.Text,
			FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"),
			TextScaled = true,
			Size = UDim2.fromScale(1, 1),
		})
		for k, v in pairs(props or {}) do l[k] = v end
		UI.new("UITextSizeConstraint", { MaxTextSize = maxSize or 14, MinTextSize = 6 }, l)
		l.Parent = parent
		return l
	end

	------------------------------------------------------------------
	-- STATE
	------------------------------------------------------------------
	local eligibleUnits = {}     -- wrapped Unit instances that have slots
	local selectedId = nil
	local locked = {}            -- [slotIndex] = true  (selected unit only)
	local animating = false
	local slotRefs = {}          -- [slotIndex] = { frame, stroke, tier, name, value, grade }
	local confirmRarities = {}   -- [rarityName] = true  (safeguards)
	local pendingRoll = nil      -- { unitId, lockedList } while the popup is open

	local function getSelected()
		for _, u in ipairs(eligibleUnits) do
			if u.Id == selectedId then return u end
		end
		return nil
	end

	local function lockCoins()
		local v = player:GetAttribute(PassiveConfig.LockCurrency)
		if type(v) ~= "number" then v = 0 end
		return v
	end

	local function gems()
		local v = player:GetAttribute(PassiveConfig.Currency)
		if type(v) ~= "number" then v = 0 end
		return v
	end

	------------------------------------------------------------------
	-- LOOK UP THE SCREENGUI PIECES
	------------------------------------------------------------------
	local grid        = UI.get("Units/Grid", content)
	local emptyList   = UI.get("Units/Empty", content)

	local midPanel    = UI.get("Detail", content)
	local headerName  = UI.get("UnitName", midPanel)
	local headerSub   = UI.get("Sub", midPanel)
	local slotRow     = UI.get("SlotRow", midPanel)
	local totalsLabel = UI.get("Totals", midPanel)
	local legendLabel = UI.get("Legend", midPanel)
	local gemsLabel   = UI.get("Balance", midPanel)
	local rollBtn     = UI.get("Roll", midPanel)
	local emptyDetail = UI.get("Empty", midPanel)

	local rarityList  = UI.get("Safeguard/List", content)
	local rarityButtons = {}

	local function refreshRarityButton(rarity)
		local ref = rarityButtons[rarity]
		if not ref then return end
		local on = confirmRarities[rarity] == true
		UI.setText(ref.btn, (on and "✓ " or "") .. string.upper(rarity))
		UI.setSelected(ref.btn, on)
		UI.setTextColor(ref.btn, on and C.Text or ref.color)
		if ref.stroke then ref.stroke.Thickness = on and 3 or 2 end
	end

	for _, rarity in ipairs(PassiveConfig.RarityOrder) do
		local btn = rarityList:FindFirstChild(rarity)
		if btn then
			local col = ctx.rarityColor(rarity) or C.SubText
			local stroke = btn:FindFirstChild("RarityStroke")
			if stroke then stroke.Color = col end
			rarityButtons[rarity] = { btn = btn, stroke = stroke, color = col }
			refreshRarityButton(rarity)
			btn.Activated:Connect(function()
				confirmRarities[rarity] = (not confirmRarities[rarity]) or nil
				refreshRarityButton(rarity)
			end)
		end
	end

	local confirmDialog = UI.get("ConfirmDialog", content)
	local confirmList   = UI.get("Box/List", confirmDialog)
	local confirmCancel = UI.get("Box/Cancel", confirmDialog)
	local confirmGo     = UI.get("Box/Go", confirmDialog)
	confirmDialog.Visible = false

	local function closeConfirm()
		pendingRoll = nil
		confirmDialog.Visible = false
	end

	confirmCancel.Activated:Connect(closeConfirm)

	------------------------------------------------------------------
	-- HELPERS
	------------------------------------------------------------------
	local function unlockedCount(slotCount)
		local n = 0
		for i = 1, slotCount do
			if not locked[i] then n += 1 end
		end
		return n
	end

	local function updateRollButton()
		local unit = getSelected()
		if not unit then return end

		local slotCount = PassiveStats.getSlotCount(unit)
		local n = unlockedCount(slotCount)
		local cost = PassiveConfig.getRollCost(n)
		local lockedN = slotCount - n
		local lockCost = PassiveConfig.getLockCost(lockedN)

		if animating then
			UI.setText(rollBtn, "ROLLING...")
			UI.setLook(rollBtn, "Off")
		else
			local text = string.format("ROLL %d SLOT%s  -  %s %s",
				n, n == 1 and "" or "S", ctx.commas(cost), string.upper(PassiveConfig.Currency))
			if lockCost > 0 then
				text ..= string.format("  +  %s %s", ctx.commas(lockCost), string.upper(PassiveConfig.LockCurrency))
			end
			UI.setText(rollBtn, text)
			local affordable = gems() >= cost and (lockCost == 0 or lockCoins() >= lockCost)
			UI.setLook(rollBtn, (not affordable) and "Off" or nil)
		end
		gemsLabel.Text = string.upper(PassiveConfig.Currency) .. ":  " .. ctx.commas(gems())
			.. "    " .. string.upper(PassiveConfig.LockCurrency) .. ":  " .. ctx.commas(lockCoins())
	end

	local function totalsText(unit)
		local totals = PassiveStats.getTotals(unit)
		local parts = {}
		for _, stat in ipairs(PassiveConfig.Stats) do
			local v = totals[stat.Id]
			if v and v > 0 then
				table.insert(parts, PassiveStats.format(stat.Id, v))
			end
		end
		if #parts == 0 then
			return "No trait bonuses yet."
		end
		return "TOTAL BONUS:   " .. table.concat(parts, "   •   ")
	end

	local function clearSlotRow()
		slotRefs = {}
		for _, c in ipairs(slotRow:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
	end

	------------------------------------------------------------------
	-- SLOT BOX
	------------------------------------------------------------------
	local renderDetail -- forward declaration

	local function buildSlotBox(index, entry, slotCount)
		local info = PassiveStats.resolve(entry) -- nil = empty (or old-format)

		local width = math.min(0.42, (1 - 0.02 * (slotCount - 1)) / slotCount)
		local frame = UI.clone("TraitSlot", nil, { Name = "Slot" .. index, LayoutOrder = index })
		frame.Size = UDim2.fromScale(width, 1)

		local tierColor = info and (ctx.rarityColor(info.Rarity) or C.SubText) or C.Stroke
		local stroke = UI.get("RarityStroke", frame)
		stroke.Color = tierColor

		UI.get("SlotLabel", frame).Text = "SLOT " .. index

		-- letter grade (top-right)
		local grade = UI.get("Grade", frame)
		grade.Text = info and info.Grade or ""
		grade.TextColor3 = info and PassiveConfig.getGradeColor(info.Grade) or C.SubText

		local tier = UI.get("Tier", frame)
		tier.Text = info and string.upper(info.Rarity) or ""
		tier.TextColor3 = tierColor

		local name = UI.get("TraitName", frame)
		name.Text = info and info.Name or "EMPTY"
		name.TextColor3 = info and C.Text or C.SubText

		local value = UI.get("Value", frame)
		value.Text = info and info.Text or ""

		local lockBtn = UI.get("Lock", frame)
		lockBtn.Visible = info ~= nil
		if info then
			local isLocked = locked[index] == true
			UI.setText(lockBtn, isLocked and "LOCKED" or "LOCK")
			UI.setLook(lockBtn, isLocked and "On" or nil)
			UI.setTextColor(lockBtn, isLocked and Color3.fromRGB(6, 42, 23) or C.Pale)

			lockBtn.Activated:Connect(function()
				if animating then return end
				if not locked[index] and unlockedCount(slotCount) <= 1 then
					ctx.notify("Keep at least one slot unlocked.")
					return
				end
				locked[index] = (not locked[index]) or nil
				renderDetail()
			end)
		end
		frame.Parent = slotRow

		-- Same animated rarity outline as the HUD unit slots
		local fxHandle = nil
		if info then
			fxHandle = RarityFX.attach(frame, stroke, info.Rarity, { scale = 0.85 })
		end

		slotRefs[index] = {
			frame = frame, stroke = stroke, tier = tier,
			name = name, value = value, grade = grade, fx = fxHandle,
		}
	end

	------------------------------------------------------------------
	-- DETAIL RENDER
	------------------------------------------------------------------
	function renderDetail()
		if animating then return end

		local unit = getSelected()
		clearSlotRow()

		local hasUnit = unit ~= nil
		emptyDetail.Visible = not hasUnit
		headerName.Visible = hasUnit
		headerSub.Visible = hasUnit
		totalsLabel.Visible = hasUnit
		legendLabel.Visible = hasUnit
		gemsLabel.Visible = hasUnit
		rollBtn.Visible = hasUnit
		if not hasUnit then return end

		local slotCount = PassiveStats.getSlotCount(unit)
		local passives = PassiveStats.getPassives(unit)

		headerName.Text = unit:getName()
		headerName.TextColor3 = ctx.rarityColor(unit.Rarity) or C.Text
		headerSub.Text = string.format("%s  •  %d trait slot%s  •  lock a slot to keep it",
			string.upper(tostring(unit.Rarity)), slotCount, slotCount == 1 and "" or "s")

		for i = 1, slotCount do
			buildSlotBox(i, passives[i], slotCount)
		end

		totalsLabel.Text = totalsText(unit)
		updateRollButton()
	end

	------------------------------------------------------------------
	-- UNIT LIST RENDER
	------------------------------------------------------------------
	local function renderList()
		UI.clearList(grid)

		emptyList.Visible = #eligibleUnits == 0

		for i, unit in ipairs(eligibleUnits) do
			local card = unit:renderCard(ctx, grid, i, unit.Id == selectedId)
			card.Activated:Connect(function()
				if animating then return end
				if selectedId ~= unit.Id then
					selectedId = unit.Id
					locked = {}
					closeConfirm()
				end
				renderList()
				renderDetail()
			end)
		end
	end

	local function rebuildEligible(rawUnits)
		eligibleUnits = {}
		for _, raw in ipairs(rawUnits) do
			local obj = raw
			if type(raw.getClass) ~= "function" then
				obj = ItemRegistry.wrap(raw)
			end
			if obj and PassiveStats.getSlotCount(obj) > 0 then
				table.insert(eligibleUnits, obj)
			end
		end

		table.sort(eligibleUnits, function(a, b)
			local sa, sb = PassiveStats.getSlotCount(a), PassiveStats.getSlotCount(b)
			if sa ~= sb then return sa > sb end
			return tostring(a.Name) < tostring(b.Name)
		end)

		if selectedId and not getSelected() then
			selectedId = nil
			locked = {}
			closeConfirm()
		end
	end

	------------------------------------------------------------------
	-- SLOT-MACHINE ROLL ANIMATION
	-- Each rolled slot becomes a reel. Random passives scroll DOWN past a
	-- window, slow down, and the real result (sent by the server) rolls
	-- into place with a little overshoot "clunk". Reels stop one after the
	-- other, then the grade letter slams in.
	------------------------------------------------------------------
	local REEL_BASE_TIME   = 1.5   -- first reel's spin time (seconds)
	local REEL_STAGGER     = 0.55  -- each next reel stops this much later
	local REEL_BASE_CELLS  = 12    -- passives on the first reel
	local REEL_EXTRA_CELLS = 4     -- later reels spin through more
	local REEL_OVERSHOOT   = 0.16  -- how far past the result it slides before settling
	local SETTLE_DELAY     = 0.6   -- pause after the last reel before redrawing

	-- Window region inside a slot box. Matches the static labels so the
	-- landed result lines up exactly with the final layout.
	local WINDOW_Y, WINDOW_H = 0.22, 0.53

	local function randomGradeName()
		return PassiveConfig.Grades[math.random(#PassiveConfig.Grades)].Name
	end

	-- Reel sounds: a tick as cells pass, and a rarity-specific sound on landing
	-- (same SummonSoundConfig as the summon reveal; a higher grade adds pitch).
	local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythical = 6, Mythic = 6 }
	local GRADE_PITCH = { D = 1, C = 1.04, B = 1.08, A = 1.14, S = 1.22 }
	local lastTick = 0

	local function playSound(id, volume, pitch)
		if type(id) ~= "string" or id == "" then return end
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = volume or 0.5
		s.PlaybackSpeed = pitch or 1
		s.Parent = SoundService
		s:Play()
		s.Ended:Connect(function() s:Destroy() end)
		Debris:AddItem(s, 6)
	end

	local function playTick()
		local now = os.clock()
		if now - lastTick < 0.05 then return end
		lastTick = now
		local t = SoundConfig.Tick
		playSound(t.Id, t.Volume, (t.Pitch or 1) * (0.95 + math.random() * 0.1))
	end

	local function playLandSound(rarity, grade)
		local def = SoundConfig.Default
		local cfg = SoundConfig.Reveal[rarity] or {}
		local layers = cfg.Layers or def.Layers
		local step = cfg.Step or def.Step
		local pitch = (cfg.Pitch or def.Pitch) * (GRADE_PITCH[grade] or 1)
		for i = 1, layers do
			task.delay((i - 1) * 0.07, function()
				playSound(cfg.Id or def.Id, cfg.Volume or def.Volume, pitch * (step ^ (i - 1)))
			end)
		end
	end

	-- expanding ring around a slot
	local function ring(frame, color, delay, thickness)
		task.delay(delay, function()
			if not frame.Parent then return end
			local f = UI.new("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				ZIndex = 20,
				Active = false,
			}, frame)
			UI.new("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
			local st = UI.new("UIStroke", {
				Color = color, Thickness = thickness, Transparency = 0.1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, f)
			local tw = TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.fromScale(1.6, 1.35) })
			TweenService:Create(st, TweenInfo.new(0.5), { Transparency = 1, Thickness = 1 }):Play()
			tw.Completed:Connect(function() f:Destroy() end)
			tw:Play()
		end)
	end

	-- Returns the cell's UIScale so the reactive loop can grow it near the center.
	local function fillCell(cell, def, gradeName)
		local col = ctx.rarityColor(def.Rarity) or C.SubText

		-- rarity-tinted backdrop
		local bg = UI.new("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 3,
			Active = false,
		}, cell)
		UI.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(col:Lerp(C.Panel2, 0.6), C.Panel2),
		}, bg)
		local cellScale = UI.new("UIScale", { Scale = 1 }, cell)

		label(cell, string.upper(def.Rarity), {
			Position = UDim2.fromScale(0.06, 0.038),
			Size = UDim2.fromScale(0.88, 0.17),
			TextColor3 = col,
			Font = Enum.Font.GothamBold,
		}, 12)
		label(cell, def.Name, {
			Position = UDim2.fromScale(0.04, 0.226),
			Size = UDim2.fromScale(0.92, 0.32),
			TextWrapped = true,
			TextColor3 = C.Text,
			Font = Enum.Font.GothamBlack,
		}, 16)
		label(cell, PassiveStats.format(def.Stat, def.Values[gradeName]), {
			Position = UDim2.fromScale(0.04, 0.585),
			Size = UDim2.fromScale(0.92, 0.377),
			TextWrapped = true,
			TextColor3 = C.Hot,
			Font = Enum.Font.GothamBold,
		}, 13)
		return cellScale
	end

	local function popScale(gui, from, time)
		local s = gui:FindFirstChild("PopScale") or UI.new("UIScale", { Name = "PopScale" }, gui)
		s.Scale = from
		TweenService:Create(s, TweenInfo.new(time or 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }):Play()
	end

	local function flash(frame, color, startTransparency)
		local f = UI.new("Frame", {
			Name = "Flash",
			BackgroundColor3 = color,
			BackgroundTransparency = startTransparency or 0.25,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 20,
		}, frame)
		local tw = TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 })
		tw.Completed:Connect(function() f:Destroy() end)
		tw:Play()
	end

	-- Spins one slot. Calls onLanded() when the result has settled.
	local function spinReel(ref, finalDef, finalGrade, order, onLanded)
		if ref.fx then
			ref.fx:destroy()
			ref.fx = nil
		end

		ref.tier.Visible = false
		ref.name.Visible = false
		ref.value.Visible = false

		local window = UI.new("Frame", {
			Name = "ReelWindow",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromScale(0, WINDOW_Y),
			Size = UDim2.fromScale(1, WINDOW_H),
			ZIndex = 14,
		}, ref.frame)

		-- top/bottom edges fade into the paper so it reads like a reel drum
		local shade = UI.new("Frame", {
			BackgroundColor3 = C.Bg,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 4,
		}, window)
		UI.new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(0.25, 1),
				NumberSequenceKeypoint.new(0.75, 1),
				NumberSequenceKeypoint.new(1, 0.3),
			}),
		}, shade)

		-- The strip: cell 1 (top) is the real result, the rest are random.
		local n = REEL_BASE_CELLS + (order - 1) * REEL_EXTRA_CELLS
		local strip = UI.new("Frame", {
			Name = "Strip",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, n),
			Position = UDim2.fromScale(0, -(n - 1)),
			ZIndex = 3,
		}, window)
		local records = {}
		for i = 1, n do
			local cell = UI.new("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0, (i - 1) / n),
				Size = UDim2.fromScale(1, 1 / n),
				ZIndex = 3,
			}, strip)
			local def = finalDef
			local gradeName = finalGrade
			if i ~= 1 then
				def = PassiveConfig.Passives[math.random(#PassiveConfig.Passives)]
				gradeName = randomGradeName()
			end
			records[i] = {
				scale = fillCell(cell, def, gradeName),
				color = ctx.rarityColor(def.Rarity) or C.SubText,
			}
		end

		-- tinted glow behind the reel that follows the passive in the middle
		local glow = UI.new("Frame", {
			BackgroundColor3 = C.Accent,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
			Active = false,
		}, window)

		-- side pointers marking the focus line
		for _, side in ipairs({ { "▶", 0 }, { "◀", 1 } }) do
			label(window, side[1], {
				AnchorPoint = Vector2.new(side[2], 0.5),
				Position = UDim2.fromScale(side[2], 0.5),
				Size = UDim2.fromOffset(14, 18),
				TextColor3 = C.Hot,
				ZIndex = 5,
			}, 14)
		end

		-- Reactive: cells near the middle grow and brighten, the glow and
		-- outline take the color of the passive in focus, and a tick plays as
		-- each one passes. Purely visual / audio.
		local nearest = 0
		local reactive = RunService.RenderStepped:Connect(function()
			if not window.Parent then return end
			local cellH = window.AbsoluteSize.Y
			if cellH <= 0 then return end
			local centerY = window.AbsolutePosition.Y + cellH / 2
			local stripY = strip.AbsolutePosition.Y
			local bestI, bestD = 1, math.huge
			for i, r in ipairs(records) do
				local d = math.abs(stripY + (i - 0.5) * cellH - centerY) / cellH
				if d < bestD then bestI, bestD = i, d end
				r.scale.Scale = 0.86 + 0.14 * math.clamp(1 - d, 0, 1)
			end
			if bestI ~= nearest then
				nearest = bestI
				playTick()
			end
			local col = records[nearest].color
			glow.BackgroundColor3 = glow.BackgroundColor3:Lerp(col, 0.3)
			glow.BackgroundTransparency = 0.85 - 0.2 * math.clamp(1 - bestD, 0, 1)
		end)

		-- Grade letter flickers while spinning
		local spinning = true
		task.spawn(function()
			while spinning do
				local g = PassiveConfig.Grades[math.random(#PassiveConfig.Grades)]
				ref.grade.Text = g.Name
				ref.grade.TextColor3 = g.Color
				ref.stroke.Color = ctx.rarityColor(
					PassiveConfig.Passives[math.random(#PassiveConfig.Passives)].Rarity) or C.Stroke
				task.wait(0.07)
			end
		end)

		local spinTime = REEL_BASE_TIME + (order - 1) * REEL_STAGGER
		local spin = TweenService:Create(strip,
			TweenInfo.new(spinTime, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0, REEL_OVERSHOOT) })

		spin.Completed:Connect(function()
			-- clunk back up into place
			local settle = TweenService:Create(strip,
				TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale(0, 0) })

			settle.Completed:Connect(function()
				spinning = false
				reactive:Disconnect()

				local rarityCol = ctx.rarityColor(finalDef.Rarity) or C.SubText
				local gradeInfo = PassiveConfig.GradeByName[finalGrade]
				local isBig = finalGrade == "S" or finalGrade == "A" or finalDef.Rarity == "Mythical"

				-- swap the reel for the static labels (same positions)
				window:Destroy()
				ref.tier.Text = string.upper(finalDef.Rarity)
				ref.tier.TextColor3 = rarityCol
				ref.name.Text = finalDef.Name
				ref.name.TextColor3 = C.Text
				ref.value.Text = PassiveStats.format(finalDef.Stat, finalDef.Values[finalGrade])
				ref.tier.Visible = true
				ref.name.Visible = true
				ref.value.Visible = true

				-- grade slams in
				ref.grade.Text = finalGrade
				ref.grade.TextColor3 = gradeInfo and gradeInfo.Color or C.Text
				popScale(ref.grade, isBig and 2.6 or 1.9, 0.45)

				-- slot thump + outline pulse + flash
				popScale(ref.frame, 1.08, 0.35)
				ref.fx = RarityFX.attach(ref.frame, ref.stroke, finalDef.Rarity, { scale = 0.85 })
				ref.stroke.Thickness = 7
				TweenService:Create(ref.stroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Thickness = 3 }):Play()
				flash(ref.frame, isBig and (gradeInfo and gradeInfo.Color or C.Gold) or Color3.new(1, 1, 1),
					isBig and 0.1 or 0.45)

				-- rarity sound, rings and a shake (more for rarer / higher grades)
				local rank = RANK[finalDef.Rarity] or 1
				playLandSound(finalDef.Rarity, finalGrade)
				if rank >= 3 or isBig then
					ring(ref.frame, rarityCol, 0, 5)
					if rank >= 5 or isBig then
						ring(ref.frame, rarityCol:Lerp(Color3.new(1, 1, 1), 0.5), 0.12, 3)
					end
					if finalGrade == "S" then ring(ref.frame, gradeInfo and gradeInfo.Color or C.Gold, 0.24, 6) end
				end
				if rank >= 4 or isBig then
					task.spawn(function()
						local amp = math.min(rank, 6) * 0.5 + (isBig and 1.5 or 0)
						local t0 = os.clock()
						while os.clock() - t0 < 0.3 and ref.frame.Parent do
							local fall = 1 - (os.clock() - t0) / 0.3
							ref.frame.Rotation = (math.random() - 0.5) * 2 * amp * fall
							task.wait()
						end
						if ref.frame.Parent then ref.frame.Rotation = 0 end
					end)
				end

				onLanded(isBig)
			end)
			settle:Play()
		end)
		spin:Play()
	end

	local function playRollAnimation(results)
		local reels = {}
		for _, r in ipairs(results) do
			if type(r) == "table" and type(r.Slot) == "number" then
				local def = PassiveConfig.PassiveById[r.Id]
				local ref = slotRefs[r.Slot]
				if def and ref and ref.frame.Parent and def.Values[r.Grade] ~= nil then
					table.insert(reels, { ref = ref, def = def, grade = r.Grade, slot = r.Slot })
				end
			end
		end
		if #reels == 0 then
			renderDetail()
			return
		end

		table.sort(reels, function(a, b) return a.slot < b.slot end)

		animating = true
		updateRollButton()

		local landed = 0
		for order, reel in ipairs(reels) do
			spinReel(reel.ref, reel.def, reel.grade, order, function(isBig)
				landed += 1
				if isBig then
					ctx.notify(string.format("✦ %s  [%s]  in slot %d!", reel.def.Name, reel.grade, reel.slot))
				end
				if landed == #reels then
					task.delay(SETTLE_DELAY, function()
						animating = false
						renderDetail() -- final state from the server push
					end)
				end
			end)
		end
	end

	------------------------------------------------------------------
	-- ROLL BUTTON + SAFEGUARD POPUP
	------------------------------------------------------------------
	local function sendRoll(unitId, lockedList)
		-- The server deducts the cost and replicates the new balance.
		ctx.fireRemote("RollPassives", unitId, lockedList)
	end

	confirmGo.Activated:Connect(function()
		local p = pendingRoll
		closeConfirm()
		if not p then return end
		if selectedId ~= p.unitId then return end -- selection changed meanwhile
		sendRoll(p.unitId, p.lockedList)
	end)

	rollBtn.Activated:Connect(function()
		if animating then return end
		local unit = getSelected()
		if not unit then return end

		local slotCount = PassiveStats.getSlotCount(unit)
		local rollIdx, lockedList = {}, {}
		for i = 1, slotCount do
			if locked[i] then
				table.insert(lockedList, i)
			else
				table.insert(rollIdx, i)
			end
		end

		if #rollIdx == 0 then
			ctx.notify(FAIL_MESSAGES.all_locked)
			return
		end

		local cost = PassiveConfig.getRollCost(#rollIdx)
		if gems() < cost then
			ctx.notify("Not enough " .. PassiveConfig.Currency .. " (need " .. ctx.commas(cost) .. ")")
			return
		end
		local lockCost = PassiveConfig.getLockCost(#lockedList)
		if lockCost > 0 and lockCoins() < lockCost then
			ctx.notify("Keeping " .. #lockedList .. " trait" .. (#lockedList == 1 and "" or "s")
				.. " costs " .. ctx.commas(lockCost) .. " " .. PassiveConfig.LockCurrency)
			return
		end

		-- Would this roll replace a passive of a safeguarded rarity?
		local passives = PassiveStats.getPassives(unit)
		local lines = {}
		for _, i in ipairs(rollIdx) do
			local info = PassiveStats.resolve(passives[i])
			if info and confirmRarities[info.Rarity] then
				table.insert(lines, string.format("Slot %d:  %s (%s)  •  Grade %s  •  %s",
					i, info.Name, string.upper(info.Rarity), info.Grade, info.Text))
			end
		end

		if #lines > 0 then
			pendingRoll = { unitId = unit.Id, lockedList = lockedList }
			confirmList.Text = table.concat(lines, "\n")
			confirmDialog.Visible = true
		else
			sendRoll(unit.Id, lockedList)
		end
	end)

	------------------------------------------------------------------
	-- SERVER MESSAGES
	------------------------------------------------------------------
	ctx.hookRemote("InventoryUpdate", function(tabName, raw)
		if tabName ~= "Units" or type(raw) ~= "table" then return end
		rebuildEligible(raw)
		renderList()
		renderDetail()
	end)

	ctx.hookRemote("PassiveRollResult", function(success, reason, detail)
		if success then
			if type(detail) == "table" and #detail > 0 then
				playRollAnimation(detail)
			end
			return
		end

		if reason == "lock_coins" then
			ctx.notify("Keeping locked traits costs " .. ctx.commas(tonumber(detail) or 0) .. " " .. PassiveConfig.LockCurrency)
		elseif reason == "gems" then
			ctx.notify("Not enough " .. PassiveConfig.Currency .. " (need " .. ctx.commas(tonumber(detail) or 0) .. ")")
		else
			ctx.notify(FAIL_MESSAGES[reason] or "Roll failed.")
		end
	end)

	player:GetAttributeChangedSignal(PassiveConfig.Currency):Connect(function()
		if getSelected() then updateRollButton() end
	end)
	player:GetAttributeChangedSignal(PassiveConfig.LockCurrency):Connect(function()
		if getSelected() then updateRollButton() end
	end)

	renderList()
	renderDetail()
end

return PassiveMenu
