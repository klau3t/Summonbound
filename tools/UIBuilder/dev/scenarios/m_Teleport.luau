-- Warp: a row for every place that exists. Places are Parts in Workspace or menus.
BOOT()
local gui = MOCK.playerGui.GameMenus
local list = gui.TeleportMenu.Content.List
local mm = MODULE("MenuManager")
mm.open("Teleport")
FRAMES(60)
CHECK(list.Summon.Look_Summon.Visible and list.Summon.Label.Text == "SUMMON", "Summon has its own colours")
CHECK(not list:FindFirstChild("Raids"), "no row for raids yet")
DUMP("m_Teleport", MOCK.playerGui)

local moved = false
MOCK.player.Character = MOCK.player.Character or Instance.new("Model")
rawset(MOCK.player.Character, "PivotTo", function() moved = true end)
CLICK(list.Evolve)
FRAMES(40)
CHECK(mm.currentMenu == "Evolve", "Evolve opens its menu")
REPORT()
