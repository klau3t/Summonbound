local TeleportMenu = {}

function TeleportMenu.build(ctx)
	local theme = ctx.theme
	local C = theme.Colors
	local player = ctx.player
	local content = ctx.manager.createMenu(ctx.screen, theme, "Teleport", "WARP", 0.95)
	local list = theme.scroller(content, { Size = UDim2.fromScale(1, 1) })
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

	for i, dest in ipairs(destinations) do
		local b = theme.button(list, "▶  " .. string.upper(tostring(dest.Name or "Unnamed")), {
			Size = UDim2.new(1, 0, 0, 62),
			LayoutOrder = i,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = C.Panel2,
		}, 24)
		b.Activated:Connect(function() teleportTo(dest) end)
	end
	if #destinations == 0 then
		theme.label(list, "No teleport locations configured", {
			Size = UDim2.new(1, 0, 0, 40),
			TextColor3 = C.SubText,
		}, 18)
	end
end

return TeleportMenu
