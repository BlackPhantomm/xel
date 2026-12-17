-- Shows the next check point, sits them in the test vehicle, and says when it takes a knock. The rest is
-- decided by the server, from where it sees them.

local can_map = type(map) == "table" and type(map.marks) == "function"
local can_mark = type(marker) == "table" and type(marker.set) == "function" and type(marker.clear) == "function"
local dent, body = nil, nil -- how much lost at once is a knock; the body a moment ago

local function show(spot)
	if can_mark then
		marker.clear("check")
		if spot then
			-- Where someone stood: the ground is a metre lower.
			pcall(marker.set, "check", { x = spot.x, y = spot.y, z = spot.z - 0.95, scale = 5 })
		end
	end
	if can_map then
		local cut = spot and utf8.offset(spot.label, 33) -- 32 characters at most
		pcall(map.marks, spot and { { x = spot.x, y = spot.y, z = spot.z, kind = "next", label = spot.label:sub(1, cut and cut - 1 or -1) } } or {})
	end
end

net.on("xel_school:spot", function(spot)
	show(type(spot) == "table" and spot or nil)
end)

-- A test begins (the vehicle, what counts as a knock) or ends (nothing).
net.on("xel_school:test", function(object, limit)
	dent, body = tonumber(limit), nil
	if not object then
		dent = nil
		return show(nil)
	end
	if type(seat) == "table" and type(seat.put) == "function" then
		pcall(seat.put, object, -1, 20)
	end
end)

set_interval(1000, function()
	if not dent or type(car) ~= "table" or type(car.health) ~= "function" then
		return
	end
	local state = car.health()
	if state and body and body - state.body >= dent then
		net.emit("xel_school:knock")
	end
	body = state and state.body or nil
end)

XEL.on("playerUnloaded", function()
	dent = nil
	show(nil)
end)

on("resource_started", function()
	net.emit("xel_school:hello", can_map or can_mark)
end)
