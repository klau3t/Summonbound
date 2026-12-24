--[[
	PassiveStats  -  ModuleScript  (ReplicatedStorage/PassiveStats)

	Read-only helpers for rolled passives. Works on raw unit data or on
	Unit class instances (both carry Rarity and RolledPassives).

	A stored passive is { Id = "...", Grade = "S" }. resolve() turns it into
	everything the UI and stat code need.

	Use PassiveStats.getTotals(unit) anywhere a stat bonus should apply:
	    local totals = PassiveStats.getTotals(unit)
	    totals.Power              -- percent, e.g. 16
	    totals.CritChance         -- percent
	    totals.CritDamage         -- percent
	    totals.CooldownReduction  -- percent
	    totals.MoveSpeed          -- FLAT studs/sec added to WalkSpeed
	    totals.XPBoost            -- percent
]]

local PassiveConfig = require(script.Parent:WaitForChild("PassiveConfig"))

local PassiveStats = {}

function PassiveStats.getSlotCount(unit)
	if type(unit) ~= "table" then return 0 end
	return PassiveConfig.getSlots(unit.Rarity)
end

function PassiveStats.getPassives(unit)
	if type(unit) ~= "table" then return {} end
	local list = unit.RolledPassives
	if type(list) ~= "table" then return {} end
	return list
end

-- "+16% Power" / "+2 Move Speed"
function PassiveStats.format(statId, value)
	local stat = PassiveConfig.StatById[statId]
	local label = stat and stat.Label or tostring(statId)
	if stat and stat.Flat then
		return string.format("+%g %s", value or 0, label)
	end
	-- the cooldown trait makes cooldowns shorter
	return string.format("%s%g%% %s", statId == "CooldownReduction" and "-" or "+", value or 0, label)
end

-- Turns a stored { Id, Grade } into full display/stat info.
-- Returns nil for empty slots, unknown passives, bad grades and entries
-- saved in the old format (they count as empty until rerolled).
function PassiveStats.resolve(entry)
	if type(entry) ~= "table" then return nil end
	local def = PassiveConfig.PassiveById[entry.Id]
	if not def then return nil end
	local value = PassiveConfig.getValue(def.Id, entry.Grade)
	if value == nil then return nil end
	local stat = PassiveConfig.StatById[def.Stat]
	if not stat then return nil end

	return {
		Id     = def.Id,
		Name   = def.Name,
		Rarity = def.Rarity,
		Stat   = def.Stat,
		Label  = stat.Label,
		Flat   = stat.Flat,
		Grade  = entry.Grade,
		Value  = value,
		Text   = PassiveStats.format(def.Stat, value),
	}
end

-- Returns { [statId] = total } with every stat present (0 if none).
function PassiveStats.getTotals(unit)
	local totals = {}
	for _, stat in ipairs(PassiveConfig.Stats) do
		totals[stat.Id] = 0
	end

	local slotCount = PassiveStats.getSlotCount(unit)
	local list = PassiveStats.getPassives(unit)
	for i = 1, math.min(#list, slotCount) do
		local info = PassiveStats.resolve(list[i])
		if info then
			totals[info.Stat] += info.Value
		end
	end
	return totals
end

return PassiveStats
