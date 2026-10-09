--[[
	AnimationConfig  -  ModuleScript  (ReplicatedStorage)

	Custom character animations. Put the asset id you got from
	"Save to Roblox" (or the Blender add-on export) here.
	Leave an id as "" to keep Roblox's default animation.

	The animation must be owned by the same user/group that owns the game,
	or Roblox won't play it.
]]

return {
	WalkAnimationId = "",   -- e.g. "rbxassetid://1234567890"
	RunAnimationId  = "",   -- "" = use the walk animation for running too
}
