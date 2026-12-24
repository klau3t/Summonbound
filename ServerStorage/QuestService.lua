--[[
	QuestService  -  ModuleScript  (ServerStorage)

	Server-authoritative NPC quests. Config lives in ReplicatedStorage/NPCQuestConfig.

	Saved per player in data.Quests (no schema bump needed; missing = empty):
		{
			Active = { [questId] = { Accepted = os.time(), Progress = { ["1"] = n, ... } } },
			Done   = { [questId] = lastCompletedTime },
		}
	(Progress keys are strings because DataStores can't save sparse numeric tables.)

	Other server scripts report gameplay with:
		QuestService.report(player, "Summon", amount, { Tab = "Gems" })
	See NPCQuestConfig for the objective types.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")
local HttpService       = game:GetService("HttpService")
local Players           = game:GetService("Players")

local function need(parent, name, what)
	local inst = parent:WaitForChild(name, 10)
	if not inst then
		error(string.format("[QuestService] %s '%s' not found. Create it (see README) or quests stay disabled.", what, name), 0)
	end
	return inst
end

local Config          = require(need(ReplicatedStorage, "NPCQuestConfig", "ModuleScript ReplicatedStorage/"))
local UnitDatabase    = require(ReplicatedStorage:WaitForChild("UnitDatabase"))
local InventoryConfig = require(ReplicatedStorage:WaitForChild("InventoryConfig"))
local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local DataPusher      = require(ServerStorage:WaitForChild("DataPusher"))
local ItemServer      = require(ServerStorage:WaitForChild("ItemServer"))

local MenuRemotes = need(ReplicatedStorage, "MenuRemotes", "Folder ReplicatedStorage/")
local questUpdate = need(MenuRemotes, "QuestUpdate", "RemoteEvent MenuRemotes/")

local QuestService = {}

local npcParts = {}   -- [npcId] = BasePart
local lastSig = {}    -- [player] = json of last tracker sent
local lastReady = {}  -- [player] = { [questId] = true }

local LIVE = { Own = true, Level = true }
local FILTERS = { "Tab", "Rarity", "Name", "Element", "Npc" }
local DEFAULT_TEXT = {
	Summon = "Summon units", Obtain = "Obtain units", Feed = "Feed units",
	Evolve = "Evolve a unit", Sell = "Sell units", RollTraits = "Roll trait slots",
	Talk = "Talk to an NPC", Kill = "Defeat enemies", Custom = "Complete the task",
	Own = "Own units", Level = "Reach level",
}

------------------------------------------------------------------
-- DATA HELPERS
------------------------------------------------------------------
local function store(data)
	if type(data.Quests) ~= "table" then data.Quests = {} end
	local q = data.Quests
	if type(q.Active) ~= "table" then q.Active = {} end
	if type(q.Done) ~= "table" then q.Done = {} end
	return q
end

local function matches(obj, detail)
	for _, key in ipairs(FILTERS) do
		if obj[key] ~= nil then
			if type(detail) ~= "table" or detail[key] ~= obj[key] then
				return false
			end
		end
	end
	return true
end

local function liveProgress(data, obj)
	local count, best = 0, 0
	for _, u in ipairs(data.Inventory.Units) do
		if (obj.Name == nil or u.Name == obj.Name)
			and (obj.Rarity == nil or u.Rarity == obj.Rarity)
			and (obj.Element == nil or u.Element == obj.Element) then
			count += 1
			best = math.max(best, u.Level or 0)
		end
	end
	return obj.Type == "Own" and count or best
end

local function objectiveProgress(data, entry, index, obj)
	local v
	if LIVE[obj.Type] then
		v = liveProgress(data, obj)
	else
		v = entry and tonumber(entry.Progress[tostring(index)]) or 0
	end
	return math.min(v, obj.Goal or 1)
end

local function allComplete(data, entry, def)
	for i, obj in ipairs(def.Objectives or {}) do
		if objectiveProgress(data, entry, i, obj) < (obj.Goal or 1) then
			return false
		end
	end
	return true
end

------------------------------------------------------------------
-- STATE / DESCRIPTION
------------------------------------------------------------------
-- Returns state, secondsLeft:  "available" | "active" | "ready" | "done" | "cooldown" | "locked"
local function questState(data, id)
	local def = Config.Quests[id]
	local q = store(data)
	local entry = q.Active[id]
	if entry then
		return allComplete(data, entry, def) and "ready" or "active"
	end

	local doneAt = q.Done[id]
	if doneAt then
		if not def.Repeatable then return "done" end
		local left = doneAt + (def.CooldownSeconds or def.Cooldown or 0) - os.time()
		if left > 0 then return "cooldown", left end
	end

	for _, req in ipairs(def.Requires or {}) do
		if not q.Done[req] then return "locked" end
	end
	return "available"
end

local function rewardLines(r)
	local lines = {}
	if not r then return lines end
	for _, cur in ipairs({ "Gems", "Coins", "Tickets" }) do
		if r[cur] and r[cur] > 0 then
			table.insert(lines, string.format("%d %s", r[cur], cur))
		end
	end
	for _, it in ipairs(r.Items or {}) do
		table.insert(lines, string.format("%dx %s", it.Count or 1, it.Name))
	end
	for _, name in ipairs(r.Units or {}) do
		table.insert(lines, "Unit: " .. name)
	end
	for _, name in ipairs(r.Cosmetics or {}) do
		table.insert(lines, "Cosmetic: " .. name)
	end
	return lines
end

-- Structured version of the rewards (for the quest log's icons).
local function rewardEntries(r)
	local out = {}
	if not r then return out end
	for _, cur in ipairs({ "Gems", "Coins", "Tickets" }) do
		if r[cur] and r[cur] > 0 then
			table.insert(out, { kind = "Currency", name = cur, count = r[cur] })
		end
	end
	for _, it in ipairs(r.Items or {}) do
		table.insert(out, { kind = "Item", name = it.Name, count = it.Count or 1 })
	end
	for _, name in ipairs(r.Units or {}) do
		table.insert(out, { kind = "Unit", name = name, count = 1 })
	end
	for _, name in ipairs(r.Cosmetics or {}) do
		table.insert(out, { kind = "Cosmetic", name = name, count = 1 })
	end
	return out
end

-- "Daily" | "Weekly" | "Story" | "Event". Set Category on a quest, or it's guessed:
-- repeatable with a cooldown of a day or less = Daily, longer = Weekly, one-off = Story.
local function categoryOf(def)
	if type(def.Category) == "string" and def.Category ~= "" then
		local c = def.Category:lower()
		return c:sub(1, 1):upper() .. c:sub(2)
	end
	if def.Repeatable then
		local cd = def.CooldownSeconds or def.Cooldown or 0
		return cd > 24 * 60 * 60 and "Weekly" or "Daily"
	end
	return "Story"
end

local function objectiveList(data, entry, def)
	local out = {}
	for i, obj in ipairs(def.Objectives or {}) do
		out[i] = {
			type = obj.Type,
			text = obj.Text or DEFAULT_TEXT[obj.Type] or obj.Type,
			progress = objectiveProgress(data, entry, i, obj),
			goal = obj.Goal or 1,
		}
	end
	return out
end

local function describe(data, id)
	local def = Config.Quests[id]
	local q = store(data)
	local state, left = questState(data, id)
	local d = def.Dialogue or {}
	local dialogue
	if state == "available" or state == "locked" then
		dialogue = d.Offer or def.Description
	elseif state == "active" then
		dialogue = d.Progress or def.Description
	else
		dialogue = d.Complete or def.Description
	end
	return {
		id = id,
		name = def.Name or id,
		description = def.Description or "",
		dialogue = dialogue or "",
		state = state,
		cooldown = left,
		objectives = objectiveList(data, q.Active[id], def),
		rewards = rewardLines(def.Rewards),
	}
end

------------------------------------------------------------------
-- TRACKER PUSH
------------------------------------------------------------------
-- Titles of the NPCs that give a quest (for "turn in at ...").
local function giverTitle(id)
	for npcId, npc in pairs(Config.NPCs) do
		for _, qid in ipairs(npc.Quests or {}) do
			if qid == id then return npc.Title or npcId end
		end
	end
	return nil
end

-- "menu" = claim from the quest log, "npc" = turn in at the NPC.
local function turnInMode(id, def)
	if def.TurnIn == "menu" or def.TurnIn == "npc" then return def.TurnIn end
	if def.AutoGive or not giverTitle(id) then return "menu" end
	return "npc"
end

local function canAbandon(def)
	return def.CannotAbandon ~= true
end

local function buildTracker(data)
	local q = store(data)
	local list = {}
	for id, entry in pairs(q.Active) do
		local def = Config.Quests[id]
		if def then
			table.insert(list, {
				id = id,
				name = def.Name or id,
				description = def.Description or "",
				rewards = rewardLines(def.Rewards),
				rewardEntries = rewardEntries(def.Rewards),
				category = categoryOf(def),
				giver = giverTitle(id),
				menuTurnIn = turnInMode(id, def) == "menu",
				auto = def.AutoGive == true,
				ready = allComplete(data, entry, def),
				objectives = objectiveList(data, entry, def),
			})
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- Quests flagged AutoGive appear in the quest log by themselves as soon as
-- they are available (requirements met, cooldown over). Returns the names given.
local function autoGive(data)
	local q = store(data)
	local given = {}
	for id, def in pairs(Config.Quests) do
		if def.AutoGive and questState(data, id) == "available" then
			q.Active[id] = { Accepted = os.time(), Progress = {} }
			table.insert(given, def.Name or id)
		end
	end
	table.sort(given)
	return #given > 0 and given or nil
end

-- Sends the tracker to the client when it changed (or when there's a toast).
function QuestService.refresh(player, toast)
	local data = PlayerDataStore.get(player)
	if not data then return end

	local given = autoGive(data)
	if given then
		PlayerDataStore.markDirty(player)
		toast = toast or ("New quest: " .. table.concat(given, ", "))
	end

	local tracker = buildTracker(data)
	local ready = lastReady[player] or {}
	local nowReady = {}
	for _, t in ipairs(tracker) do
		if t.ready then
			nowReady[t.id] = true
			if not ready[t.id] and not toast then
				toast = "Quest ready to turn in: " .. t.name
			end
		end
	end
	lastReady[player] = nowReady

	local sig = HttpService:JSONEncode(tracker)
	if sig ~= lastSig[player] or toast then
		lastSig[player] = sig
		questUpdate:FireClient(player, tracker, toast)
	end
end

------------------------------------------------------------------
-- REPORTING (called by gameplay scripts)
------------------------------------------------------------------
function QuestService.report(player, objType, amount, detail)
	local data = PlayerDataStore.get(player)
	if not data or LIVE[objType] then return end
	amount = amount or 1

	local q = store(data)
	local changed = false
	for id, entry in pairs(q.Active) do
		local def = Config.Quests[id]
		if def then
			for i, obj in ipairs(def.Objectives or {}) do
				if obj.Type == objType and matches(obj, detail) then
					local key = tostring(i)
					local goal = obj.Goal or 1
					local cur = tonumber(entry.Progress[key]) or 0
					if cur < goal then
						entry.Progress[key] = math.min(goal, cur + amount)
						changed = true
					end
				end
			end
		end
	end

	if changed then
		PlayerDataStore.markDirty(player)
		QuestService.refresh(player)
	end
end

------------------------------------------------------------------
-- NPCS
------------------------------------------------------------------
function QuestService.registerNpc(npcId, part)
	npcParts[npcId] = part
end

local function isNear(player, npcId)
	local part = npcParts[npcId]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (part and part.Parent and root) then return false end
	return (root.Position - part.Position).Magnitude <= (Config.MaxTalkDistance or 25)
end

function QuestService.buildDialog(player, npcId)
	local npc = Config.NPCs[npcId]
	local data = PlayerDataStore.get(player)
	if not (npc and data) then return nil end

	local quests, anyOpen = {}, false
	for _, id in ipairs(npc.Quests or {}) do
		if Config.Quests[id] then
			local desc = describe(data, id)
			table.insert(quests, desc)
			if desc.state == "available" or desc.state == "active" or desc.state == "ready" then
				anyOpen = true
			end
		end
	end

	return {
		npcId = npcId,
		title = npc.Title or npcId,
		greeting = (anyOpen and npc.Greeting) or npc.IdleLine or npc.Greeting or "",
		quests = quests,
	}
end

------------------------------------------------------------------
-- ACTIONS
------------------------------------------------------------------
local function grantRewards(player, data, rewards)
	if not rewards then return end
	data.Currencies = data.Currencies or {}
	for _, cur in ipairs({ "Gems", "Coins", "Tickets" }) do
		if rewards[cur] and rewards[cur] > 0 then
			data.Currencies[cur] = (data.Currencies[cur] or 0) + rewards[cur]
		end
	end
	for _, it in ipairs(rewards.Items or {}) do
		ItemServer.grantItem(player, it.Name, it.Count)
	end
	for _, name in ipairs(rewards.Units or {}) do
		local template = UnitDatabase.getTemplateByName(name)
		if template then
			ItemServer.grantUnit(player, template)
		else
			warn("[QuestService] Reward unit not found: " .. tostring(name))
		end
	end
	for _, name in ipairs(rewards.Cosmetics or {}) do
		ItemServer.grantCosmetic(player, name)
	end
	DataPusher.push(player)
end

-- Returns a message instead of completing when the rewards don't fit in storage.
local function completeQuest(player, data, questId, def)
	local r = def.Rewards or {}
	local full = InventoryConfig.roomFor(data, {
		Items = #(r.Items or {}), Units = #(r.Units or {}), Cosmetics = #(r.Cosmetics or {}),
	})
	if full then return full end

	local q = store(data)
	q.Active[questId] = nil
	q.Done[questId] = os.time()
	grantRewards(player, data, def.Rewards)
	PlayerDataStore.markDirty(player)
	QuestService.refresh(player, "Quest complete: " .. (def.Name or questId) .. "!")
end

-- Actions from the quest log (no NPC involved). Returns a message for the client or nil.
function QuestService.handleMenuAction(player, questId, action)
	local def = Config.Quests[questId]
	local data = PlayerDataStore.get(player)
	if not (def and data) then return nil end

	local q = store(data)
	local state = questState(data, questId)

	if action == "turnin" then
		if state ~= "ready" then return nil end
		if turnInMode(questId, def) ~= "menu" then
			return "Turn this quest in with " .. (giverTitle(questId) or "its NPC") .. "."
		end
		return completeQuest(player, data, questId, def)
	elseif action == "abandon" then
		if state ~= "active" and state ~= "ready" then return nil end
		if not canAbandon(def) then return "This quest can't be abandoned." end
		q.Active[questId] = nil
		PlayerDataStore.markDirty(player)
		QuestService.refresh(player, "Quest abandoned: " .. (def.Name or questId))
	end
	return nil
end

-- action: "accept" | "turnin" | "abandon". Returns a short message for the client (or nil).
function QuestService.handleAction(player, npcId, questId, action)
	local npc = Config.NPCs[npcId]
	local def = Config.Quests[questId]
	local data = PlayerDataStore.get(player)
	if not (npc and def and data) then return nil end

	local offered = false
	for _, id in ipairs(npc.Quests or {}) do
		if id == questId then offered = true break end
	end
	if not offered then return nil end
	if not isNear(player, npcId) then return "Move closer to " .. (npc.Title or "the NPC") .. "." end

	local q = store(data)
	local state = questState(data, questId)

	if action == "accept" then
		if state ~= "available" then return nil end
		local count = 0
		for _ in pairs(q.Active) do count += 1 end
		if count >= (Config.MaxActive or 10) then
			return "You can't take on more quests right now."
		end
		q.Active[questId] = { Accepted = os.time(), Progress = {} }
		PlayerDataStore.markDirty(player)
		QuestService.refresh(player, "Quest accepted: " .. (def.Name or questId))
		return nil

	elseif action == "turnin" then
		if state ~= "ready" then return nil end
		return completeQuest(player, data, questId, def)

	elseif action == "abandon" then
		if state ~= "active" and state ~= "ready" then return nil end
		if not canAbandon(def) then return "This quest can't be abandoned." end
		q.Active[questId] = nil
		PlayerDataStore.markDirty(player)
		QuestService.refresh(player, "Quest abandoned: " .. (def.Name or questId))
		return nil
	end
	return nil
end

function QuestService.clear(player)
	lastSig[player] = nil
	lastReady[player] = nil
end

return QuestService
