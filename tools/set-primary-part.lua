-- Studio Command Bar helper (NOT a project script).
-- Select a unit model, then paste this into the Command Bar.

local m = game.Selection:Get()[1]
m.PrimaryPart = m:FindFirstChild("HumanoidRootPart")
print("PrimaryPart set to", m.PrimaryPart)
