-- What XEL puts in the world around the player: a mark on the ground at places, and the
-- people who stand there. Both are new in FasterMP after build 192: without them nothing is
-- drawn here, and the prompt on the screen does its work as before.

World = {}

local has_markers = type(marker) == "table" and type(marker.set) == "function" and type(marker.clear) == "function"
local has_people = type(peds) == "table" and type(peds.place) == "function"
local MARKS, PEOPLE = 16, 16 -- what the game draws at once

local drawn = {} -- the ids of the marks on the ground
local standing = "" -- who stands where, as one text
local there = {} -- the same people: place id -> true
local asked_at = -10
local alone = false -- a screen shows the player from near: nobody stands in the picture
net.on("xel:client:alone", function(on)
	alone = on == true
end)

-- The `most` nearest of `list` within `reach` metres.
local function nearest(list, at, reach: number, most: number)
	local near = {}
	for _, place in list do
		local d = XEL.distance(place, at)
		if d <= reach then
			table.insert(near, { place = place, distance = d })
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	local out = {}
	for i = 1, math.min(#near, most) do
		out[i] = near[i].place
	end
	return out
end

local function mark(list, at)
	local style = Page.settings.markers
	local wanted = {}
	if style and style.enabled then
		for _, place in nearest(list, at, style.distance, MARKS) do
			-- Where someone stands, they are the mark. An admin may have turned this one's off, or made it its own.
			local own = place.marker
			if own ~= false and not (has_people and place.ped) then
				local id = "place" .. place.id
				wanted[id] = true
				-- A place is where an admin stood: the ground is a metre lower.
				local ok = pcall(marker.set, id, {
					x = place.x,
					y = place.y,
					z = place.z - 0.95,
					kind = own and own.kind or style.kind,
					colour = own and own.colour or style.colour,
					scale = math.clamp((tonumber(style.scale) or 1) * (own and tonumber(own.size) or 1), 0.1, 10),
				})
				if not ok then
					wanted[id] = nil
				end
			end
		end
	end
	for id in drawn do
		if not wanted[id] then
			marker.clear(id)
		end
	end
	drawn = wanted
end

local function stand(list, at)
	local people = {}
	for _, place in list do
		local d = place.ped and XEL.distance(place, at)
		-- Nobody appears in the spot where the player is: only once they have stepped aside.
		if d and not (alone and d < 5) and (there[place.id] or d > 1.2) then
			table.insert(people, place)
		end
	end
	people = nearest(people, at, 150, PEOPLE)
	-- In the order of their ids: walking past must not change the list, the game makes
	-- everyone in it again when it does.
	table.sort(people, function(a, b)
		return a.id < b.id
	end)
	local out, key, ids = {}, "", {}
	for i, place in people do
		ids[place.id] = true
		out[i] = { x = place.x, y = place.y, z = place.z, heading = (place.heading or 0) % 360, model = place.ped }
		key ..= `{place.x},{place.y},{place.z},{place.heading},{place.ped};`
	end
	if key == standing or now() - asked_at < 1.5 then
		return
	end
	asked_at = now()
	local called, ok = pcall(peds.place, out)
	if called and ok then
		standing, there = key, ids
	elseif not called then
		standing = key -- a bad value stays bad: don't ask again for it
		print("people at places: " .. tostring(ok))
	end
end

-- The character list shows its people with the same call, which replaces ours: once it is done,
-- those of the places are asked for again.
function World.again()
	standing, there = "?", {}
end

-- Called with the places this player may use.
function World.draw(list, at)
	if not Page.settings then
		return
	end
	if has_markers then
		mark(at and list or {}, at)
	end
	if has_people and not Preview.on() then
		stand(at and list or {}, at)
	end
end
