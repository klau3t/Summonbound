-- Paid random rolls: only for players PolicyService allows (ServerStorage/RollPolicy).
local answer -- what PolicyService does for the next player
local s = SERVER("job", { policy = function()
	MOCK.task.wait(0.2)
	if answer == "error" then error("PolicyService is down", 0) end
	return { ArePaidRandomItemsRestricted = answer == "restricted" }
end })
local Store = s.module("PlayerDataStore")
s.run("PlayerDataServer")
s.run("SummonServer")
s.run("PassiveServer")

local pad = MOCK.Instance.new("Part")
pad.Name = "PassivePad"
pad.Parent = s.workspace

local function try(userId, case)
	answer = case
	local p = s.join(userId)
	PASS_TIME(2)
	local body = MOCK.Instance.new("Model")
	local root = MOCK.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = body
	p.Character = body

	local data = Store.get(p)
	data.Currencies.Gems, data.Currencies.Coins = 10000, 10000
	table.insert(data.Inventory.Units, s.module("ItemSchemas").migrate("Unit", { Name = "Flame Ronin", Rarity = "Legendary" }))
	MOCK.clientLog = {}
	s.fire("SummonUnit", p, "Gems", 10)
	PASS_TIME(1)
	s.fire("SummonUnit", p, "Coins", 1)
	PASS_TIME(1)
	s.fire("RollPassives", p, data.Inventory.Units[1].Id, {})
	PASS_TIME(1)
	return data, s.sent("SummonResult"), s.sent("PassiveRollResult"), p
end

local data, summons, rolls = try(1, "allowed")
CHECK(#data.Inventory.Units == 12, "allowed: 11 units summoned")
CHECK(data.Currencies.Gems == 10000 - 700 - 75 and data.Currencies.Coins == 9850, "allowed: charged once for each")
CHECK(#summons[1][1] == 10 and rolls[1][1] == true, "allowed: results sent")

for case, reason in pairs({ restricted = "restricted", error = "policy_error" }) do
	local d, sent, rolled, p = try(case == "error" and 2 or 3, case)
	CHECK(d.Currencies.Gems == 10000 and d.Currencies.Coins == 10000, case .. ": currency unchanged")
	CHECK(#d.Inventory.Units == 1 and #d.Inventory.Units[1].RolledPassives == 0, case .. ": nothing rolled")
	CHECK(sent[1][1] == nil and sent[1][2] == reason, case .. ": the summon menu gets the reason")
	CHECK(rolled[1][1] == false and rolled[1][2] == reason, case .. ": the traits menu gets the reason")
	if case == "error" then
		answer = "allowed"
		s.fire("SummonUnit", p, "Coins", 1)
		PASS_TIME(1)
		CHECK(#d.Inventory.Units == 2, "a failed check is asked again")
	end
end
MOCK.warnings = {}

-- the menus say it in plain words
BOOT()
FIRE_REMOTE("SummonResult", nil, "restricted")
FIRE_REMOTE("PassiveRollResult", false, "policy_error")
FRAMES(5)
local found = 0
for _, d in ipairs(MOCK.playerGui:GetDescendants()) do
	if d:IsA("TextLabel") and d.Text:find("Nothing was spent") then found += 1 end
end
CHECK(found == 2, "both messages are shown, got " .. found)
REPORT()
