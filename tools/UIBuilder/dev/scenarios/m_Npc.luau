BOOT()
FIRE_REMOTE("QuestTalk", {
	npcId = "Pig", title = "Farmer Pig",
	greeting = "Oink! The fields are full of slimes again. Can you help a pig out?",
	quests = {
		{ id = "q1", name = "Slime Sweep", state = "available", dialogue = "Defeat 10 slimes.", objectives = {}, rewards = {} },
		{ id = "q2", name = "Lost Carrots", state = "active", dialogue = "Find 5 carrots.", objectives = {}, rewards = {} },
	},
})
FIRE_REMOTE("QuestUpdate", {
	{ id = "q2", name = "Lost Carrots", description = "", ready = false, objectives = { { text = "Carrots", progress = 2, goal = 5 } } },
	{ id = "q3", name = "Slime Sweep", description = "", ready = true, objectives = { { text = "Slimes", progress = 10, goal = 10 } } },
})
FRAMES(90)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Npc", MOCK.playerGui)
REPORT()
