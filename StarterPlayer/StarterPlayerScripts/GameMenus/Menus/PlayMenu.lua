--[[
	PlayMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > PlayMenu work (the look lives there).
	  Content/Worlds, Raids, Events   tabs
	  Content/Left        Worlds (one Templates/WorldRow per world), Level1..8
	  Content/Preview     Band/WorldName, Info
	  Content/Rewards     Coins, Gems, Tickets, UnitXP
	  Content/Begin       PLAY
	  Content/Empty       shown for a tab without worlds
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StageConfig = require(ReplicatedStorage:WaitForChild("StageConfig"))

local PlayMenu = {}

local LEVEL_BUTTONS = 8

function PlayMenu.build(ctx)
	local UI = ctx.ui
	local content = ctx.manager.bind(UI, "Play")

	local activeTab = nil     -- entry of StageConfig.Tabs
	local activeWorld = nil
	local selectedLevel = nil

	local worldList = UI.get("Left/Worlds", content)
	local levelsTitle = UI.get("Left/LevelsTitle", content)
	local preview   = UI.get("Preview", content)
	local worldName = UI.get("Band/WorldName", preview)
	local info      = UI.get("Band/Info", preview)
	local rewards   = UI.get("Rewards", content)
	local playBtn   = UI.get("Begin", content)
	local empty     = UI.get("Empty", content)

	local levelButtons = {}
	for n = 1, LEVEL_BUTTONS do
		levelButtons[n] = UI.get("Left/Level" .. n, content)
	end

	local function selectLevel(level)
		selectedLevel = level
		for n, b in ipairs(levelButtons) do
			UI.setSelected(b, level ~= nil and activeWorld.Levels[n] == level)
		end
		preview.Visible = level ~= nil
		rewards.Visible = level ~= nil
		playBtn.Visible = level ~= nil
		if not level then return end

		worldName.Text = activeWorld.Name
		info.Text = string.format("%s · %d waves · %s", level.Name, level.Waves, level.Boss and "Boss" or "No boss")
		for kind, label in pairs({ Coins = "Coins", Gems = "Gems", Tickets = "Tickets", UnitXP = "Unit XP" }) do
			local amount = level.Rewards[kind]
			local box = UI.get(kind, rewards)
			box.Visible = amount ~= nil
			if amount then
				if kind == "Tickets" and amount == 1 then label = "Ticket" end
				UI.setReward(box, ctx.commas(amount), label, ctx.currencyIcon(kind), "XP")
			end
		end
	end

	-- the first open level that isn't beaten yet, or the last open one
	local function nextLevel(world)
		local open
		for _, level in ipairs(world.Levels) do
			if StageConfig.isUnlocked(ctx.player, level) then
				open = level
				if not StageConfig.isBeaten(ctx.player, level) then break end
			end
		end
		return open
	end

	local function selectWorld(world)
		activeWorld = world
		for n, b in ipairs(levelButtons) do
			local level = world and world.Levels[n]
			b.Visible = level ~= nil
			if level then
				local open = StageConfig.isUnlocked(ctx.player, level)
				UI.setText(b, open and tostring(n) or "LOCKED")
				UI.setLook(b, StageConfig.isBeaten(ctx.player, level) and "Beaten" or open and "Open" or nil)
			end
		end
		levelsTitle.Visible = world ~= nil
		selectLevel(world and nextLevel(world))
	end

	local function renderWorlds()
		UI.clearList(worldList)
		for i, world in ipairs(activeTab.Worlds) do
			local beaten = 0
			for _, level in ipairs(world.Levels) do
				if StageConfig.isBeaten(ctx.player, level) then beaten += 1 end
			end
			local open = nextLevel(world) ~= nil
			local row = UI.clone("WorldRow", worldList, { LayoutOrder = i })
			UI.setText(row, world.Name)
			UI.get("Sub", row).Text = string.format("%d / %d levels beaten", beaten, #world.Levels)
			UI.setSelected(row, world == activeWorld)
			UI.setText(UI.get("State", row), world == activeWorld and "SELECTED" or open and "SELECT" or "LOCKED")
			row.Activated:Connect(function()
				if not open then
					ctx.notify("Beat the world before this one first")
					return
				end
				selectWorld(world)
				renderWorlds()
			end)
		end
	end

	for n, b in ipairs(levelButtons) do
		b.Activated:Connect(function()
			local level = activeWorld and activeWorld.Levels[n]
			if not level then return end
			if StageConfig.isUnlocked(ctx.player, level) then
				selectLevel(level)
			else
				ctx.notify("Beat level " .. (n - 1) .. " first")
			end
		end)
	end

	playBtn.Activated:Connect(function()
		if not selectedLevel then
			ctx.notify("Select a stage first!")
			return
		end
		-- Party rules (the server enforces them too): only the leader starts,
		-- and everyone else must be ready.
		local ps = ctx.partyState
		if ps then
			if ps.leader ~= ctx.player.UserId then
				ctx.notify("Only the party leader can start a level")
				return
			end
			for _, m in ipairs(ps.members) do
				if not m.leader and not m.ready then
					ctx.notify("Party members not readied")
					return
				end
			end
		end

		ctx.fireRemote("PlayLevel", activeTab.Name, selectedLevel.Id)
		ctx.manager.close()
	end)

	local function setTab(tab)
		activeTab = tab
		for _, other in ipairs(StageConfig.Tabs) do
			UI.setSelected(UI.get(other.Name, content), other == tab)
		end
		selectWorld(tab.Worlds[1])
		renderWorlds()
		empty.Visible = #tab.Worlds == 0
	end
	for _, tab in ipairs(StageConfig.Tabs) do
		UI.get(tab.Name, content).Activated:Connect(function() setTab(tab) end)
	end

	setTab(StageConfig.Tabs[1])
	-- levels may have been beaten since the menu was last open
	ctx.manager.setOpenCallback("Play", function() setTab(activeTab) end)
end

return PlayMenu
