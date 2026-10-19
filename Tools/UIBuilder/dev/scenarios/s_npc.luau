BOOT()
FIRE_REMOTE("QuestTalk", {
	npcId = "Pig", title = "Farmer Pig",
	greeting = "Oink! The fields are full of slimes again. Can you help a pig out?",
	quests = {
		{ id = "q1", name = "Slime Sweep", state = "available", text = "Defeat 10 slimes.", rewards = {} },
		{ id = "q2", name = "Lost Carrots", state = "active", text = "Find 5 carrots.", rewards = {} },
	},
})
FRAMES(60)
DUMP("npc", MOCK.playerGui)
REPORT()
