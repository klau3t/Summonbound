-- Bad requests: every remote gets junk, and nobody gains, loses or breaks anything by it.
local s = SERVER("job", { policy = function() return { ArePaidRandomItemsRestricted = false } end })
for _, name in ipairs({ "PlayerDataServer", "InventoryServer", "UnitEquipMorphServer", "SummonServer", "PassiveServer",
	"DailyServer", "QuestServer", "UnitCapacityServer", "PartyServer" }) do s.run(name) end
local p = s.join(1)
PASS_TIME(2)
local Store = s.module("PlayerDataStore")
local data = Store.get(p)
local function unit(id, more)
	local u = { Class = "Unit", Id = id, Name = "Ember Rookie", Rarity = "Common", Level = 1, XP = 0, MaxLevel = 100 }
	for k, v in pairs(more or {}) do u[k] = v end
	return u
end
data.Inventory.Units = { unit("a", { Favorite = true }), unit("b") }
data.Inventory.Items = { { Class = "Item", Id = "i", Name = "XP Crystal", FeedXP = 250, Amount = 3 } }
data.Inventory.Cosmetics = { { Class = "Cosmetic", Id = "c", Name = "Hat" } }

local function snapshot()
	local out = {}
	local function walk(v, path)
		if type(v) ~= "table" then table.insert(out, path .. "=" .. tostring(v)) return end
		for k, x in pairs(v) do walk(x, path .. "/" .. tostring(k)) end
	end
	walk({ data.Currencies, data.Inventory, data.EquippedSlots }, "")
	table.sort(out)
	return table.concat(out, "\n")
end

-- every remote with a handler x junk in every place. Only plain values: real clients can't
-- send functions, and Roblox drops them.
local junk = { 0 / 0, math.huge, -1, 0, 1.5, 1e308, "", "x", "Units", true, false, {}, { {} }, { "a", 0 / 0 } }
local before, errors = snapshot(), #MOCK.errors
for _, remote in ipairs({ "EquipUnitToSlot", "UnequipUnit", "FeedUnit", "SellUnit", "ToggleFavorite", "EvolveUnit", "InventoryAction",
	"SummonUnit", "RollPassives", "ClaimDaily", "QuestAction", "PartyInvite", "PartyRespond", "PartyKick", "PartyReady", "PlayLevel" }) do
	s.fire(remote, p)
	PASS_TIME(1.1)
	for _, bad in ipairs(junk) do
		if not (remote == "ClaimDaily") then
			s.fire(remote, p, bad, bad, bad)
			PASS_TIME(1.1)
		end
	end
	if #MOCK.errors > errors then
		CHECK(false, remote .. " breaks on junk")
		errors = #MOCK.errors
	end
	if remote == "ClaimDaily" then before = snapshot() end -- no day sent is a normal claim
	CHECK(snapshot() == before, remote .. " changes nothing on junk")
	before = snapshot()
end

-- what InventoryAction used to allow
for _, action in ipairs({ "use", "discard", "equip" }) do
	s.fire("InventoryAction", p, "Units", "a", action)
	PASS_TIME(0.5)
	s.fire("InventoryAction", p, "Items", "i", action)
	PASS_TIME(0.5)
end
CHECK(snapshot() == before, "units and items can't be thrown away or used up")
s.fire("InventoryAction", p, "Cosmetics", "c", "equip")
PASS_TIME(0.5)
CHECK(data.Inventory.Cosmetics[1].Equipped == true, "a cosmetic goes on")

-- one unit, one slot
for slot = 1, 3 do
	s.fire("EquipUnitToSlot", p, slot, "b")
	PASS_TIME(0.5)
end
CHECK(data.EquippedSlots[1] == nil and data.EquippedSlots[2] == nil and data.EquippedSlots[3] == "b", "a unit is in the team once")

-- ids
local Schemas = s.module("ItemSchemas")
local seen = {}
for _ = 1, 1000 do seen[Schemas.newId()] = true end
local count = 0
for _ in pairs(seen) do count += 1 end
CHECK(count == 1000, "ids are never the same twice")

-- changing the active unit builds a character: not faster than the limit
local morphs = 0
s.module("UnitMorphServer").morphPlayer = function() morphs += 1 return true end
for _ = 1, 50 do s.fire("EquipUnitToSlot", p, 1, "b") end
CHECK(morphs == 1, "no new character on every request")

-- one invite at a time
local friend = s.join(2)
PASS_TIME(1)
MOCK.clientLog = {}
for _ = 1, 5 do
	s.fire("PartyInvite", p, 2)
	PASS_TIME(1)
end
local invites = 0
for _, m in ipairs(s.sent("PartyUpdate")) do if m[1] == "invite" then invites += 1 end end
CHECK(friend and invites == 1, "no flood of invite pop-ups")

-- there is no map and no unit models here, so these two are expected
for i = #MOCK.warnings, 1, -1 do
	local w = MOCK.warnings[i]
	if w:find("^%[QuestServer%] NPC") or w:find("^%[UnitMorphServer%] No model") then table.remove(MOCK.warnings, i) end
end
REPORT()
