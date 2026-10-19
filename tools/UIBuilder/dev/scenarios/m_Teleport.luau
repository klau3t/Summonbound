BOOT()
local eg = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg then eg.Enabled = false end
local mm = MODULE("MenuManager")
mm.open("Teleport")
FRAMES(40)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Teleport", MOCK.playerGui)
REPORT()
