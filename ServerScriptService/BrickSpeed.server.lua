--[[
	BrickSpeed  -  Script  (ServerScriptService)

	Players walk faster while standing on brick (Brick terrain, or any part whose
	Material is Brick). Everything else (grass, mud, concrete, ...) is normal speed.

	The ground is found by raycasting straight down from the character 10 times a
	second and reading the material that ray hits. That is exact for terrain voxels
	and parts alike, and does not depend on Humanoid.FloorMaterial replicating.

	It works with the rest of the game: if another script changes WalkSpeed (morphing
	into a unit, trait speed bonuses, ...), that new value becomes the base speed and the
	brick bonus is applied on top of it, so nothing gets overwritten or stacked.

	Tuning is at the top.
]]

local Players = game:GetService("Players")

local MULTIPLIER  = 1.4                  -- 1.4 = 40% faster on brick
local MATERIALS   = { [Enum.Material.Brick] = true }  -- add more (e.g. Cobblestone) if you like
local KEEP_IN_AIR = true                 -- true: keep the current speed while jumping / falling,
                                         -- and change it once you land
local CHECK_EVERY = 0.1                  -- seconds between ground checks

local hooked = setmetatable({}, { __mode = "k" })

-- Material under the character, or nil when nothing is just below (in the air).
local function groundMaterial(character, humanoid)
	local root = humanoid.RootPart or character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	-- from the root down to just under the feet
	local reach = humanoid.HipHeight + root.Size.Y / 2 + 1.5
	local result = workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params)
	return result and result.Material or nil
end

local function track(character, humanoid)
	if hooked[humanoid] then return end
	hooked[humanoid] = true

	local base = humanoid.WalkSpeed
	local boosted = false
	local expected = nil   -- the WalkSpeed this script last set

	local function setSpeed(value)
		expected = value
		humanoid.WalkSpeed = value
	end

	-- Anything else changing WalkSpeed redefines the base speed.
	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if humanoid.WalkSpeed == expected then return end -- that was us
		base = humanoid.WalkSpeed
		if boosted then
			setSpeed(base * MULTIPLIER)
		else
			expected = nil
		end
	end)

	task.spawn(function()
		while humanoid.Parent and humanoid.Health > 0 do
			local material = groundMaterial(character, humanoid)

			local shouldBoost
			if material == nil then
				shouldBoost = KEEP_IN_AIR and boosted or false
			else
				shouldBoost = MATERIALS[material] == true
			end

			if shouldBoost ~= boosted then
				boosted = shouldBoost
				setSpeed(boosted and base * MULTIPLIER or base)
			end

			task.wait(CHECK_EVERY)
		end
	end)
end

local function onCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if humanoid then track(character, humanoid) end
end

local function onPlayer(player)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayer(player)
end
