-- Name above heads: works with no title or level, follows the attributes, and comes back
-- on a new character.
local s = SERVER("job")
s.run("NameplateServer")
local p = s.join(7)
local function character()
	local c = Instance.new("Model")
	for name, class in pairs({ Head = "Part", Humanoid = "Humanoid" }) do
		local i = Instance.new(class)
		i.Name = name
		i.Parent = c
	end
	p.Character = c
	MOCK.fire(p.CharacterAdded, c)
	PASS_TIME(1)
	return c.Head:FindFirstChild("Nameplate"), c.Humanoid
end
local plate, humanoid = character()
CHECK(plate and plate.Row.PlayerName.Text == "player7", "shows the name")
CHECK(not plate.Title.Visible and not plate.Row.Level.Visible, "hides title and level when there are none")
CHECK(humanoid.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None, "Roblox's own name is hidden")

p:SetAttribute("Title", "Legend Hunter")
p:SetAttribute("Level", 34)
PASS_TIME(1)
CHECK(plate.Title.Visible and plate.Title.Text == "Legend Hunter" and plate.Row.Level.Text == "Lv 34", "follows the attributes")
p:SetAttribute("Title", 5)
PASS_TIME(1)
CHECK(not plate.Title.Visible, "ignores a title that isn't text")

local again = character()
CHECK(again and again ~= plate and again.Row.Level.Text == "Lv 34", "a new character gets one too")
REPORT()
