--[[
	RollPolicy  -  ModuleScript  (ServerStorage)

	May this player pay for random rolls (summons, traits)? Some regions and ages may
	not, and Roblox counts rolls paid with a currency that Robux can buy.

	RollPolicy.check(player)  -> true, or false and a reason: "restricted" or "policy_error".
	It YIELDS the first time, so call it before reading or charging any currency.
	A failed check counts as not allowed, and is asked again on the next roll.
]]

local PolicyService = game:GetService("PolicyService")

local RollPolicy = {}

local restricted = setmetatable({}, { __mode = "k" }) -- [player] = boolean, once known

function RollPolicy.check(player)
	if restricted[player] == nil then
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not ok or type(info) ~= "table" or type(info.ArePaidRandomItemsRestricted) ~= "boolean" then
			warn("[RollPolicy] Check failed for " .. player.Name .. ": " .. tostring(info))
			return false, "policy_error"
		end
		restricted[player] = info.ArePaidRandomItemsRestricted
	end
	if restricted[player] then
		return false, "restricted"
	end
	return true
end

return RollPolicy
