BOOT()
FIRE_REMOTE("QuestUpdate", {
	{ id = "q1", name = "Defeat 10 slimes", category = "Daily", description = "Clear the field.",
	  objectives = { { text = "Slimes", progress = 10, goal = 10 } }, rewards = { "500 Coins" },
	  rewardEntries = { { kind = "Currency", name = "Coins", count = 500 }, { kind = "Text", text = "5 Gems" } },
	  menuTurnIn = true },
	{ id = "q2", name = "Win 3 stages", category = "Daily", description = "",
	  objectives = { { text = "Stages", progress = 1, goal = 3 } }, rewards = { "50 Gems" }, giver = "Old Sage" },
})
local mm = MODULE("MenuManager")
mm.open("Quest")
FRAMES(40)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Quest", MOCK.playerGui)
REPORT()
