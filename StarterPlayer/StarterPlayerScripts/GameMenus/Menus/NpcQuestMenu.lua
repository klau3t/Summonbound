--[[
	NpcQuestMenu  -  ModuleScript  (GameMenus/Menus)

	1. NPC DIALOGUE BOX  (opens when you use an NPC's "Talk" prompt)
	   A see-through, video-game style dialogue box at the bottom of the screen.
	   It does NOT blur or dim the world and you can keep moving.
	     * name tag with the NPC's title above the box
	     * the NPC's picture on the right (a live ViewportFrame of the NPC's model,
	       or an image if AssetIds.NPCPortraits has one for the NPC)
	     * the dialogue typed out letter by letter (click it to show it all)
	     * choices along the bottom: the NPC's quests, then ACCEPT / TURN IN /
	       ABANDON / BACK / GOODBYE
	   It closes by itself if you walk away from the NPC.
	   Everything shown comes from the server; buttons only send QuestAction requests.

	2. QUEST TRACKER  (top-right corner)
	   Active quests and their progress, plus toast messages (QuestUpdate remote).

	Quests and NPCs are configured in ReplicatedStorage/NPCQuestConfig.

	LAYOUT (StarterGui > GameMenus)
	  NpcDialogue/NameTag/Label, TextArea (Dialogue, Detail, Close), Choices, Portrait
	  HUD/QuestTracker            Header, Quest1..3 (QuestName, Count, Bar)
	  Choice buttons are copies of Templates/Choice (Look_Accept, Look_TurnIn).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local NpcQuestMenu = {}

local STATE_STYLE = {
	available = { "!  ", "Gold" },
	active    = { "…  ", "Cyan" },
	ready     = { "?  ", "Green" },
	done      = { "✓  ", "SubText" },
	cooldown  = { "⏱  ", "SubText" },
	locked    = { "✕  ", "SubText" },
}


function NpcQuestMenu.build(ctx)
	local UI = ctx.ui
	local C = UI.Colors
	local player = ctx.player

	local QuestConfig = require(ReplicatedStorage:WaitForChild("NPCQuestConfig"))

	------------------------------------------------------------------
	-- STATE
	------------------------------------------------------------------
	local payload = nil
	local mode = "menu"          -- "menu" (list of quests) | "quest" (one quest)
	local selectedId = nil
	local opened = false
	local lastText = nil
	local typeToken = 0
	local portraitNpc = nil
	local npcPart = nil          -- used to close the box when you walk away

	------------------------------------------------------------------
	-- THE BOX
	------------------------------------------------------------------
	local box       = UI.get("NpcDialogue")
	local nameLabel = UI.get("NameTag/Label", box)
	local dialogue  = UI.get("TextArea/Dialogue", box)
	local detail    = UI.get("TextArea/Detail", box)
	local closeBtn  = UI.get("TextArea/Close", box)
	local choices   = UI.get("Choices", box)
	local portrait  = UI.get("Portrait", box)

	-- shown where it sits in the ScreenGui; hidden just below the screen edge
	local SHOWN_POS  = box.Position
	local HIDDEN_POS = UDim2.new(SHOWN_POS.X.Scale, SHOWN_POS.X.Offset, 1,
		box:GetAttribute("HiddenOffset") or (box.Size.Y.Offset + 60))
	box.Visible = false
	box.Position = HIDDEN_POS

	------------------------------------------------------------------
	-- PORTRAIT
	------------------------------------------------------------------
	local function findNpcModel(cfg)
		if not (cfg and cfg.Model) then return nil end
		return Workspace:FindFirstChild(cfg.Model, true)
	end

	local function buildPortrait(npcId)
		if portraitNpc == npcId then return end
		portraitNpc = npcId
		npcPart = nil
		for _, c in ipairs(portrait:GetChildren()) do c:Destroy() end

		local cfg = QuestConfig.NPCs[npcId]
		local model = findNpcModel(cfg)
		if model then
			local prompt = model:FindFirstChild("QuestPrompt", true)
			npcPart = (prompt and prompt.Parent:IsA("BasePart") and prompt.Parent)
				or (model:IsA("BasePart") and model)
				or (model:IsA("Model") and (model.PrimaryPart
					or model:FindFirstChild("HumanoidRootPart", true)
					or model:FindFirstChildWhichIsA("BasePart", true)))
		end

		-- an explicit image wins
		if cfg and type(cfg.Portrait) == "string" and cfg.Portrait ~= "" then
			UI.new("ImageLabel", {
				BackgroundTransparency = 1,
				Image = cfg.Portrait,
				ScaleType = Enum.ScaleType.Fit,
				Size = UDim2.fromScale(1, 1),
				ZIndex = portrait.ZIndex + 1,
			}, portrait)
			return
		end

		if not (model and model:IsA("Model")) then return end
		local ok, clone = pcall(function() return model:Clone() end)
		if not (ok and clone) then return end

		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
			elseif d:IsA("Humanoid") or d:IsA("BaseScript") then
				d:Destroy()
			end
		end

		local vp = UI.new("ViewportFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Ambient = Color3.fromRGB(190, 190, 200),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(-0.5, -1, -0.8),
			ZIndex = portrait.ZIndex + 1,
		}, portrait)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		vp.CurrentCamera = cam
		cam.Parent = vp
		clone.Parent = vp

		-- frame head and shoulders
		local cf, size = clone:GetBoundingBox()
		local hrp = clone:FindFirstChild("HumanoidRootPart")
		local front = (hrp and hrp.CFrame or cf).LookVector
		-- PortraitYaw (degrees, in NPCQuestConfig) turns the view around the NPC:
		-- 180 = look at their back, 90 / -90 = from the side.
		local yaw = (cfg and tonumber(cfg.PortraitYaw)) or 0
		if yaw ~= 0 then
			front = CFrame.Angles(0, math.rad(yaw), 0):VectorToWorldSpace(front)
		end
		local topY = cf.Position.Y + size.Y / 2
		local focus = Vector3.new(cf.Position.X, topY - size.Y * 0.2, cf.Position.Z)
		local halfView = size.Y * 0.3
		local dist = halfView / math.tan(math.rad(cam.FieldOfView / 2)) + size.Z / 2
		cam.CFrame = CFrame.lookAt(focus + front * dist, focus)
	end

	------------------------------------------------------------------
	-- TEXT
	------------------------------------------------------------------
	local function typeText(text)
		typeToken += 1
		local my = typeToken
		dialogue.Text = text
		dialogue.MaxVisibleGraphemes = 0
		local n = utf8.len(text) or #text
		task.spawn(function()
			for i = 1, n do
				if typeToken ~= my then return end
				dialogue.MaxVisibleGraphemes = i
				task.wait(0.017)
			end
			dialogue.MaxVisibleGraphemes = -1
		end)
	end

	dialogue.Activated:Connect(function()
		typeToken += 1 -- stop the typing and show everything
		dialogue.MaxVisibleGraphemes = -1
	end)

	------------------------------------------------------------------
	-- OPEN / CLOSE
	------------------------------------------------------------------
	local function openBox()
		if opened then return end
		opened = true
		UI.get("HUD/Units").Visible = false -- the box covers them
		box.Position = HIDDEN_POS
		box.Visible = true
		TweenService:Create(box, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = SHOWN_POS }):Play()
	end

	local function closeBox()
		if not opened then return end
		print("[NpcQuest] closing dialogue box")
		opened = false
		UI.get("HUD/Units").Visible = true
		typeToken += 1
		local tw = TweenService:Create(box, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = HIDDEN_POS })
		tw.Completed:Connect(function()
			if not opened then box.Visible = false end
		end)
		tw:Play()
		lastText = nil
		mode = "menu"
		selectedId = nil
		payload = nil
		portraitNpc = nil
	end
	closeBtn.Activated:Connect(closeBox)

	-- close when the player walks away from the NPC
	task.spawn(function()
		local farCount = 0
		while ctx.screen.Parent do
			task.wait(0.5)
			if opened and npcPart and npcPart.Parent then
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local limit = (QuestConfig.MaxTalkDistance or 25) + 10
				if root and (root.Position - npcPart.Position).Magnitude > limit then
					farCount += 1
					if farCount >= 2 then
						farCount = 0
						closeBox()
					end
				else
					farCount = 0
				end
			else
				farCount = 0
			end
		end
	end)

	------------------------------------------------------------------
	-- RENDER
	------------------------------------------------------------------
	local function currentQuest()
		if not payload then return nil end
		for _, q in ipairs(payload.quests) do
			if q.id == selectedId then return q end
		end
		return nil
	end

	local function colorOf(state)
		local style = STATE_STYLE[state] or STATE_STYLE.locked
		return C[style[2]] or C.Text
	end

	local order = 0
	local function addChoice(text, color, onClick, look)
		order += 1
		local width = math.clamp(#text * 11 + 40, 110, 320)
		local b = UI.clone("Choice", choices, { LayoutOrder = order })
		b.Size = UDim2.new(0, width, 1, -4)
		UI.setText(b, text)
		UI.setLook(b, look)
		UI.setTextColor(b, color or C.Text)
		b.Activated:Connect(onClick)
		return b
	end

	local function sendAction(questId, action)
		ctx.fireRemote("QuestAction", payload.npcId, questId, action)
	end

	local function render()
		if not payload then return end
		buildPortrait(payload.npcId)
		nameLabel.Text = string.upper(tostring(payload.title))

		-- what to say
		local q = (mode == "quest") and currentQuest() or nil
		if mode == "quest" and not q then mode = "menu" end

		local text, detailText
		if q then
			text = q.dialogue
			local lines = {}
			for _, o in ipairs(q.objectives) do
				local done = o.progress >= o.goal
				table.insert(lines, string.format('<font color="#%s">• %s   %d / %d</font>',
					(done and C.Green or C.Text):ToHex(), o.text, o.progress, o.goal))
			end
			if #q.rewards > 0 then
				table.insert(lines, string.format('<font color="#%s">Reward: %s</font>',
					C.Gold:ToHex(), table.concat(q.rewards, "  •  ")))
			end
			detailText = table.concat(lines, "\n")
		else
			text = payload.greeting
			detailText = ""
		end

		if text ~= lastText then
			lastText = text
			typeText(text)
		end
		detail.Text = detailText

		-- choices
		for _, c in ipairs(choices:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		order = 0

		if q then
			if q.state == "available" then
				addChoice("ACCEPT", Color3.fromRGB(6, 42, 23), function() sendAction(q.id, "accept") end, "Accept")
			elseif q.state == "ready" then
				addChoice("TURN IN", C.Text, function() sendAction(q.id, "turnin") end, "TurnIn")
			elseif q.state == "active" then
				addChoice("IN PROGRESS", C.SubText, function() end)
			elseif q.state == "done" then
				addChoice("COMPLETED", C.Green, function() end)
			elseif q.state == "cooldown" then
				addChoice("AGAIN IN " .. ctx.formatTime(q.cooldown or 0), C.SubText, function() end)
			else
				addChoice("LOCKED", C.SubText, function() end)
			end
			if q.state == "active" or q.state == "ready" then
				addChoice("ABANDON", C.Red, function() sendAction(q.id, "abandon") end)
			end
			addChoice("◀ BACK", C.Text, function()
				mode = "menu"
				selectedId = nil
				render()
			end)
		else
			for _, quest in ipairs(payload.quests) do
				local style = STATE_STYLE[quest.state] or STATE_STYLE.locked
				addChoice(style[1] .. quest.name, colorOf(quest.state), function()
					mode = "quest"
					selectedId = quest.id
					render()
				end)
			end
		end
		addChoice("GOODBYE", C.SubText, closeBox)
	end

	ctx.hookRemote("QuestTalk", function(dialog)
		if type(dialog) ~= "table" then return end
		if not payload or payload.npcId ~= dialog.npcId then
			mode = "menu"
			selectedId = nil
			lastText = nil
		end
		payload = dialog
		print("[NpcQuest] drawing dialogue for", dialog.npcId)

		local ok, err = pcall(render)
		if not ok then
			ctx.reportProblem("NpcQuestMenu failed to draw the dialogue box:\n" .. tostring(err))
		end
		openBox()
	end)

	------------------------------------------------------------------
	-- TRACKER  (top-right)
	------------------------------------------------------------------
	local tracker = UI.get("HUD/QuestTracker")

	local rows = {}
	for i = 1, 3 do rows[i] = UI.get("Quest" .. i, tracker) end

	local function renderTracker(list_)
		tracker.Visible = #list_ > 0
		local shown = table.clone(list_)
		table.sort(shown, function(a, b)
			if a.ready ~= b.ready then return a.ready == true end
			return table.find(list_, a) < table.find(list_, b)
		end)
		for i, row in ipairs(rows) do
			local quest = shown[i]
			row.Visible = quest ~= nil and not (UI.isPhone and i > 2)
			if quest then
				-- the first thing left to do, or the last one when all is done
				local todo = quest.objectives[#quest.objectives]
				for _, o in ipairs(quest.objectives) do
					if o.progress < o.goal then todo = o break end
				end
				row.QuestName.Text = quest.ready and quest.name or todo.text
				row.Count.Text = quest.ready and "Done" or math.min(todo.progress, todo.goal) .. " / " .. todo.goal
				row.Bar.Fill.Size = UDim2.fromScale(math.min(todo.progress / math.max(todo.goal, 1), 1), 1)
			end
		end
	end

	ctx.hookRemote("QuestUpdate", function(list_, toast)
		if type(list_) == "table" then renderTracker(list_) end
		if type(toast) == "string" and toast ~= "" then ctx.notify(toast) end
	end)
end

return NpcQuestMenu
