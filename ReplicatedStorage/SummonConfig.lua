--[[
	SummonConfig  -  ModuleScript
	Costs and reward counts for each summon option, per tab.
]]

local SummonConfig = {}

SummonConfig.Tabs = {
	Gems = {
		Title = "GEM SUMMON",
		Currency = "Gems",
		Options = {
			{ Rolls = 1,  Cost = { Currency = "Gems", Amount = 75  }, Label = "x1"  },
			{ Rolls = 10, Cost = { Currency = "Gems", Amount = 700  }, Label = "x10" },
			{ Rolls = 50, Cost = { Currency = "Gems", Amount = 3000 }, Label = "x50" },
		},
	},
	Coins = {
		Title = "COIN SUMMON",
		Currency = "Coins",
		Options = {
			{ Rolls = 1,  Cost = { Currency = "Coins", Amount = 150   }, Label = "x1"  },
			{ Rolls = 10, Cost = { Currency = "Coins", Amount = 1250   }, Label = "x10" },
			{ Rolls = 50, Cost = { Currency = "Coins", Amount = 6000  }, Label = "x50" },
		},
	},
}

return SummonConfig
