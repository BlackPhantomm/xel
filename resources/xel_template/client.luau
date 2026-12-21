-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The half that runs in each player's game. Keep it for what only the game can do:
-- keys, sounds, drawing. Anyone can change what runs here, so it never decides
-- anything: it asks, and the server answers.

-- A command of the game itself. The platform calls this function, not XEL, so it can't
-- wait: XEL.thread makes a place where it can.
register_command("flyercount", function()
	XEL.thread(function()
		local line, reason = XEL.callback("count")
		XEL.notify(line or "No answer: " .. tostring(reason))
	end)
end, { help = "How many flyers were taken" })
