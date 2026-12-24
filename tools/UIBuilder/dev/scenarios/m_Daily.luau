-- Daily rewards: every card says what the day gives, day 7 stays a "?" until it is ready.
BOOT()
local player = game:GetService("Players").LocalPlayer
local gui = MOCK.playerGui.GameMenus
local content = gui.DailyMenu.Content
player:SetAttribute("DailyDay", 2)
player:SetAttribute("DailyNextTime", 1760000000 + 14 * 3600)
MODULE("MenuManager").open("Daily")
FRAMES(40)
local rewards = MODULE("DailyConfig").Rewards
for day = 1, 6 do
	CHECK(content["Day" .. day].RewardName.Text == rewards[day].Name, "day " .. day .. " shows its reward")
end
CHECK(content.Day1.Status.Text == "✓ Claimed" and content.Day2.Status.Text == "Next" and content.Day3.Status.Text == "Locked", "claimed, next, locked")
CHECK(content.Day7.RewardName.Text == "BIG REWARD" and content.Day7.Hint.Text:find("6 more"), "day 7 is a surprise")
DUMP("m_Daily", MOCK.playerGui)
local before = #MOCK.remoteLog
CLICK(content.Day2)
CLICK(content.Day3)
CHECK(#MOCK.remoteLog == before, "nothing to claim yet")

player:SetAttribute("DailyDay", 7)
player:SetAttribute("DailyNextTime", 0)
FRAMES(40)
CHECK(content.Day7.RewardName.Text == rewards[7].Name and content.Timer.Label.Text == "A reward is ready!", "day 7 shows its reward when ready")
DUMP("m_DailyReady", MOCK.playerGui)
CLICK(content.Day7)
local sent = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(sent[1] == "ClaimDaily" and sent[2] == 7, "claims day 7")
CHECK(content.Day1.Status.Text == "Next", "and starts over")
REPORT()
