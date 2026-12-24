-- World 1 with level 1 beaten: 1 is beaten, 2 is open and picked, 3 to 8 are locked.
BOOT()
MOCK.player:SetAttribute("Beaten_w1_1", true)
MODULE("MenuManager").open("Play")
FRAMES(40)
local content = MOCK.playerGui.GameMenus.PlayMenu.Content
local left = content.Left
local function picked(n) return left["Level" .. n]:FindFirstChild("Selected").Visible end
CHECK(left.Level1.Label.Text == "1" and left.Level1.Look_Beaten.Visible, "level 1 is beaten")
CHECK(left.Level2.Label.Text == "2" and picked(2), "level 2 is picked")
for n = 3, 8 do CHECK(left["Level" .. n].Label.Text == "LOCKED", "level " .. n .. " is locked") end
DUMP("m_Play", MOCK.playerGui)

CLICK(left.Level3) -- locked: nothing changes
CHECK(picked(2) and not picked(3), "a locked level can't be picked")
CLICK(content.Raids)
CHECK(content.Empty.Visible and not content.Begin.Visible, "a tab without worlds has no PLAY button")
CLICK(content.Worlds)
CLICK(content.Begin)
FRAMES(40)
CHECK(MODULE("MenuManager").currentMenu == "Party", "PLAY opens the lobby")
CLICK(MOCK.playerGui.GameMenus.PartyMenu.Content.Level.Start)
local last = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(last[1] == "PlayLevel" and last[2] == "Worlds" and last[3] == "w1_2", "START asks for level 2")
REPORT()
