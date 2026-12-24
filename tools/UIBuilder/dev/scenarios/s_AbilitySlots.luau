-- Ability slots: ready, on cooldown, wrong slot, and two units with their own cooldowns.
local s = SERVER("job")
local Keys = s.module("CombatConfig").Keys
local function unit(id)
	return { Id = id, Abilities = {
		{ Id = "slash", Keybind = "One", Cooldown = 6 }, { Id = "step", Keybind = "Two", Cooldown = 10 },
		{ Id = "nova", Keybind = "Five", Cooldown = 60 }, { Id = "broken", Keybind = "Q", Cooldown = 0 },
	} }
end
local slots = s.module("AbilitySlots").new()
slots:setUnit(unit("a"))
slots:setUnit(unit("b"), 50)

CHECK(Keys.Q == "Dash" and Keys.F == "Block" and Keys.Z == "Assist1" and Keys.X == "Assist2" and Keys.Five == 5, "the key map")
CHECK(slots:use("a", 1, 100), "a ready move works")
local ok, why, left = slots:use("a", 1, 102)
CHECK(not ok and why == "Cooldown" and left == 4, "not again while on cooldown")
CHECK(slots:use("a", 2, 102) and slots:use("a", 5, 102), "other moves of that unit are ready")
CHECK(slots:use("b", 1, 102), "another unit has its own cooldown")
CHECK(slots:use("a", 1, 106), "ready again right when the cooldown ends")
CHECK(not slots:use("b", 1, 104.9) and slots:use("b", 1, 105), "cooldown traits make it shorter")

CHECK(select(2, slots:use("a", 3, 200)) == "Slot", "an empty slot is refused")
for _, bad in ipairs({ 6, 0, 1.5, "One", "Ultimate", {}, 0 / 0 }) do
	CHECK(select(2, slots:use("a", bad, 200)) == "Slot", "a wrong slot is refused")
end
CHECK(select(2, slots:use("a", nil, 200)) == "Slot", "no slot is refused")
CHECK(select(2, slots:use("someone else's", 1, 200)) == "Unit" and select(2, slots:use(nil, 1, 200)) == "Unit", "a unit that isn't theirs is refused")

CHECK(slots:use("a", "Dash", 200) and not slots:use("a", "Dash", 201) and slots:use("a", "Dash", 202), "dash has a cooldown that abilities can't replace")
CHECK(slots:use("a", "Block", 200) and slots:use("a", "Assist1", 200) and slots:use("a", "Assist2", 200), "block and assists")

-- swapping two abilities doesn't reset them
slots:use("a", 1, 300)
local swapped = unit("a")
swapped.Abilities[1].Keybind, swapped.Abilities[2].Keybind = "Two", "One"
slots:setUnit(swapped)
CHECK(not slots:use("a", 2, 301) and slots:use("a", 1, 301), "the cooldown follows the ability to its new slot")
REPORT()
