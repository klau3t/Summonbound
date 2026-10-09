--[[
	ProceduralWalk  -  LocalScript  (StarterPlayer/StarterPlayerScripts)

	Puts the custom walk (ReplicatedStorage/WalkCycle) on player characters.
	No animation upload needed: it drives the Motor6D joints directly, every
	frame, right after Roblox's animations run, and blends in with speed.

	Works on R15 avatars, R6 avatars and unit morph models: joints are found
	by the name of the part they move (R15 or R6 names), and each rotation is
	turned into that joint's own axes, so rigs built differently still bend
	the right way.

	Runs on every player's character on this client, so everyone sees
	everyone walking with it. Turn it off with AnimationConfig.UseProceduralWalk = false
	(or by setting a published WalkAnimationId, which then takes over).

	The Output window says which characters it animates, or why it skipped one.
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local walkModule = ReplicatedStorage:WaitForChild("WalkCycle", 10)
if not walkModule then
	warn("[ProceduralWalk] ReplicatedStorage.WalkCycle (ModuleScript) is missing, walk disabled")
	return
end
local WalkCycle = require(walkModule)

local configModule = ReplicatedStorage:FindFirstChild("AnimationConfig")
local config = configModule and require(configModule) or {}
if config.UseProceduralWalk == false then
	print("[ProceduralWalk] Off (AnimationConfig.UseProceduralWalk = false)")
	return
end
if (config.WalkAnimationId or "") ~= "" then
	print("[ProceduralWalk] Off (AnimationConfig.WalkAnimationId is set, CustomWalk uses that)")
	return
end

local MIN_SPEED  = 0.5   -- below this the character counts as standing still
local BLEND_RATE = 8     -- how fast the walk fades in/out (per second)

-- Which walk-pose entry drives a joint, by the name of the part it moves.
local ROLE_BY_PART = {
	-- R15
	LowerTorso = "LowerTorso", UpperTorso = "UpperTorso", Head = "Head",
	LeftUpperLeg = "LeftUpperLeg", LeftLowerLeg = "LeftLowerLeg", LeftFoot = "LeftFoot",
	RightUpperLeg = "RightUpperLeg", RightLowerLeg = "RightLowerLeg", RightFoot = "RightFoot",
	LeftUpperArm = "LeftUpperArm", LeftLowerArm = "LeftLowerArm",
	RightUpperArm = "RightUpperArm", RightLowerArm = "RightLowerArm",
	-- R6
	Torso = "LowerTorso",
	["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg",
	["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm",
}

local AIR_STATES = {
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.Jumping]  = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Seated]   = true,
	[Enum.HumanoidStateType.Dead]     = true,
}

local rigs    = {} -- [character] = rig
local retryAt = {} -- [character] = os.clock() when to look again
local told    = {} -- [character] = last message printed (so we print once)

local function say(character, text)
	if told[character] ~= text then
		told[character] = text
		print("[ProceduralWalk] " .. character.Name .. ": " .. text)
	end
end

-- Rotation part of a CFrame (no position)
local function rotOnly(cf)
	return cf - cf.Position
end

local function buildRig(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil, "no Humanoid yet"
	end
	local root = humanoid.RootPart or character.PrimaryPart
		or character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil, "no root part yet"
	end

	local joints, count = {}, 0
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			local role = ROLE_BY_PART[d.Part1.Name]
			if role and not joints[role] then
				-- Walk poses are written in character axes (X sideways, Y up,
				-- -Z forward). Convert them into this joint's C0 axes.
				local c0 = rotOnly(d.C0)
				joints[role] = { motor = d, c0 = c0, c0Inv = c0:Inverse() }
				count += 1
			end
		end
	end
	if not (joints.LeftUpperLeg or joints.RightUpperLeg) then
		return nil, "no leg joints found (needs Motor6Ds to parts named LeftUpperLeg/RightUpperLeg or Left Leg/Right Leg)"
	end
	return {
		humanoid = humanoid, root = root, joints = joints,
		count = count, phase = 0, weight = 0,
	}
end

local function rigStillValid(rig, character)
	if rig.humanoid.Parent ~= character or rig.root.Parent == nil then
		return false
	end
	for _, j in pairs(rig.joints) do
		if j.motor.Parent == nil then
			return false
		end
	end
	return true
end

local function getRig(character)
	local rig = rigs[character]
	if rig and rigStillValid(rig, character) then
		return rig
	end
	if retryAt[character] and os.clock() < retryAt[character] then
		return nil
	end
	local reason
	rig, reason = buildRig(character)
	rigs[character] = rig
	if rig then
		retryAt[character] = nil
		say(character, "walk ON (" .. rig.count .. " joints)")
	else
		retryAt[character] = os.clock() + 1
		say(character, "skipped, " .. reason)
	end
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
				for role, j in pairs(rig.joints) do
					local cf = pose[role]
					if cf then
						-- character-axis pose -> this joint's axes
						local rot = j.c0Inv * rotOnly(cf) * j.c0
						local local_ = CFrame.new(j.c0Inv:VectorToWorldSpace(cf.Position)) * rot
						-- blend from whatever Roblox's animation set this frame
						j.motor.Transform = j.motor.Transform:Lerp(local_, rig.weight)
					end
				end
			else
				rig.phase = 0
			end
		end
	end
end)

-- forget old characters so the tables don't grow
task.spawn(function()
	while true do
		task.wait(10)
		for _, t in ipairs({ rigs, retryAt, told }) do
			for character in pairs(t) do
				if not character.Parent then t[character] = nil end
			end
		end
	end
end)

print("[ProceduralWalk] running")
