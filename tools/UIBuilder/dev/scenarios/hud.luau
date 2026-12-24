-- Main screen: tiles, currencies, equipped units (one slot empty) and the active quests.
BOOT()
local gui = MOCK.playerGui.GameMenus
local hud = gui.HUD
CHECK(not hud.QuestTracker.Visible, "no quest box without quests")
MOCK.player:SetAttribute("Tickets", 12)
MOCK.player:SetAttribute("Coins", 48250)
MOCK.player:SetAttribute("Gems", 1340)
FIRE_REMOTE("EquippedSlotsUpdate", { UNITS[1], UNITS[4] })
local function quest(id, text, progress, goal, ready)
	return { id = id, name = id, category = "Daily", ready = ready, rewardEntries = {},
		objectives = { { type = "Summon", text = text, progress = progress, goal = goal } } }
end
FIRE_REMOTE("QuestUpdate", {
	quest("a", "Summon 10 units", 4, 10), quest("Feed the Flame", "Feed 3 units", 3, 3, true),
	quest("c", "Evolve a unit", 0, 1), quest("d", "Own 5 units", 0, 5),
})
FRAMES(40)
CHECK(hud.Currencies.Coins.Value.Text == "48,250", "currencies are live")
local units, tracker = hud.Units, hud.QuestTracker
CHECK(units.Slot1.ItemName.Text == UNITS[1].Name and units.Slot1.Level.Visible and not units.Slot1.Plus.Visible, "an equipped unit")
CHECK(units.Slot3.ItemName.Text == "EMPTY" and units.Slot3.Plus.Visible and not units.Slot3.Level.Visible, "an empty slot")
CHECK(tracker.Quest1.QuestName.Text == "Feed the Flame" and tracker.Quest1.Count.Text == "Done" and tracker.Quest2.Count.Text == "4 / 10", "finished quests first")
DUMP("hud", MOCK.playerGui)

FIRE_REMOTE("EquippedSlotsUpdate", {})
CHECK(units.Slot1.ItemName.Text == "EMPTY" and not units.Slot1:FindFirstChild("RarityFX"), "unequipping clears the slot")

local mm = MODULE("MenuManager")
for tile, menu in pairs({ Play = "Play", Inventory = "Inventory", Warp = "Teleport", Quests = "Quest" }) do
	CLICK(hud.Nav[tile])
	FRAMES(40)
	CHECK(mm.currentMenu == menu, tile .. " opens its menu")
	mm.close()
	FRAMES(40)
end
REPORT()
