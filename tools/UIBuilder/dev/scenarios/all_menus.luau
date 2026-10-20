BOOT()
DUMP("hud", MOCK.playerGui)
local mm = MODULE("MenuManager")
for _, name in ipairs({ "Inventory", "Summon", "Daily", "Quest", "Play", "Party", "Teleport", "Passives" }) do
	mm.open(name)
	FRAMES(40)
	DUMP("menu_" .. name, MOCK.playerGui)
	mm.close()
	FRAMES(30)
end
REPORT()
