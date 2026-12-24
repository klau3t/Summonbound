-- Trait rolls through the real server: every trait and grade comes up as often as its weight says.
local s = SERVER("job", { policy = function() return { ArePaidRandomItemsRestricted = false } end })
local Config = s.module("PassiveConfig")
s.run("PlayerDataServer")
s.run("PassiveServer")
local pad = MOCK.Instance.new("Part")
pad.Name = "PassivePad"
pad.Parent = s.workspace
local p = s.join(1)
PASS_TIME(1)
local body, root = MOCK.Instance.new("Model"), MOCK.Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Parent = body
p.Character = body
local data = s.module("PlayerDataStore").get(p)
data.Inventory.Units = { { Class = "Unit", Id = "u", Name = "???", Rarity = "Unknown", Level = 1 } }
local CALLS = 3000
data.Currencies.Gems = Config.getRollCost(5) * CALLS

local traits, grades, total = {}, {}, 0
for _ = 1, CALLS do
	s.fire("RollPassives", p, "u", {})
	PASS_TIME(0.7)
	for _, entry in ipairs(data.Inventory.Units[1].RolledPassives) do
		traits[entry.Id] = (traits[entry.Id] or 0) + 1
		grades[entry.Grade] = (grades[entry.Grade] or 0) + 1
		total += 1
	end
end
CHECK(total == CALLS * 5 and data.Currencies.Gems == 0, "every roll is paid and fills 5 slots")
local function compare(list, key, count)
	local weights = 0
	for _, entry in ipairs(list) do weights += entry.Weight end
	for _, entry in ipairs(list) do
		local chance = entry.Weight / weights
		local got = count[entry[key]] or 0
		CHECK(math.abs(got - total * chance) <= 5 * math.sqrt(total * chance * (1 - chance)) + 1,
			string.format("%s: %d of %d, expected about %d", entry[key], got, total, total * chance))
	end
end
compare(Config.Passives, "Id", traits)
compare(Config.Grades, "Name", grades)
REPORT()
