-- LOBBY: the players in your party (left), the picked player's units over the level and START
-- (middle), the world and its rewards to the right of the window (not on phones).
-- InvitePanel takes the place of Units, and of the whole right half on phones.
-- PartyInvitePopup: someone invites you. Templates: PlayerRow, MemberRow, InviteRow.
local Common = require(script.Parent.Common)

local Party = {}

local LEFT = Enum.TextXAlignment.Left

local function face(S, parent, pc, phone)
	local img = S.put(S.new("ImageLabel", {
		Name = "Face", BackgroundColor3 = S.C.Deep, BorderSizePixel = 0, Image = "", ZIndex = parent.ZIndex + 1,
	}, parent), pc, phone)
	S.corner(img, 6)
	S.ink(img, 2)
	return img
end

function Party.build(S, screen, templates, env)
	local C, Seq = S.C, S.Seq
	Common.templates(S, templates)
	local frame, content = S.menu(screen, "Party", "LOBBY", { box = { 40, 110, 1390, 900 } })

	-- PLAYERS
	local left = S.put(S.panel(content, "Players", { ZIndex = 12 }), { 66, 216, 558, 768 }, { 8, 6, 330, 268 })
	S.put(S.text(left, "Heading", "PLAYERS", { TextXAlignment = LEFT, TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 84, 232, 140, 38 }, { 10, 12, 94, 24 })
	S.put(S.text(left, "Count", "1 / 4", { TextXAlignment = LEFT, ZIndex = 13 }, "value", 20),
		{ 236, 238, 90, 28 }, { 108, 14, 50, 20 })
	S.put(S.button(left, "FriendsOnly", "Friends only", { ZIndex = 13 }, {
		fill = Seq.Dark, looks = { On = Seq.Cool }, maxSize = 20, studs = false,
	}), { 453, 229, 152, 44 }, { 204, 3, 120, 44 })
	local list = S.put(S.scroller(left, "List", { BackgroundTransparency = 1, ZIndex = 13 }, "grid"),
		{ 74, 278, 544, 700 }, { 2, 48, 326, 218 })
	list.Border:Destroy()

	-- UNITS of the picked player
	local units = S.put(S.panel(content, "Units", { ZIndex = 12 }), { 643, 216, 762, 414 }, { 346, 6, 406, 146 })
	S.put(S.text(units, "Heading", "YOUR UNITS", { TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28),
		{ 663, 228, 722, 34 }, { 8, 3, 390, 20 })
	for i = 1, 3 do
		S.put(S.frame(units, "Unit" .. i, { ZIndex = 13 }),
			{ 664 + (i - 1) * 244, 278, 232, 330 }, { 6 + (i - 1) * 133, 26, 128, 114 })
	end
	S.put(S.text(units, "Empty", "No units picked yet", { Visible = false, ZIndex = 13 }, "name", 26),
		{ 663, 410, 722, 40 }, { 8, 66, 390, 24 })

	-- INVITE
	local invite = S.put(S.panel(content, "InvitePanel", { Visible = false, ZIndex = 12 }),
		{ 643, 216, 762, 414 }, { 346, 6, 406, 268 })
	S.put(S.textBox(invite, "Search", "Search players...", { ZIndex = 13 }), { 663, 230, 560, 52 }, { 8, 6, 280, 44 })
	S.put(S.button(invite, "Back", "BACK", { ZIndex = 13 }, { fill = Seq.Dark, maxSize = 24 }),
		{ 1239, 230, 146, 52 }, { 296, 6, 102, 44 })
	local people = S.put(S.scroller(invite, "List", { BackgroundTransparency = 1, ZIndex = 13 }, "grid"),
		{ 651, 290, 746, 334 }, { 2, 54, 402, 212 })
	people.Border:Destroy()
	S.put(S.text(invite, "Empty", "No players found", { Visible = false, ZIndex = 13 }, "name", 24),
		{ 663, 420, 722, 40 }, { 8, 130, 390, 24 })

	-- LEVEL
	local level = S.put(S.panel(content, "Level", { ZIndex = 12 }), { 643, 648, 762, 336 }, { 346, 158, 406, 116 })
	S.put(S.text(level, "World", "World 1", { ZIndex = 13 }, "head", 36), { 663, 664, 722, 42 }, { 8, 4, 390, 24 })
	S.put(S.text(level, "LevelName", "Level 1", { ZIndex = 13 }, "small", 24), { 663, 710, 722, 30 }, { 8, 29, 390, 19 })
	S.put(S.button(level, "Change", "CHANGE LEVEL", { ZIndex = 13 }, { fill = Seq.Cool, maxSize = 30 }),
		{ 666, 766, 350, 70 }, { 8, 58, 124, 50 })
	S.put(S.button(level, "Leave", "LEAVE PARTY", { ZIndex = 13 }, { fill = Seq.Stop, maxSize = 30 }),
		{ 1032, 766, 350, 70 }, { 138, 58, 112, 50 })
	S.put(S.button(level, "Start", "START", { ZIndex = 13 }, {
		fill = Seq.Go, looks = { Wait = Seq.Dark, Unready = Seq.Quest }, maxSize = 48,
	}), { 666, 858, 716, 72 }, { 256, 58, 142, 50 })

	-- WORLD + REWARDS
	local world = S.put(S.panel(frame, "World", { ZIndex = 12 }, {
		thickness = 4, fill = S.seq(Color3.fromRGB(90, 206, 170), Color3.fromRGB(42, 108, 140)),
	}), { 1452, 112, 426, 436 }, false)
	local band = S.put(S.frame(world, "Band", { BackgroundTransparency = 0.25, BackgroundColor3 = C.Deep, ZIndex = 13 }),
		{ 1452, 468, 426, 80 })
	S.corner(band, 8)
	S.put(S.text(band, "WorldName", "World 1", { TextXAlignment = LEFT, ZIndex = 14 }, "head", 30), { 1473, 480, 390, 34 })
	S.put(S.text(band, "Info", "10 waves", { TextXAlignment = LEFT, ZIndex = 14 }, "small", 19), { 1473, 514, 390, 22 })
	local rewards = S.put(S.panel(frame, "Rewards", { ZIndex = 12 }, { thickness = 4 }), { 1452, 572, 426, 436 }, false)
	S.put(S.text(rewards, "Heading", "REWARDS", { TextColor3 = C.Yellow, ZIndex = 13 }, "head", 28), { 1470, 588, 390, 34 })
	for i, kind in ipairs({ "Coins", "Gems", "Tickets", "UnitXP" }) do
		Common.rewardBox(S, rewards, kind,
			{ 1472 + (i - 1) % 3 * 131, 633 + (i - 1) // 3 * 152, 118, 140 }, { 0, 0, 80, 80 })
	end

	-- someone invites you
	local over = S.box(S.frame(screen, "PartyInvitePopup", { Visible = false, ZIndex = 180 }),
		{ 0, 0, 1920, 1080 }, { 844, 390 })
	local pop = S.put(S.panel(over, "Box", { ZIndex = 180, Active = true }, { thickness = 4 }),
		{ 660, 120, 600, 170 }, { 212, 62, 420, 116 })
	face(S, pop, { 678, 138, 70, 70 }, { 10, 8, 48, 48 })
	S.put(S.text(pop, "Message", "Someone invited you to a party", { TextXAlignment = LEFT, TextWrapped = true, ZIndex = 181 }, "name", 26),
		{ 764, 138, 478, 70 }, { 68, 8, 342, 48 })
	S.put(S.button(pop, "Accept", "ACCEPT", { ZIndex = 181 }, { fill = Seq.Go, maxSize = 28 }),
		{ 678, 220, 276, 54 }, { 10, 64, 196, 46 })
	S.put(S.button(pop, "Decline", "DECLINE", { ZIndex = 181 }, { fill = Seq.Stop, maxSize = 28 }),
		{ 966, 220, 276, 54 }, { 214, 64, 196, 46 })

	------------------------------------------------------------------
	-- TEMPLATES
	------------------------------------------------------------------
	-- MemberRow: Face, PlayerName, Status, Kick, View
	local mr = S.box(S.button(templates, "MemberRow", "", { ZIndex = 13 }, { fill = Seq.Row, studs = false }),
		{ 0, 0, 512, 92 }, { 294, 54 })
	S.ring(mr, S.White)
	face(S, mr, { 16, 14, 64, 64 }, { 6, 7, 40, 40 })
	S.put(S.text(mr, "PlayerName", "PlayerName", { TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 14 }, "name", 24),
		{ 96, 17, 208, 32 }, { 53, 6, 124, 22 })
	S.put(S.text(mr, "Status", "Not ready", { TextXAlignment = LEFT, ZIndex = 14 }, "small", 20),
		{ 96, 50, 208, 24 }, { 53, 29, 124, 18 })
	S.put(S.button(mr, "Kick", "KICK", { ZIndex = 15 }, { fill = Seq.Stop, maxSize = 22, padX = 2 }),
		{ 314, 20, 88, 52 }, { 182, 5, 52, 44 })
	S.put(S.button(mr, "View", "VIEW", { ZIndex = 15 }, { fill = Seq.Dark, looks = { On = Seq.Cool }, maxSize = 22, padX = 2 }),
		{ 412, 20, 88, 52 }, { 238, 5, 52, 44 })

	-- InviteRow: always under the last player
	S.box(S.button(templates, "InviteRow", "+ Invite a player", { ZIndex = 13 }, {
		fill = Seq.Panel, studs = false, maxSize = 26,
	}), { 0, 0, 512, 92 }, { 294, 54 })

	-- PlayerRow: Face, PlayerName, Action (Look_Off when it can't be pressed)
	local pr = S.box(S.panel(templates, "PlayerRow", { ZIndex = 13 }, { fill = Seq.Row, thickness = 2 }),
		{ 0, 0, 714, 72 }, { 370, 54 })
	face(S, pr, { 12, 10, 52, 52 }, { 6, 7, 40, 40 })
	S.put(S.text(pr, "PlayerName", "PlayerName", { TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 14 }, "name", 24),
		{ 80, 18, 420, 36 }, { 54, 15, 196, 24 })
	S.put(S.button(pr, "Action", "INVITE", { ZIndex = 14 }, { fill = Seq.Go, looks = { Off = Seq.Dark }, maxSize = 24, padX = 4 }),
		{ 530, 11, 170, 50 }, { 254, 5, 110, 44 })
end

return Party
