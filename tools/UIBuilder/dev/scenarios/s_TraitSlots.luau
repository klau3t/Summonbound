-- ??? units have 5 trait slots. One saved when there were 4 keeps its traits (PassiveConfig).
local old = { { Id = "brutality", Grade = "S" }, { Id = "swift", Grade = "A" }, { Id = "haste", Grade = "B" }, { Id = "scholar", Grade = "C" } }
DATASTORES.data.PlayerData_v1 = { player_1 = { SchemaVersion = 5, Currencies = { Gems = 1000, Coins = 100000 }, Inventory = { Units = {
	{ Class = "Unit", Schema = 5, Id = "secret", Name = "???", Rarity = "Unknown", Level = 7, RolledPassives = old },
} } } }
local s = SERVER("job", { policy = function() return { ArePaidRandomItemsRestricted = false } end })
local Stats = s.module("PassiveStats")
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

local unit = s.module("PlayerDataStore").get(p).Inventory.Units[1]
local function keepsOld()
	for i, entry in ipairs(old) do
		local now = unit.RolledPassives[i]
		if not now or now.Id ~= entry.Id or now.Grade ~= entry.Grade then return false end
	end
	return true
end
CHECK(Stats.getSlotCount(unit) == 5, "5 slots")
CHECK(keepsOld() and Stats.resolve(unit.RolledPassives[5]) == nil, "old traits kept, slot 5 empty")

-- lock the four old ones and fill the new slot
s.fire("RollPassives", p, "secret", { 1, 2, 3, 4 })
PASS_TIME(1)
CHECK(keepsOld() and Stats.resolve(unit.RolledPassives[5]) ~= nil, "only slot 5 is rolled")
local money = s.module("PlayerDataStore").get(p).Currencies
CHECK(money.Gems == 925 and money.Coins == 92500, "pays 1 roll and 4 locks")
REPORT()
