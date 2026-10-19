BOOT()
local mm = MODULE("MenuManager")
mm.open("Summon")
FRAMES(20)
local list = {}
for i = 1, 10 do list[i] = UNITS[i] end
FIRE_REMOTE("SummonResult", list)
FRAMES(70)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Reveal_reel", MOCK.playerGui)
CLICK(FIND(MOCK.playerGui, "GameMenus/SummonReveal/Skip"))
FRAMES(240)
DUMP("m_Reveal_results", MOCK.playerGui)
REPORT()
