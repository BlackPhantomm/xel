-- The only one who can repair a car is the game of its driver. The server asks, this does
-- it and says how it went. The answer is a word the server knows.

local able = type(car) == "table" and type(car.repair) == "function" and type(car.health) == "function"

net.on("xel_repair:do", function(id, action)
	local said = "cant"
	if not able then
		said = "old"
	else
		local state = car.health()
		if not state then
			said = "noCar" -- on foot, or it is a wreck
		elseif action == "look" then
			said = if state.body >= 0.999 and state.parts == 0 then "whole" else "ok"
		elseif action == "repair" then
			local ok, why = car.repair()
			if ok then
				said = "ok"
			elseif type(why) == "string" and why:find("not damaged", 1, true) then
				said = "whole"
			elseif type(why) == "string" and why:find("Stop the car", 1, true) then
				said = "moving"
			end
		end
	end
	net.emit("xel_repair:done", id, said)
end)
