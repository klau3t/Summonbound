--[[
	MusicConfig  -  ModuleScript  (ReplicatedStorage)

	Lobby music playlist and how it plays.

	The SONGS themselves live in ReplicatedStorage/AssetIds (Music.Lobby): add, remove
	or reorder tracks there. Each song:
		Name    string   shown in the Output when it starts (optional)
		Id      number   the audio asset id (must be audio your game may use)
		Volume  number   0..1 multiplier for this track only (optional, default 1)

	The list ships EMPTY on purpose: no music plays until you add real audio ids.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
	or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local MusicConfig = {}

MusicConfig.Songs = AssetIds.Music.Lobby   -- edit the playlist in AssetIds

MusicConfig.Enabled     = true
MusicConfig.Shuffle     = true   -- false = play in array order, then repeat
MusicConfig.Volume      = 0.35   -- master music volume (0..1)
MusicConfig.FadeTime    = 3      -- seconds of fade in/out; tracks crossfade by this much
MusicConfig.StartDelay  = 1      -- seconds to wait after joining before the first song
MusicConfig.LoadTimeout = 10     -- seconds to wait for a song to load before skipping it

return MusicConfig
