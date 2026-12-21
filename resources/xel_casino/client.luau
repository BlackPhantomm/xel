-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The screen of the casino. It shows what the server says and sends back what was pressed: nothing is
-- decided here, and what is drawn is known here when the table shows it.

local can_page = type(SendNUIMessage) == "function" and type(SetNuiFocus) == "function"
if not can_page then
	return
end
local open = false
local PAD = { "a", "b", "x", "y", "up", "down", "left", "right", "lb", "rb" }

-- XEL's own HUD and prompts are away meanwhile. Said again every second: it ends by itself should this stop.
local function screen(on_: boolean)
	if type(call) == "function" then
		call("xel_core", "clearScreen", "xel_casino", on_)
	end
end
set_interval(1000, function()
	if open then
		screen(true)
	end
end)

local function keep_pad(on_: boolean)
	if type(input.hide_pad) == "function" then
		for _, name in PAD do
			pcall(input.hide_pad, name, on_)
		end
	end
end

local function close()
	if open then
		open = false
		screen(false)
		SetNuiFocus(false, false)
		keep_pad(false)
	end
	SendNUIMessage({ close = true })
end

net.on("xel_casino:page", function(message)
	if type(message) ~= "table" then
		return close()
	elseif not open and not message.open then
		return
	end
	SendNUIMessage(message)
	if not open then
		open = true
		screen(true)
		SetNuiFocus(true, true)
		keep_pad(true)
	end
end)

RegisterNUICallback("do", function(d, cb)
	cb({ ok = true })
	if type(d) ~= "table" then
		return
	end
	net.emit("xel_casino:do", d.id, d.what, d.a, d.b)
	if d.what == "leave" then
		close()
	end
end)
-- Only with a page that really runs.
RegisterNUICallback("ready", function(_, cb)
	cb({ ok = true })
	net.emit("xel_casino:ready")
end)

on("tick", function()
	if open and type(input.pad_pressed) == "function" then
		for _, name in PAD do
			if input.pad_pressed(name) then
				SendNUIMessage({ pad = name })
			end
		end
	end
end)
-- Lost to the console or to another window while they play.
set_interval(700, function()
	if open and type(IsNuiFocused) == "function" and not IsNuiFocused() and not (type(input.overlay_busy) == "function" and input.overlay_busy()) then
		SetNuiFocus(true, true)
	end
end)

on("resource_stopping", function()
	if open then
		screen(false)
		SetNuiFocus(false, false)
		keep_pad(false)
	end
end)
XEL.on("playerUnloaded", close)
on("resource_started", function()
	SendNUIMessage({ close = true }) -- makes the page
end)
