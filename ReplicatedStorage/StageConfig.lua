--[[
	StageConfig  -  ModuleScript  (ReplicatedStorage)

	Every level in the game. The Play menu shows this list and the server refuses
	any level that isn't in it (PartyServer).

	Tabs[n]    { Name, Worlds }        the tabs of the Play menu
	Worlds[n]  { Id, Name, Levels }
	Levels[n]  { Id, Name, Waves, Boss, Rewards, StarTimes, UnlockedBy }
	    Id          never change it once players can beat levels
	    Rewards     { Coins, Gems, Tickets, UnitXP }
	    StarTimes   seconds for 1, 2 and 3 stars, slowest first (StarRating). Empty = no stars.
	                The owner still has to set them.
	    UnlockedBy  Id of the level to beat first, nil = always open

	A player has beaten a level when the server set the player attribute
	"Beaten_<Id>" to true. Nothing sets it yet: that comes with real matches.
]]

local StageConfig = {}

local WORLD_1_LEVELS = 8

local world1 = { Id = "w1", Name = "World 1", Levels = {} }
for n = 1, WORLD_1_LEVELS do
	world1.Levels[n] = {
		Id = "w1_" .. n,
		Name = "Level " .. n,
		Waves = 10,                    -- STARTER NUMBER
		Boss = n == WORLD_1_LEVELS,
		Rewards = { Coins = 500, Gems = 25, Tickets = 1, UnitXP = 250 }, -- STARTER NUMBER
		StarTimes = {},
		UnlockedBy = n > 1 and "w1_" .. (n - 1) or nil,
	}
end

StageConfig.Tabs = {
	{ Name = "Worlds", Worlds = { world1 } },
	{ Name = "Raids",  Worlds = {} },
	{ Name = "Events", Worlds = {} },
}

-- The level and its world, or nil when that tab has no such level.
function StageConfig.find(tabName, levelId)
	for _, tab in ipairs(StageConfig.Tabs) do
		if tab.Name == tabName then
			for _, world in ipairs(tab.Worlds) do
				for _, level in ipairs(world.Levels) do
					if level.Id == levelId then return level, world end
				end
			end
		end
	end
	return nil
end

function StageConfig.isBeaten(player, level)
	return player:GetAttribute("Beaten_" .. level.Id) == true
end

function StageConfig.isUnlocked(player, level)
	return level.UnlockedBy == nil or player:GetAttribute("Beaten_" .. level.UnlockedBy) == true
end

return StageConfig
