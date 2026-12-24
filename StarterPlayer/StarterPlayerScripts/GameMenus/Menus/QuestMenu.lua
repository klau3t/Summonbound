--[[
	QuestMenu  -  ModuleScript  (GameMenus/Menus)

	Your quests, from the server (QuestService sends them, NPCQuestConfig defines them).
	Each quest is filed under its Category: Daily, Weekly, Story or Event.

	The button on a row says CLAIM when a quest can be claimed here. Otherwise GO opens the
	menu where you make progress, or says which NPC to visit.

	LAYOUT (StarterGui > GameMenus > QuestMenu)
	  Content/Daily, Weekly, Story, Event   tabs
	  Content/DailyRewards                  opens the Daily Rewards menu
	  Content/List                          copies of Templates/QuestRow
	  Content/Empty
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemDatabase     = require(ReplicatedStorage:WaitForChild("ItemDatabase"))
local CosmeticDatabase = require(ReplicatedStorage:WaitForChild("CosmeticDatabase"))

local QuestMenu = {}

local MAX_REWARDS = 4 -- reward boxes on a row

-- objective type -> the menu GO opens. Summoning and rolling need you at their pad, so
-- those open Warp.
local GO_MENU = {
	Summon = "Teleport", Obtain = "Teleport", Own = "Teleport", RollTraits = "Teleport",
	Feed = "Inventory", Sell = "Inventory", Level = "Inventory", Evolve = "Evolve", Kill = "Play",
}

function QuestMenu.build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local content = ctx.manager.bind(UI, "Quest")
	local list  = UI.get("List", content)
	local empty = UI.get("Empty", content)
	UI.fitGrid(list, { 1, 146 / 1480 }, { 1, 76 / 712 })

	local quests = {}
	local activeTab = "Daily"
	local tabs = {}
	for _, name in ipairs({ "Daily", "Weekly", "Story", "Event" }) do tabs[name] = UI.get(name, content) end

	local function tabOf(quest)
		return tabs[quest.category] and quest.category or "Story"
	end

	-- entry: { kind = "Currency" | "Item" | "Cosmetic" | "Unit", name, count }
	local function rewardImage(entry)
		if entry.kind == "Currency" then return ctx.currencyIcon(entry.name) end
		local template = entry.kind == "Item" and ItemDatabase.getByName(entry.name)
			or entry.kind == "Cosmetic" and CosmeticDatabase.getByName(entry.name)
			or entry.kind == "Unit" and ctx.unitDatabase.getTemplateByName(entry.name)
		return template and template.Icon ~= "" and template.Icon or nil
	end

	local function go(quest)
		if quest.ready then
			ctx.notify("Turn this in with " .. tostring(quest.giver or "the one who gave it"))
			return
		end
		for _, objective in ipairs(quest.objectives) do
			if objective.progress < objective.goal then
				local menu = GO_MENU[objective.type]
				if menu then ctx.manager.open(menu) else ctx.notify(objective.text) end
				return
			end
		end
	end

	local function render()
		for name, b in pairs(tabs) do UI.setSelected(b, name == activeTab) end
		local pos = list.CanvasPosition
		UI.clearList(list)
		local shown = {}
		for _, quest in ipairs(quests) do
			if tabOf(quest) == activeTab then table.insert(shown, quest) end
		end
		empty.Visible = #shown == 0

		for i, quest in ipairs(shown) do
			local goal, progress, lines = 0, 0, {}
			for _, o in ipairs(quest.objectives) do
				goal += o.goal
				progress += math.min(o.progress, o.goal)
				table.insert(lines, o.text)
			end
			goal = math.max(goal, 1)
			local canClaim = quest.ready and quest.menuTurnIn

			local row = UI.clone("QuestRow", list, { Name = quest.id, LayoutOrder = canClaim and i - 1000 or i })
			row.Title.Text = quest.name
			row.Summary.Text = quest.ready and not canClaim and "Done! Go back to " .. tostring(quest.giver)
				or table.concat(lines, ", ")
			row.Bar.Fill.Size = UDim2.fromScale(progress / goal, 1)
			UI.setText(row.Bar, progress .. " / " .. goal)
			row.Outline.Color = canClaim and C.Green or C.Stroke
			for n = 1, MAX_REWARDS do
				local entry = quest.rewardEntries[n]
				local box = row["Reward" .. n]
				box.Visible = entry ~= nil
				if entry then
					local amount = entry.kind == "Currency" and ctx.commas(entry.count) or "x" .. entry.count
					UI.setReward(box, amount, entry.name, rewardImage(entry))
				end
			end
			UI.setText(row.Action, canClaim and "CLAIM" or "GO")
			UI.setLook(row.Action, canClaim and "Claim" or nil)
			row.Action.Activated:Connect(function()
				if canClaim then
					ctx.fireRemote("QuestAction", "", quest.id, "turnin")
				else
					go(quest)
				end
			end)
		end
		list.CanvasPosition = pos
	end

	for name, b in pairs(tabs) do
		b.Activated:Connect(function()
			activeTab = name
			list.CanvasPosition = Vector2.zero
			render()
		end)
	end
	UI.get("DailyRewards", content).Activated:Connect(function() ctx.manager.open("Daily") end)

	ctx.hookRemote("QuestUpdate", function(trackerList)
		if type(trackerList) ~= "table" then return end
		quests = trackerList
		render()
	end)
	render()
end

return QuestMenu
