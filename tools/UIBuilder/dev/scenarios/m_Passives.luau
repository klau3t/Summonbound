-- Traits: honest chances, locking and its price, asking before replacing, and the reel
-- landing on what the server rolled.
UNITS[2].RolledPassives = { { Id = "precision", Grade = "A" }, { Id = "swift", Grade = "B" } }
UNITS[6].RolledPassives = { { Id = "haste", Grade = "C" }, { Id = "ruthless", Grade = "S" }, { Id = "scholar", Grade = "D" }, { Id = "brutality", Grade = "S" } }
BOOT()
local player = game:GetService("Players").LocalPlayer
player:SetAttribute("Gems", 3000)
player:SetAttribute("Coins", 48250)
local gui = MOCK.playerGui.GameMenus
local content = gui.PassivesMenu.Content
local detail = content.Detail
local function sent() return MOCK.remoteLog[#MOCK.remoteLog] end
MODULE("MenuManager").open("Passives")
FRAMES(40)

local function sum(texts)
	local total = 0
	for _, text in ipairs(texts) do total += tonumber((text:gsub("%%", ""))) end
	return math.abs(total - 100) < 1e-9
end
local traits, grades = {}, {}
for i = 1, 6 do traits[i] = content.TraitList["Trait" .. i].Chance.Text end
for chance in detail.Grades.Text:gmatch("([%d%.]+)%%") do table.insert(grades, chance) end
CHECK(sum(traits) and #grades == 5 and sum(grades), "trait and grade chances each add up to 100%")

CHECK(content.Units.Grid:FindFirstChild("u2") and not content.Units.Grid:FindFirstChild("u5"), "only units with trait slots")
CLICK(content.Units.Grid.u2)
CHECK(detail.UnitName.Text == "Flame Shogun" and detail.SlotRow.Slot2.TraitName.Text == "Swift", "shows both slots")
CLICK(detail.SlotRow.Slot1.Lock)
FRAMES(30)
CHECK(detail.Roll.Label.Text == "ROLL 1 SLOT" and detail.Roll.RollPrice.Text:find("^75") and detail.Roll.LockPrice.Visible
	and detail.Roll.LockPrice.Text:find("^500"), "one roll costs 75 gems, keeping one costs 500 coins")
DUMP("m_Passives", MOCK.playerGui)
local before = #MOCK.remoteLog
CLICK(detail.SlotRow.Slot2.Lock)
CHECK(detail.Roll.Label.Text == "ROLL 1 SLOT", "one slot stays unlocked")
CLICK(detail.Roll)
CHECK(#MOCK.remoteLog == before + 1 and sent()[1] == "RollPassives" and sent()[2] == "u2" and sent()[3][1] == 1,
	"replacing an Uncommon trait doesn't ask, and keeps slot 1")

-- unlocked again, the Epic trait would go: ask first
CLICK(detail.SlotRow.Slot1.Lock)
before = #MOCK.remoteLog
CLICK(detail.Roll)
CHECK(gui.ConfirmDialog.Visible and gui.ConfirmDialog.Box.Message.Text:find("Precision") and #MOCK.remoteLog == before, "asks before replacing an Epic trait")
CLICK(gui.ConfirmDialog.Box.Yes)
CHECK(#MOCK.remoteLog == before + 1, "rolls after ROLL")
CLICK(content.Ask.Epic)
CHECK(content.Ask.Epic.Label.Text == "OFF", "the switch goes off")
CLICK(detail.Roll)
CHECK(not gui.ConfirmDialog.Visible and #MOCK.remoteLog == before + 2, "no question when Epic is off")

-- the server's answer
FIRE_REMOTE("PassiveRollResult", true, "ok", { { Slot = 1, Id = "brutality", Grade = "S" }, { Slot = 2, Id = "haste", Grade = "C" } })
FRAMES(50)
CHECK(detail.Roll.Label.Text == "ROLLING...", "can't roll while the reels spin")
DUMP("m_PassivesSpin", MOCK.playerGui)
UNITS[2].RolledPassives = { { Id = "brutality", Grade = "S" }, { Id = "haste", Grade = "C" } }
FIRE_REMOTE("InventoryUpdate", "Units", UNITS)
FRAMES(260)
CHECK(detail.SlotRow.Slot1.TraitName.Text == "Brutality" and detail.SlotRow.Slot1.GradeBox.Grade.Label.Text == "S"
	and detail.SlotRow.Slot2.Value.Text == "-4% Cooldown", "lands on what the server rolled")

CLICK(content.Units.Grid.u6)
FRAMES(40)
CHECK(detail.SlotRow.Slot5.TraitName.Text == "EMPTY" and not detail.SlotRow.Slot5.Lock.Visible, "??? has a fifth, empty slot")
DUMP("m_PassivesFive", MOCK.playerGui)
REPORT()
