-- Feeding: the level and power shown before are what the server gives, a stack counts as
-- a whole, favorites can't be picked, and nothing is fed before "are you sure" is answered.
UNITS[5].Favorite = true
UNITS[7].EquippedSlot = 1

local s = SERVER("job")
s.run("PlayerDataServer")
s.run("InventoryServer")
local p = s.join(1)
PASS_TIME(1)
local d = s.module("PlayerDataStore").get(p)
d.Inventory.Units, d.Inventory.Items = table.clone(UNITS), table.clone(ITEMS)
d.EquippedSlots = { "u7" }

BOOT()
local gui = MOCK.playerGui.GameMenus
MODULE("MenuManager").open("Inventory")
FRAMES(40)
local target
for _, c in ipairs(gui.InventoryMenu.Content.Grid:GetChildren()) do
	if c.Name == "u8" then target = c end
end
CLICK(target)
FRAMES(40)
CLICK(gui.InventoryMenu.DrawerClip.Drawer.Actions.FeedBtn)
FRAMES(60)

local menu = gui.UpgradeMenu
local content = menu.Content
CHECK(menu.Visible, "FEED opens the Upgrade menu")
local grid = content.Grid
CHECK(grid:FindFirstChild("u8") == nil, "a unit can't eat itself")
CLICK(grid.u5)
CHECK(content.Total.Count.Text == "0 selected", "a favorite can't be picked")
for _, id in ipairs({ "u7", "u11", "i1", "i2" }) do CLICK(grid[id]) end
CHECK(content.Total.Count.Text == "4 selected", "four picked: " .. content.Total.Count.Text)
-- noob Lv 8: 275, noob Lv 2: 125, 5 crystals x 100, 12 shards x 25
CHECK(content.Total.XP.Text == "+1,200 XP", "total XP: " .. content.Total.XP.Text)
FRAMES(20)
DUMP("m_Upgrade", MOCK.playerGui)

CLICK(content.Total.Feed)
local before = #MOCK.remoteLog
CHECK(gui.ConfirmDialog.Visible, "asks before feeding")
FRAMES(20)
DUMP("m_UpgradeConfirm", MOCK.playerGui)
CLICK(gui.ConfirmDialog.Box.Cancel)
CHECK(#MOCK.remoteLog == before, "CANCEL feeds nothing")
CLICK(content.Total.Feed)
CLICK(gui.ConfirmDialog.Box.Yes)
local sent = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(sent[1] == "FeedUnit" and sent[2] == "u8" and #sent[3] == 4, "sends the unit and the four picked")

local shownLevel = content.Unit.NewLevel.Text:match("%d+")
local shownPower = content.Unit.Power.Value.Text:gsub("<[^>]+>", ""):match("→ (.+)$"):gsub(",", "")
s.fire("FeedUnit", p, sent[2], sent[3])
local unit
for _, u in ipairs(d.Inventory.Units) do if u.Id == "u8" then unit = u end end
CHECK(tostring(unit.Level) == shownLevel, "shown level " .. shownLevel .. ", server gives " .. unit.Level)
local power = s.module("ItemRegistry").wrap(unit):getPower()
CHECK(tostring(power) == shownPower, "shown power " .. shownPower .. ", server gives " .. power)
CHECK(#d.Inventory.Units == #UNITS - 2 and #d.Inventory.Items == 0, "what was fed is gone")
CHECK(d.EquippedSlots[1] == nil, "a fed unit leaves its team slot")

PASS_TIME(1)
s.fire("FeedUnit", p, "u8", { "u5", "c1", 5, "nope" })
CHECK(#d.Inventory.Units == #UNITS - 2, "the server refuses favorites and nonsense")
REPORT()
