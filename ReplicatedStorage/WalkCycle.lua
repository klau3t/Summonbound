--[[
	WalkCycle  -  ModuleScript  (ReplicatedStorage)

	The R15 walk cycle as math (same walk as Animations/R15Walk).
	WalkCycle.pose(t) -> { [PartName] = CFrame }  for t in 0..1, where each
	CFrame is a Motor6D.Transform for the joint whose Part1 is that part.
	+pitch swings a limb forward.
]]

local WalkCycle = {}

WalkCycle.CycleTime = 32 / 30   -- seconds per full cycle at ReferenceSpeed
WalkCycle.ReferenceSpeed = 16   -- studs/sec the timing was made for (default WalkSpeed)

WalkCycle.Stride     = 30   -- hip swing, degrees
WalkCycle.KneeBend   = 40
WalkCycle.ArmSwing   = 22
WalkCycle.ElbowBend  = 15
WalkCycle.HipTwist   = 5
WalkCycle.ChestTwist = 7
WalkCycle.Lean       = 4
WalkCycle.BobHeight  = 0.12 -- studs

local rad = math.rad

local function joint(pitch, yaw, rise)
	return CFrame.new(0, rise or 0, 0) * CFrame.Angles(0, rad(yaw or 0), 0) * CFrame.Angles(rad(pitch), 0, 0)
end

function WalkCycle.pose(t)
	local W = WalkCycle
	local p = 2 * math.pi * t
	local swing = math.cos(p)
	local liftL = math.max(0, -math.sin(p))
	local liftR = math.max(0, math.sin(p))
	local hipL, hipR = W.Stride * swing, -W.Stride * swing
	local kneeL = -(5 + W.KneeBend * liftL)
	local kneeR = -(5 + W.KneeBend * liftR)
	return {
		LowerTorso    = joint(0, W.HipTwist * swing, W.BobHeight * -math.cos(2 * p)),
		UpperTorso    = joint(-W.Lean, -W.ChestTwist * swing),
		Head          = joint(W.Lean * 0.6, W.ChestTwist * 0.5 * swing),
		LeftUpperLeg  = joint(hipL),
		LeftLowerLeg  = joint(kneeL),
		LeftFoot      = joint(-(hipL + kneeL) * 0.45),
		RightUpperLeg = joint(hipR),
		RightLowerLeg = joint(kneeR),
		RightFoot     = joint(-(hipR + kneeR) * 0.45),
		LeftUpperArm  = joint(-W.ArmSwing * swing),
		LeftLowerArm  = joint(W.ElbowBend + 8 * math.max(0, -swing)),
		RightUpperArm = joint(W.ArmSwing * swing),
		RightLowerArm = joint(W.ElbowBend + 8 * math.max(0, swing)),
	}
end

return WalkCycle
