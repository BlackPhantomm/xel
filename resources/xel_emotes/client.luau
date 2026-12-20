-- Plays the gesture the server names, on the player's own character. Walking ends it.

local keys = { menu = "", stop = "" }
local able = type(anim) == "table" and type(anim.play) == "function"
local playing = false

net.on("xel_emotes:keys", function(k)
	if type(k) == "table" then
		keys = k
	end
end)

-- ms: for what is done one time, such as a wave; without it, again and again until something ends it.
net.on("xel_emotes:play", function(dict, clip, ms)
	if not able then
		return net.emit("xel_emotes:hello", false)
	end
	if type(dict) == "string" and type(clip) == "string" then
		local once = type(ms) == "number"
		anim.play(dict, clip, { mode = if once then "once" else "loop", duration = if once then ms else nil, cancel_on_move = true })
		playing = true
	end
end)

-- The server hears when it is over, however it ended.
set_interval(250, function()
	if playing and not anim.playing() then
		playing = false
		net.emit("xel_emotes:ended")
	end
end)

net.on("xel_emotes:stop", function()
	if able then
		anim.stop()
	end
end)

local function struck(key: any): boolean
	return type(key) == "string" and key ~= "" and input.has_key(key) and input.pressed(key)
end

on("tick", function()
	if not XEL.isLoaded() or input.overlay_busy() then
		return
	end
	if able and struck(keys.stop) and anim.playing() then
		anim.stop()
	elseif struck(keys.menu) then
		net.emit("xel_emotes:menu")
	end
end)

on("resource_started", function()
	net.emit("xel_emotes:hello", true)
end)
