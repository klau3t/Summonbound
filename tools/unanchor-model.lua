-- Studio Command Bar helper (NOT a project script).
-- Select a unit model, then paste this into the Command Bar.

local m = game.Selection:Get()[1]
for _, d in ipairs(m:GetDescendants()) do
    if d:IsA("BasePart") and d.Anchored then
        d.Anchored = false
        print("Unanchored:", d.Name)
    end
end
print("Done")
