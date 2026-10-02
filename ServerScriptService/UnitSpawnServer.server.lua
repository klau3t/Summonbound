-- ServerScriptService/UnitSpawnServer  (Script)
local Players           = game:GetService("Players")
local ServerStorage     = game:GetService("ServerStorage")

local PlayerDataStore  = require(ServerStorage:WaitForChild("PlayerDataStore"))
local UnitMorphServer  = require(ServerStorage:WaitForChild("UnitMorphServer"))

local spawnMorphed = {}

local function applySpawnMorph(player, character)
    if spawnMorphed[player] then return end
    spawnMorphed[player] = true

    PlayerDataStore.waitFor(player)
    local data = PlayerDataStore.get(player)
    if not data then return end

    local firstUnitId = data.EquippedSlots and data.EquippedSlots[1]
    if not firstUnitId then return end

    local unitData
    for _, unit in ipairs(data.Inventory.Units) do
        if unit.Id == firstUnitId then
            unitData = unit
            break
        end
    end
    if not unitData then return end

    if player.Character ~= character then return end

    UnitMorphServer.morphPlayer(player, unitData)
end

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        applySpawnMorph(player, character)
    end)
end)

for _, player in ipairs(Players:GetPlayers()) do
    if player.Character then
        task.spawn(applySpawnMorph, player, player.Character)
    end
    player.CharacterAdded:Connect(function(character)
        applySpawnMorph(player, character)
    end)
end

Players.PlayerRemoving:Connect(function(player)
    spawnMorphed[player] = nil
end)
