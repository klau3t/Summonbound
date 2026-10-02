--[[
	ItemRegistry  -  ModuleScript  (ReplicatedStorage)
	Maps a class name to its client-side class module.

	To add a new class, drop a ModuleScript into ReplicatedStorage.ItemClasses
	and add a line below.
]]

local ItemClasses = script.Parent:WaitForChild("ItemClasses")

local ItemRegistry = {
	Unit     = require(ItemClasses:WaitForChild("Unit")),
	Item     = require(ItemClasses:WaitForChild("Item")),
	Cosmetic = require(ItemClasses:WaitForChild("Cosmetic")),
}

function ItemRegistry.getClass(className)
	return ItemRegistry[className]
end

-- Wrap a raw itemData table (from the server) into a class object.
function ItemRegistry.wrap(raw)
	local cls = ItemRegistry.getClass(raw.Class)
	if not cls then
		warn("[ItemRegistry] Unknown class: " .. tostring(raw.Class))
		return nil
	end
	return cls.new(raw)
end

return ItemRegistry
