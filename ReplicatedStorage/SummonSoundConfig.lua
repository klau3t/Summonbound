--[[
	SummonSoundConfig  -  ModuleScript  (ReplicatedStorage)

	Sounds for the summon reveal.

	Reveal  : played the moment a unit is obtained, one entry per rarity.
	          Id      "rbxassetid://..." (defaults to Default.Id when omitted)
	          Volume  0..1
	          Pitch   playback speed of the first layer
	          Layers  how many times it is stacked (a rising / falling arpeggio)
	          Step    pitch multiplier applied to each extra layer (>1 rises, <1 falls)
	Tick    : the quiet click as cards pass the marker while the reel spins.

	Until you paste your own audio ids, every rarity uses the built-in Roblox
	"switch" sound at a different pitch / layer count, so each rarity already
	sounds different. Swap in real ids for proper stingers.
]]

local SummonSoundConfig = {}

SummonSoundConfig.Default = { Id = "rbxasset://sounds/switch.wav", Volume = 0.6, Pitch = 1, Layers = 1, Step = 1.12 }

SummonSoundConfig.Tick = { Id = "rbxasset://sounds/button.wav", Volume = 0.22, Pitch = 1 }

SummonSoundConfig.Reveal = {
	Common    = { Pitch = 0.80, Layers = 1, Volume = 0.45 },
	Uncommon  = { Pitch = 0.95, Layers = 1, Volume = 0.5 },
	Rare      = { Pitch = 1.10, Layers = 2, Volume = 0.6 },
	Epic      = { Pitch = 1.20, Layers = 3, Volume = 0.65 },
	Legendary = { Pitch = 1.30, Layers = 4, Volume = 0.75 },
	Mythical  = { Pitch = 1.40, Layers = 5, Volume = 0.85 },
	Mythic    = { Pitch = 1.40, Layers = 5, Volume = 0.85 },
	Uber      = { Pitch = 1.50, Layers = 6, Volume = 0.9, Step = 1.15 },
	Unknown   = { Pitch = 1.60, Layers = 6, Volume = 0.9, Step = 0.86 }, -- falls instead of rising
}

return SummonSoundConfig
