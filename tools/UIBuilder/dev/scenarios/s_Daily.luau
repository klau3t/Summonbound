-- The server gives what each daily card says (DailyConfig, DailyServer).
local s = SERVER("job")
s.run("PlayerDataServer")
s.run("DailyServer")
local p = s.join(1)
PASS_TIME(1)
local d = s.module("PlayerDataStore").get(p)
d.Currencies.Gems = 0
for day = 1, 7 do
	CHECK(p:GetAttribute("DailyDay") == day, "day " .. day .. " is next")
	s.fire("ClaimDaily", p, day)
	PASS_TIME(1)
	s.fire("ClaimDaily", p, day) -- too early: gives nothing
	d.Daily.NextTime = 0
	PASS_TIME(1)
end
CHECK(d.Currencies.Coins == 600 and d.Currencies.Gems == 400 and d.Currencies.Tickets == 2, "currency for the week")
CHECK(#d.Inventory.Items == 1 and d.Inventory.Items[1].Name == "XP Crystal" and d.Inventory.Items[1].Amount == 2, "two XP Crystals")
CHECK(p:GetAttribute("DailyDay") == 1, "starts over after day 7")
REPORT()
