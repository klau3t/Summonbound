--[[
	MusicConfig  -  ModuleScript  (ReplicatedStorage)

	Lobby music playlist. Edit the Songs array to add / remove / reorder tracks.

	Each song:
		Name    string   shown in the Output when it starts (optional)
		Id      string   "rbxassetid://123456789"  (must be audio your game may use)
		Volume  number   0..1 multiplier for this track only (optional, default 1)

	The list ships EMPTY on purpose: no music plays until you add real audio ids.
]]

local MusicConfig = {}

MusicConfig.Songs = {
	-- { Name = "Chill Lobby 1", Id = "rbxassetid://0000000000", Volume = 1 },
	-- { Name = "Chill Lobby 2", Id = "rbxassetid://0000000000" },
}

MusicConfig.Enabled     = true
MusicConfig.Shuffle     = true   -- false = play in array order, then repeat
MusicConfig.Volume      = 0.35   -- master music volume (0..1)
MusicConfig.FadeTime    = 3      -- seconds of fade in/out; tracks crossfade by this much
MusicConfig.StartDelay  = 1      -- seconds to wait after joining before the first song
MusicConfig.LoadTimeout = 10     -- seconds to wait for a song to load before skipping it

return MusicConfig
