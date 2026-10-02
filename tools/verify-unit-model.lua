-- Studio Command Bar helper (NOT a project script).
-- Select a unit model, then paste this into the Command Bar.
-- Verifies the model has everything the morph system needs.

local m = game.Selection:Get()[1]
local hum = m:FindFirstChildOfClass("Humanoid")
local hrp = m:FindFirstChild("HumanoidRootPart")
local anim = hum and hum:FindFirstChildOfClass("Animator")
local rj
for _, d in ipairs(m:GetDescendants()) do
    if d:IsA("Motor6D") and d.Name == "RootJoint" then rj = d break end
end
local anchored = {}
for _, d in ipairs(m:GetDescendants()) do
    if d:IsA("BasePart") and d.Anchored then table.insert(anchored, d.Name) end
end
print("Humanoid:      ", hum ~= nil)
print("Animator:      ", anim ~= nil)
print("HRP:           ", hrp ~= nil)
print("RootJoint:     ", rj ~= nil)
print("PrimaryPart:   ", m.PrimaryPart and m.PrimaryPart.Name or "NONE")
print("RigType:       ", hum and hum.RigType.Name or "?")
print("Anchored parts:", #anchored == 0 and "none" or table.concat(anchored, ", "))
