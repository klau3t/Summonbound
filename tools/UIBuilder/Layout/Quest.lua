-- QUESTS: tabs (in the title bar on phones), a button to the daily rewards, and one row per
-- quest. Template: QuestRow.
local Common = require(script.Parent.Common)

local Quest = {}

function Quest.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	local LEFT = Enum.TextXAlignment.Left
	Common.templates(S, templates)
	local _, content = S.menu(screen, "Quest", "QUESTS")

	for i, name in ipairs({ "Daily", "Weekly", "Story", "Event" }) do
		S.put(Common.tab(S, content, name, string.upper(name), { ZIndex = 20 }, Seq.Quest),
			{ 197 + (i - 1) * 252, 214, 240, 60 }, { 180 + (i - 1) * 98, -45, 95, 44 })
	end
	S.put(S.button(content, "DailyRewards", "DAILY REWARDS", { ZIndex = 20 }, { fill = S.Ribbon.Daily, maxSize = 28 }),
		{ 1427, 214, 300, 60 }, { 576, -45, 130, 44 })
	S.put(S.scroller(content, "List", { ZIndex = 12 }, "grid"), { 197, 293, 1530, 690 }, { 8, 6, 744, 268 })
	S.put(S.text(content, "Empty", "No quests here yet", { Visible = false, ZIndex = 13 }, "name", 28),
		{ 317, 600, 1290, 50 }, { 60, 125, 640, 30 })

	-- QuestRow: Title, Summary, Bar (Fill, Label), Reward1..4, Action (Look_Claim), Outline
	local row = S.panel(templates, "QuestRow", { ZIndex = 13 }, { fill = Seq.Row, border = false })
	S.box(row, { 0, 0, 1480, 146 }, { 712, 76 })
	S.new("UIStroke", { Name = "Outline", Color = C.Black, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
	S.put(S.text(row, "Title", "First Steps", { TextXAlignment = LEFT, ZIndex = 14 }, "name", 28),
		{ 16, 22, 820, 36 }, { 8, 3, 322, 22 })
	S.put(S.text(row, "Summary", "Summon a unit", { TextXAlignment = LEFT, ZIndex = 14 }, "small", 20),
		{ 16, 58, 820, 28 }, { 8, 26, 322, 19 })
	Common.xpBar(S, row, "Bar", { 16, 92, 820, 30 }, { 8, 50, 322, 20 }, Seq.Go)
	for i = 1, 4 do
		Common.rewardBox(S, row, "Reward" .. i, { 866 + (i - 1) * 106, 18, 96, 110 }, { 338 + (i - 1) * 69, 5, 67, 66 })
	end
	S.put(S.button(row, "Action", "GO", { ZIndex = 14 }, { fill = Seq.Cool, looks = { Claim = Seq.Go }, maxSize = 34 }),
		{ 1316, 31, 146, 84 }, { 617, 15, 90, 46 })
end

return Quest
