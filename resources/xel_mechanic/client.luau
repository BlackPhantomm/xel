-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Three things. At the wheel: only the game of whoever drives a car can read and change its parts, so the server asks it, and it
-- says what is really on the car afterwards. In the mechanic's hands: the job sheet, which shows what the server says and sends
-- back what was pressed. And the camera around the vehicle while the sheet is open. Nothing is decided here.

local tools = type(car) == "table" and type(car.fit) == "function" and type(car.looks) == "function"
local turn = 0 -- goes up with each order, so that an old one stops trying

local function plain(hash: any): string
	return (tostring(hash):lower():gsub("^0x", ""):gsub("^0+(%x)", "%1"))
end

local function mine()
	local self = me()
	return self and player(self.id) or nil
end

-- What the car wears now: part -> the spot it sits in. Nil when it can't be read.
local function worn()
	local looks = car.looks()
	if not looks then
		return nil
	end
	local out = {}
	for _, pair in looks.parts do
		out[plain(pair[2])] = plain(pair[1])
	end
	return out
end

-- Waits. "ok" and where each part sits, {{spot, part}}, or why not. A part that isn't in the list didn't take.
local function fit(order): (string, any)
	local ok, why = car.fit(#order.put > 0 and { kit = order.kit, parts = order.put } or {}, #order.off > 0 and order.off or nil)
	if not ok then
		return type(why) == "string" and why:find("Stop the car", 1, true) and "moving" or "cant", nil
	end
	-- The game does it in the next frames, and doesn't say.
	local on_, done
	for _ = 1, 25 do
		XEL.wait(100)
		on_, done = worn(), true
		for _, pair in order.put do
			done = done and on_ ~= nil and on_[pair[2]] ~= nil
		end
		for _, h in order.off do
			done = done and on_ ~= nil and on_[h] == nil
		end
		if done then
			break
		end
	end
	if not on_ then
		return "cant", nil
	end
	local found = {}
	for _, pair in order.put do
		if on_[pair[2]] then
			table.insert(found, { on_[pair[2]], pair[2] })
		end
	end
	return "ok", found, done
end

local function sound(order: any): boolean
	if type(order) ~= "table" then
		return false
	end
	order.put = type(order.put) == "table" and order.put or {}
	order.off = type(order.off) == "table" and order.off or {}
	return true
end

net.on("xel_mechanic:car", function(id, order)
	if not sound(order) then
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
			local p = mine()
			return net.emit("xel_mechanic:done", id, "ok", { looks = car.looks(), body = state.body, broken = state.parts, heading = p and p.heading })
		end
		local said, found = fit(order)
		net.emit("xel_mechanic:done", id, said, found)
	end)
end)

-- The car's own parts again. If it rolls, as soon as it stands; no more once they are out of it.
net.on("xel_mechanic:back", function(order)
	if not tools or not sound(order) then
		return
	end
	turn += 1
	local this, model = turn, car.model()
	XEL.thread(function()
		for _ = 1, 900 do
			if turn ~= this or not model or car.model() ~= model then
				return
			end
			local said, _, done = fit(order)
			if said == "ok" and done then
				return
			end
			XEL.wait(700)
		end
	end)
end)

-- The bonnet goes up, and down again only if it was this that opened it.
local raised = nil -- the vehicle
local function shut()
	if raised then
		pcall(car.door, raised, "hood", false)
		raised = nil
	end
end
net.on("xel_mechanic:hood", function(object, on_)
	if type(car) ~= "table" or type(car.door) ~= "function" or type(car.doors) ~= "function" or type(object) ~= "number" then
		return
	elseif on_ ~= true then
		return shut()
	elseif raised == object then
		return
	end
	shut()
	local open_ = car.doors(object)
	if open_ and not table.find(open_, "hood") and car.door(object, "hood", true) then
		raised = object
	end
end)

---------------------------------------------------------------------------
-- The camera
---------------------------------------------------------------------------

-- It goes around a point of the vehicle. yaw: from where, 0 in front of it, 90 on its left, 180 behind. up: how far above the
-- horizon, in degrees. far: metres. fov. ahead, side, high: where that point is from the middle of the vehicle, in metres.
local VIEWS = {
	front34 = { yaw = 38, up = 14, far = 6.2, fov = 45, ahead = 0.2, side = 0, high = 0 },
	front = { yaw = 14, up = 9, far = 5, fov = 42, ahead = 1, side = 0, high = -0.1 },
	engine = { yaw = 12, up = 30, far = 3.9, fov = 40, ahead = 1.5, side = 0, high = 0.15 },
	bonnet = { yaw = 20, up = 34, far = 4.6, fov = 42, ahead = 1.2, side = 0, high = 0.1 },
	side = { yaw = 90, up = 8, far = 6.4, fov = 45, ahead = 0, side = 0, high = -0.05 },
	wheel = { yaw = 68, up = 5, far = 3.6, fov = 38, ahead = 1.3, side = 0.6, high = -0.35 },
	rear34 = { yaw = 146, up = 14, far = 6.2, fov = 45, ahead = -0.2, side = 0, high = 0.05 },
	rear = { yaw = 170, up = 9, far = 5, fov = 42, ahead = -1, side = 0, high = -0.1 },
	roof = { yaw = 120, up = 38, far = 6, fov = 42, ahead = 0, side = 0, high = 0.3 },
	-- Behind the front seats looking at the dashboard, and from the dashboard looking back.
	inside = { yaw = 180, up = 9, far = 1.35, fov = 68, ahead = 0.75, side = 0, high = 0.12, close = true },
	seats = { yaw = 8, up = 12, far = 1.25, fov = 72, ahead = -0.55, side = 0, high = 0.05, close = true },
}
local can_look = type(camera) == "table" and type(camera.set) == "function"
local eye = nil -- {now, goal, spot, driver, at}: how it looks, and how it should
local AXES = { "yaw", "up", "far", "fov", "ahead", "side", "high" }

-- Where the vehicle is: whoever drives it sits a little left of its middle. Else where it was.
local function place_of(e)
	local p = e.driver and player(e.driver)
	if p and p.pos then
		e.spot = { x = p.pos.x, y = p.pos.y, z = p.pos.z, heading = p.heading or e.spot.heading }
	end
	return e.spot
end

local function aim(e)
	local s, v = place_of(e), e.now
	local h = math.rad(s.heading)
	local fx, fy = -math.sin(h), math.cos(h) -- ahead; its right is (fy, -fx)
	local ahead, right = v.ahead, 0.37 - v.side
	local x, y, z = s.x + fx * ahead + fy * right, s.y + fy * ahead - fx * right, s.z + v.high
	local a, up = h + math.rad(v.yaw), math.rad(v.up)
	local flat = v.far * math.cos(up)
	local dx, dy = -math.sin(a), math.cos(a)
	-- The free part of the screen is a little right of its middle.
	local aside = e.goal.close and 0 or 0.085 * 2 * v.far * math.tan(math.rad(v.fov / 2)) * 16 / 9
	local sx, sy = dy * aside, -dx * aside
	camera.set({ x = x + dx * flat + sx, y = y + dy * flat + sy, z = z + v.far * math.sin(up) }, { x = x + sx, y = y + sy, z = z }, v.fov, 0)
end

local function look_from(name: any)
	local v = VIEWS[name] or VIEWS.front34
	if not eye then
		return
	end
	local from = eye.now or v
	eye.goal = table.clone(v)
	eye.name = name
	-- The short way round.
	eye.goal.yaw = from.yaw + (v.yaw - from.yaw + 180) % 360 - 180
	if not eye.now then
		eye.now = table.clone(eye.goal)
		eye.now.far += 1.2
	end
	eye.still = false
end

local function start_looking(spot, driver: any)
	if not can_look or type(spot) ~= "table" then
		return
	end
	eye = { spot = spot, driver = driver, t = now() }
	look_from("front34")
	if type(ped) == "table" and type(ped.hide) == "function" then
		ped.hide(true) -- on foot, they would stand in the picture
	end
end

local function stop_looking()
	if eye then
		eye = nil
		camera.clear(500)
		if type(ped) == "table" and type(ped.hide) == "function" then
			ped.hide(false)
		end
	end
end

on("tick", function()
	local e = eye
	if not e then
		return
	end
	local t = now()
	local k = 1 - math.exp(-(t - e.t) * 6)
	e.t = t
	local moved = false
	for _, axis in AXES do
		local d = e.goal[axis] - e.now[axis]
		if math.abs(d) > 0.002 then
			e.now[axis] += d * k
			moved = true
		end
	end
	-- Still: only now and then, should the vehicle have been moved.
	if moved or t - (e.drawn or 0) > 0.5 then
		e.drawn = t
		aim(e)
	end
end)

---------------------------------------------------------------------------
-- The job sheet
---------------------------------------------------------------------------

local can_page = type(SendNUIMessage) == "function" and type(SetNuiFocus) == "function"
local open = false
local job, hood = nil, false -- the sheet that is open, and whether its bonnet was asked for
local function ask_hood(on_: boolean)
	if hood ~= on_ and job then
		hood = on_
		net.emit("xel_mechanic:do", job, "hood", on_)
	end
end

-- XEL's own HUD, speedometer and prompts are away while the sheet is there. Said again every second: it ends by itself
-- should this stop.
local function screen(on_: boolean)
	if type(call) == "function" then
		call("xel_core", "clearScreen", "xel_mechanic", on_)
	end
end
set_interval(1000, function()
	if open then
		screen(true)
	end
end)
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
	stop_looking()
	ask_hood(false)
	if open then
		open = false
		screen(false)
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
	local state = type(message.state) == "table" and message.state or {}
	if not eye and type(message.sheet) == "table" then
		start_looking(message.sheet.spot, state.driver)
	elseif eye and message.state then
		eye.driver = state.driver
	end
	if type(message.sheet) == "table" then
		job, hood = message.sheet.id, false
	end
	SendNUIMessage(message)
	if not open then
		open = true
		screen(true)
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
		elseif d.what == "view" then
			ask_hood(d.b == "power")
			return look_from(d.a)
		elseif d.what == "turn" or d.what == "zoom" then
			local g, v = eye and eye.goal, eye and (VIEWS[eye.name] or VIEWS.front34)
			local a, b = tonumber(d.a) or 0, tonumber(d.b) or 0
			if g and d.what == "turn" then
				g.yaw += math.clamp(a, -180, 180)
				g.up = math.clamp(g.up + math.clamp(b, -60, 60), g.close and -5 or 2, g.close and 35 or 70)
			elseif g then
				g.far = math.clamp(g.far * (a > 0 and 1.12 or 0.89), v.far * 0.45, v.far * (g.close and 1.3 or 1.8))
			end
			return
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
	stop_looking()
	shut()
	if open then
		screen(false)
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
