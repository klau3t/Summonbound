--[[
	InventoryConfig  -  ModuleScript  (ReplicatedStorage/InventoryConfig)

	Storage caps for the Units, Items and Cosmetics tabs. Shared by the server
	(enforcing / upgrading) and the client (display). Expansions bought are saved
	per player as data.<Prefix>CapacityUpgrades, e.g. data.UnitCapacityUpgrades
	(missing = 0, so existing saves need no migration). The server mirrors each
	tab to player attributes <Prefix>Count / <Prefix>Capacity / <Prefix>CapacityUpgrades.

	Players who already own more than the cap keep everything; they just can't
	summon, claim daily rewards or turn in quests that would add more until they
	make room (or expand).
]]

local InventoryConfig = {}

-- per tab: slots everyone starts with, slots per expansion, most expansions
InventoryConfig.Storage = {
	Units     = { Prefix = "Unit",     Base = 50, Upgrade = 10, MaxUpgrades = 45 },
	Items     = { Prefix = "Item",     Base = 50, Upgrade = 10, MaxUpgrades = 45 },
	Cosmetics = { Prefix = "Cosmetic", Base = 50, Upgrade = 10, MaxUpgrades = 45 },
}

InventoryConfig.Currency         = "Gems"
InventoryConfig.UpgradeBaseCost  = 100   -- first expansion
InventoryConfig.UpgradeCostStep  = 50    -- each later one costs this much more

local function cleanUpgrades(upgrades)
	return math.max(0, math.floor(tonumber(upgrades) or 0))
end

-- kind: "Units" (default), "Items" or "Cosmetics"
function InventoryConfig.getCapacity(upgrades, kind)
	local s = InventoryConfig.Storage[kind or "Units"]
	return s.Base + cleanUpgrades(upgrades) * s.Upgrade
end

-- Gem cost of the NEXT expansion, or nil when maxed out.
function InventoryConfig.getUpgradeCost(upgrades, kind)
	upgrades = cleanUpgrades(upgrades)
	if upgrades >= InventoryConfig.Storage[kind or "Units"].MaxUpgrades then return nil end
	return InventoryConfig.UpgradeBaseCost + upgrades * InventoryConfig.UpgradeCostStep
end

-- Server: does saved player `data` have room for `needs` ({ Items = 2, Units = 1, ... })?
-- Returns nil when it fits, otherwise a message for the player.
function InventoryConfig.roomFor(data, needs)
	for kind, n in pairs(needs) do
		local s = InventoryConfig.Storage[kind]
		if s and n > 0 then
			local have = #data.Inventory[kind]
			local cap = InventoryConfig.getCapacity(data[s.Prefix .. "CapacityUpgrades"], kind)
			if have + n > cap then
				return string.format("%s storage full (%d / %d). Make room or expand it in your Inventory.",
					kind:sub(1, -2), have, cap)
			end
		end
	end
	return nil
end

return InventoryConfig
