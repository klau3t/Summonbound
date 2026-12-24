-- Quests: the real quests from the server's own config, filed under the right tab, claimed
-- from the menu, and GO opens the menu that helps.
local s = SERVER("job")
s.run("PlayerDataServer")
s.run("QuestServer")
local p = s.join(1)
PASS_TIME(2)
local service, store = s.module("QuestService"), s.module("PlayerDataStore")
local d = store.get(p)
local function push()
	local sent = s.sent("QuestUpdate")
	FIRE_REMOTE("QuestUpdate", sent[#sent][1])
end

BOOT()
push()
local gui = MOCK.playerGui.GameMenus
local content = gui.QuestMenu.Content
local mm = MODULE("MenuManager")
mm.open("Quest")
FRAMES(40)
CHECK(content.Daily:FindFirstChild("Selected").Visible and content.List:FindFirstChild("daily_summoner"), "the daily quest is under Daily")
CLICK(content.Event)
CHECK(content.Empty.Visible, "an empty tab says so")

-- one of each state under Story
d.Inventory.Units = { table.clone(UNITS[1]), table.clone(UNITS[4]), table.clone(UNITS[7]) }
d.Quests.Active.first_summon = { Accepted = 0, Progress = { ["1"] = 1 } }
d.Quests.Active.feed_the_flame = { Accepted = 0, Progress = { ["1"] = 1 } }
d.Quests.Active.first_legend = { Accepted = 0, Progress = {} }
service.report(p, "Custom", 1, { Name = "refresh" })
PASS_TIME(2)
push()
CLICK(content.Story)
FRAMES(30)
local first, feed = content.List.first_summon, content.List.feed_the_flame
CHECK(first.Action.Label.Text == "CLAIM" and first.Bar.Label.Text == "1 / 1", "a finished quest can be claimed")
CHECK(feed.Action.Label.Text == "GO" and feed.Bar.Label.Text == "1 / 3" and feed.Reward2.Amount.Text == "x2" and not feed.Reward3.Visible,
	"progress and rewards")
DUMP("m_Quest", MOCK.playerGui)

CLICK(first.Action)
local sent = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(sent[1] == "QuestAction" and sent[3] == "first_summon" and sent[4] == "turnin", "asks the server to pay")
local gems = d.Currencies.Gems
s.fire("QuestAction", p, sent[2], sent[3], sent[4])
PASS_TIME(1)
CHECK(d.Currencies.Gems == gems + 100 and not d.Quests.Active.first_summon, "the server pays what the row says")
s.fire("QuestAction", p, sent[2], sent[3], sent[4])
CHECK(d.Currencies.Gems == gems + 100, "only once")
push()
CHECK(not content.List:FindFirstChild("first_summon"), "a claimed quest is gone")

CLICK(content.List.feed_the_flame.Action)
FRAMES(40)
CHECK(mm.currentMenu == "Inventory", "GO opens the Inventory to feed")
REPORT()
