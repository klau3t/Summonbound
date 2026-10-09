--[[
	ProceduralWalk  -  LocalScript  (StarterPlayer/StarterPlayerScripts)

	Puts the custom walk (ReplicatedStorage/WalkCycle) on player characters.
	No animation upload needed: it drives the Motor6D joints directly, every
	frame, right after Roblox's animations run, and blends in with speed.

	Works on R15 and R6 avatars (Motor6D or the newer AnimationConstraint
	joints) and on unit morph models, including skinned meshes with Bones.
	Joints are matched by name (Roblox, Mixamo and Blender-style names), and
	each rotation is turned into that joint's own axes, so rigs built
	differently still bend the right way.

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

-- Which walk-pose entry ("role") a joint drives, from the name of what it
-- moves. Names are compared lowercased with everything but letters removed,
-- and "mixamorig" stripped, so "LeftUpperLeg", "Left Leg", "mixamorig:LeftUpLeg",
-- "Thigh_L" and "thigh.L" all work. Earlier names win.
local ROLE_NAMES = {
	LowerTorso    = { "lowertorso", "hips", "pelvis", "torso", "root" },
	UpperTorso    = { "uppertorso", "chest", "spine2", "spine1", "spine", "upperchest" },
	Head          = { "head" },
	LeftUpperLeg  = { "leftupperleg", "leftupleg", "leftthigh", "thighl", "lthigh", "upperlegl", "legupperl", "lefthip" },
	LeftLowerLeg  = { "leftlowerleg", "leftknee", "leftcalf", "leftshin", "calfl", "shinl", "lowerlegl", "leglowerl", "lcalf" },
	LeftFoot      = { "leftfoot", "footl", "lfoot", "leftankle" },
	RightUpperLeg = { "rightupperleg", "rightupleg", "rightthigh", "thighr", "rthigh", "upperlegr", "legupperr", "righthip" },
	RightLowerLeg = { "rightlowerleg", "rightknee", "rightcalf", "rightshin", "calfr", "shinr", "lowerlegr", "leglowerr", "rcalf" },
	RightFoot     = { "rightfoot", "footr", "rfoot", "rightankle" },
	LeftUpperArm  = { "leftupperarm", "leftarm", "upperarml", "armupperl", "lupperarm" },
	LeftLowerArm  = { "leftlowerarm", "leftforearm", "forearml", "lowerarml", "armlowerl", "lforearm", "leftelbow" },
	RightUpperArm = { "rightupperarm", "rightarm", "upperarmr", "armupperr", "rupperarm" },
	RightLowerArm = { "rightlowerarm", "rightforearm", "forearmr", "lowerarmr", "armlowerr", "rforearm", "rightelbow" },
}
-- Part-based rigs (Motor6D / AnimationConstraint): R6 "Left Leg" is the whole
-- leg, moved at the hip. For bones (Mixamo) "LeftLeg" is the shin instead.
local PART_EXTRA = { leftleg = "LeftUpperLeg", rightleg = "RightUpperLeg" }
local BONE_EXTRA = { leftleg = "LeftLowerLeg", rightleg = "RightLowerLeg" }

local PRIORITY = {} -- [normalized name] = { role, rank }
for role, names in pairs(ROLE_NAMES) do
	for rank, n in ipairs(names) do
		PRIORITY[n] = { role, rank }
	end
end

local function normalize(name)
	local n = name:lower():gsub("mixamorig", ""):gsub("[^%a%d]", "")
	-- "Thigh.L" / "thigh_l" -> "thighl" already; also accept trailing "left"/"right"
	return n
end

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

	-- Collect every joint the Animator could move, with its rest frame.
	--   Motor6D:             frame = Part0.CFrame * C0,  moves Part1
	--   AnimationConstraint: frame = Attachment0.WorldCFrame, moves Attachment1's part
	--   Bone:                frame = Bone.WorldCFrame, moves the bone itself
	local found, seenNames, kinds = {}, {}, { Motor6D = 0, AnimationConstraint = 0, Bone = 0 }
	for _, d in ipairs(character:GetDescendants()) do
		local name, frame, isBone
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			name, frame = d.Part1.Name, d.Part0.CFrame * d.C0
		elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 and d.Attachment1.Parent then
			name, frame = d.Attachment1.Parent.Name, d.Attachment0.WorldCFrame
		elseif d:IsA("Bone") then
			name, frame, isBone = d.Name, d.WorldCFrame, true
		end
		if name then
			kinds[d.ClassName] += 1
			table.insert(seenNames, name)
			local n = normalize(name)
			local role, rank
			local extra = (isBone and BONE_EXTRA or PART_EXTRA)[n]
			if extra then
				role, rank = extra, 0
			elseif PRIORITY[n] then
				role, rank = PRIORITY[n][1], PRIORITY[n][2]
			end
			if role and (not found[role] or rank < found[role].rank) then
				found[role] = { joint = d, frame = frame, rank = rank }
			end
		end
	end

	-- Walk poses are written in character axes (X sideways, Y up, -Z forward).
	-- A = this joint's rest frame seen from the character root; a pose R
	-- becomes A^-1 * R * A in the joint's own axes.
	local rootRot = rotOnly(root.CFrame)
	local joints, count = {}, 0
	for role, f in pairs(found) do
		local a = rootRot:Inverse() * rotOnly(f.frame)
		joints[role] = { motor = f.joint, c0 = a, c0Inv = a:Inverse() }
		count += 1
	end

	if not (joints.LeftUpperLeg or joints.RightUpperLeg) then
		local list = #seenNames > 0 and table.concat(seenNames, ", ") or "(none)"
		return nil, string.format(
			"no leg joints recognised. Found %d Motor6D, %d AnimationConstraint, %d Bone. Joint names: %s",
			kinds.Motor6D, kinds.AnimationConstraint, kinds.Bone, list)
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
