-- The Inventory: pick, search, equip, sell (asks first), more room (asks first), tabs.
BOOT()
local gui = MOCK.playerGui.GameMenus
MODULE("MenuManager").open("Inventory")
FRAMES(40)
local menu = gui.InventoryMenu
local content, side = menu.Content, menu.Side
local function lastRemote() return MOCK.remoteLog[#MOCK.remoteLog] end
CHECK(side.Visible, "the first unit is picked")
CLICK(content.Grid.u1)
CHECK(side.ItemName.Text == "Flame Ronin" and side.Stat2.Value.Text == "42 / 100", "details of the picked unit")
FRAMES(20)
DUMP("m_Inventory", MOCK.playerGui)

content.Search.Text = "ninja"
MOCK.runDeferred()
local found = 0
for _, c in ipairs(content.Grid:GetChildren()) do if c:IsA("TextButton") then found += 1 end end
CHECK(found == 2, "search finds the two ninjas, got " .. found)
content.Search.Text = ""
MOCK.runDeferred()

CLICK(content.Grid.u2)
CLICK(side.EquipBtn)
CHECK(content.SlotPicker.Visible, "EQUIP asks for a slot")
FRAMES(20)
DUMP("m_InventorySlots", MOCK.playerGui)
CLICK(content.SlotPicker.Slot3)
CHECK(lastRemote()[1] == "EquipUnitToSlot" and lastRemote()[2] == 3 and lastRemote()[3] == "u2", "equips to slot 3")

CLICK(side.SellBtn)
CHECK(lastRemote()[1] ~= "SellUnit", "SELL asks first")
CLICK(gui.ConfirmDialog.Box.Yes)
CHECK(lastRemote()[1] == "SellUnit" and lastRemote()[2] == "u2", "sells after YES")

CLICK(content.Expand)
CLICK(gui.ConfirmDialog.Box.Yes)
CHECK(lastRemote()[1] == "UpgradeUnitCapacity" and lastRemote()[2] == "Units", "+ buys room for units")

CLICK(content.Sort)
FRAMES(20)
DUMP("m_InventorySort", MOCK.playerGui)
CLICK(content.SortOptions.Opt_Level)
CLICK(content.Items)
FRAMES(20)
CHECK(side.ItemName.Text == "XP Crystal" and not side.SellBtn.Visible, "an item has no SELL")
DUMP("m_InventoryItems", MOCK.playerGui)
CLICK(content.Cosmetics)
CLICK(side.ActionBtn)
CHECK(lastRemote()[1] == "InventoryAction" and lastRemote()[4] == "equip", "WEAR puts a cosmetic on")
REPORT()
