-- The screen, the camera before it, and the person it makes. A face only gets its shape when a person
-- is made, and the platform makes one every 8 seconds at most: other choices are put on at once, and
-- everything is made again, whole, at the end.

local can = type(skin) == "table" and type(skin.make) == "function" and type(skin.made) == "function" and type(skin.outfit) == "function"
	and type(camera) == "table" and type(camera.set) == "function" and type(SendNUIMessage) == "function"
local EYES = { m = 0.655, f = 0.535 } -- from the body's own point up to the eyes, in metres
local VIEWS = { -- how far, how high the camera and what it looks at are from the eyes, how wide
	face = { far = 1.55, up = 0.02, at = -0.03, fov = 26 },
	body = { far = 3.7, up = -0.35, at = -0.78, fov = 38 },
}

local editing = nil -- {sex, look, shown, first, view, zoom, yaw, from}
local dressed = nil -- {sex, look}: who they are when no screen is open
local making = false

---------------------------------------------------------------------------
-- Making the person
---------------------------------------------------------------------------

local function same(a, b): boolean
	for k, v in a do
		if b[k] ~= v then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- Whole, from nothing. Waits for its turn; true when they are there.
local function make(sex: string, look, still_wanted): boolean
	local model, list = Pieces.model(sex), Pieces.list(sex, look)
	for _ = 1, 80 do
		local ok, why = skin.make(model, list)
		if ok then
			break
		elseif why ~= "too soon" and why ~= "changing already" then
			return false
		end
		XEL.wait(250)
		if not still_wanted() then
			return false
		end
	end
	local state, why, unknown
	repeat
		XEL.wait(100)
		state, why, unknown = skin.made()
	until state ~= "making"
	if state ~= "made" then
		print(`person not made: {why} {unknown and table.concat(unknown, " ") or ""}`)
	end
	return state == "made"
end

-- What the game only reads when it makes someone: the shape of a head, and the colour of what grows.
local AT_BIRTH = { face = true, haircolor = true, beardcolor = true, browscolor = true }
-- What can be put on over what is there, or nil when they have to be made again.
local function added(sex: string, from, to)
	if not from then
		return nil
	end
	for part, hash in to do
		if from[part] ~= hash and (AT_BIRTH[part] or (Looks[sex].kinds[part] and not Pieces.alike(sex, part, from[part], hash))) then
			return nil
		end
	end
	local list = {}
	for part, hash in from do
		if to[part] == nil then
			return nil
		end
	end
	for part, hash in to do
		if from[part] ~= hash then
			table.insert(list, hash)
		end
	end
	return list
end

local function put_on(list): boolean
	for _ = 1, 10 do
		if skin.outfit({ items = list }) then
			return true
		end
		XEL.wait(150)
	end
	return false
end

-- The person in the world follows the choices, one change at a time and always towards the last one.
local function follow()
	if making then
		return
	end
	making = true
	XEL.thread(function()
		while editing and not same(editing.shown or {}, editing.before and editing.first or editing.look) do
			local e = editing
			local want = table.clone(e.before and e.first or e.look)
			local list = added(e.sex, e.shown, want)
			local ok
			if list then
				ok = put_on(list)
			else
				local part = "face"
				for name in AT_BIRTH do
					if e.shown and e.shown.face == want.face and e.shown[name] ~= want[name] then
						part = name
					end
				end
				SendNUIMessage({ action = "look", waiting = part })
				ok = make(e.sex, want, function()
					return editing == e
				end)
				if ok and editing == e then
					ped.face(e.yaw)
				end
				SendNUIMessage({ action = "look" })
			end
			if not ok then
				XEL.wait(1000)
			end
			-- Asked for or not, it isn't asked for again for ever.
			e.shown = want
		end
		making = false
	end)
end

-- Out of the screen: who they are, made whole.
local function become(sex: string, look)
	dressed = { sex = sex, look = look }
	local mine = dressed
	XEL.thread(function()
		for _ = 1, 3 do
			if dressed ~= mine or editing or make(sex, look, function() return dressed == mine and not editing end) then
				return
			end
			XEL.wait(3000)
		end
	end)
end

---------------------------------------------------------------------------
-- The camera: it stays, and they turn
---------------------------------------------------------------------------

local function here()
	local self = me()
	local p = self and player(self.id)
	return p and p.pos, p and p.heading
end

local function look_at_them()
	local e = editing
	if not e or not e.at then
		return
	end
	local v, eyes = VIEWS[e.view] or VIEWS.face, e.at.z + EYES[e.sex]
	local rad = math.rad(e.from)
	local fx, fy = -math.sin(rad), math.cos(rad) -- the way they faced when it opened
	local fov = math.clamp(v.fov * e.zoom, 14, 50)
	-- The free part of the screen is a little right of its middle.
	local aside = 0.076 * 2 * v.far * math.tan(math.rad(fov / 2)) * 16 / 9
	local sx, sy = fy * aside, -fx * aside
	camera.set(
		{ x = e.at.x + fx * v.far + sx, y = e.at.y + fy * v.far + sy, z = eyes + v.up },
		{ x = e.at.x + sx, y = e.at.y + sy, z = eyes + v.at }, fov, 250)
end

-- Someone just made takes a moment to come down on their feet, and a heavier one stands
-- elsewhere: the camera goes where they are.
set_interval(300, function()
	local e = editing
	local at = e and here()
	if at and (not e.at or math.abs(at.x - e.at.x) + math.abs(at.y - e.at.y) + math.abs(at.z - e.at.z) > 0.12) then
		e.at = at
		look_at_them()
	end
end)

---------------------------------------------------------------------------
-- The screen
---------------------------------------------------------------------------

local function catalogue(sex: string, words, drop)
	local tabs, sheets = {}, type(Sheets) == "table" and Sheets[sex] or {}
	for _, tab in Pieces.tabs do
		local parts = {}
		for _, part in (not tab.only or tab.only == sex) and tab.parts or {} do
			local list = part == "face" and Looks[sex].faces or Looks[sex].parts[part]
			local options = {}
			for i, option in list or {} do
				local hash = Pieces.hash(option)
				if not (drop and drop[hash]) then
					table.insert(options, {
						id = hash,
						at = sheets[part] and i - 1 or nil,
						tag = part == "face" and option[8] or nil,
						color = part ~= "face" and type(option) == "table" and option[2] or nil,
					})
				end
			end
			if #options > 0 then
				table.insert(parts, { id = part, label = words[part], kind = Pieces.kind[part] or "tiles", none = Pieces.optional(part), options = options, sheet = sheets[part] })
			end
		end
		if #parts > 0 then
			table.insert(tabs, { id = tab.id, label = words[tab.id], icon = tab.icon, focus = tab.focus, short = tab.short, parts = parts })
		end
	end
	return tabs
end

local function close()
	if not editing then
		return
	end
	editing = nil
	SendNUIMessage({ action = "close" })
	SetNuiFocus(false, false)
	SetNuiPersistent(false)
	camera.clear(300)
	anim.stop()
end

net.on("xel_character:open", function(m)
	if not can or type(m) ~= "table" or not Looks[m.sex] then
		return
	end
	XEL.thread(function()
		close()
		local at, heading = here()
		if not at then
			return
		end
		dressed = nil
		editing = { sex = m.sex, look = m.look, first = table.clone(m.look), view = "face", zoom = 1, yaw = heading or 0, from = heading or 0 }
		SetNuiPersistent(true)
		SendNUIMessage({ action = "open", catalogue = catalogue(m.sex, m.words, m.drop), look = m.look, name = m.name, ready = m.ready, strings = m.words.page, theme = m.theme })
		SetNuiFocus(true, true)
		follow()
	end)
end)

net.on("xel_character:close", function(sex, look)
	close()
	if sex and look then
		become(sex, look)
	elseif not sex then
		dressed = nil
	end
end)

net.on("xel_character:wear", function(sex, look)
	if can and not editing and Looks[sex] then
		become(sex, look)
	end
end)

local function hear(name: string, fn)
	RegisterNUICallback(name, function(data, cb)
		cb("ok")
		if editing and type(data) == "table" then
			fn(editing, data)
		end
	end)
end
if can then
	hear("change", function(e, data)
		e.look = Pieces.checked(e.sex, data.look)
		follow()
	end)
	hear("before", function(e, data)
		e.before = data.on == true
		follow()
	end)
	hear("turn", function(e, data)
		e.yaw = (e.yaw + (tonumber(data.by) or 0)) % 360
		ped.face(e.yaw)
	end)
	hear("zoom", function(e, data)
		e.zoom = math.clamp(e.zoom * (tonumber(data.by) == 1 and 1.12 or 0.89), 0.5, 1.4)
		look_at_them()
	end)
	hear("focus", function(e, data)
		e.view, e.zoom = VIEWS[data.on] and data.on or "face", 1
		look_at_them()
	end)
	hear("done", function(e, data)
		net.emit("xel_character:done", Pieces.checked(e.sex, data.look))
	end)
end

-- The page was unloaded and is back, or the mouse went to the platform's own menu: theirs again.
set_interval(1000, function()
	if editing and not IsNuiFocused() and not (type(input.overlay_busy) == "function" and input.overlay_busy()) then
		SetNuiFocus(true, true)
	end
end)

local function hello()
	net.emit("xel_character:hello", can)
end
on("resource_started", function()
	XEL.thread(function()
		XEL.wait(1500)
		hello()
	end)
end)
on("resource_stopping", close)
XEL.on("playerLoaded", function()
	XEL.thread(function()
		-- The core puts them in the city and in their body first.
		for _ = 1, 120 do
			XEL.wait(500)
			local p = XEL.player
			local model = p and p.model
			if not p then
				return
			end
			if model and skin and skin.current() and skin.current():gsub("^0+", "") == model:lower():gsub("^0+", "") and not teleport.busy() then
				break
			end
		end
		XEL.wait(800)
		hello()
	end)
end)
