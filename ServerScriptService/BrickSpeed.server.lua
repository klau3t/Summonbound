--[[
	BrickSpeed  -  Script  (ServerScriptService)

	Players walk faster while standing on brick (Brick terrain or any part whose
	Material is Brick). Uses Humanoid.FloorMaterial, so it only counts when you are
	actually on the ground.

	It works with the rest of the game: if another script changes WalkSpeed (morphing
	into a unit, trait speed bonuses, ...), that new value becomes the base speed and the
	brick bonus is applied on top of it, so nothing gets overwritten or stacked.

	Tuning is at the top.
]]

local Players = game:GetService("Players")

local MULTIPLIER  = 1.4                  -- 1.4 = 40% faster on brick
local MATERIALS   = { [Enum.Material.Brick] = true }  -- add more (e.g. Cobblestone) if you like
local KEEP_IN_AIR = true                 -- true: keep the boost while jumping / falling off brick,
                                         -- and drop it once you land on something else

local hooked = setmetatable({}, { __mode = "k" })

local function track(humanoid)
	if hooked[humanoid] then return end
	hooked[humanoid] = true

	local base = humanoid.WalkSpeed
	local boosted = false
	local expected = nil   -- the WalkSpeed this script last set

	local function setSpeed(value)
		expected = value
		humanoid.WalkSpeed = value
	end

	local function update()
		if humanoid.Health <= 0 then return end

		local floor = humanoid.FloorMaterial
		local shouldBoost
		if floor == Enum.Material.Air then
			if KEEP_IN_AIR then return end
			shouldBoost = false
		else
			shouldBoost = MATERIALS[floor] == true
		end

		if shouldBoost == boosted then return end
		boosted = shouldBoost
		setSpeed(boosted and base * MULTIPLIER or base)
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

	humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(update)
	update()
end

local function onCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if humanoid then track(humanoid) end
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
