-- StarterPlayerScripts/CharacterCameraFix  (LocalScript)
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local function bindCamera(character)
    if not character then return end
    local humanoid = character:WaitForChild("Humanoid", 5)
    if not humanoid then return end
    character:WaitForChild("HumanoidRootPart", 5)
    camera.CameraSubject = humanoid
end

player.CharacterAdded:Connect(bindCamera)

if player.Character then
    bindCamera(player.Character)
end

RunService.RenderStepped:Connect(function()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and camera.CameraSubject ~= hum then
        camera.CameraSubject = hum
    end
end)
