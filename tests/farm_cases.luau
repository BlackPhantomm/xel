-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- xel_farm in the game: the marks on the ground at the points of a round, one a point.
local passed, failed = 0, 0
local function case(name, fn)
	local ok, why = pcall(fn)
	if ok then passed += 1 HOST.print("ok    farm: " .. name) else failed += 1 HOST.print("FAIL  farm: " .. name .. "\n      " .. tostring(why)) end
end
local function eq(a, b, what)
	if a ~= b then error(`{what or "value"}: {tostring(a)} instead of {tostring(b)}`, 2) end
end
local labels = nil
function call(to, name, owner, value)
	if to == "xel_core" and name == "worldLabels" then
		labels = value
		return true
	end
	return to == "xel_core" and name == "task"
end

LOAD()
emit("resource_started", "xel_farm")

local function marks(): number
	local n = 0
	for _ in HOST.marker do n += 1 end
	return n
end
local function round(spots)
	HOST.server("xel_farm:state", { title = "Night watch", text = "Check the door", prompt = "Check", reach = 2.5, spots = spots, mark = {} })
	HOST.wait(1.1)
end

case("two points a hand apart are one mark, on whichever side of a half metre they fall", function()
	HOST.pos = { x = 0, y = 0, z = 10 }
	round({ { 10.24, 0, 10 }, { 10.26, 0, 10 } })
	eq(marks(), 1, "marks")
	eq(#labels, 1, "names")
	-- Walking round them keeps the same mark: no new one made in place of it.
	local id = next(HOST.marker)
	HOST.pos = { x = 20, y = 0, z = 10 }
	HOST.wait(1.1)
	eq(next(HOST.marker), id, "the mark")
end)

case("a point where a place of the map has its mark: none of ours there, whichever point is the nearest", function()
	HOST.pos = { x = 0, y = 0, z = 10 }
	-- The nearer one would have a mark; the other stands on a place that has its own.
	round({ { 10.1, 0, 10, "A door" }, { 10.3, 0, 10, "The start", false } })
	eq(marks(), 0, "marks")
	eq(#labels, 1, "names")
	eq(labels[1].text, "A door / The start", "the name")
	round({ { 10, 0, 10 }, { 30, 0, 10 } })
	eq(marks(), 2, "two points apart")
	HOST.server("xel_farm:state", false)
	HOST.wait(1.1)
	eq(marks(), 0, "after the round")
end)

HOST.print(`\n{passed} passed, {failed} failed`)
