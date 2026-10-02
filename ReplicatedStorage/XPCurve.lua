--[[
	XPCurve  -  ModuleScript
	Shared level-up math so units and items behave identically.

	xpForLevel(level)    -> xp needed to go from `level` to `level + 1`
	xpForNextLevel(...)  -> same, but takes a per-object override into account

	Default curve is quadratic:  base + growth * level^exponent
	Feel free to tune BASE, GROWTH, EXPONENT below.
]]

local XPCurve = {}

XPCurve.BASE = 100
XPCurve.GROWTH = 25
XPCurve.EXPONENT = 1.5

-- xp required to go from `level` to `level + 1`
function XPCurve.xpForLevel(level)
	level = math.max(0, math.floor(level or 0))
	return math.floor(XPCurve.BASE + XPCurve.GROWTH * (level ^ XPCurve.EXPONENT))
end

return XPCurve
