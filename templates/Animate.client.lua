-- Humanoid/Animate (LocalScript)
-- TEMPLATE: copy this into the Humanoid of EVERY unit model in
-- ServerStorage > UnitModels > <unit model> > Humanoid > Animate
--
-- Minimal R15 animate script covering idle/walk/run/jump/fall/swim/climb.

local Figure = script.Parent
local Humanoid = Figure:WaitForChild("Humanoid")
local Animator = Humanoid:FindFirstChildOfClass("Animator")
if not Animator then
    Animator = Instance.new("Animator")
    Animator.Parent = Humanoid
end

local animTable = {
    idle = {
        { id = "rbxassetid://507766666", weight = 10 },
        { id = "rbxassetid://507766951", weight = 10 },
        { id = "rbxassetid://507766388", weight = 10 },
    },
    walk = { { id = "rbxassetid://507777826", weight = 10 } },
    run  = { { id = "rbxassetid://507767714", weight = 10 } },
    jump = { { id = "rbxassetid://507765000", weight = 10 } },
    fall = { { id = "rbxassetid://507767968", weight = 10 } },
    climb = { { id = "rbxassetid://507765644", weight = 10 } },
    swim = { { id = "rbxassetid://507784897", weight = 10 } },
    swimidle = { { id = "rbxassetid://507785072", weight = 10 } },
}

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
