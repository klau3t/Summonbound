BOOT()
local mm = MODULE("MenuManager")
mm.open("Inventory")
FRAMES(40)
local grid = FIND(MOCK.playerGui, "GameMenus/InventoryMenu/Content/MainPanel/Grid")
local pick
for _, c in ipairs(grid:GetChildren()) do
	if c:IsA("TextButton") and c.LayoutOrder == 4 then pick = c end
end
CLICK(pick)
FRAMES(30)
local inspect = FIND(MOCK.playerGui, "GameMenus/InventoryMenu/DrawerClip/Drawer/Actions/InspectBtn")
CLICK(inspect)
FRAMES(30)
DUMP("inspect", MOCK.playerGui)
REPORT()
