-- Lobby: a real party made on the server, shown in the menu: ready, kick, invite, start.
local s = SERVER("job")
s.run("PlayerDataServer")
s.run("PartyServer")
local host, kiyo, rin = s.join(1), s.join(222), s.join(333)
PASS_TIME(2)
local store = s.module("PlayerDataStore")
local kiyoData = store.get(kiyo)
kiyoData.Inventory.Units = { table.clone(UNITS[2]), table.clone(UNITS[5]), table.clone(UNITS[1]) }
for i = 1, 3 do kiyoData.EquippedSlots[i] = kiyoData.Inventory.Units[i].Id end
for _, p in ipairs({ kiyo, rin }) do
	s.fire("PartyInvite", host, p.UserId)
	PASS_TIME(1)
	s.fire("PartyRespond", p, 1, true)
	PASS_TIME(1)
end
local function state()
	local last
	for _, m in ipairs(s.sent("PartyUpdate")) do
		if m[1] == "state" and m[2] then last = m[2] end
	end
	-- the mock server's host is this client
	local copy = table.clone(last)
	copy.leader = MOCK.player.UserId
	copy.members = table.clone(last.members)
	copy.members[1] = table.clone(copy.members[1])
	copy.members[1].userId = MOCK.player.UserId
	return copy
end
CHECK(#state().members == 3 and #state().members[2].units == 3, "the server sends a member's units")

MOCK.otherPlayers = { kiyo, rin, s.join(777), s.join(888) }
BOOT()
FIRE_REMOTE("EquippedSlotsUpdate", { UNITS[1], UNITS[4] })
local gui = MOCK.playerGui.GameMenus
local content = gui.PartyMenu.Content
local mm = MODULE("MenuManager")
mm.open("Party")
FRAMES(40)
local list, start = content.Players.List, content.Level.Start
local function rows(name)
	local out = {}
	for _, r in ipairs(list:GetChildren()) do if r.Name == name then table.insert(out, r) end end
	table.sort(out, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	return out
end
CHECK(#rows("MemberRow") == 1 and #rows("InviteRow") == 1 and start.Label.Text == "START", "alone: you and the invite box")
CHECK(not content.Level.Leave.Visible, "nothing to leave when alone")

FIRE_REMOTE("PartyUpdate", "state", state())
local m = rows("MemberRow")
CHECK(#m == 3 and rows("InviteRow")[1].LayoutOrder == 4, "the invite box is under the last player")
CHECK(not m[1].Kick.Visible and m[2].Kick.Visible, "the host can kick others, not themself")
CHECK(start.Label.Text == "WAITING...", "START waits for everyone")
local before = #MOCK.remoteLog
CLICK(start)
CHECK(#MOCK.remoteLog == before, "nothing starts before that")

CLICK(m[2].View)
FRAMES(30)
CHECK(content.Units.Heading.Text == "PLAYER222'S UNITS" and #content.Units.Unit3:GetChildren() == 1, "shows that player's units")
s.fire("PartyReady", kiyo, true)
s.fire("PartyReady", rin, true)
FIRE_REMOTE("PartyUpdate", "state", state())
CHECK(start.Label.Text == "START" and rows("MemberRow")[2].Status.Text == "Ready", "everyone is ready")
FRAMES(20)
DUMP("m_Party", MOCK.playerGui)

CLICK(rows("InviteRow")[1])
CHECK(content.InvitePanel.Visible and not content.Units.Visible, "the invite list opens")
local function invitees()
	local out = {}
	for _, r in ipairs(content.InvitePanel.List:GetChildren()) do if r.Name == "PlayerRow" then table.insert(out, r) end end
	return out
end
CHECK(#invitees() == 2, "lists players who aren't in the party")
CLICK(invitees()[1].Action)
local asked = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(asked[1] == "PartyInvite" and asked[2] == 777 and invitees()[1].Action.Label.Text == "INVITED", "invites that player once")
content.InvitePanel.Search.Text = "888"
CHECK(#invitees() == 1, "search by name")
content.InvitePanel.Search.Text = ""
FIRE_REMOTE("PartyUpdate", "invite", { userId = 444, name = "Sora", seconds = 30 })
FRAMES(30)
CHECK(gui.PartyInvitePopup.Visible, "an invite pops up")
DUMP("m_PartyInvite", MOCK.playerGui)
CLICK(gui.PartyInvitePopup.Box.Decline)
local last = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(last[1] == "PartyRespond" and last[2] == 444 and last[3] == false, "declining tells the server")
CLICK(content.InvitePanel.Back)

CLICK(rows("MemberRow")[3].Kick)
CLICK(gui.ConfirmDialog.Box.Yes)
last = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(last[1] == "PartyKick" and last[2] == 333, "kicks the right player")

-- a full party has no invite box
local full = state()
table.insert(full.members, { userId = 555, name = "Sora", ready = true, leader = false, units = {} })
FIRE_REMOTE("PartyUpdate", "state", full)
CHECK(#rows("MemberRow") == 4 and #rows("InviteRow") == 0, "no invite box at 4 of 4")

CLICK(start)
last = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(last[1] == "PlayLevel" and last[2] == "Worlds" and last[3] == "w1_1", "START asks for the picked level")

-- as a member: READY instead of START
local member = state()
member.leader = 222
FIRE_REMOTE("PartyUpdate", "state", member)
mm.open("Party")
CHECK(start.Label.Text == "READY" and not content.Level.Change.Visible and #rows("InviteRow") == 0, "a member gets READY")
CLICK(start)
last = MOCK.remoteLog[#MOCK.remoteLog]
CHECK(last[1] == "PartyReady" and last[2] == true, "ready tells the server")
REPORT()
