BOOT()
local eg = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg then eg.Enabled = false end
local mm = MODULE("MenuManager")
mm.open("Play")
FRAMES(40)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
local shown = 0
for _, b in ipairs(FIND(MOCK.playerGui, "GameMenus/PlayMenu/Content/Stages"):GetChildren()) do
	if b:IsA("TextButton") then shown += 1 end
end
CHECK(shown == 8, "8 levels are shown, got " .. shown)
DUMP("m_Play", MOCK.playerGui)
REPORT()
