-- Humanoid/Animate (LocalScript)
-- TEMPLATE: copy this into the Humanoid of EVERY unit model in
-- ServerStorage > UnitModels > <unit model> > Humanoid > Animate
--
-- Minimal R15 animate script covering idle/walk/run/jump/fall/swim/climb.
-- Animation ids come from ReplicatedStorage > AssetIds (Animations), not from this file.

local Figure = script.Parent
local Humanoid = Figure:WaitForChild("Humanoid")
local Animator = Humanoid:FindFirstChildOfClass("Animator")
if not Animator then
    Animator = Instance.new("Animator")
    Animator.Parent = Humanoid
end

-- The animation ids live in ReplicatedStorage/AssetIds (Animations). Each is a list of ids.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AssetIds", 10)
    or error("Missing ReplicatedStorage > AssetIds (ModuleScript). Copy ReplicatedStorage/AssetIds.lua from the repo."))

local animTable = {}
for state, key in pairs({
    idle = "Idle", walk = "Walk", run = "Run", jump = "Jump",
    fall = "Fall", climb = "Climb", swim = "Swim", swimidle = "SwimIdle",
}) do
    animTable[state] = {}
    for _, id in ipairs(AssetIds.Animations[key] or {}) do
        if id ~= "" then
            table.insert(animTable[state], { id = id, weight = 10 })
        end
    end
end

local tracks = {}
for name, list in pairs(animTable) do
    tracks[name] = {}
    for _, entry in ipairs(list) do
        local anim = Instance.new("Animation")
        anim.AnimationId = entry.id
        local track = Animator:LoadAnimation(anim)
        track.Priority = Enum.AnimationPriority.Core
        track.Weight = entry.weight
        table.insert(tracks[name], track)
    end
end

local currentSpeed = 0
local currentState = "idle"

local function stopAll()
    for _, list in pairs(tracks) do
        for _, track in ipairs(list) do
            if track.IsPlaying then track:Stop(0.1) end
        end
    end
end

local function playState(state)
    if currentState == state then return end
    stopAll()
    currentState = state
    if tracks[state] then
        for _, track in ipairs(tracks[state]) do
            track:Play(0.1)
        end
    end
end

Humanoid.Running:Connect(function(speed)
    currentSpeed = speed
end)

Humanoid.StateChanged:Connect(function(_, newState)
    if newState == Enum.HumanoidStateType.Running then
        if currentSpeed > 0.5 then playState("run") else playState("idle") end
    elseif newState == Enum.HumanoidStateType.Jumping then
        playState("jump")
    elseif newState == Enum.HumanoidStateType.Freefall then
        playState("fall")
    elseif newState == Enum.HumanoidStateType.Climbing then
        playState("climb")
    elseif newState == Enum.HumanoidStateType.Swimming then
        playState("swim")
    elseif newState == Enum.HumanoidStateType.Landed then
        playState("idle")
    else
        playState("idle")
    end
end)

playState("idle")
