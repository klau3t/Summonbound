BOOT()
FIRE_REMOTE("EquippedSlotsUpdate", { UNITS[1], UNITS[4] })
local mm = MODULE("MenuManager")
mm.open("Inventory")
FRAMES(40)
local grid = FIND(MOCK.playerGui, "GameMenus/InventoryMenu/Content/Grid")
local first
for _, c in ipairs(grid:GetChildren()) do
	if c:IsA("TextButton") and c.LayoutOrder == 1 then first = c end
end
CLICK(first)
FRAMES(40)
DUMP("inv_selected", MOCK.playerGui)
REPORT()
