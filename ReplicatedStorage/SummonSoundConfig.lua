--[[
	SummonSoundConfig  -  ModuleScript  (ReplicatedStorage)

	Sounds for the summon reveal.

	Reveal  : played the moment a unit is obtained, one entry per rarity.
	          Id      comes from AssetIds.Sounds.Summon.Reveal[rarity]; when that is 0
	                  the Default sound is used
	          Volume  0..1
	          Pitch   playback speed of the first layer
	          Layers  how many times it is stacked (a rising / falling arpeggio)
	          Step    pitch multiplier applied to each extra layer (>1 rises, <1 falls)
	Tick    : the quiet click as cards pass the marker while the reel spins.

	The audio ids live in ReplicatedStorage/AssetIds (Sounds.Summon); this file
	only holds how each rarity is played (volume, pitch, layers). Until you add
	your own ids, every rarity uses the built-in Roblox "switch" sound at a
	different pitch / layer count, so each rarity already sounds different.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))
local Sounds = AssetIds.Sounds.Summon

-- A rarity with no id of its own returns nil, so the Default sound is used.
local function own(rarity)
	local id = Sounds.Reveal[rarity]
	if type(id) == "string" and id ~= "" then return id end
	return nil
end

local SummonSoundConfig = {}

SummonSoundConfig.Default = { Id = Sounds.Default, Volume = 0.6, Pitch = 1, Layers = 1, Step = 1.12 }

SummonSoundConfig.Tick = { Id = Sounds.Tick, Volume = 0.22, Pitch = 1 }

SummonSoundConfig.Reveal = {
	Common    = { Id = own("Common"),    Pitch = 0.80, Layers = 1, Volume = 0.45 },
	Uncommon  = { Id = own("Uncommon"),  Pitch = 0.95, Layers = 1, Volume = 0.5 },
	Rare      = { Id = own("Rare"),      Pitch = 1.10, Layers = 2, Volume = 0.6 },
	Epic      = { Id = own("Epic"),      Pitch = 1.20, Layers = 3, Volume = 0.65 },
	Legendary = { Id = own("Legendary"), Pitch = 1.30, Layers = 4, Volume = 0.75 },
	Mythical  = { Id = own("Mythical"),  Pitch = 1.40, Layers = 5, Volume = 0.85 },
	Mythic    = { Id = own("Mythic"),    Pitch = 1.40, Layers = 5, Volume = 0.85 },
	Uber      = { Id = own("Uber"),      Pitch = 1.50, Layers = 6, Volume = 0.9, Step = 1.15 },
	Unknown   = { Id = own("Unknown"),   Pitch = 1.60, Layers = 6, Volume = 0.9, Step = 0.86 }, -- falls instead of rising
}

return SummonSoundConfig
