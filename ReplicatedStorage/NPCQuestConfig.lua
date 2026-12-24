--[[
	NPCQuestConfig  -  ModuleScript  (ReplicatedStorage)

	Everything about NPC quest givers. Edit this file; no other script needs to change.

	NPCS
	  Each entry key is an id you choose. Fields:
	    Model            name of the NPC in Workspace (a Model or a Part; searched
	                     anywhere under Workspace). A "Talk" prompt is added to it.
	    Title            name shown at the top of the quest window
	    Greeting         line shown when the window opens
	    IdleLine         shown when the NPC has nothing available (optional)
	    Quests           array of quest ids this NPC gives (order = list order)
	    PromptDistance   how close the player must be to see the prompt (default 10)
	    PortraitYaw      optional, degrees. Turns the NPC in the dialogue box picture:
	                     180 = turn around, 90 or -90 = show a side. Default 0 (the NPC's front)
	    Portrait         the dialogue-box picture. Don't write it here: it is filled in from
	                     AssetIds.NPCPortraits[<npc id>] (ReplicatedStorage/AssetIds). Without
	                     an id the box shows a live picture of the NPC's model

	QUESTS
	  Each entry key is the quest id. Fields:
	    Name, Description
	    Objectives   array of { Type, Goal, Text?, <filters> }  (see below)
	    Rewards      { Gems=, Coins=, Tickets=,
	                   Items = { {Name="XP Crystal", Count=2} },
	                   Units = { "Ember Rookie" },
	                   Cosmetics = { "Neon Visor" } }
	    Requires     array of quest ids that must have been completed first (optional)
	    Category     "Daily" | "Weekly" | "Story" | "Event": which quest-log tab it is listed under.
	                 Default: repeatable with a cooldown of a day or less = Daily, longer =
	                 Weekly, one-off = Story
	    AutoGive     true = already given to you: appears in the quest log by itself as
	                 soon as it's available (requirements met / cooldown over), no NPC needed
	    TurnIn       "menu" = claim it from the quest log, "npc" = turn in at the NPC that
	                 lists it. Default: AutoGive quests and quests no NPC lists use "menu"
	    CannotAbandon  true to stop the player abandoning it
	    Repeatable   true to allow doing it again (default false)
	    CooldownSeconds  wait before a repeatable quest is available again (default 0; "Cooldown" also works)
	    Dialogue     { Offer=, Progress=, Complete= } (all optional)

	OBJECTIVE TYPES  (counted from the moment the quest is accepted)
	  Summon      units summoned. Filter: Tab = "Gems" | "Coins"
	  Obtain      units obtained from a summon. Filters: Name, Rarity, Element
	  Feed        units / items fed into a unit
	  Evolve      evolutions. Filter: Name (the NEW form)
	  Sell        units sold. Filters: Name, Rarity
	  RollTraits  trait slots rolled at the altar
	  Talk        talking to an NPC. Filter: Npc = "<npc id>"  (e.g. a delivery quest)
	  Kill        reserved for combat: call QuestService.report(player, "Kill", 1, {Name=...})
	  Custom      anything: call QuestService.report(player, "Custom", n, {Name="whatever"})
	  -- live types, checked against what you own right now (not consumed):
	  Own         own at least Goal units. Filters: Name, Rarity, Element
	  Level       own a unit of at least level Goal. Filters: Name, Rarity, Element
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local NPCQuestConfig = {}

NPCQuestConfig.MaxActive        = 10   -- quests a player can have active at once
NPCQuestConfig.MaxTalkDistance  = 25   -- studs; server rejects quest actions from farther away
NPCQuestConfig.TalkCooldown     = 0.6  -- seconds between prompt uses

------------------------------------------------------------------
-- NPCS  (rename "Elder" etc. to the names of your NPCs in Workspace)
------------------------------------------------------------------
NPCQuestConfig.NPCs = {

	Pig = {
		Model = "Big Pig",
		Title = "Mr. Piggy",
		Greeting = "Ah hello summoner do you want your daily slop",
		IdleLine = "Nothing more for now. Come back later.",
		Quests = { "daily_slop1" },
		PromptDistance = 40,
	},
}

------------------------------------------------------------------
-- QUESTS
------------------------------------------------------------------
NPCQuestConfig.Quests = {
	
	daily_slop1 = {
		Name = "Daily Slop",
		Description = "Collect your daily slop",
		Objectives = {
			{ Type = "Summon", Goal = 1, Text = "Obtain one epic unit" },
		},
		Rewards = { Gems = 250, Coins = 1000 },
		Dialogue = {
			Offer = "I have some slop for you.",
			Progress = "You're already doing well.",
			Complete = "Well done! Here's your reward.",
		},
		Repeatable = true,
		Cooldown = 24 * 60 * 60, -- 24 hours
	},
	
	daily_slop2 = {
		Name = "Daily Slop",
		Description = "Collect your daily slop",
		Objectives = {
			{ Type = "Summon", Goal = 1, Text = "Obtain one epic unit" },
		},
		Rewards = { Gems = 250, Coins = 1000 },
		Dialogue = {
			Offer = "I have some slop for you.",
			Progress = "You're already doing well.",
			Complete = "Well done! Here's your reward.",
		},
		Repeatable = true,
		Cooldown = 24 * 60 * 60, -- 24 hours
	},
	
	daily_slop3 = {
		Name = "Daily Slop",
		Description = "Collect your daily slop",
		Objectives = {
			{ Type = "Summon", Goal = 1, Text = "Obtain one epic unit" },
		},
		Rewards = { Gems = 250, Coins = 1000 },
		Dialogue = {
			Offer = "I have some slop for you.",
			Progress = "You're already doing well.",
			Complete = "Well done! Here's your reward.",
		},
		Repeatable = true,
		Cooldown = 24 * 60 * 60, -- 24 hours
	},
	
	daily_slop4 = {
		Name = "Daily Slop",
		Description = "Collect your daily slop",
		Objectives = {
			{ Type = "Summon", Goal = 1, Text = "Obtain one epic unit" },
		},
		Rewards = { Gems = 250, Coins = 1000 },
		Dialogue = {
			Offer = "I have some slop for you.",
			Progress = "You're already doing well.",
			Complete = "Well done! Here's your reward.",
		},
		Repeatable = true,
		Cooldown = 24 * 60 * 60, -- 24 hours
	},
	
	
	first_summon = {
		Name = "First Steps",
		Description = "Try your luck at the summon pad.",
		Objectives = {
			{ Type = "Summon", Goal = 1, Text = "Summon a unit" },
		},
		Rewards = { Gems = 100, Coins = 500 },
		Dialogue = {
			Offer = "Step on the summon pad and call forth your first unit.",
			Progress = "Have you tried the summon pad yet?",
			Complete = "Wonderful! Take this for your trouble.",
		},
	},

	feed_the_flame = {
		Name = "Feed the Flame",
		Description = "Strengthen a unit by feeding it others.",
		Requires = { "first_summon" },
		Objectives = {
			{ Type = "Feed", Goal = 3, Text = "Feed 3 units or items to a unit" },
		},
		Rewards = { Coins = 1000, Items = { { Name = "XP Crystal", Count = 2 } } },
		Dialogue = {
			Offer = "Spare units can power up your best one. Feed three.",
			Complete = "Stronger already. Well done.",
		},
	},

	-- ALREADY GIVEN: appears in the quest log from the start (AutoGive), claimed from the log.
	starter_collector = {
		Name = "Starter Collection",
		Description = "Build up your team.",
		AutoGive = true,
		Objectives = {
			{ Type = "Own", Goal = 3, Text = "Own 3 units" },
		},
		Rewards = { Coins = 1000 },
		CannotAbandon = true,
	},

	daily_summoner = {
		Name = "Daily Summoner",
		Description = "Summon 10 units. Comes back every day.",
		AutoGive = true,
		Repeatable = true,
		CooldownSeconds = 24 * 60 * 60,
		Objectives = {
			{ Type = "Summon", Goal = 10, Text = "Summon 10 units" },
		},
		Rewards = { Gems = 150 },
	},

	first_legend = {
		Name = "A Legend Awakens",
		Description = "Show me a Legendary unit.",
		Requires = { "first_summon" },
		Objectives = {
			{ Type = "Own", Goal = 1, Rarity = "Legendary", Text = "Own a Legendary unit" },
		},
		Rewards = { Gems = 500, Tickets = 3 },
		Repeatable = false,
	},
}

------------------------------------------------------------------
-- PORTRAITS  (from AssetIds.NPCPortraits, keyed by the NPC id above)
------------------------------------------------------------------
for npcId, npc in pairs(NPCQuestConfig.NPCs) do
	local art = AssetIds.NPCPortraits[npcId]
	if type(art) == "string" and art ~= "" then
		npc.Portrait = art
	elseif npc.Portrait == nil then
		npc.Portrait = ""
	end
end

return NPCQuestConfig
