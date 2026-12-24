-- ServerScriptService/UnitEquipMorphServer  (Script)
print("[UnitEquipMorphServer] loading...")

local Players           = game:GetService("Players")
local ServerStorage     = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataStore = require(ServerStorage:WaitForChild("PlayerDataStore"))
local UnitMorphServer = require(ServerStorage:WaitForChild("UnitMorphServer"))
local RateLimiter     = require(ServerStorage:WaitForChild("RateLimiter"))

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

-- Back to the normal character, unless a unit is still in the active slot.
-- Deferred: InventoryServer handles the same remote and changes the slots.
local function revertIfEmpty(player)
    task.defer(function()
        local data = PlayerDataStore.get(player)
        local character = player.Character
        if data and not data.EquippedSlots[ACTIVE_SLOT] and character and character:GetAttribute("UnitId") then
            UnitMorphServer.revertPlayer(player)
        end
    end)
end

-- Every morph builds a new character, so both are rate limited like in InventoryServer.
EquipUnitToSlot.OnServerEvent:Connect(function(player, slotIndex, unitId)
    if not RateLimiter.hit(player, "EquipMorph", 0.2) then return end
    if type(unitId) ~= "string" then return end
    if slotIndex ~= ACTIVE_SLOT then
        revertIfEmpty(player) -- the active unit may have moved to another slot
        return
    end

    local data = PlayerDataStore.get(player)
    if not data then return end

    local unit = findUnitById(data, unitId)
    if not unit then return end

    UnitMorphServer.morphPlayer(player, unit)
end)

UnequipUnit.OnServerEvent:Connect(function(player, slotIndex)
    if not RateLimiter.hit(player, "UnequipMorph", 0.2) then return end
    if slotIndex ~= ACTIVE_SLOT then return end
    revertIfEmpty(player)
end)
