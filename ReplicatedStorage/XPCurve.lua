-- NOTE: reconstructed from the snippet in the original context document.
-- Compare with your real file; the formula is what matters.
local XPCurve = {}
XPCurve.BASE = 100
XPCurve.GROWTH = 25
XPCurve.EXPONENT = 1.5

function XPCurve.xpForLevel(level)
	level = math.max(0, math.floor(level or 0))
	return math.floor(XPCurve.BASE + XPCurve.GROWTH * (level ^ XPCurve.EXPONENT))
end

return XPCurve
