--[[
	Build  -  creates the whole GameMenus ScreenGui  (UI BUILDER ONLY)

	Run by tools/UIBuilder/dev/tool.py (gen). Each Layout module adds its part of the
	screen plus the templates its menu clones at runtime (Templates frame,
	hidden).
]]

local Build = {}

local ORDER = {
	"HUD", "Toasts", "Inventory", "Summon", "Daily", "Quest", "Play", "Party",
	"Teleport", "Passives", "Inspect", "SummonReveal", "NpcDialogue",
}

function Build.build(env)
	local S = require(script.Parent.Style)
	local screen = S.new("ScreenGui", {
		Name = "GameMenus",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 10,
	}, env.parent)

	local templates = S.frame(screen, "Templates", { Visible = false, ZIndex = 1 })

	local layouts = script.Parent:WaitForChild("Layout")
	for _, name in ipairs(ORDER) do
		local mod = layouts:FindFirstChild(name)
		if mod then
			require(mod).build(S, screen, templates, env)
		end
	end
	return screen
end

return Build
