--[[
	EvolveMenu  -  ModuleScript  (GameMenus/Menus)

	Evolves a unit. ctx.openEvolve(unit) opens it on that unit, opening the menu
	any other way starts at the choose list.
	Makes StarterGui > GameMenus > EvolveMenu work (the look lives there).
	  Content/Choose    Search, Grid (Templates/ItemCard), Note
	  Content/Unit      Yours and Mystery (filled by ItemBase:fillCard),
	                    Need (List of Templates/NeedRow, Note, Evolve)

	What it becomes stays a black shadow until the server says it worked. The
	server checks the same needs again (InventoryServer, EvolveUnit).
]]

local TweenService = game:GetService("TweenService")

local EvolveMenu = {}

local MESSAGES = {
	cooldown         = "Wait a moment, then try again",
	not_found        = "You don't have that unit anymore",
	no_evolution     = "This unit can't evolve",
	level            = "Its level is too low",
	coins            = "You need more coins",
	gems             = "You need more gems",
	units            = "You need more units",
	items            = "You need more items",
	template_missing = "This unit can't evolve yet",
}

function EvolveMenu.build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local content = ctx.manager.bind(UI, "Evolve")
	local choose  = UI.get("Choose", content)
	local one     = UI.get("Unit", content)
	local grid    = UI.get("Grid", choose)
	local search  = UI.get("Search", choose)
	local yours   = UI.get("Yours", one)
	local mystery = UI.get("Mystery", one)
	local evolve  = UI.get("Need/Evolve", one)
	local needs   = UI.get("Need/List", one)
	UI.fitGrid(grid, { 6, 246 / 190 }, { 5, 114 / 120 })
	UI.fitGrid(needs, { 1, 126 / 484 }, { 1, 44 / 340 })

	local targetId
	local opening = false  -- true while openEvolve opens the menu on a unit
	local waiting = false  -- true from pressing EVOLVE until the server answers
	local evolved = false  -- true while the new unit is shown

	-- Same rules as the server: favorites and team units are never used up.
	local function count(kind, name, exceptId)
		local n = 0
		for _, item in ipairs(ctx.getItems(kind)) do
			if item:getName() == name and item:getId() ~= exceptId and not item.Favorite and not item.EquippedSlot then
				n += kind == "Items" and (item.Amount or 1) or 1
			end
		end
		return n
	end

	-- { { title, have, ok, image or text for the tile }, ... }, all ok?, what gets used up
	local function getNeeds(unit)
		local cost = unit:getEvolutionCost()
		local rows, ready, used = {}, true, {}
		local function add(title, have, ok, tile, image)
			table.insert(rows, { title = title, have = have, ok = ok, tile = tile, image = image })
			ready = ready and ok
		end
		if cost.Level > 0 then
			add("Level " .. cost.Level, "Yours is " .. unit:getLevel(), unit:getLevel() >= cost.Level, tostring(cost.Level))
		end
		for _, kind in ipairs({ "Units", "Items" }) do
			for _, need in ipairs(cost[kind]) do
				local have = count(kind, need.Name, unit:getId())
				local template = kind == "Units" and ctx.unitDatabase.getTemplateByName(need.Name)
				add(need.Count .. "x " .. need.Name, "You have " .. ctx.commas(have), have >= need.Count,
					string.upper(string.sub(need.Name, 1, 1)), template and template.Icon or nil)
			end
			if #cost[kind] > 0 then table.insert(used, string.lower(kind)) end
		end
		for _, currency in ipairs({ "Coins", "Gems" }) do
			if cost[currency] > 0 then
				local have = ctx.player:GetAttribute(currency) or 0
				add(ctx.commas(cost[currency]) .. " " .. currency, "You have " .. ctx.commas(have), have >= cost[currency],
					string.sub(currency, 1, 1), ctx.currencyIcon(currency))
				table.insert(used, string.lower(currency))
			end
		end
		local last = table.remove(used)
		local names = #used > 0 and table.concat(used, ", ") .. " and " .. last or last
		return rows, ready, names and "The " .. names .. " get used up." or ""
	end

	------------------------------------------------------------------
	-- CHOOSE A UNIT
	------------------------------------------------------------------
	local renderUnit

	local function renderChoose()
		choose.Visible = true
		one.Visible = false
		UI.clearList(grid)
		local list = {}
		local query = string.lower(search.Text)
		for _, unit in ipairs(ctx.getItems("Units")) do
			if unit:hasEvolution() and string.find(string.lower(unit:getName()), query, 1, true) then
				local _, ready = getNeeds(unit)
				table.insert(list, { unit = unit, ready = ready })
			end
		end
		table.sort(list, function(a, b)
			if a.ready ~= b.ready then return a.ready end
			if a.unit:getLevel() ~= b.unit:getLevel() then return a.unit:getLevel() > b.unit:getLevel() end
			return tostring(a.unit:getId()) < tostring(b.unit:getId())
		end)
		for i, entry in ipairs(list) do
			local card = entry.unit:renderCard(ctx, grid, i, entry.ready)
			card.XpPill.Visible = true
			UI.setText(card.XpPill, entry.ready and "READY" or "NOT READY")
			UI.setTextColor(card.XpPill, entry.ready and C.Green or C.Pale)
			card.Activated:Connect(function()
				targetId = entry.unit:getId()
				renderUnit()
			end)
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		if choose.Visible then renderChoose() end
	end)

	------------------------------------------------------------------
	-- ONE UNIT
	------------------------------------------------------------------
	renderUnit = function()
		local unit = ctx.findItem(targetId)
		if not unit or not unit:hasEvolution() then
			renderChoose()
			return
		end
		choose.Visible = false
		one.Visible = true
		evolved = false
		unit:fillCard(ctx, yours)

		local target = ctx.unitDatabase.getTemplateByName(unit:getEvolutionCost().ToTemplate)
		local image = target and target.Icon or ""
		mystery.Initial.Visible = not UI.setUnitPicture(mystery.Icon, target and target.Name or "", image ~= "" and image or nil)
		mystery.Icon.ImageColor3 = C.Black
		local model = mystery.Icon:FindFirstChild("Model")
		if model then model.ImageColor3 = C.Black end
		mystery.Initial.Text = "?"
		mystery.Glow.BackgroundColor3 = C.Pink
		mystery.RarityStroke.Color = C.Pink
		mystery.RarityStroke.RarityGradient.Enabled = false
		mystery.ItemName.Text = "What will it become?"
		UI.clearAnimated(mystery.RarityText)
		mystery.RarityText.Text = "Evolve to find out"
		mystery.RarityText.TextColor3 = C.Text

		local rows, ready, note = getNeeds(unit)
		UI.clearList(needs)
		for i, need in ipairs(rows) do
			local row = UI.clone("NeedRow", needs, { LayoutOrder = i })
			local color = need.ok and C.Green or C.Red
			local hasImage = need.image ~= nil and need.image ~= ""
			row.Tile.Icon.Image = hasImage and need.image or ""
			UI.setText(row.Tile, hasImage and "" or need.tile)
			row.Title.Text = need.title
			row.Have.Text = need.have
			row.Check.Text = need.ok and "✓" or "✗"
			row.Check.TextColor3 = color
			row.Outline.Color = color
		end
		one.Need.Heading.Text = "YOU NEED"
		one.Need.Note.Text = note
		UI.setText(evolve, "EVOLVE")
		UI.setLook(evolve, not ready and "Off" or nil)
	end

	local function showEvolved()
		local unit = ctx.findItem(targetId)
		if not unit then
			renderChoose()
			return
		end
		evolved = true
		mystery.Icon.ImageColor3 = C.White
		unit:fillCard(ctx, mystery)
		mystery.Flash.BackgroundTransparency = 0
		TweenService:Create(mystery.Flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		UI.clearList(needs)
		one.Need.Heading.Text = "IT EVOLVED!"
		one.Need.Note.Text = ""
		UI.setText(evolve, "DONE")
		UI.setLook(evolve, nil)
	end

	UI.get("ChangeUnit", yours).Activated:Connect(renderChoose)

	evolve.Activated:Connect(function()
		if waiting then return end
		if evolved then
			renderUnit()
			return
		end
		local unit = ctx.findItem(targetId)
		if not unit then return end
		local _, ready, note = getNeeds(unit)
		if not ready then
			ctx.notify("You don't have everything it needs yet")
			return
		end
		ctx.confirm("Evolve " .. unit:getName() .. "? " .. note, "EVOLVE", function()
			waiting = true
			ctx.fireRemote("EvolveUnit", unit:getId())
		end)
	end)

	ctx.hookRemote("EvolveResult", function(success, reason, name)
		waiting = false
		if success then
			ctx.notify("It became " .. tostring(name) .. "!")
			showEvolved()
		else
			ctx.notify(MESSAGES[reason] or "That didn't work, try again")
			if one.Visible then renderUnit() end
		end
	end)

	------------------------------------------------------------------
	-- OPENING AND NEW DATA
	------------------------------------------------------------------
	ctx.onInventory(function()
		-- after EVOLVE the new unit arrives before the answer: keep the shadow until then
		if ctx.manager.currentMenu ~= "Evolve" or waiting or evolved then return end
		if one.Visible then renderUnit() else renderChoose() end
	end)

	ctx.manager.setOpenCallback("Evolve", function()
		waiting = false
		if opening then
			opening = false
		else
			renderChoose()
		end
	end)

	ctx.openEvolve = function(unit)
		targetId = unit:getId()
		renderUnit()
		opening = true
		ctx.manager.open("Evolve")
	end
end

return EvolveMenu
