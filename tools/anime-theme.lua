-- Studio Command Bar helper (NOT a project script).
-- Adds the Lego stud texture to StarterGui.GameMenus after you import
-- Assets/UI/GameMenus.rbxmx. Colours, fonts and layout already come with the file
-- (tools/UIBuilder/Style.lua); only the texture is added here, because asset ids live in
-- ReplicatedStorage/AssetIds and nowhere else. Undo with Ctrl+Z.
--
-- Every piece with a "Studs" attribute (the texture's tile size in px) gets one.
-- Safe to run again: old textures are removed first.

local CHS = game:GetService("ChangeHistoryService")
local AssetIds = require(game.ReplicatedStorage.AssetIds:Clone()) -- clone: Studio caches the module, skip stale ids
local rec = CHS:TryBeginRecording("Studs UI theme")

local gui = game.StarterGui:FindFirstChild("GameMenus")
assert(gui, "StarterGui.GameMenus not found")

for _, piece in gui:GetDescendants() do
	local tile = piece:GetAttribute("Studs")
	if tile then
		local old = piece:FindFirstChild("Studs")
		if old then old:Destroy() end
		local t = Instance.new("ImageLabel")
		t.Name = "Studs"
		t.Image = AssetIds.Theme.Studs
		t.BackgroundTransparency = 1
		t.ScaleType = Enum.ScaleType.Tile
		t.TileSize = UDim2.fromOffset(tile, tile)
		t.ImageTransparency = 0.5
		t.Size = UDim2.fromScale(1, 1)
		t.ZIndex = piece.ZIndex
		t.Active = false
		local corner = piece:FindFirstChildOfClass("UICorner")
		if corner then corner:Clone().Parent = t end
		t.Parent = piece
	end
end

if rec then CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit) end
print("Studs texture added")
