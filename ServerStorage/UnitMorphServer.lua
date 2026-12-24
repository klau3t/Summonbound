-- ServerStorage/UnitMorphServer  (ModuleScript)
-- Changes from the previous version:
--   * applyPassiveStats(player, unitData): applies rolled MoveSpeed passives
--     to the player's Humanoid.WalkSpeed. MoveSpeed is now a FLAT amount
--     (studs/sec added to the base walk speed), not a percentage.
--   * morphPlayer calls it automatically.

local ServerStorage     = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local PassiveStats = require(ReplicatedStorage:WaitForChild("PassiveStats"))

local UnitMorphServer = {}
local originalCFrames = {}

local function getUnitModel(unitData)
	local modelsFolder = ServerStorage:FindFirstChild("UnitModels")
	if not modelsFolder then return nil end

	local templateName = unitData.Name
	local model = modelsFolder:FindFirstChild(templateName)

	if not model and unitData.ModelPath then
		model = ServerStorage:FindFirstChild(unitData.ModelPath, true)
	end

	return model
end

-- Base walk speed is remembered once per humanoid so re-applying after a
-- reroll never compounds the bonus.
local function setWalkSpeed(humanoid, unitData)
	local base = humanoid:GetAttribute("BaseWalkSpeed")
	if type(base) ~= "number" then
		base = humanoid.WalkSpeed
		humanoid:SetAttribute("BaseWalkSpeed", base)
	end
	local totals = PassiveStats.getTotals(unitData)
	humanoid.WalkSpeed = base + (totals.MoveSpeed or 0)
end

function UnitMorphServer.applyPassiveStats(player, unitData)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	setWalkSpeed(humanoid, unitData)
end

function UnitMorphServer.morphPlayer(player, unitData)
	local modelTemplate = getUnitModel(unitData)
	if not modelTemplate then
		warn("[UnitMorphServer] No model found for unit:", unitData.Name)
		return false
	end

	local character = player.Character
	if not character or not character.PrimaryPart then
		warn("[UnitMorphServer] Player has no character/PrimaryPart")
		return false
	end

	originalCFrames[player] = character:GetPivot()

	local newCharacter = modelTemplate:Clone()
	newCharacter.Name = player.Name
	newCharacter.Parent = workspace

	local humanoid = newCharacter:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("[UnitMorphServer] Model missing Humanoid:", unitData.Name)
		newCharacter:Destroy()
		return false
	end
	humanoid.DisplayName = player.DisplayName

	if not humanoid:FindFirstChildOfClass("Animator") then
		local animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	if newCharacter.PrimaryPart then
		newCharacter:PivotTo(originalCFrames[player])
	else
		warn("[UnitMorphServer] New model has no PrimaryPart:", unitData.Name)
		newCharacter:Destroy()
		return false
	end

	setWalkSpeed(humanoid, unitData)
	newCharacter:SetAttribute("UnitId", unitData.Id) -- marks a player who is a unit now

	character:Destroy()
	player.Character = newCharacter
	return true
end

function UnitMorphServer.revertPlayer(player)
	local savedPivot = originalCFrames[player]
	player:LoadCharacter()
	if savedPivot and player.Character then
		player.Character:PivotTo(savedPivot)
	end
	originalCFrames[player] = nil
end

Players.PlayerRemoving:Connect(function(player)
	originalCFrames[player] = nil
end)

return UnitMorphServer
