--[[
	TreeBranchSway  -  LocalScript  (StarterPlayer > StarterPlayerScripts)

	Realistic tree motion, runs per-client every frame (smooth, zero network cost).
	DELETE the old server Script version of this.

	What it does:
	  * Trees lean WITH the wind (reads Workspace.GlobalWind, so it matches your grass)
	  * Gusts roll through the forest as a moving noise field
	  * Whole-canopy bend about the trunk base + local branch bend (compounding motion)
	  * Bend grows with height (stiff low, flexible high)
	  * Fast flutter on outer branches that scales up during gusts
	  * Smooth wind direction/strength, distance culling + LOD for performance
]]

local Workspace  = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local camera = Workspace.CurrentCamera

------------------------------------------------------------------
-- CONFIG
------------------------------------------------------------------
local CFG = {
	USE_GLOBAL_WIND   = true,                   -- follow Workspace.GlobalWind
	FALLBACK_WIND_DIR = Vector3.new(1, 0, 0.4), -- used if GlobalWind is zero / disabled
	WIND_REFERENCE    = 12,                     -- GlobalWind magnitude treated as "normal" (1.0x)
	WIND_SMOOTHING    = 1.5,                    -- higher = wind changes follow faster

	-- Angles in radians (0.01 rad ~ 0.6 degrees)
	TREE_BEND         = 0.012,  -- whole-canopy lean about trunk base
	BRANCH_LEAN       = 0.035,  -- steady per-branch lean with the wind
	GUST_BEND         = 0.045,  -- extra lean during a gust
	SIDE_SWAY         = 0.020,  -- slow side-to-side drift across the wind
	FLUTTER           = 0.012,  -- fast small shake, stronger in gusts

	GUST_SPEED        = 0.22,   -- how fast gust fronts travel
	GUST_SCALE        = 0.012,  -- gust size (smaller = bigger gust patches)
	SWAY_FREQUENCY    = 0.35,   -- base Hz of the slow sway
	FLUTTER_FREQUENCY = 2.1,    -- Hz of the flutter

	HEIGHT_REF        = 20,     -- studs above base for full flexibility
	HEIGHT_POWER      = 1.6,    -- >1 = stiffer low, floppier high
	MIN_HEIGHT_FACTOR = 0.2,    -- parts lower than this are not swayed (trunk)
	BASE_OFFSET       = 4,      -- branch attachment point below its pivot

	MAX_DISTANCE      = 300,    -- beyond this, trees are frozen
	LOD_DISTANCE      = 120,    -- beyond this, update every 3rd frame
}

------------------------------------------------------------------
-- STATE
------------------------------------------------------------------
local trees = {}   -- { base = Vector3, units = { ... }, center = Vector3 }
local windDir = Vector3.new(1, 0, 0.4).Unit
local windStrength = 1

------------------------------------------------------------------
-- TREE COLLECTION
------------------------------------------------------------------
local function heightFactorFor(y, baseY)
	return math.clamp((y - baseY) / CFG.HEIGHT_REF, 0.15, 1.0)
end

local function collectTree(treeModel)
	local innerModel
	for _, child in ipairs(treeModel:GetChildren()) do
		if child:IsA("Model") then innerModel = child break end
	end
	if not innerModel then return end

	-- Trunk base: lowest Y, XZ center of the bounding box
	local baseY = math.huge
	for _, d in ipairs(innerModel:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y < baseY then
			baseY = d.Position.Y
		end
	end
	local boxCF, boxSize = innerModel:GetBoundingBox()
	if baseY == math.huge then baseY = boxCF.Position.Y - boxSize.Y / 2 end
	local base = Vector3.new(boxCF.Position.X, baseY, boxCF.Position.Z)

	local tree = { base = base, units = {}, center = boxCF.Position }

	local hasChildModels = false
	for _, child in ipairs(innerModel:GetChildren()) do
		if child:IsA("Model") then hasChildModels = true break end
	end

	for _, child in ipairs(innerModel:GetChildren()) do
		if hasChildModels and child:IsA("Model") then
			local pivot = child:GetPivot()
			local hf = heightFactorFor(pivot.Position.Y, baseY)
			if hf > CFG.MIN_HEIGHT_FACTOR then
				table.insert(tree.units, {
					instance = child, isModel = true, origin = pivot,
					phase = math.random() * math.pi * 2,
					hf = hf,
					bendY = pivot.Position.Y - CFG.BASE_OFFSET,
					worldPos = pivot.Position,
					stiffness = 0.8 + math.random() * 0.4, -- per-branch variety
				})
			end
		elseif not hasChildModels and child:IsA("BasePart") then
			local hf = heightFactorFor(child.Position.Y, baseY)
			if hf > CFG.MIN_HEIGHT_FACTOR then
				table.insert(tree.units, {
					instance = child, isModel = false, origin = child.CFrame,
					phase = math.random() * math.pi * 2,
					hf = hf,
					bendY = child.Position.Y - CFG.BASE_OFFSET,
					worldPos = child.Position,
					stiffness = 0.8 + math.random() * 0.4,
				})
			end
		end
	end

	if #tree.units > 0 then
		table.insert(trees, tree)
	end
end

local function isTree(inst)
	return inst:IsA("Model") and string.find(string.lower(inst.Name), "tree") ~= nil
end

for _, child in ipairs(Workspace:GetChildren()) do
	if isTree(child) then collectTree(child) end
end

Workspace.ChildAdded:Connect(function(child)
	if isTree(child) then
		task.wait(0.3)
		collectTree(child)
	end
end)

------------------------------------------------------------------
-- WIND
------------------------------------------------------------------
local function updateWind(dt)
	local targetDir = CFG.FALLBACK_WIND_DIR
	local targetStrength = 1

	if CFG.USE_GLOBAL_WIND then
		local gw = Workspace.GlobalWind
		local flat = Vector3.new(gw.X, 0, gw.Z)
		if flat.Magnitude > 0.01 then
			targetDir = flat
			targetStrength = math.clamp(flat.Magnitude / CFG.WIND_REFERENCE, 0.3, 3)
		end
	end

	targetDir = Vector3.new(targetDir.X, 0, targetDir.Z).Unit
	local a = 1 - math.exp(-CFG.WIND_SMOOTHING * dt)
	local blended = windDir:Lerp(targetDir, a)
	if blended.Magnitude > 0.001 then windDir = blended.Unit end
	windStrength = windStrength + (targetStrength - windStrength) * a
end

------------------------------------------------------------------
-- MAIN LOOP
------------------------------------------------------------------
local frame = 0
local TWO_PI = math.pi * 2

RunService.Heartbeat:Connect(function(dt)
	frame += 1
	updateWind(dt)

	local camPos = camera.CFrame.Position
	local t = os.clock()

	-- Axis perpendicular to wind: positive rotation tilts the canopy downwind
	-- selene: allow(incorrect_standard_library_use)
	local leanAxis = Vector3.yAxis:Cross(windDir)
	local sideAxis = windDir

	for _, tree in ipairs(trees) do
		local dist = (tree.center - camPos).Magnitude
		if dist > CFG.MAX_DISTANCE then continue end
		if dist > CFG.LOD_DISTANCE and (frame % 3) ~= 0 then continue end

		-- Gust amount for this tree: noise field travelling along the wind
		local along = tree.base:Dot(windDir)
		local across = tree.base:Dot(leanAxis)
		local gust = math.noise(along * CFG.GUST_SCALE - t * CFG.GUST_SPEED, across * CFG.GUST_SCALE, 7.3)
		gust = math.clamp(gust * 1.8 + 0.3, 0, 1) -- 0 = calm, 1 = full gust
		gust = gust * gust

		-- Whole-canopy bend about the trunk base
		local treeAngle = CFG.TREE_BEND * windStrength * (0.6 + gust)
		local treeBend = CFrame.new(tree.base)
			* CFrame.fromAxisAngle(leanAxis, treeAngle)
			* CFrame.new(-tree.base)

		for _, u in ipairs(tree.units) do
			local hfCurve = (u.hf ^ CFG.HEIGHT_POWER) * u.stiffness
			local ph = u.phase

			-- Slow organic sway (two detuned noise/sine layers so it never repeats exactly)
			local slow = math.sin(t * CFG.SWAY_FREQUENCY * TWO_PI * 0.3 + ph)
				+ 0.5 * math.sin(t * CFG.SWAY_FREQUENCY * TWO_PI * 0.47 + ph * 1.7)

			-- Fast flutter, strongest in gusts and on high branches
			local flutter = math.sin(t * CFG.FLUTTER_FREQUENCY * TWO_PI + ph * 3.1)
				* math.sin(t * CFG.FLUTTER_FREQUENCY * TWO_PI * 0.63 + ph)

			local leanAngle = (CFG.BRANCH_LEAN + CFG.GUST_BEND * gust + slow * CFG.BRANCH_LEAN * 0.3)
				* windStrength * hfCurve
			local sideAngle = slow * CFG.SIDE_SWAY * windStrength * hfCurve
			local flutterAngle = flutter * CFG.FLUTTER * (0.3 + gust) * windStrength * hfCurve

			local rotation = CFrame.fromAxisAngle(leanAxis, leanAngle + flutterAngle)
				* CFrame.fromAxisAngle(sideAxis, sideAngle)

			-- Local branch bend about a point below the branch
			local origin = u.origin
			local op = origin.Position
			local bendPoint = CFrame.new(op.X, u.bendY, op.Z)
			local branchCF = bendPoint * rotation * (bendPoint:Inverse() * origin)

			-- Then apply the whole-tree bend on top (compounding)
			local final = treeBend * branchCF

			if u.isModel then
				u.instance:PivotTo(final)
			else
				u.instance.CFrame = final
			end
		end
	end
end)
