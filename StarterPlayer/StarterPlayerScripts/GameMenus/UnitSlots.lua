--[[
	UnitSlots  -  ModuleScript
	Shared registry for the 3 HUD unit slots.

	API:
		init(n)
		get(i)         -> item | nil
		getAll()       -> array
		set(i, item)   -> assigns; clears any previous slot that held the same item
		clear(i)
		getSlotOf(item)-> index | nil
		setPending(i)  -> highlights slot i in the HUD
		getPending()   -> index | nil
		clearPending()
		onChanged(fn)  -> connection
]]

local UnitSlots = {}

local NUM_SLOTS = 3
local slots = {}
local pending = nil
local listeners = {}

local function fireChanged()
	for _, fn in ipairs(listeners) do
		task.spawn(fn)
	end
end

function UnitSlots.init(num)
	NUM_SLOTS = num or NUM_SLOTS
	slots = {}
	for i = 1, NUM_SLOTS do slots[i] = nil end
	pending = nil
end

function UnitSlots.get(slotIndex)
	return slots[slotIndex]
end

function UnitSlots.getAll()
	local out = {}
	for i = 1, NUM_SLOTS do out[i] = slots[i] end
	return out
end

function UnitSlots.set(slotIndex, item)
	-- if this item is already in another slot, clear that one first
	for i = 1, NUM_SLOTS do
		if i ~= slotIndex and slots[i] == item then
			slots[i] = nil
		end
	end
	slots[slotIndex] = item
	fireChanged()
end

function UnitSlots.clear(slotIndex)
	slots[slotIndex] = nil
	fireChanged()
end

function UnitSlots.getSlotOf(item)
	for i = 1, NUM_SLOTS do
		if slots[i] == item then return i end
	end
	return nil
end

function UnitSlots.getNumSlots()
	return NUM_SLOTS
end

function UnitSlots.setPending(slotIndex)
	pending = slotIndex
	fireChanged()
end

function UnitSlots.getPending()
	return pending
end

function UnitSlots.clearPending()
	pending = nil
	fireChanged()
end

function UnitSlots.onChanged(fn)
	table.insert(listeners, fn)
	return function()
		for i, existing in ipairs(listeners) do
			if existing == fn then
				table.remove(listeners, i)
				break
			end
		end
	end
end

return UnitSlots
