--[[
	PlaceConfig  -  ModuleScript  (ReplicatedStorage)

	Other places (worlds) of this experience you can travel to.
	Not related to the Teleport menu: that moves you inside this place,
	this one sends you to a DIFFERENT place.

	SETUP
	  1. Create the place: File > Publish to Roblox As... > your experience >
	     Create new place. Copy its Place ID (Creator Hub > Places).
	  2. Add it below. The key (e.g. "Dungeon") is also the name of the Part
	     in Workspace/PlaceDoors that sends players there.
	  3. In Workspace make a Folder "PlaceDoors" and put an anchored Part named
	     like the key inside it. Players get a "Travel" prompt on it.
	  Do the same in the new place so players can come back (key "Lobby"
	  with the Place ID of the main place).

	Fields: PlaceId (number), Prompt (button text), Hint (small text under it)
]]

return {
	DoorFolder = "PlaceDoors",
	MaxDistance = 12,

	Places = {
		-- Dungeon = { PlaceId = 0, Prompt = "Travel", Hint = "Dungeon" },
	},
}
