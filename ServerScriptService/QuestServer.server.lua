--[[
	QuestServer  -  Script  (ServerScriptService)

	Turns the NPCs listed in ReplicatedStorage/NPCQuestConfig into quest givers:
	  * adds a "Talk" ProximityPrompt to each NPC's model
	  * opens the quest window for the player (QuestTalk remote)
	  * handles QuestAction(npcId, questId, "accept" | "turnin" | "abandon")
	  * keeps every player's quest tracker up to date

	Client -> server:  QuestAction(npcId, questId, action)
	Server -> client:  QuestTalk(dialog)           open / refresh the window
	                   QuestUpdate(tracker, toast)  active-quest tracker + message
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")
local Workspace         = game:GetService("Workspace")

local okSvc, QuestService = pcall(function()
	return require(ServerStorage:WaitForChild("QuestService", 10))
end)
if not okSvc then
	warn("[QuestServer] Quests disabled: " .. tostring(QuestService))
	return
end

-- The ModuleScript in ServerStorage must be the complete, current QuestService.
local missing = {}
for _, fn in ipairs({ "registerNpc", "refresh", "report", "buildDialog", "handleAction", "handleMenuAction", "clear" }) do
	if type(QuestService) ~= "table" or type(QuestService[fn]) ~= "function" then
		table.insert(missing, fn)
	end
end
if #missing > 0 then
	local keys = {}
	if type(QuestService) == "table" then
		for k in pairs(QuestService) do table.insert(keys, tostring(k)) end
		table.sort(keys)
	end
	warn("[QuestServer] require(ServerStorage/QuestService) returned a " .. typeof(QuestService)
		.. (#keys > 0 and (" with keys: " .. table.concat(keys, ", ")) or " with no keys")
		.. ". A real QuestService has registerNpc, refresh, report, ...")
	warn("[QuestServer] Quests disabled: ServerStorage/QuestService is missing " .. table.concat(missing, ", ")
		.. ". It is out of date or was pasted incomplete. Replace the ENTIRE contents of that ModuleScript with the latest QuestService.lua.")
	return
end

local Config = require(ReplicatedStorage:WaitForChild("NPCQuestConfig", 10))
local RateLimiter  = require(ServerStorage:WaitForChild("RateLimiter"))
local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))

local MenuRemotes  = ReplicatedStorage:WaitForChild("MenuRemotes")
local function findRemote(name)
	local inst = MenuRemotes:WaitForChild(name, 10)
	if not inst then
		warn(string.format("[QuestServer] '%s' not found in %s. MenuRemotes contains: %s",
			name, MenuRemotes:GetFullName(), table.concat((function()
				local names = {}
				for _, c in ipairs(MenuRemotes:GetChildren()) do
					table.insert(names, '"' .. c.Name .. '"(' .. c.ClassName .. ")")
				end
				return names
			end)(), ", ")))
		return nil
	end
	if not inst:IsA("RemoteEvent") then
		warn(string.format("[QuestServer] '%s' exists but is a %s; it must be a RemoteEvent.", name, inst.ClassName))
		return nil
	end
	return inst
end

local questTalk   = findRemote("QuestTalk")
local questAction = findRemote("QuestAction")
if not (questTalk and questAction) then
	warn("[QuestServer] Quests disabled (see the message above for which remote is wrong).")
	return
end

------------------------------------------------------------------
-- CONFIG CHECK
------------------------------------------------------------------
for npcId, npc in pairs(Config.NPCs) do
	for _, qid in ipairs(npc.Quests or {}) do
		if not Config.Quests[qid] then
			warn(string.format("[QuestServer] NPC '%s' lists unknown quest '%s'", npcId, qid))
		end
	end
end
for qid, def in pairs(Config.Quests) do
	for _, req in ipairs(def.Requires or {}) do
		if not Config.Quests[req] then
			warn(string.format("[QuestServer] Quest '%s' requires unknown quest '%s'", qid, req))
		end
	end
end

------------------------------------------------------------------
-- NPC PROMPTS
------------------------------------------------------------------
local function findPart(model)
	if model:IsA("BasePart") then return model end
	if model:IsA("Model") then
		return model.PrimaryPart
			or model:FindFirstChild("HumanoidRootPart", true)
			or model:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function openDialog(player, npcId)
	local ok, dialog = pcall(QuestService.buildDialog, player, npcId)
	if not ok then
		warn("[QuestServer] Could not build the quest window for '" .. tostring(npcId) .. "': " .. tostring(dialog))
		return
	end
	if not dialog then
		warn("[QuestServer] No dialog for NPC '" .. tostring(npcId) .. "' (is the player's data loaded?)")
		return
	end
	questTalk:FireClient(player, dialog)
end

local function setupNpc(npcId, npc)
	local deadline = os.clock() + 60
	local model
	while os.clock() < deadline do
		model = Workspace:FindFirstChild(npc.Model, true)
		if model then break end
		task.wait(1)
	end
	local part = model and findPart(model)
	if not part then
		warn(string.format("[QuestServer] NPC '%s': nothing named '%s' found in Workspace", npcId, tostring(npc.Model)))
		return
	end

	QuestService.registerNpc(npcId, part)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "QuestPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = npc.Title or npcId
	prompt.MaxActivationDistance = npc.PromptDistance or 10
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = part

	prompt.Triggered:Connect(function(player)
		if not RateLimiter.hit(player, "QuestTalk", Config.TalkCooldown or 0.6) then return end
		QuestService.report(player, "Talk", 1, { Npc = npcId })
		openDialog(player, npcId)
	end)
end

for npcId, npc in pairs(Config.NPCs) do
	task.spawn(setupNpc, npcId, npc)
end

------------------------------------------------------------------
-- ACTIONS
------------------------------------------------------------------
questAction.OnServerEvent:Connect(function(player, npcId, questId, action)
	if not RateLimiter.hit(player, "QuestAction", 0.3) then return end
	if type(npcId) ~= "string" or type(questId) ~= "string" or type(action) ~= "string" then return end
	if action ~= "accept" and action ~= "turnin" and action ~= "abandon" then return end

	-- from the quest log (no NPC): npcId is ""
	if npcId == "" then
		local msg = QuestService.handleMenuAction(player, questId, action)
		if msg then QuestService.refresh(player, msg) end
		return
	end

	local message = QuestService.handleAction(player, npcId, questId, action)
	if message then
		QuestService.refresh(player, message)
	end
	-- re-send the window so it reflects the new state
	openDialog(player, npcId)
end)

------------------------------------------------------------------
-- TRACKER KEEP-ALIVE  (also picks up live objectives like Own / Level)
------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(2)
		for _, player in ipairs(Players:GetPlayers()) do
			if PlayerDataStore.get(player) then
				QuestService.refresh(player)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	QuestService.clear(player)
end)
