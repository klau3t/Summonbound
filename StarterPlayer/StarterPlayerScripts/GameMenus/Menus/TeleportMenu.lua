--[[
	TeleportMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > TeleportMenu work (the look lives there).
	  Content/List    one copy of Templates/ListButton per MenuConfig.Teleports entry
	  Content/Empty   shown when nothing is configured
]]

local TeleportMenu = {}

function TeleportMenu.build(ctx)
	local UI = ctx.ui
	local player = ctx.player
	local content = ctx.manager.bind(UI, "Teleport")
	local list = UI.get("List", content)
	local destinations = ctx.asTable(ctx.config.Teleports)

	local function teleportTo(dest)
		local dname = tostring(dest.Name or "location")
		ctx.fireRemote("Teleport", dname)
		local char = player.Character
		if not char then ctx.notify("Character not loaded"); return end

		local target
		if typeof(dest.Position) == "Vector3" then
			target = CFrame.new(dest.Position)
		else
			local folder = workspace:FindFirstChild(ctx.config.TeleportFolder or "TeleportPoints")
			local part = folder and dest.Part and folder:FindFirstChild(dest.Part)
			if part and part:IsA("BasePart") then
				target = part.CFrame + Vector3.new(0, 4, 0)
			end
		end

		if target then
			char:PivotTo(target)
			ctx.notify("Warped to  " .. dname)
			ctx.manager.close()
		else
			ctx.notify("No Part/Position set for '" .. dname .. "'")
		end
	end

	UI.clearList(list)
	for i, dest in ipairs(destinations) do
		local b = UI.clone("ListButton", list, { LayoutOrder = i })
		UI.setText(b, "▶  " .. string.upper(tostring(dest.Name or "Unnamed")))
		b.Activated:Connect(function() teleportTo(dest) end)
	end
	UI.get("Empty", content).Visible = #destinations == 0
end

return TeleportMenu
