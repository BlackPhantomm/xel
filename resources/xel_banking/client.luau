-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The game's own cash machines (Config.gameAtms): XEL's prompt at the one the player stands at, and the key asks the
-- server for the cash machine menu. The server checks where they stand. Games without `atm.near` do nothing here.

local able = type(atm) == "table" and type(atm.near) == "function"
local found = nil -- the machine their game sees within reach, {x, y, z}
local asking = false

local function text(): string
	local ok, lang = pcall(XEL.language, Config.locale) -- the server's language, once the core has answered
	local words = ok and Config.text[lang] or Config.text.en
	return words.atmPrompt or Config.text.en.atmPrompt
end

local function stop()
	found = nil
	if asking then
		asking = false
		call("xel_core", "prompt", "xel_banking", false)
	end
end

-- atm.near asks the game three times: a few times a second, not every frame.
set_interval(250, function()
	if not Config.gameAtms or not able or not XEL.isLoaded() then
		return stop()
	end
	local ok, machine = pcall(atm.near, 1.5)
	if ok and type(machine) == "table" and tonumber(machine.x) then
		found = machine
	else
		stop()
	end
end)

-- The prompt is said again every frame while they stand there, and tells whether the key was pressed.
on("tick", function()
	if not found then
		return
	end
	asking = true
	if call("xel_core", "prompt", "xel_banking", text()) == true then
		net.emit("xel_banking:atm", found.x, found.y, found.z)
	end
end)
