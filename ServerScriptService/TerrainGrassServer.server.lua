-- ServerScriptService/TerrainGrassServer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GrassConfig = require(ReplicatedStorage:WaitForChild("GrassConfig"))

local baseWind = Vector3.new(
    GrassConfig.Wind.Speed,
    0,
    GrassConfig.Wind.Speed * 0.4
)
local gust = Vector3.new(
    GrassConfig.Wind.Speed * 3,
    0,
    GrassConfig.Wind.Speed * 1.5
)
local gustCycleDelay = GrassConfig.Wind.DirectionChangeInterval
local gustCycleDuration = 3.5

local function applyBaseWind()
    Workspace.GlobalWind = baseWind
end

applyBaseWind()

-- Gust loop
task.spawn(function()
    while true do
        task.wait(gustCycleDelay)
        local intervals = 100
        local dt = gustCycleDuration / intervals
        for i = 1, intervals do
            local f = math.sin(math.pi * (i / intervals))
            Workspace.GlobalWind = baseWind + f * gust
            task.wait(dt)
        end
        Workspace.GlobalWind = baseWind
        task.wait(math.random() * gustCycleDelay)
    end
end)
