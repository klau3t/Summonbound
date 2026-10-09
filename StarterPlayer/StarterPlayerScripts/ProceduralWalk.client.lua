--[[
	ProceduralWalk  -  LocalScript  (StarterPlayer/StarterPlayerScripts)

	Puts the custom walk (ReplicatedStorage/WalkCycle) on R15 characters.
	No animation upload needed: it drives the Motor6D joints directly, every
	frame, right after Roblox's animations run, and blends in with speed.

	Runs on every player's character on this client, so everyone sees
	everyone walking with it. Turn it off with AnimationConfig.UseProceduralWalk = false
	(or by setting a published WalkAnimationId, which then takes over).
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local WalkCycle = require(ReplicatedStorage:WaitForChild("WalkCycle"))

local configModule = ReplicatedStorage:FindFirstChild("AnimationConfig")
local config = configModule and require(configModule) or {}
if config.UseProceduralWalk == false or (config.WalkAnimationId or "") ~= "" then
	return
end

local MIN_SPEED  = 0.5   -- below this the character counts as standing still
local BLEND_RATE = 8     -- how fast the walk fades in/out (per second)

local AIR_STATES = {
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.Jumping]  = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Seated]   = true,
	[Enum.HumanoidStateType.Dead]     = true,
}

local rigs = {} -- [character] = { humanoid, root, joints = {[partName] = Motor6D}, phase, weight }
local retryAt = {} -- [character] = os.clock() when to look again (not R15 / still loading)

local function buildRig(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local joints = {}
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			joints[d.Part1.Name] = d
		end
	end
	if not joints.LeftUpperLeg or not joints.RightUpperLeg then
		return nil -- not a normal R15 body (e.g. a morph with a custom rig)
	end
	return { humanoid = humanoid, root = root, joints = joints, phase = 0, weight = 0 }
end

local function getRig(character)
	local rig = rigs[character]
	if rig and rig.root.Parent == character and rig.humanoid.Parent == character then
		-- rebuild if a morph swapped body parts
		local leg = rig.joints.LeftUpperLeg
		if leg.Parent and leg.Part1 and leg.Part1.Parent == character then
			return rig
		end
	end
	if retryAt[character] and os.clock() < retryAt[character] then
		return nil
	end
	rig = buildRig(character)
	rigs[character] = rig
	retryAt[character] = (not rig) and (os.clock() + 0.5) or nil
	return rig
end

RunService.Stepped:Connect(function(_, dt)
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local rig = character and getRig(character)
		if rig then
			local vel = rig.root.AssemblyLinearVelocity
			local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
			local moving = speed > MIN_SPEED
				and not AIR_STATES[rig.humanoid:GetState()]
				and rig.humanoid.Health > 0

			local target = moving and 1 or 0
			rig.weight += (target - rig.weight) * math.min(1, dt * BLEND_RATE)
			if rig.weight > 0.01 then
				local rate = (speed / WalkCycle.ReferenceSpeed) / WalkCycle.CycleTime
				rig.phase = (rig.phase + dt * math.clamp(rate, 0.3, 3)) % 1
				local pose = WalkCycle.pose(rig.phase)
				for partName, cf in pairs(pose) do
					local motor = rig.joints[partName]
					if motor then
						-- blend from whatever Roblox's animation set this frame
						motor.Transform = motor.Transform:Lerp(cf, rig.weight)
					end
				end
			else
				rig.phase = 0
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	if player.Character then
		rigs[player.Character] = nil
		retryAt[player.Character] = nil
	end
end)
-- forget old characters so the table doesn't grow
task.spawn(function()
	while true do
		task.wait(10)
		for character in pairs(rigs) do
			if not character.Parent then rigs[character] = nil end
		end
		for character in pairs(retryAt) do
			if not character.Parent then retryAt[character] = nil end
		end
	end
end)
