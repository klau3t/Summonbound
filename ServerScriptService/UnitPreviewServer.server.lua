--[[
	UnitPreviewServer  -  Script  (ServerScriptService)

	ServerStorage is invisible to clients, but the summon reveal needs to show
	the unit's model. On startup this copies every model in
	ServerStorage/UnitModels into ReplicatedStorage/UnitPreviews with all
	scripts stripped (no Animate etc.), so the client can display them in a
	ViewportFrame. ServerStorage/UnitModels stays the single source of truth.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local previews = ReplicatedStorage:FindFirstChild("UnitPreviews")
if not previews then
	previews = Instance.new("Folder")
	previews.Name = "UnitPreviews"
	previews.Parent = ReplicatedStorage
end

local source = ServerStorage:FindFirstChild("UnitModels")
if not source then
	warn("[UnitPreviewServer] ServerStorage/UnitModels not found; summon reveals will have no model.")
	return
end

local function copy(model)
	if previews:FindFirstChild(model.Name) then
		previews[model.Name]:Destroy()
	end
	local clone = model:Clone()
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	clone.Parent = previews
end

for _, child in ipairs(source:GetChildren()) do
	if child:IsA("Model") then
		copy(child)
	end
end

-- models added later (e.g. while testing)
source.ChildAdded:Connect(function(child)
	if child:IsA("Model") then
		task.wait()
		copy(child)
	end
end)

print("[UnitPreviewServer] ready: " .. #previews:GetChildren() .. " preview models")
