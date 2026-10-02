--[[
	InventoryConfig  -  ModuleScript  (ReplicatedStorage/InventoryConfig)

	Unit storage cap. Shared by the server (enforcing / upgrading) and the
	client (display). Saved per player as data.UnitCapacityUpgrades
	(missing = 0, so existing saves need no migration).

	Players who already own more units than the cap keep them; they just
	can't summon more until they're under the cap (or expand it).
]]

local InventoryConfig = {}

InventoryConfig.BaseUnitCapacity = 50    -- slots everyone starts with
InventoryConfig.UpgradeAmount    = 10    -- slots added per expansion
InventoryConfig.MaxUpgrades      = 45    -- 50 + 45*10 = 500 max

InventoryConfig.Currency         = "Gems"
InventoryConfig.UpgradeBaseCost  = 100   -- first expansion
InventoryConfig.UpgradeCostStep  = 50    -- each later one costs this much more

function InventoryConfig.getCapacity(upgrades)
	upgrades = math.max(0, math.floor(tonumber(upgrades) or 0))
	return InventoryConfig.BaseUnitCapacity + upgrades * InventoryConfig.UpgradeAmount
end

-- Gem cost of the NEXT expansion, or nil when maxed out.
function InventoryConfig.getUpgradeCost(upgrades)
	upgrades = math.max(0, math.floor(tonumber(upgrades) or 0))
	if upgrades >= InventoryConfig.MaxUpgrades then return nil end
	return InventoryConfig.UpgradeBaseCost + upgrades * InventoryConfig.UpgradeCostStep
end

return InventoryConfig
