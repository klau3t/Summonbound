--[[
	HitShapes  -  ModuleScript  (ServerStorage)

	Who does a move hit? Plain math on positions. Exactly on the edge counts as a hit.

	    { Kind = "Circle", Center = position, Radius = 10 }
	    { Kind = "Cone",   Origin = position, Direction = vector, Range = 12, Angle = 90 }  whole angle, degrees
	    { Kind = "Line",   Origin = position, Direction = vector, Length = 30, Width = 4 }
	    { Kind = "Area" }                                                                   everyone

	    HitShapes.contains(shape, position)  --> true / false
	    HitShapes.find(shape, targets)       --> the targets it hits, each { Position = ... }

	shortcut: looks from above and ignores height, change it when fights have floors or fliers.
]]

local HitShapes = {}

local EDGE = 1e-4 -- studs, so rounding never misses somebody right on the edge

-- how far a point is in front of the origin, and to the side
local function along(shape, position)
	local dx, dz = shape.Direction.X, shape.Direction.Z
	local length = math.sqrt(dx * dx + dz * dz)
	if length == 0 then return nil end
	local x, z = position.X - shape.Origin.X, position.Z - shape.Origin.Z
	return (x * dx + z * dz) / length, math.abs(x * dz - z * dx) / length
end

local contains = {}

function contains.Circle(shape, position)
	local x, z = position.X - shape.Center.X, position.Z - shape.Center.Z
	return math.sqrt(x * x + z * z) <= shape.Radius + EDGE
end

function contains.Cone(shape, position)
	local front, side = along(shape, position)
	if not front then return false end
	local distance = math.sqrt(front * front + side * side)
	if distance > shape.Range + EDGE then return false end
	-- the last part turns the edge from studs into an angle
	return math.atan2(side, front) <= math.rad(shape.Angle / 2) + EDGE / math.max(distance, EDGE)
end

function contains.Line(shape, position)
	local front, side = along(shape, position)
	return front ~= nil and front >= -EDGE and front <= shape.Length + EDGE and side <= shape.Width / 2 + EDGE
end

function contains.Area()
	return true
end

function HitShapes.contains(shape, position)
	return contains[shape.Kind](shape, position)
end

function HitShapes.find(shape, targets)
	local hit = {}
	for _, target in ipairs(targets) do
		if HitShapes.contains(shape, target.Position) then table.insert(hit, target) end
	end
	return hit
end

return HitShapes
