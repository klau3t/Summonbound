-- Only real, unlocked levels can be started (StageConfig, PartyServer).
local s = SERVER("job")
s.run("PartyServer")
local p = s.join(1)
local started = {}
s.serverStorage.PartyLevelStart.Event:Connect(function(_, _, tab, id) table.insert(started, tab .. "/" .. id) end)
local function play(...)
	MOCK.clientLog = {}
	started = {}
	s.fire("PlayLevel", p, ...)
	PASS_TIME(1.5)
	return started[1], (s.sent("PartyUpdate")[1] or {})[2]
end

local Stages = s.module("StageConfig")
local levels = Stages.Tabs[1].Worlds[1].Levels
CHECK(#levels == 8 and #Stages.Tabs[2].Worlds == 0 and #Stages.Tabs[3].Worlds == 0, "8 levels, no raids or events")
for i, l in ipairs(levels) do
	CHECK(l.Boss == (i == 8) and l.UnlockedBy == (i > 1 and levels[i - 1].Id or nil), "boss and unlock of level " .. i)
end

CHECK(play("Worlds", "w1_1") == "Worlds/w1_1", "level 1 starts")
local ran, notice = play("Worlds", "Free Loot Level")
CHECK(ran == nil and notice == "That level doesn't exist", "a made-up level is refused")
CHECK(play("Raids", "w1_1") == nil, "a level from another tab is refused")
CHECK(play("Worlds", 5) == nil and play(nil, nil) == nil, "bad types are refused")
ran, notice = play("Worlds", "w1_2")
CHECK(ran == nil and notice == "Beat the level before it first", "a locked level is refused")
p:SetAttribute("Beaten_w1_1", true)
CHECK(play("Worlds", "w1_2") == "Worlds/w1_2", "it opens once the level before is beaten")
REPORT()
