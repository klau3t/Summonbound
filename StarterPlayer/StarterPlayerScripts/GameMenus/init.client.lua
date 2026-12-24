--[[
	GameMenus  -  LocalScript
	Makes the game's UI work. The UI itself is the GameMenus ScreenGui in
	StarterGui (import Assets/UI/GameMenus.rbxmx once, then edit it in Studio
	like any GUI). These scripts only find its parts by name, fill in data and
	react to clicks; they never build or style it.

	Child ModuleScripts:
		UI              - find things in the ScreenGui, templates, hover animations
		MenuManager     - open / close / fade / blur for every <Key>Menu frame
		Menus/MainHUD   - HUD (nav buttons, currencies, unit slots)
		Menus/PlayMenu, PartyMenu, TeleportMenu, QuestMenu, DailyMenu,
		Menus/InventoryMenu, UpgradeMenu (feeding), EvolveMenu, SummonMenu (Workspace.SummonPad), PassiveMenu
		(Workspace.PassivePad), NpcQuestMenu, InspectOverlay, SummonReveal
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- SHARED MODULES
------------------------------------------------------------------
-- Where UI / MenuManager / Menus live. With Rojo they are children of this
-- script; if the files were imported into Studio as plain scripts (this script
-- named "init.client" inside a GameMenus folder) they are its siblings.
local root = script
if not script:FindFirstChild("UI") and script.Parent and script.Parent:FindFirstChild("UI") then
	root = script.Parent
end

local UI             = require(root:WaitForChild("UI"))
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
-- THE SCREENGUI  (StarterGui > GameMenus, copied into PlayerGui)
------------------------------------------------------------------
local screen = playerGui:WaitForChild("GameMenus", 30)
if not (screen and screen:IsA("ScreenGui")) then
	reportProblem("The GameMenus ScreenGui is missing.\n\n"
		.. "Import Assets/UI/GameMenus.rbxmx: in Studio, right-click StarterGui > "
		.. "Insert from File... and pick the file (or drag it into StarterGui). "
		.. "Keep its name GameMenus.")
	return
end
UI.init(screen)
UI.reactTree(screen)

local hud = UI.get("HUD")
MenuManager.hud = hud

------------------------------------------------------------------
-- NOTIFICATIONS  (Toasts list, top centre above the menus; each one is a copy of
-- Templates/Toast). Up to 2 at once, newest at the bottom, each fades out
-- after ALERT_LIFETIME seconds.
------------------------------------------------------------------
local TweenService = game:GetService("TweenService")

local ALERT_LIFETIME = 4        -- seconds each alert stays visible
local MAX_ALERTS = 2            -- cap on simultaneous alerts

local alertStack = UI.find("Toasts")
local nextLayoutOrder = 0
local activeAlerts = {}   -- ordered oldest -> newest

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
		local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local tw = TweenService:Create(entry.card, info, { BackgroundTransparency = 1 })
		tw.Completed:Connect(finish)
		tw:Play()
		-- fade everything inside too
		for _, d in ipairs(entry.card:GetDescendants()) do
			if d:IsA("TextLabel") then
				TweenService:Create(d, info, { TextTransparency = 1 }):Play()
			elseif d:IsA("ImageLabel") then
				TweenService:Create(d, info, { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
			elseif d:IsA("Frame") then
				TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, info, { Transparency = 1 }):Play()
			end
		end
	else
		finish()
	end
end

local function notify(msg)
	if not alertStack then
		print("[GameMenus] " .. tostring(msg))
		return
	end
	-- If at cap, remove the oldest immediately (no animation for the drop)
	if #activeAlerts >= MAX_ALERTS then
		dismissAlert(activeAlerts[1], false)
	end

	local card = UI.clone("Toast", nil, { LayoutOrder = nextLayoutOrder })
	nextLayoutOrder += 1
	UI.setText(card, tostring(msg))

	-- pop in
	local s = card:FindFirstChild("PopScale") or Instance.new("UIScale")
	s.Name = "PopScale"
	s.Scale = 0.6
	s.Parent = card
	card.Parent = alertStack
	TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }):Play()

	local entry = { card = card }
	table.insert(activeAlerts, entry)

	task.delay(ALERT_LIFETIME, function()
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
ctx.ui                = UI
ctx.theme             = UI          -- older modules call it "theme"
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

-- "Are you sure?" pop-up. yesText is the button that calls onYes; danger makes it red.
do
	local dialog = UI.get("ConfirmDialog")
	local yes = UI.get("Box/Yes", dialog)
	local onYes
	ctx.confirm = function(message, yesText, callback, danger)
		UI.get("Box/Message", dialog).Text = message
		UI.setText(yes, yesText)
		UI.setLook(yes, danger and "Danger" or nil)
		onYes = callback
		dialog.Visible = true
	end
	yes.Activated:Connect(function()
		dialog.Visible = false
		onYes()
	end)
	UI.get("Box/Cancel", dialog).Activated:Connect(function() dialog.Visible = false end)
end

-- currency picture from MenuConfig.Currencies (AssetIds), nil when unset
ctx.currencyIcon = function(name)
	for _, cur in ipairs(asTable(Config.Currencies)) do
		if cur.Name == name and cur.Icon and cur.Icon ~= "" then return cur.Icon end
	end
	return nil
end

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
buildMenu("UpgradeMenu")
buildMenu("EvolveMenu")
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
