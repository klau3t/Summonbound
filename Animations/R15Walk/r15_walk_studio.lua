--[[
	R15 Walk Cycle  -  Studio command-bar script  (no Blender needed)

	Builds the SAME walk as r15_walk_blender.py as a KeyframeSequence.

	HOW TO USE
	  1. Put an R15 rig in Workspace (Avatar tab > Rig Builder > R15).
	  2. Select the rig in the Explorer.
	  3. Paste this whole file into the Command Bar (View > Command Bar), press Enter.
	  4. A KeyframeSequence "R15_Walk" appears inside the rig.
	     - To publish: right-click R15_Walk > Save to Roblox. Copy the asset id.
	     - To tweak it by hand: open the Animation Editor on the rig and load R15_Walk.
	  5. Put the id in ReplicatedStorage/AnimationConfig (WalkAnimationId).
]]

local CYCLE_TIME = 32 / 30   -- seconds per full cycle (matches Blender: 32 frames @ 30 fps)
local STEPS      = 16        -- keyframes per cycle

local STRIDE, KNEE_BEND, ARM_SWING, ELBOW_BEND = 30, 40, 22, 15
local HIP_TWIST, CHEST_TWIST, LEAN, BOB_HEIGHT = 5, 7, 4, 0.12

-- {part: pitch, yaw, rise}; +pitch swings a limb forward
local function walkPose(t)
	local p = 2 * math.pi * t
	local swing = math.cos(p)
	local liftL = math.max(0, -math.sin(p))
	local liftR = math.max(0, math.sin(p))
	local hipL, hipR = STRIDE * swing, -STRIDE * swing
	local kneeL = -(5 + KNEE_BEND * liftL)
	local kneeR = -(5 + KNEE_BEND * liftR)
	return {
		LowerTorso    = { 0, HIP_TWIST * swing, BOB_HEIGHT * -math.cos(2 * p) },
		UpperTorso    = { -LEAN, -CHEST_TWIST * swing, 0 },
		Head          = { LEAN * 0.6, CHEST_TWIST * 0.5 * swing, 0 },
		LeftUpperLeg  = { hipL, 0, 0 },
		LeftLowerLeg  = { kneeL, 0, 0 },
		LeftFoot      = { -(hipL + kneeL) * 0.45, 0, 0 },
		RightUpperLeg = { hipR, 0, 0 },
		RightLowerLeg = { kneeR, 0, 0 },
		RightFoot     = { -(hipR + kneeR) * 0.45, 0, 0 },
		LeftUpperArm  = { -ARM_SWING * swing, 0, 0 },
		LeftLowerArm  = { ELBOW_BEND + 8 * math.max(0, -swing), 0, 0 },
		LeftHand      = { 0, 0, 0 },
		RightUpperArm = { ARM_SWING * swing, 0, 0 },
		RightLowerArm = { ELBOW_BEND + 8 * math.max(0, swing), 0, 0 },
		RightHand     = { 0, 0, 0 },
	}
end

-- R15 joint tree (Pose hierarchy must follow it)
local TREE = {
	HumanoidRootPart = { "LowerTorso" },
	LowerTorso       = { "UpperTorso", "LeftUpperLeg", "RightUpperLeg" },
	UpperTorso       = { "Head", "LeftUpperArm", "RightUpperArm" },
	LeftUpperArm     = { "LeftLowerArm" },  LeftLowerArm  = { "LeftHand" },
	RightUpperArm    = { "RightLowerArm" }, RightLowerArm = { "RightHand" },
	LeftUpperLeg     = { "LeftLowerLeg" },  LeftLowerLeg  = { "LeftFoot" },
	RightUpperLeg    = { "RightLowerLeg" }, RightLowerLeg = { "RightFoot" },
}

local rig = game:GetService("Selection"):Get()[1]
assert(rig and rig:FindFirstChildOfClass("Humanoid"), "Select an R15 rig first")

local old = rig:FindFirstChild("R15_Walk")
if old then old:Destroy() end

local seq = Instance.new("KeyframeSequence")
seq.Name = "R15_Walk"
seq.Loop = true
seq.Priority = Enum.AnimationPriority.Movement

local function addPose(parentInst, name, values)
	local pose = Instance.new("Pose")
	pose.Name = name
	pose.EasingStyle = Enum.PoseEasingStyle.Linear
	local v = values[name]
	if v then
		pose.CFrame = CFrame.new(0, v[3], 0)
			* CFrame.Angles(0, math.rad(v[2]), 0)
			* CFrame.Angles(math.rad(v[1]), 0, 0)
		pose.Weight = 1
	else
		pose.Weight = 0
	end
	pose.Parent = parentInst
	for _, child in ipairs(TREE[name] or {}) do
		addPose(pose, child, values)
	end
end

for i = 0, STEPS do
	local kf = Instance.new("Keyframe")
	kf.Time = CYCLE_TIME * i / STEPS
	addPose(kf, "HumanoidRootPart", walkPose((i % STEPS) / STEPS))
	kf.Parent = seq
end

seq.Parent = rig
game:GetService("Selection"):Set({ seq })
print("[R15 Walk] Built R15_Walk in " .. rig.Name .. " (" .. (STEPS + 1) .. " keyframes). Right-click it > Save to Roblox.")
