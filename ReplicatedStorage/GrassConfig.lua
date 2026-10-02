-- ReplicatedStorage/GrassConfig
local GrassConfig = {}

GrassConfig.Terrain = {
    -- NOTE: GrassLength / GrassDensity / Decoration must be set
    -- manually in Studio's Properties panel. Scripts can't write them.
    WindSpeed = 0.5, -- feeds into Workspace.GlobalWind
}

GrassConfig.Wind = {
    Enabled = true,
    Speed = 6,                     -- studs/sec of horizontal drift
    Distance = 0.35,               -- max sway distance for Part-based grass
    DirectionChangeInterval = 4,   -- seconds between gusts
    Turbulence = 0.4,              -- 0..1, chaotic jitter
    AttributeName = "GrassSway",   -- parts with this attribute = true get swayed
}

GrassConfig.Filter = {
    NameContains = "",
    Tag = "",
}

return GrassConfig
