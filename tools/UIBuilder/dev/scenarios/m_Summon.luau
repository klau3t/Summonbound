BOOT()
local gui = MOCK.playerGui.GameMenus
MODULE("MenuManager").open("Summon")
FRAMES(40)
DUMP("m_Summon", MOCK.playerGui)

local content = gui.SummonMenu.Content
for _, tab in ipairs({ "Coins", "Gems" }) do
	CLICK(content[tab])
	FRAMES(30)
	-- the chances on screen (8 cards and the ??? line) must add up to exactly 100%
	-- (the coin banner's 1 in 6 is rounded, and says so)
	local total, shown = tonumber(content.SecretOdds.Text:match("([%d%.]+)%%")) or 0, 0
	for i = 1, 8 do
		local card = content["Slot" .. i]
		if card.Visible then
			shown += 1
			total += tonumber(card.Chance.Text:match("^([%d%.]+)%%$"))
		end
	end
	CHECK(shown == (tab == "Gems" and 8 or 6), tab .. " banner shows " .. shown .. " cards")
	CHECK(math.abs(total - 100) < (tab == "Gems" and 1e-9 or 0.001), tab .. " chances add up to " .. total)
	if tab == "Coins" then DUMP("m_SummonCoins", MOCK.playerGui) continue end
	CHECK(content.Slot1.RarityText.Text == "MYTHICAL" and content.Slot2.RarityText.Text == "UBER", "tall cards")
end
-- unit pictures: tall cards show all of it, small ones only the head, items are never cut
local UI = MODULE("UI")
local function rect(icon, name)
	UI.setUnitPicture(icon, name, "rbxassetid://1")
	return icon.ImageRectSize.X
end
CHECK(rect(content.Slot1.Art.Portrait, "Flame Shogun") == 0, "tall card shows the whole picture")
CHECK(rect(content.Slot3.Art.Portrait, "Flame Shogun") > 0, "small card shows the head")
CHECK(rect(content.Slot3.Art.Portrait, "XP Crystal") == 0, "an item's picture is not cut")
FRAMES(5)
REPORT()
