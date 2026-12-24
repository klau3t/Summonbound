-- Inspect: the unit, level preview, only the trait slots it has, abilities and their details.
BOOT()
local gui = MOCK.playerGui.GameMenus
UNITS[1].Abilities = {
	{ Name = "Ember Slash", Description = "A quick diagonal slash wreathed in flame.", Cooldown = 6, Keybind = "One", Power = 120, Element = "Fire" },
	{ Name = "Thunder Step", Description = "Teleports a short distance, striking everything in the path.", Cooldown = 10, Keybind = "Two", Power = 180, Element = "Lightning" },
	{ Name = "Inferno Dragon", Description = "A fire dragon hits a line.", Cooldown = 60, Keybind = "Five", Power = 900, Element = "Fire" },
}
UNITS[1].Passives = { { Name = "Flame Aura", Description = "Nearby enemies take small fire damage each second.", Hook = "OnTick" } }
UNITS[1].RolledPassives = { { Id = "brutality", Grade = "S" }, { Id = "swift", Grade = "B" } }
UNITS[1].Evolution = { ToTemplate = "Flame Shogun", Level = 60 }
FIRE_REMOTE("InventoryUpdate", "Units", UNITS)
MODULE("MenuManager").open("Inventory")
FRAMES(40)
local content = gui.InspectOverlay.Panel.Content
local portrait, stats, traits, abilities = content.Portrait, content.Stats, content.Traits, content.Abilities
local function cards(list)
	local n = 0
	for _, c in ipairs(list:GetChildren()) do if c:IsA("GuiObject") then n += 1 end end
	return n
end
local function inspect(id)
	CLICK(gui.InventoryMenu.Content.Grid[id])
	CLICK(gui.InventoryMenu.Side.InspectBtn)
	FRAMES(30)
end

inspect("u1")
CHECK(portrait.ItemName.Text == "Flame Ronin" and portrait.LevelText.Text:find("^Level 42 / "), "shows the unit")
CHECK(portrait.EvolveNote.Visible and portrait.EvolveNote.Text == "Evolves at Lv 60" and not portrait.Evolve.Visible, "too low to evolve")
for _, d in ipairs(gui.InspectOverlay:GetDescendants()) do
	if d:IsA("TextLabel") then CHECK(not d.Text:find("Shogun"), "never names the evolved unit") end
end
CHECK(cards(traits.List) == 1 and traits.List.Slot1.TraitName.Text == "Brutality", "Legendary has one trait slot, a saved second trait stays hidden")
CHECK(cards(abilities.All.List) == 4, "three abilities and one passive")
DUMP("m_Inspect", MOCK.playerGui)

-- drag the slider to the middle of the track: level 50 of 100
local track = stats.Slider.Track
local x = track.AbsolutePosition.X + track.AbsoluteSize.X * 0.9
MOCK.fire(stats.Slider.InputBegan, { UserInputType = Enum.UserInputType.MouseButton1, Position = { X = x } })
CHECK(stats.Preview.Text:find("Preview level 42") and stats.Stat1.Value.Text:find("→"), "shows the stats at a higher level")

CLICK(abilities.All.List.Slot2)
FRAMES(30)
CHECK(abilities.Detail.Visible and abilities.Detail.AbilityName.Text == "Thunder Step" and abilities.Detail.Heading.Text == "ABILITY 2 OF 3", "ability details")
CHECK(not abilities.Detail.Slot3.Visible, "no button for a move it doesn't have")
DUMP("m_InspectAbility", MOCK.playerGui)
CLICK(abilities.Detail.Slot5)
CHECK(abilities.Detail.Heading.Text == "ULTIMATE", "5 is the ultimate")
CLICK(abilities.Detail.Back)
CHECK(abilities.All.Visible, "BACK shows the list")
CLICK(gui.InspectOverlay.Panel.Header.Close)
CHECK(not gui.InspectOverlay.Visible, "closes")

-- five slots, one filled, no abilities
UNITS[6].RolledPassives = { { Id = "haste", Grade = "C" } }
FIRE_REMOTE("InventoryUpdate", "Units", UNITS)
inspect("u6")
CHECK(cards(traits.List) == 5 and traits.List.Slot2.TraitName.Text == "Empty", "??? units have five slots")
CHECK(cards(abilities.All.List) == 0 and abilities.All.Hint.Text == "none yet", "no abilities")
DUMP("m_InspectEmpty", MOCK.playerGui)
CLICK(gui.InspectOverlay.Panel.Header.Close)
inspect("u7")
CHECK(cards(traits.List) == 0, "an Uncommon unit has no trait slots")
REPORT()
