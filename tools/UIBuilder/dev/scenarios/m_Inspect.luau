BOOT()
local mm = MODULE("MenuManager")
mm.open("Inventory")
FRAMES(40)
local grid = FIND(MOCK.playerGui, "GameMenus/InventoryMenu/Content/Grid")
local pick
for _, c in ipairs(grid:GetChildren()) do
	if c:IsA("TextButton") and c.LayoutOrder == 4 then pick = c end
end
CLICK(pick)
FRAMES(30)
CLICK(FIND(MOCK.playerGui, "GameMenus/InventoryMenu/DrawerClip/Drawer/Actions/InspectBtn"))
FRAMES(30)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Inspect", MOCK.playerGui)
local ev = FIND(MOCK.playerGui, "GameMenus/InspectOverlay/Panel/Content/Portrait/Evolve")
if ev.Visible then CLICK(ev) FRAMES(20) DUMP("m_Inspect_evolve", MOCK.playerGui) end
REPORT()
