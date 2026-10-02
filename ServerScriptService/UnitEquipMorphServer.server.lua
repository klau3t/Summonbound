-- ServerScriptService/UnitEquipMorphServer  (Script)
print("[UnitEquipMorphServer] loading...")

local Players           = game:GetService("Players")
local ServerStorage     = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local UnitMorphServer = require(ServerStorage:WaitForChild("UnitMorphServer"))

local MenuRemotes       = ReplicatedStorage:WaitForChild("MenuRemotes")
local EquipUnitToSlot   = MenuRemotes:WaitForChild("EquipUnitToSlot")
local UnequipUnit       = MenuRemotes:WaitForChild("UnequipUnit")

local ACTIVE_SLOT = 1

print("[UnitEquipMorphServer] ready")

local function findUnitById(data, unitId)
    if not data or not data.Inventory then return nil end
    for _, unit in ipairs(data.Inventory.Units) do
        if unit.Id == unitId then return unit end
    end
    return nil
end

EquipUnitToSlot.OnServerEvent:Connect(function(player, slotIndex, unitId)
    if slotIndex ~= ACTIVE_SLOT then return end
    if type(unitId) ~= "string" then return end

    local data = PlayerDataStore.get(player)
    if not data then return end

    local unit = findUnitById(data, unitId)
    if not unit then return end

    UnitMorphServer.morphPlayer(player, unit)
end)

UnequipUnit.OnServerEvent:Connect(function(player, slotIndex)
    if slotIndex ~= ACTIVE_SLOT then return end
    UnitMorphServer.revertPlayer(player)
end)
