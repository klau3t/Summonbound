-- Evolving: what the menu counts is what the server takes, favorites and team units are
-- never used up, a stack only loses what is needed, and the new unit stays secret until then.
local evolution = {
	ToTemplate = "Flame Shogun", Level = 40, Coins = 5000,
	Units = { { Name = "Ember Rookie", Count = 2 } }, Items = { { Name = "XP Crystal", Count = 3 } },
}
UNITS[1].Evolution = evolution
UNITS[5].Evolution = { ToTemplate = "Uber dude", Level = 60 }
UNITS[8].Favorite = true -- one of the two Ember Rookies

local s = SERVER("job")
s.run("PlayerDataServer")
s.run("InventoryServer")
local p = s.join(1)
PASS_TIME(1)
local d = s.module("PlayerDataStore").get(p)
d.Inventory.Units, d.Inventory.Items = table.clone(UNITS), table.clone(ITEMS)
d.Currencies.Coins = 48250
local function answer()
	local sent = s.sent("EvolveResult")
	return table.unpack(sent[#sent])
end
local function push()
	FIRE_REMOTE("InventoryUpdate", "Units", d.Inventory.Units)
	FIRE_REMOTE("InventoryUpdate", "Items", d.Inventory.Items)
end
local function lastRemote() return MOCK.remoteLog[#MOCK.remoteLog] end

BOOT()
game:GetService("Players").LocalPlayer:SetAttribute("Coins", 48250)
push()
local gui = MOCK.playerGui.GameMenus
local content = gui.EvolveMenu.Content
MODULE("MenuManager").open("Evolve")
FRAMES(60)
local grid = content.Choose.Grid
CHECK(grid:FindFirstChild("u1") and grid:FindFirstChild("u5") and not grid:FindFirstChild("u7"), "only units that can evolve")
CHECK(grid.u1.XpPill.Label.Text == "NOT READY", "a favorite doesn't count as something to use up")
DUMP("m_EvolveChoose", MOCK.playerGui)

CLICK(grid.u1)
FRAMES(30)
local need = content.Unit.Need
local function has(text)
	for _, l in ipairs(content.Unit:GetDescendants()) do
		if l:IsA("TextLabel") and l.Text:find(text, 1, true) then return true end
	end
	return false
end
CHECK(has("You have 1") and has("You have 5") and has("You have 48,250"), "shows what you have")
CHECK(not has("Shogun"), "keeps the new unit a secret")
CLICK(need.Evolve)
CHECK(not gui.ConfirmDialog.Visible, "can't evolve without everything")
FRAMES(20)
DUMP("m_EvolveMissing", MOCK.playerGui)
PASS_TIME(1)
s.fire("EvolveUnit", p, "u1")
CHECK(select(2, answer()) == "units" and #d.Inventory.Units == #UNITS, "the server doesn't use up a favorite either")

d.Inventory.Units[8].Favorite = false
push()
FRAMES(30)
DUMP("m_Evolve", MOCK.playerGui)
CLICK(need.Evolve)
CHECK(gui.ConfirmDialog.Visible, "asks first")
CLICK(gui.ConfirmDialog.Box.Yes)
CHECK(lastRemote()[1] == "EvolveUnit" and lastRemote()[2] == "u1", "asks the server")
PASS_TIME(1)
s.fire("EvolveUnit", p, "u1")
CHECK(answer() == true, "evolves: " .. tostring(select(2, answer())))
CHECK(#d.Inventory.Units == #UNITS - 2 and d.Currencies.Coins == 43250, "takes the units and coins")
CHECK(d.Inventory.Items[1].Amount == 2, "takes 3 of the stack of 5, left " .. tostring(d.Inventory.Items[1].Amount))
push()
CHECK(not has("Shogun"), "still a secret before the answer")
FIRE_REMOTE("EvolveResult", answer())
FRAMES(30)
CHECK(content.Unit.Mystery.ItemName.Text == "Flame Shogun", "shows the new unit")
DUMP("m_EvolveDone", MOCK.playerGui)
CLICK(need.Evolve)
CHECK(content.Choose.Visible, "DONE goes back when it can't evolve again")
MODULE("MenuManager").close()
FRAMES(30)

-- from Inspect: straight to that unit
UNITS[5].Level = 60
FIRE_REMOTE("InventoryUpdate", "Units", UNITS)
MODULE("MenuManager").open("Inventory")
FRAMES(40)
CLICK(gui.InventoryMenu.Content.Grid.u5)
CLICK(gui.InventoryMenu.Side.InspectBtn)
CLICK(gui.InspectOverlay.Panel.Content.Portrait.Evolve)
FRAMES(60)
CHECK(not gui.InspectOverlay.Visible and gui.EvolveMenu.Visible and content.Unit.Visible
	and content.Unit.Yours.ItemName.Text == "Flame Ninja", "EVOLVE in Inspect opens it on that unit")
REPORT()
