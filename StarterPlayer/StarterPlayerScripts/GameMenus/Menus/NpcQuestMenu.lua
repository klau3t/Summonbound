--[[
	NpcQuestMenu  -  ModuleScript  (GameMenus/Menus)

	1. NPC DIALOGUE BOX  (opens when you use an NPC's "Talk" prompt)
	   A see-through, video-game style dialogue box at the bottom of the screen.
	   It does NOT blur or dim the world and you can keep moving.
	     * name tag with the NPC's title above the box
	     * the NPC's picture on the right (a live ViewportFrame of the NPC's model,
	       or an image if the NPC has Portrait = "rbxassetid://..." in NPCQuestConfig)
	     * the dialogue typed out letter by letter (click it to show it all)
	     * choices along the bottom: the NPC's quests, then ACCEPT / TURN IN /
	       ABANDON / BACK / GOODBYE
	   It closes by itself if you walk away from the NPC.
	   Everything shown comes from the server; buttons only send QuestAction requests.

	2. QUEST TRACKER  (top-right corner)
	   Active quests and their progress, plus toast messages (QuestUpdate remote).

	Quests and NPCs are configured in ReplicatedStorage/NPCQuestConfig.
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

local BOX_H = 220
local PORTRAIT_W, PORTRAIT_H = 250, 320
local SHOWN_POS  = UDim2.new(0.5, 0, 1, -22)
local HIDDEN_POS = UDim2.new(0.5, 0, 1, BOX_H + 60)

function NpcQuestMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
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
	-- Its own ScreenGui (above the menus) so nothing else in the UI can cover it.
	local playerGui = player:WaitForChild("PlayerGui")
	local oldGui = playerGui:FindFirstChild("NpcDialogueGui")
	if oldGui then oldGui:Destroy() end
	local dialogueGui = theme.new("ScreenGui", {
		Name = "NpcDialogueGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 60,
	}, playerGui)

	local box = theme.new("Frame", {
		Name = "NpcDialogue",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = HIDDEN_POS,
		Size = UDim2.new(0.62, 0, 0, BOX_H),
		BackgroundColor3 = Color3.fromRGB(12, 8, 20),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 40,
	}, dialogueGui)
	theme.new("UICorner", { CornerRadius = UDim.new(0, 12) }, box)
	theme.new("UISizeConstraint", { MinSize = Vector2.new(560, BOX_H), MaxSize = Vector2.new(1100, BOX_H) }, box)
	theme.new("UIStroke", {
		Color = C.Hot, Thickness = 2, Transparency = 0.45,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, box)
	-- soft fade so the right side (behind the portrait) is a touch clearer
	theme.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 0.25),
		}),
	}, box)

	-- name tag above the box
	local nameTag = theme.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 22, 0, 4),
		Size = UDim2.new(0, 0, 0, 36),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.fromRGB(12, 8, 20),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 41,
	}, box)
	theme.new("UICorner", { CornerRadius = UDim.new(0, 8) }, nameTag)
	theme.stroke(nameTag, C.Hot, 2, 0.35)
	local nameLabel = theme.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
		TextColor3 = C.Hot,
		Font = Enum.Font.GothamBlack,
		TextSize = 21,
		ZIndex = 42,
	}, nameTag)
	theme.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, nameLabel)

	-- text area (left ~70%)
	local textArea = theme.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 22, 0, 16),
		Size = UDim2.new(0.7, 0, 0, 132),
		ZIndex = 41,
	}, box)

	local dialogue = theme.new("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, -40, 0, 72),
		Text = "",
		TextColor3 = C.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 21,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 42,
	}, textArea)

	local detail = theme.new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 76),
		Size = UDim2.new(1, -10, 0, 56),
		Text = "",
		RichText = true,
		TextColor3 = C.SubText,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 42,
	}, textArea)

	local closeBtn = theme.new("TextButton", {
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = C.Red,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Text = "✕",
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		ZIndex = 43,
	}, textArea)
	theme.new("UICorner", { CornerRadius = UDim.new(0, 6) }, closeBtn)
	theme.makeReactive(closeBtn, { hoverScale = 1.12, ripple = false })

	-- choices row (scrolls sideways if there are many)
	local choices = theme.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 22, 1, -60),
		Size = UDim2.new(0.7, 0, 0, 44),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Accent,
		ZIndex = 41,
	}, box)
	theme.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, choices)

	-- portrait (right side, sticks up above the box)
	local portrait = theme.new("Frame", {
		Name = "Portrait",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, 0),
		Size = UDim2.fromOffset(PORTRAIT_W, PORTRAIT_H),
		BackgroundTransparency = 1,
		ZIndex = 41,
	}, box)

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
			theme.new("ImageLabel", {
				BackgroundTransparency = 1,
				Image = cfg.Portrait,
				ScaleType = Enum.ScaleType.Fit,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 42,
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

		local vp = theme.new("ViewportFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Ambient = Color3.fromRGB(190, 190, 200),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(-0.5, -1, -0.8),
			ZIndex = 42,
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
		box.Position = HIDDEN_POS
		box.Visible = true
		TweenService:Create(box, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = SHOWN_POS }):Play()
		task.delay(0.5, function()
			print(string.format("[NpcQuest] box visible=%s opened=%s pos=(%d,%d) size=(%d,%d) screen=(%d,%d)",
				tostring(box.Visible), tostring(opened),
				box.AbsolutePosition.X, box.AbsolutePosition.Y,
				box.AbsoluteSize.X, box.AbsoluteSize.Y,
				dialogueGui.AbsoluteSize.X, dialogueGui.AbsoluteSize.Y))
		end)
	end

	local function closeBox()
		if not opened then return end
		print("[NpcQuest] closing dialogue box")
		opened = false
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
	local function addChoice(text, color, onClick, fill)
		order += 1
		local width = math.clamp(#text * 11 + 40, 110, 320)
		local b = theme.button(choices, text, {
			Size = UDim2.new(0, width, 1, -4),
			LayoutOrder = order,
			BackgroundColor3 = fill or C.Panel2,
			BackgroundTransparency = 0.1,
			TextColor3 = color or C.Text,
			ZIndex = 42,
			NoRipple = true,
		}, 16)
		b.Activated:Connect(onClick)
		return b
	end

	local function sendAction(questId, action)
		ctx.fireRemote("QuestAction", payload.npcId, questId, action)
	end

	local function render()
		if not payload then return end
		buildPortrait(payload.npcId)
		nameLabel.Text = payload.title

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
				addChoice("ACCEPT", C.Bg, function() sendAction(q.id, "accept") end, C.Green)
			elseif q.state == "ready" then
				addChoice("TURN IN", C.Bg, function() sendAction(q.id, "turnin") end, C.Accent)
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
	local tracker = theme.new("Frame", {
		Name = "QuestTracker",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.988, 0, 0.04, 0),
		Size = UDim2.fromOffset(250, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, ctx.hud)
	theme.new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, tracker)

	local function renderTracker(list_)
		for _, c in ipairs(tracker:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		tracker.Visible = #list_ > 0

		for i, t in ipairs(list_) do
			local card = theme.new("Frame", {
				BackgroundColor3 = C.Panel,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(250, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = i,
			}, tracker)
			theme.sharpCorner(card)
			theme.stroke(card, t.ready and C.Green or C.Stroke, 2, 0.2)
			theme.padding(card, 8, 6)
			theme.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, card)

			theme.label(card, (t.ready and "? " or "") .. t.name, {
				Size = UDim2.new(1, 0, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = t.ready and C.Green or C.Hot,
				Font = Enum.Font.GothamBlack,
				LayoutOrder = 0,
			}, 16)

			for j, o in ipairs(t.objectives) do
				theme.label(card, string.format("%s  %d/%d", o.text, o.progress, o.goal), {
					Size = UDim2.new(1, 0, 0, 16),
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = o.progress >= o.goal and C.Green or C.SubText,
					Font = Enum.Font.GothamMedium,
					TextTruncate = Enum.TextTruncate.AtEnd,
					LayoutOrder = j,
				}, 13)
			end
		end
	end

	ctx.hookRemote("QuestUpdate", function(list_, toast)
		if type(list_) == "table" then renderTracker(list_) end
		if type(toast) == "string" and toast ~= "" then ctx.notify(toast) end
	end)
end

return NpcQuestMenu
