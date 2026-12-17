-- Keeps the engine off while the server says so. Only the driver's own game can.
--
-- The platform has one hold on the engine for all resources: the last to ask has it, and
-- when that one lets go, nobody has. So it is asked for on every frame (that costs
-- nothing): whoever else lets go, ours is back at once. And we never ask for "on", which
-- would start an engine that another resource keeps off.

local able = type(car) == "table" and type(car.engine) == "function"
local held = false

local function let_go()
	if held then
		held = false
		car.engine() -- only our own hold: the engine stays off, but they may start it
	end
end

net.on("xel_fuel:hold", function(on_)
	if not able then
		if on_ then
			net.emit("xel_fuel:old")
		end
	elseif on_ == true then
		held = true
	else
		let_go()
	end
end)

on("tick", function()
	-- False: they left the seat. The next car may be anyone's, and the server says it
	-- again every second if it has to.
	if held and not car.engine(false) then
		let_go()
	end
end)
