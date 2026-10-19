BOOT()
local me = MOCK.player.UserId
FIRE_REMOTE("PartyUpdate", "state", { leader = me, maxSize = 4, members = {
	{ userId = me, name = MOCK.player.DisplayName, leader = true, ready = false },
	{ userId = 222, name = "Kiyo", leader = false, ready = true },
	{ userId = 333, name = "Rin", leader = false, ready = false },
} })
FIRE_REMOTE("PartyUpdate", "invite", { userId = 444, name = "Sora", seconds = 30 })
local mm = MODULE("MenuManager")
mm.open("Party")
FRAMES(20)
CLICK(FIND(MOCK.playerGui, "GameMenus/PartyMenu/Content/Commands/Buttons/Kick"))
FRAMES(30)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Party", MOCK.playerGui)
REPORT()
