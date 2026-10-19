--[[
	GameMenus  -  LocalScript
	Bootstraps the whole UI: builds the ScreenGui, loads every menu module,
	and passes them a shared "context" table with everything they need.

	The actual UI code lives in child ModuleScripts:
		Theme           - colors + UI factory helpers
		MenuManager     - shared open/close/transition logic
		Menus/MainHUD   - HUD (nav buttons, currencies, unit slots)
		Menus/PlayMenu
		Menus/PartyMenu
		Menus/TeleportMenu
		Menus/QuestMenu
		Menus/DailyMenu
		Menus/InventoryMenu
		Menus/SummonMenu     (opened by walking onto Workspace.SummonPad)
		Menus/PassiveMenu    (opened by walking onto Workspace.PassivePad)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- SHARED MODULES
------------------------------------------------------------------
-- Where Theme / MenuManager / Menus live. With Rojo they are children of this
-- script; if the files were imported into Studio as plain scripts (this script
-- named "init.client" inside a GameMenus folder) they are its siblings.
local root = script
if not script:FindFirstChild("Theme") and script.Parent and script.Parent:FindFirstChild("Theme") then
	root = script.Parent
end

local Theme          = require(root:WaitForChild("Theme"))
local MenuManager    = require(root:WaitForChild("MenuManager"))
local Config         = require(root:WaitForChild("MenuConfig"))
local UnitSlots      = require(root:WaitForChild("UnitSlots"))
local XPCurve        = require(ReplicatedStorage:WaitForChild("XPCurve"))
local UnitDatabase   = require(ReplicatedStorage:WaitForChild("UnitDatabase"))
local SummonRotation = require(ReplicatedStorage:WaitForChild("SummonRotation"))
local SummonConfig   = require(ReplicatedStorage:WaitForChild("SummonConfig"))
local PassiveConfig  = require(ReplicatedStorage:WaitForChild("PassiveConfig"))
local ItemRegistry   = require(ReplicatedStorage:WaitForChild("ItemRegistry"))
local InspectOverlay = require(root:WaitForChild("Menus"):WaitForChild("InspectOverlay"))
local SummonReveal   = require(root:WaitForChild("Menus"):WaitForChild("SummonReveal"))

------------------------------------------------------------------
-- ERROR REPORTING  (screen overlay + warn)
------------------------------------------------------------------
local problems = {}
local errorGui, errorLabel
local function reportProblem(msg)
	warn("[GameMenus] " .. msg)
	table.insert(problems, msg)
	if not errorGui then
		errorGui = Instance.new("ScreenGui")
		errorGui.Name = "GameMenusErrors"
		errorGui.ResetOnSpawn = false
		errorGui.IgnoreGuiInset = true
		errorGui.DisplayOrder = 1000
		errorLabel = Instance.new("TextButton")
		errorLabel.Size = UDim2.fromScale(0.7, 0.45)
		errorLabel.Position = UDim2.fromScale(0.15, 0.05)
		errorLabel.BackgroundColor3 = Color3.fromRGB(150, 20, 40)
		errorLabel.BorderSizePixel = 0
		errorLabel.TextColor3 = Color3.new(1, 1, 1)
		errorLabel.Font = Enum.Font.GothamBold
		errorLabel.TextSize = 16
		errorLabel.TextWrapped = true
		errorLabel.TextXAlignment = Enum.TextXAlignment.Left
		errorLabel.TextYAlignment = Enum.TextYAlignment.Top
		errorLabel.AutoButtonColor = false
		errorLabel.Parent = errorGui
		errorLabel.Activated:Connect(function()
			errorGui:Destroy()
			errorGui = nil
			problems = {}
		end)
		errorGui.Parent = playerGui
	end
	errorLabel.Text = "GAME MENUS  //  ERROR\n(click to dismiss, also check Output)\n\n" .. table.concat(problems, "\n\n")
end

if type(Config) ~= "table" then
	reportProblem("MenuConfig must end with 'return Config'.")
	return
end

------------------------------------------------------------------
-- SHARED UTILITIES  (context helpers)
------------------------------------------------------------------

local function asTable(x)
	return type(x) == "table" and x or {}
end

------------------------------------------------------------------
-- RARITY LOOKUP  (supports static Color3 and animated function values)
------------------------------------------------------------------

local RARITY = {
	Common    = Color3.fromRGB(210, 210, 210),
	Rare      = Color3.fromRGB(110, 190, 255),
	Epic      = Color3.fromRGB(200, 120, 255),
	Legendary = Color3.fromRGB(255, 210, 90),
	Mythic    = Color3.fromRGB(255, 90, 90),
	Uber      = Color3.fromRGB(255, 255, 255),
}
-- Merge user overrides. Keep BOTH Color3 and function entries.
for k, v in pairs(asTable(Config.RarityColors)) do
	if typeof(v) == "Color3" or type(v) == "function" then
		RARITY[k] = v
	end
end

-- Raw value lookup (may be a Color3 OR a function).
local function rarityValue(rarity)
	if rarity == nil then return nil end
	return RARITY[rarity] or RARITY.Common
end

-- Static-resolved Color3 lookup (functions are called once here, use only
-- where you need a single moment-in-time color).
local function rarityColor(rarity)
	local v = rarityValue(rarity)
	if typeof(v) == "Color3" then return v end
	if type(v) == "function" then
		local ok, col = pcall(v)
		if ok and typeof(col) == "Color3" then return col end
	end
	return nil
end

local DIFFICULTY_COLORS = {
	Easy   = Color3.fromRGB(120, 240, 140),
	Normal = Color3.fromRGB(120, 190, 255),
	Hard   = Color3.fromRGB(255, 190, 90),
	Expert = Color3.fromRGB(255, 100, 110),
	Insane = Color3.fromRGB(220, 120, 255),
}
for k, v in pairs(asTable(Config.DifficultyColors)) do
	if typeof(v) == "Color3" then DIFFICULTY_COLORS[k] = v end
end

local function fireRemote(name, ...)
	local folder = ReplicatedStorage:FindFirstChild("MenuRemotes")
	local r = folder and folder:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		r:FireServer(...)
	else
		warn("[GameMenus] RemoteEvent missing in MenuRemotes: " .. tostring(name))
	end
end

local function hookRemote(name, fn)
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("MenuRemotes", 15)
		if not folder then return end
		local r = folder:WaitForChild(name, 5)
		if r and r:IsA("RemoteEvent") then
			r.OnClientEvent:Connect(fn)
		else
			warn("[GameMenus] RemoteEvent missing in MenuRemotes: " .. tostring(name))
		end
	end)
end

local function commas(n)
	local s = tostring(math.floor(n))
	local k
	repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
	return s
end

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d",
		math.floor(seconds / 3600),
		math.floor((seconds % 3600) / 60),
		seconds % 60)
end

------------------------------------------------------------------
-- SCREEN GUI + TOAST  (created once, shared to every menu)
------------------------------------------------------------------
local oldGui = playerGui:FindFirstChild("GameMenus")
if oldGui then oldGui:Destroy() end

local screen = Theme.new("ScreenGui", {
	Name = "GameMenus",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 10,
}, playerGui)

local hud = Theme.new("Frame", {
	Name = "MainHUD",
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 1,
}, screen)

------------------------------------------------------------------
-- NOTIFICATION STACK  (bottom-right corner)
-- Up to 3 alerts shown at once. Newest appears at the bottom.
-- Each alert fades out after `ALERT_LIFETIME` seconds.
-- The oldest is removed first if the stack is full.
------------------------------------------------------------------
local TweenService = game:GetService("TweenService")

local ALERT_LIFETIME = 4        -- seconds each alert stays visible
local MAX_ALERTS = 3            -- cap on simultaneous alerts
local ALERT_WIDTH = UDim.new(0, 300)
local ALERT_HEIGHT = 42
local ALERT_GAP = 6

-- Container for the stack, anchored to the bottom-right corner of the screen.
local alertStack = Theme.new("Frame", {
	Name = "AlertStack",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -16),   -- 16px margin from corner
	Size = UDim2.new(0, ALERT_WIDTH.Scale + 0, 0, 0),  -- width fixed, height auto
	AutomaticSize = Enum.AutomaticSize.Y,
	ZIndex = 200,
}, screen)
Theme.new("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	Padding = UDim.new(0, ALERT_GAP),
}, alertStack)

local nextLayoutOrder = 0
local activeAlerts = {}   -- ordered oldest -> newest

-- Build one alert card: a small comic panel (paper, ink border, hard shadow)
-- with a yellow star badge. Returns the frame.
local function buildAlert(msg)
	local C = Theme.Colors
	local card = Theme.new("Frame", {
		Name = "Alert",
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 300, 0, ALERT_HEIGHT),
		LayoutOrder = nextLayoutOrder,
		ZIndex = 201,
	}, alertStack)
	nextLayoutOrder += 1
	Theme.sharpCorner(card)
	Theme.outline(card, 2)
	if Theme.shadow then Theme.shadow(card, 5) end

	-- yellow star badge on the left
	local badge = Theme.new("Frame", {
		Name = "Badge",
		BackgroundColor3 = C.Hot,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 7, 0.5, 0),
		Size = UDim2.new(0, ALERT_HEIGHT - 16, 0, ALERT_HEIGHT - 16),
		ZIndex = 202,
	}, card)
	Theme.new("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
	Theme.outline(badge, 1)
	local star = Theme.label(badge, "★", {
		Name = "Star",
		TextColor3 = C.Ink or C.Outline,
		ZIndex = 203,
	}, 18)
	star:SetAttribute("InkNever", true)

	-- Text
	Theme.label(card, msg, {
		Name = "Message",
		Position = UDim2.new(0, ALERT_HEIGHT - 2, 0, 3),
		Size = UDim2.new(1, -(ALERT_HEIGHT + 6), 1, -6),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Text,
		Font = Enum.Font.GothamBold,
		TextWrapped = true,
		ZIndex = 202,
	}, 18)

	return card
end

local function dismissAlert(entry, animate)
	local function finish()
		for i, e in ipairs(activeAlerts) do
			if e == entry then
				table.remove(activeAlerts, i)
				break
			end
		end
		if entry.card and entry.card.Parent then
			entry.card:Destroy()
		end
	end

	if animate and entry.card and entry.card.Parent then
		local tw = TweenService:Create(entry.card,
			TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				BackgroundTransparency = 1,
				Position = entry.card.Position + UDim2.new(0, 30, 0, 0),
			})
		tw.Completed:Connect(finish)
		tw:Play()
		-- also fade everything inside (text, badge, shadow, ink borders)
		for _, d in ipairs(entry.card:GetDescendants()) do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.18),
					{ TextTransparency = 1 }):Play()
			elseif d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.18),
					{ BackgroundTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") and d.Name ~= "TextInk" then
				TweenService:Create(d, TweenInfo.new(0.18),
					{ Transparency = 1 }):Play()
			end
		end
	else
		finish()
	end
end

local function notify(msg)
	-- If at cap, remove the oldest immediately (no animation for the drop)
	if #activeAlerts >= MAX_ALERTS then
		local oldest = activeAlerts[1]
		dismissAlert(oldest, false)
	end

	-- Build the new alert
	local card = buildAlert(msg)

	-- Animate it in (slide up + fade)
	card.BackgroundTransparency = 1
	card.Position = UDim2.new(0, 0, 0, 12)   -- small downward offset before slide

	TweenService:Create(card,
		TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0, 0, 0, 0) }):Play()
	TweenService:Create(card,
		TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0 }):Play()

	-- Track it
	local entry = { card = card }
	table.insert(activeAlerts, entry)

	-- Schedule auto-dismissal after ALERT_LIFETIME seconds
	task.delay(ALERT_LIFETIME, function()
		-- only dismiss if it's still in the list (it might have been
		-- pushed out by a newer alert while we waited)
		for _, e in ipairs(activeAlerts) do
			if e == entry then
				dismissAlert(entry, true)
				return
			end
		end
	end)
end

------------------------------------------------------------------
-- BUILD THE SHARED CONTEXT
------------------------------------------------------------------
local ctx = {}

ctx.player            = player
ctx.screen            = screen
ctx.hud               = hud
ctx.config            = Config
ctx.theme             = Theme
ctx.manager           = MenuManager
ctx.unitSlots         = UnitSlots
ctx.summonReveal      = SummonReveal
ctx.xpCurve           = XPCurve
ctx.unitDatabase      = UnitDatabase
ctx.summonRotation    = SummonRotation
ctx.summonConfig      = SummonConfig
ctx.notify            = notify
ctx.reportProblem     = reportProblem
ctx.fireRemote        = fireRemote
ctx.hookRemote        = hookRemote
ctx.asTable           = asTable
ctx.rarityColor       = rarityColor
ctx.rarityValue       = rarityValue
ctx.difficultyColors  = DIFFICULTY_COLORS
ctx.commas            = commas
ctx.formatTime        = formatTime
ctx.maxPartySize      = Config.MaxPartySize or 4
ctx.numUnitSlots      = 3

-- These closures reference ctx itself, so they must be defined AFTER
-- the local ctx variable exists.
ctx.inspectUnit = function(unit)
	-- Only open the inspect overlay for a fully-formed Unit-like object.
	-- Guards against stale references, raw tables, and non-unit classes.
	if type(unit) ~= "table" then
		return
	end
	if type(unit.getName) ~= "function" then
		return
	end
	if type(unit.getLevel) ~= "function" then
		return
	end
	if type(unit.getStatsAtLevel) ~= "function" then
		return
	end

	InspectOverlay.show(ctx, unit)
end

ctx.hideInspect = function()
	InspectOverlay.hide()
end

------------------------------------------------------------------
-- LOAD EACH MENU MODULE AND LET IT BUILD ITSELF
------------------------------------------------------------------
local Menus = root:WaitForChild("Menus")

local function buildMenu(name)
	local module = Menus:FindFirstChild(name)
	if not module then
		reportProblem("Missing menu module: " .. name)
		return
	end
	local ok, result = pcall(require, module)
	if not ok then
		reportProblem("Menu '" .. name .. "' failed to load:\n" .. tostring(result))
		return
	end
	if type(result) ~= "table" or type(result.build) ~= "function" then
		reportProblem("Menu '" .. name .. "' must return { build = function(ctx) ... end }")
		return
	end
	local ok2, err = pcall(result.build, ctx)
	if not ok2 then
		reportProblem("Menu '" .. name .. "' build error:\n" .. tostring(err))
	end
end

-- Seed the shared unit-slot state before menus read it.
UnitSlots.init(ctx.numUnitSlots)

-- HUD must build first (creates the nav buttons other menus hook into)
buildMenu("MainHUD")
buildMenu("PlayMenu")
buildMenu("PartyMenu")
buildMenu("TeleportMenu")
buildMenu("QuestMenu")
buildMenu("DailyMenu")
buildMenu("InventoryMenu")
buildMenu("SummonMenu")
buildMenu("PassiveMenu")
buildMenu("NpcQuestMenu")

------------------------------------------------------------------
-- WORLD PADS  (walk onto a Part -> opens a menu, walk off -> closes it)
--
--   SummonPad   -> "Summon"    (also fires SummonPadTouched)
--   PassivePad  -> "Passives"  (name comes from PassiveConfig.PadName)
--
-- Pads are found anywhere under Workspace by name. Use a single Part you can
-- stand on. The server ALSO checks distance for passive rolls.
------------------------------------------------------------------
-- Finds the pad anywhere under Workspace (not just as a direct child),
-- polling until it streams in / exists. Models are resolved to a Part.
local function findPadPart(padName, timeout)
	local deadline = os.clock() + timeout
	while os.clock() < deadline do
		local found = workspace:FindFirstChild(padName, true)
		if found then
			if found:IsA("BasePart") then
				return found
			end
			if found:IsA("Model") then
				local part = found.PrimaryPart or found:FindFirstChildWhichIsA("BasePart", true)
				if part then
					warn("[GameMenus] '" .. padName .. "' is a Model; using part '" .. part.Name .. "'. A single Part is recommended.")
					return part
				end
			end
			warn("[GameMenus] '" .. padName .. "' was found (" .. found.ClassName .. ") but it is not a Part.")
			return nil
		end
		task.wait(0.5)
	end
	return nil
end

local function watchPad(padName, menuName, remoteOnEnter)
	task.spawn(function()
		local pad = findPadPart(padName, 60)
		if not pad then
			warn("[GameMenus] " .. padName .. " Part not found in Workspace — "
				.. menuName .. " menu has no trigger")
			return
		end
		print("[GameMenus] pad ready: " .. pad:GetFullName() .. "  ->  " .. menuName)

		local insidePad = false

		RunService.Heartbeat:Connect(function()
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then return end

			local rel = pad.CFrame:PointToObjectSpace(root.Position)
			local size = pad.Size
			local onPad = math.abs(rel.X) <= size.X * 0.5
				and math.abs(rel.Z) <= size.Z * 0.5
				and math.abs(rel.Y) <= size.Y * 0.5 + 6

			if onPad and not insidePad then
				-- MenuManager.open silently ignores calls while a transition is
				-- running, so only count the pad as "entered" once it can accept.
				if MenuManager.transitioning then return end

				insidePad = true
				print("[GameMenus] stepped on " .. padName .. " -> opening " .. menuName)
				if not MenuManager.Menus[menuName] then
					warn("[GameMenus] menu '" .. menuName .. "' is not registered. "
						.. "Its module probably failed to build (look for the red error box).")
				end
				MenuManager.open(menuName)
				if remoteOnEnter then
					fireRemote(remoteOnEnter)
				end
			elseif (not onPad) and insidePad then
				insidePad = false
				-- Auto-close when they walk off
				if MenuManager.currentMenu == menuName then
					MenuManager.close()
				end
			end
		end)
	end)
end

watchPad("SummonPad", "Summon", "SummonPadTouched")
watchPad(PassiveConfig.PadName, "Passives", nil)

------------------------------------------------------------------
-- SAVE STATUS  (server sets player attributes DataStatus / DataStatusReason)
-- Warns on screen when your progress is NOT being saved, so you don't
-- have to dig through Output.
------------------------------------------------------------------
task.spawn(function()
	local announcedLoaded = false

	while player.Parent do
		local status = player:GetAttribute("DataStatus")

		if status == "temporary" then
			local reason = player:GetAttribute("DataStatusReason")
			notify("⚠ PROGRESS NOT SAVING: " .. tostring(reason ~= "" and reason or "unknown reason"))
			task.wait(10)
		else
			if status == "saved" and not announcedLoaded then
				announcedLoaded = true
				notify("Save loaded  •  " .. tostring(player:GetAttribute("DataUnitCount") or 0) .. " units")
			end
			task.wait(1)
		end
	end
end)

print("[GameMenus] all menus loaded  ▶  ready for battle")
