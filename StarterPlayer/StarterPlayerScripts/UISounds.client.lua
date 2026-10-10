--[[
	UISounds  -  LocalScript  (StarterPlayer > StarterPlayerScripts > UISounds)

	Menu sounds with ZERO edits to existing files. It watches the GameMenus
	ScreenGui and:
	  * "click"  : any button press (menu buttons, tabs, close, sort, etc.)
	  * "select" : pressing a unit / item / cosmetic card (inventory grid,
	               feed/trait pickers, HUD unit slots). Cards are detected by
	               their permanent "RarityStroke" child.
	  * "open" / "close" : a menu (or the inspect / summon-reveal overlay)
	               appearing or disappearing.

	The sound ids live in ReplicatedStorage/AssetIds (Sounds.UI). Change them there;
	the defaults are built-in Roblox client sounds so it works out of the box.
	Set an id to "" to silence that sound. Volume / pitch are set in SOUNDS below.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))
local UI = AssetIds.Sounds.UI

------------------------------------------------------------------
-- CONFIG
------------------------------------------------------------------
local SOUNDS = {
	click  = { id = UI.Click,  volume = 0.5,  pitch = 1.0 },
	select = { id = UI.Select, volume = 0.6,  pitch = 1.15 },
	open   = { id = UI.Open,   volume = 0.5,  pitch = 0.85 },
	close  = { id = UI.Close,  volume = 0.45, pitch = 0.7 },
}

-- Frames (direct children of the GameMenus ScreenGui) that count as menus.
local OVERLAY_NAMES = { InspectOverlay = true, SummonReveal = true }

local MIN_GAP = 0.04 -- seconds; stops the same sound stacking in one frame

------------------------------------------------------------------
-- PLAYBACK
------------------------------------------------------------------
local lastPlayed = {}

local function play(kind)
	local cfg = SOUNDS[kind]
	if not cfg or cfg.id == "" then return end

	local now = os.clock()
	if lastPlayed[kind] and now - lastPlayed[kind] < MIN_GAP then return end
	lastPlayed[kind] = now

	local s = Instance.new("Sound")
	s.SoundId = cfg.id
	s.Volume = cfg.volume or 0.5
	s.PlaybackSpeed = cfg.pitch or 1
	s.Parent = SoundService
	s:Play()
	s.Ended:Connect(function() s:Destroy() end)
	Debris:AddItem(s, 5)
end

task.spawn(function()
	local list = {}
	for _, cfg in pairs(SOUNDS) do
		if cfg.id ~= "" then
			local s = Instance.new("Sound")
			s.SoundId = cfg.id
			table.insert(list, s)
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
end)

------------------------------------------------------------------
-- HOOKS
------------------------------------------------------------------
local hooked = setmetatable({}, { __mode = "k" })

local function hookButton(btn)
	if hooked[btn] then return end
	hooked[btn] = true
	btn.Activated:Connect(function()
		if btn:FindFirstChild("RarityStroke") then
			play("select")
		else
			play("click")
		end
	end)
end

local function hookMenuFrame(frame)
	if hooked[frame] then return end
	hooked[frame] = true
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		play(frame.Visible and "open" or "close")
	end)
end

local function isMenuFrame(inst)
	return inst:IsA("GuiObject")
		and (inst.Name:match("Menu$") ~= nil or OVERLAY_NAMES[inst.Name] == true)
end

local function watch(screen)
	for _, d in ipairs(screen:GetDescendants()) do
		if d:IsA("GuiButton") then hookButton(d) end
	end
	screen.DescendantAdded:Connect(function(d)
		if d:IsA("GuiButton") then hookButton(d) end
	end)

	for _, c in ipairs(screen:GetChildren()) do
		if isMenuFrame(c) then hookMenuFrame(c) end
	end
	screen.ChildAdded:Connect(function(c)
		if isMenuFrame(c) then hookMenuFrame(c) end
	end)
end

watch(playerGui:WaitForChild("GameMenus"))
