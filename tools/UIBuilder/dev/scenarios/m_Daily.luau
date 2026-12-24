BOOT()
local eg = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg then eg.Enabled = false end
local mm = MODULE("MenuManager")
mm.open("Daily")
FRAMES(40)
local eg2 = MOCK.playerGui:FindFirstChild("GameMenusErrors"); if eg2 then eg2:Destroy() end
for day = 1, 7 do
	local card = FIND(MOCK.playerGui, "GameMenus/DailyMenu/Content/Days/Day" .. day)
	CHECK(not card.RewardName.Text:find("Not set") and card.RewardName.Text ~= "", "day " .. day .. " has a reward")
end
DUMP("m_Daily", MOCK.playerGui)
REPORT()
