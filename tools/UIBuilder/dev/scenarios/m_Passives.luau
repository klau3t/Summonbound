BOOT()
local mm = MODULE("MenuManager")
mm.open("Passives")
FRAMES(30)
local grid = FIND(MOCK.playerGui, "GameMenus/PassivesMenu/Content/Units/Grid")
local first
for _, c in ipairs(grid:GetChildren()) do
	if c:IsA("TextButton") and c.LayoutOrder == 1 then first = c end
end
if first then CLICK(first) end
FRAMES(30)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
DUMP("m_Passives", MOCK.playerGui)
local PC = MODULE("PassiveConfig")
FIRE_REMOTE("PassiveRollResult", true, nil, { { Slot = 1, Id = PC.Passives[1].Id, Grade = "S" } })
FRAMES(50)
DUMP("m_Passives_spin", MOCK.playerGui)
FRAMES(200)
DUMP("m_Passives_done", MOCK.playerGui)
REPORT()
