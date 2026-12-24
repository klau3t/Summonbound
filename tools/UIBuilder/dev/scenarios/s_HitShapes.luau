-- Hit shapes: inside, outside and right on the edge of each one.
local s = SERVER("job")
local Shapes = s.module("HitShapes")
local function at(x, z, y) return { X = x, Y = y or 0, Z = z } end
local function test(name, shape, inside, edge, outside)
	for what, points in pairs({ inside = inside, edge = edge }) do
		for i, p in ipairs(points) do CHECK(Shapes.contains(shape, p), name .. " hits " .. what .. " " .. i) end
	end
	for i, p in ipairs(outside) do CHECK(not Shapes.contains(shape, p), name .. " misses outside " .. i) end
end

test("circle", { Kind = "Circle", Center = at(10, 10), Radius = 5 },
	{ at(10, 10), at(12, 8), at(10, 14.9, 30) }, { at(15, 10), at(13, 14), at(10, 5) }, { at(15.01, 10), at(14, 14), at(-10, -10) })

-- looks along +X, 45 degrees to each side; the direction's length doesn't matter
test("cone", { Kind = "Cone", Origin = at(0, 0), Direction = at(7, 0), Range = 10, Angle = 90 },
	{ at(5, 0), at(5, 4), at(5, -4) }, { at(10, 0), at(4, 4), at(4, -4), at(0, 0) }, { at(10.01, 0), at(4, 4.01), at(-1, 0), at(0, 5) })
test("wide cone", { Kind = "Cone", Origin = at(3, 3), Direction = at(1, 1), Range = 5, Angle = 360 },
	{ at(0, 3), at(6, 3) }, { at(3, 8), at(3, -2) }, { at(3, 8.01) })

-- along +Z from (2, 0)
test("line", { Kind = "Line", Origin = at(2, 0), Direction = at(0, 3), Length = 20, Width = 4 },
	{ at(2, 10), at(3, 1) }, { at(2, 20), at(4, 10), at(0, 10), at(2, 0) }, { at(2, 20.01), at(4.01, 10), at(2, -0.01) })
test("slanted line", { Kind = "Line", Origin = at(0, 0), Direction = at(1, 1), Length = 10, Width = 2 },
	{ at(5, 5) }, { at(10 / math.sqrt(2), 10 / math.sqrt(2)) }, { at(5, 7), at(7.2, 7.2) })
test("full area", { Kind = "Area" }, { at(0, 0), at(1e6, -1e6) }, {}, {})

local a, b, c = { Position = at(1, 0) }, { Position = at(50, 0) }, { Position = at(0, 2) }
local hit = Shapes.find({ Kind = "Circle", Center = at(0, 0), Radius = 3 }, { a, b, c })
CHECK(#hit == 2 and hit[1] == a and hit[2] == c, "find gives only those it hits")
CHECK(#Shapes.find({ Kind = "Area" }, {}) == 0, "nobody there")
CHECK(not Shapes.contains({ Kind = "Line", Origin = at(0, 0), Direction = at(0, 0), Length = 5, Width = 5 }, at(0, 0)), "no direction, no hit")
REPORT()
