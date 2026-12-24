--[[
	XPCurve  -  ModuleScript
	Shared level-up math so units and items behave identically.

	xpForLevel(level)    -> xp needed to go from `level` to `level + 1`
	add(level, xp, maxLevel, amount) -> new level, new xp
	    The server levels units with it and the Upgrade menu previews with it, so the
	    level shown before feeding is always the level you get.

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

function XPCurve.add(level, xp, maxLevel, amount)
	xp += amount
	while level < maxLevel and xp >= XPCurve.xpForLevel(level) do
		xp -= XPCurve.xpForLevel(level)
		level += 1
	end
	return level, xp
end

return XPCurve
