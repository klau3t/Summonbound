-- Input buffer: a press in the last 0.15 seconds of a move counts, an earlier one doesn't.
local s = SERVER("job")
local buffer = s.module("InputBuffer").new()
CHECK(s.module("CombatConfig").InputBuffer == 0.15, "0.15 seconds")
CHECK(buffer:press(1, 5), "nothing is going on: right away")

local function pressAt(before) -- seconds before the end of a move that ends at 11
	buffer:start(10, 1)
	CHECK(not buffer:press(2, 11 - before), "not during the move")
	CHECK(buffer:take(10.999) == nil, "nothing happens before the move ends")
	return buffer:take(11)
end
CHECK(pressAt(0.14) == 2 and pressAt(0.01) == 2, "just inside counts")
CHECK(pressAt(0.15) == 2, "exactly 0.15 counts")
CHECK(pressAt(0.16) == nil and pressAt(0.9) == nil, "just outside doesn't")

buffer:start(20, 1)
buffer:press(1, 20.9)
buffer:press("Dash", 20.95)
CHECK(buffer:take(21) == "Dash" and buffer:take(21) == nil, "the last press wins, and only once")
buffer:start(30, 1)
buffer:press(3, 30.95)
buffer:start(31, 1)
CHECK(buffer:take(32) == nil, "a new move forgets it")
REPORT()
