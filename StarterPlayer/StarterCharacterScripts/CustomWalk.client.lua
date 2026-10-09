--[[
	CustomWalk  -  LocalScript  (StarterPlayer/StarterCharacterScripts)

	Swaps the default walk/run animation for the ids in
	ReplicatedStorage/AnimationConfig. Works with Roblox's default "Animate"
	script, which reloads an animation when its AnimationId changes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local configModule = ReplicatedStorage:WaitForChild("AnimationConfig", 10)
if not configModule then
	warn("[CustomWalk] ReplicatedStorage.AnimationConfig missing, using default walk")
	return
end
local config = require(configModule)

local walkId = config.WalkAnimationId or ""
local runId = (config.RunAnimationId ~= nil and config.RunAnimationId ~= "") and config.RunAnimationId or walkId
if walkId == "" and runId == "" then
	return
end

local character = script.Parent
local animate = character:WaitForChild("Animate", 10)
if not animate then
	warn("[CustomWalk] No Animate script on the character")
	return
end

local function setAnim(folderName, id)
	if id == "" then return end
	local folder = animate:WaitForChild(folderName, 5)
	if not folder then return end
	for _, anim in ipairs(folder:GetChildren()) do
		if anim:IsA("Animation") then
			anim.AnimationId = id
		end
	end
end

setAnim("walk", walkId)
setAnim("run", runId)
