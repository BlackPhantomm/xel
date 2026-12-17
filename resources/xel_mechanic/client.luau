-- Two halves. At the wheel: only the game of whoever drives a car can read and change its parts, so the server
-- asks it, and it says what is really on the car afterwards. In the mechanic's hands: the job sheet, which shows
-- what the server says and sends back what was pressed. Nothing is decided here.

local tools = type(car) == "table" and type(car.fit) == "function" and type(car.looks) == "function"
local turn = 0 -- goes up with each order, so that an old one stops trying

local function plain(hash: any): string
	return (tostring(hash):lower():gsub("^0x", ""):gsub("^0+(%x)", "%1"))
end

-- The slots of `parts` that don't have their part; nil when the car can't be read.
local function missing(parts)
	local looks = car.looks()
	if not looks then
		return nil
	end
	local worn = {}
	for _, pair in looks.parts do
		worn[plain(pair[1])] = plain(pair[2])
	end
	local out = {}
	for _, pair in parts do
		if worn[pair[1]] ~= pair[2] then
			table.insert(out, pair[1])
		end
	end
	return out
end

-- Waits. "ok" and the slots that didn't take theirs, or why not.
local function fit(kit: string, parts): (string, any)
	local ok, why = car.fit({ kit = kit, parts = parts })
	if not ok then
		return type(why) == "string" and why:find("Stop the car", 1, true) and "moving" or "cant", nil
	end
	-- The game does it in the next frames, and doesn't say.
	local left
	for _ = 1, 25 do
		XEL.wait(100)
		left = missing(parts)
		if left and #left == 0 then
			break
		end
	end
	return left and "ok" or "cant", left
end

net.on("xel_mechanic:car", function(id, order)
	if type(order) ~= "table" then
		return
	end
	turn += 1
	XEL.thread(function()
		if not tools then
			return net.emit("xel_mechanic:done", id, "old")
		end
		local state = car.health()
		if not state then
			return net.emit("xel_mechanic:done", id, "noCar")
		elseif order.what == "read" then
			return net.emit("xel_mechanic:done", id, "ok", { looks = car.looks(), body = state.body, broken = state.parts })
		end
		local said, left = fit(order.kit, order.parts)
		net.emit("xel_mechanic:done", id, said, left)
	end)
end)

-- The car's own parts again. If it rolls, as soon as it stands; no more once they are out of it.
net.on("xel_mechanic:back", function(order)
	if not tools or type(order) ~= "table" then
		return
	end
	turn += 1
	local mine, model = turn, car.model()
	XEL.thread(function()
		for _ = 1, 900 do
			if turn ~= mine or not model or car.model() ~= model then
				return
			end
			local said, left = fit(order.kit, order.parts)
			if said == "ok" and #left == 0 then
				return
			end
			XEL.wait(700)
		end
	end)
end)

---------------------------------------------------------------------------
-- The job sheet
---------------------------------------------------------------------------

local can_page = type(SendNUIMessage) == "function" and type(SetNuiFocus) == "function"
local open = false
local PAD = { "a", "b", "x", "y", "up", "down", "left", "right", "lb", "rb" }

-- The buttons the sheet uses don't reach the game meanwhile.
local function keep_pad(on_: boolean)
	if type(input.hide_pad) == "function" then
		for _, name in PAD do
			pcall(input.hide_pad, name, on_)
		end
	end
end

local function fold()
	if open then
		open = false
		SetNuiFocus(false, false)
		keep_pad(false)
	end
	if can_page then
		SendNUIMessage({ close = true })
	end
end

net.on("xel_mechanic:page", function(message)
	if not can_page then
		return
	elseif type(message) ~= "table" then
		return fold()
	elseif not open and not message.sheet then
		return -- folded: what changed is there when it is opened again
	end
	SendNUIMessage(message)
	if not open then
		open = true
		SetNuiFocus(true, true)
		keep_pad(true)
	end
end)

if can_page then
	RegisterNUICallback("do", function(d, cb)
		cb({ ok = true })
		if type(d) ~= "table" then
			return
		elseif d.what == "fold" then
			return fold()
		end
		net.emit("xel_mechanic:do", d.id, d.what, d.a, d.b)
	end)
	-- Only with a page that really runs.
	RegisterNUICallback("ready", function(_, cb)
		cb({ ok = true })
		net.emit("xel_mechanic:ready")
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
	-- Lost to the console or to another window while they work.
	set_interval(700, function()
		if open and type(IsNuiFocused) == "function" and not IsNuiFocused() and not (type(input.overlay_busy) == "function" and input.overlay_busy()) then
			SetNuiFocus(true, true)
		end
	end)
end

on("resource_stopping", function()
	if open then
		SetNuiFocus(false, false)
		keep_pad(false)
	end
end)
XEL.on("playerUnloaded", fold)
on("resource_started", function()
	if can_page then
		SendNUIMessage({ close = true }) -- makes the page
	end
end)
