--[[
	NameplateServer  -  Script  (ServerScriptService)

	Title, name and level above every player's head, instead of Roblox's own name tag.
	Reads these player attributes, set by the server, and hides what isn't set:
	    Title   text
	    Level   number
	Nothing sets them yet: titles and player levels come later.
]]

local Players = game:GetService("Players")

local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local PINK, YELLOW, WHITE = Color3.fromRGB(255, 150, 220), Color3.fromRGB(255, 216, 60), Color3.new(1, 1, 1)
local MAX_DISTANCE = 80 -- studs

local function label(parent, name, color, size, order)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromOffset(0, size + 4)
	l.FontFace = FONT
	l.TextSize = size
	l.TextColor3 = color
	l.LayoutOrder = order
	l.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = l
	return l
end

local function list(parent, direction, padding)
	local l = Instance.new("UIListLayout")
	l.FillDirection = direction
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Bottom
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, padding)
	l.Parent = parent
end

local function refresh(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local plate = head and head:FindFirstChild("Nameplate")
	if not plate then return end
	local title, level = player:GetAttribute("Title"), player:GetAttribute("Level")
	plate.Title.Visible = type(title) == "string" and title ~= ""
	plate.Title.Text = plate.Title.Visible and title or ""
	plate.Row.PlayerName.Text = player.DisplayName
	plate.Row.Level.Visible = type(level) == "number"
	plate.Row.Level.Text = plate.Row.Level.Visible and "Lv " .. math.floor(level) or ""
end

local function addPlate(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local head = character:WaitForChild("Head", 10)
	if not (humanoid and head) or head:FindFirstChild("Nameplate") then return end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local plate = Instance.new("BillboardGui")
	plate.Name = "Nameplate"
	plate.Size = UDim2.fromOffset(300, 56)
	plate.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	plate.MaxDistance = MAX_DISTANCE
	list(plate, Enum.FillDirection.Vertical, 0)
	label(plate, "Title", PINK, 18, 1)
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 26)
	row.LayoutOrder = 2
	row.Parent = plate
	list(row, Enum.FillDirection.Horizontal, 6)
	label(row, "PlayerName", WHITE, 22, 1)
	label(row, "Level", YELLOW, 22, 2)
	plate.Parent = head
	refresh(player)
end

local function onPlayer(player)
	-- also fires when a player turns into their unit (UnitMorphServer)
	player.CharacterAdded:Connect(function(character) addPlate(player, character) end)
	for _, name in ipairs({ "Title", "Level" }) do
		player:GetAttributeChangedSignal(name):Connect(function() refresh(player) end)
	end
	if player.Character then addPlate(player, player.Character) end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(onPlayer, player) end
