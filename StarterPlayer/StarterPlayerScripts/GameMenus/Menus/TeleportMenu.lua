--[[
	TeleportMenu  -  ModuleScript  (GameMenus/Menus)

	Makes StarterGui > GameMenus > TeleportMenu (WARP) work (the look lives there).
	  Content/List    one copy of Templates/WarpRow per MenuConfig.Teleports entry
	A place either moves you to a Part in Workspace or opens a menu.
]]

local TeleportMenu = {}

function TeleportMenu.build(ctx)
	local UI = ctx.ui
	local content = ctx.manager.bind(UI, "Teleport")
	local list = UI.get("List", content)
	UI.fitGrid(list, { 1, 132 / 836 }, { 1, 70 / 392 })

	local function go(place)
		if place.Menu then
			ctx.manager.open(place.Menu)
			return
		end
		local character = ctx.player.Character
		local target = workspace:FindFirstChild(place.Part, true)
		if not character then return end
		if not (target and target:IsA("PVInstance")) then
			ctx.notify("You can't warp there right now")
			return
		end
		character:PivotTo(target:GetPivot() + Vector3.new(0, 4, 0))
		ctx.manager.close()
	end

	for i, place in ipairs(ctx.config.Teleports) do
		local row = UI.clone("WarpRow", list, { Name = place.Name, LayoutOrder = i })
		UI.setText(row, string.upper(place.Name))
		UI.setLook(row, place.Name)
		row.Activated:Connect(function() go(place) end)
	end
end

return TeleportMenu
