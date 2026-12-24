--[[
	AbilitySlots  -  ModuleScript  (ServerStorage)

	The server's list of what a player's units can do, and when each move is ready again.
	Slots are 1 to 4, 5 (ultimate), "Dash", "Block", "Assist1" and "Assist2"; the keys for
	them are in CombatConfig.Keys. Make one per player per fight.

	    local slots = AbilitySlots.new()
	    slots:setUnit(unit, cooldownReduction)     again after a change: cooldowns keep running
	    slots:use(unitId, slot, now)               true, or false + why + seconds left
	        why: "Unit" (not theirs), "Slot" (nothing there), "Cooldown"

	An ability's Keybind ("One" to "Five") picks its slot. now is os.clock() on the server.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))

local AbilitySlots = {}
AbilitySlots.__index = AbilitySlots

function AbilitySlots.new()
	return setmetatable({ units = {} }, AbilitySlots)
end

function AbilitySlots:setUnit(unit, cooldownReduction)
	local moves = {}
	for slot, cooldown in pairs(CombatConfig.CommonMoves) do
		moves[slot] = { id = slot, cooldown = cooldown }
	end
	for _, ability in ipairs(unit.Abilities or {}) do
		local slot = CombatConfig.Keys[ability.Keybind]
		if type(slot) == "number" then
			moves[slot] = { id = ability.Id, cooldown = (ability.Cooldown or 0) * (1 - (cooldownReduction or 0) / 100) }
		end
	end
	local before = self.units[unit.Id]
	-- by ability, not by slot, so moving it to another slot doesn't make it ready
	self.units[unit.Id] = { moves = moves, readyAt = before and before.readyAt or {} }
end

function AbilitySlots:use(unitId, slot, now)
	local unit = unitId ~= nil and self.units[unitId]
	if not unit then return false, "Unit" end
	local move = slot ~= nil and unit.moves[slot]
	if not move then return false, "Slot" end
	local left = (unit.readyAt[move.id] or 0) - now
	if left > 0 then return false, "Cooldown", left end
	unit.readyAt[move.id] = now + move.cooldown
	return true
end

return AbilitySlots
