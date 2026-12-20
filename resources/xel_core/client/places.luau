-- Places near the player: the prompt, the key, and the marks on the map.

Places = {}

local all = {}
local near = nil

-- A spot of another resource's own, such as the next door of a round: it asks for our prompt while the player
-- stands there, says it again at least once a second, and hears whether the key was pressed meanwhile.
local guest = nil -- {name, till, pressed, place}
if type(provide) == "function" then
	provide("prompt", function(name, text)
		if type(name) ~= "string" or name == "" or #name > 64 then
			return false
		end
		local here = guest and now() < guest.till and guest or nil
		if here and here.name ~= name then
			return false -- another one has it
		elseif type(text) ~= "string" or text == "" then
			guest = nil
			return false
		end
		if not here or here.place.prompt ~= text:sub(1, 200) then
			here = { name = name, till = 0, pressed = here ~= nil and here.pressed, place = { prompt = text:sub(1, 200), guest = true } }
		end
		local pressed = here.pressed
		here.till, here.pressed = now() + 1, false
		guest = here
		return pressed
	end)
end

net.on("xel:client:places", function(list)
	all = type(list) == "table" and list or {}
	Places.redraw = true
end)

local function position()
	local self = me()
	local p = self and player(self.id)
	return p and p.pos
end

local function mine(place): boolean
	local p = XEL.player
	return p ~= nil
		and (not place.job or place.job == p.job.name)
		and (not place.gang or place.gang == p.gang.name)
end

local function show_prompt(place)
	Page.show("prompt", { visible = true, key = Page.keyLabel("interact"), text = place.prompt })
end

-- The prompt follows the keyboard or the controller, whichever was used last.
Page.onInput(function()
	if near then
		show_prompt(near)
	end
end)

-- What isn't a place but gets the same prompt and key while the player stands there, such as things on the ground:
-- one of each kind, {id, x, y, z, radius, prompt}, nil for none. `run`: what the key does, with the id.
local spots = {}
function Places.spot(kind: string, spot, run: (any) -> ())
	local old = spots[kind]
	-- The same one stays the same: its prompt isn't drawn again.
	if not spot or not old or old.id ~= spot.id or old.prompt ~= spot.prompt then
		spots[kind] = spot and { id = spot.id, x = spot.x, y = spot.y, z = spot.z, radius = spot.radius, prompt = spot.prompt, run = run }
	end
end

local function set_near(place)
	if near == place then
		return
	end
	near = place
	-- The key of places is the game's own for taking cover: they would run off to a wall.
	Body.block("place", { "INPUT_COVER" }, place ~= nil and Page.settings.keys.interact == "e")
	if place then
		show_prompt(place)
		if not Page.works then
			ui.notify(`[{Page.keyLabel("interact")}] {place.prompt}`, 2500)
		end
	else
		Page.hide("prompt", { visible = false })
	end
end

-- The game's own map and menus are over everything: its keys are its own there.
local function title_menu(): boolean
	return type(IsTitleOverlayOpen) == "function" and IsTitleOverlayOpen() == true
end

set_interval(200, function()
	local at = XEL.player and not Body.down and not Page.isOpen() and not Page.clear() and not title_menu() and position()
	if not at then
		return set_near(nil)
	end
	if guest and now() < guest.till then
		return set_near(guest.place) -- what they are busy with comes before what is there for everyone
	end
	local best, least = nil, math.huge
	for _, place in all do
		local d = not place.mapOnly and XEL.distance(place, at)
		if d and d <= place.radius and d < least and mine(place) then
			best, least = place, d
		end
	end
	for _, spot in spots do
		local d = XEL.distance(spot, at)
		if d <= spot.radius and d < least then
			best, least = spot, d
		end
	end
	set_near(best)
end)

on("tick", function()
	if near and Page.pressed("interact") and not title_menu() and not Page.clear() then
		if near.run then
			near.run(near.id)
		elseif not near.guest then
			net.emit("xel:place:use", near.id)
		elseif guest then
			guest.pressed = true
		end
	end
end)

-- FasterMP takes 100 marks from each resource (500 from all together; 20 on older builds): those only for
-- the map (the staff's blips) all go in, then the nearest places, `blips.max` of them, so that the
-- other resources keep room for theirs.
-- style "icon": each kind of place has the game's own icon, where the platform lets
-- scripts choose one (it doesn't yet on build 192: a plain point then).
local shown, icons, most = "", true, 100 -- most: the marks one resource may have

-- The colours of the game's own marks. FasterMP has one list for what stands on a pin and one for the
-- small pictures without: those are all black until they get a colour. An older FasterMP reads neither.
local ON_PIN = { white = true, black = true, blue = true, green = true, pink = true, purple = true, red = true, teal = true, yellow = true }
local BARE = { white = true, grey = true, blue = true, green = true, pink = true, purple = true, red = true, teal = true, yellow = true }
-- What has no pin, by the beginning of its name (docs/xel_core/blips.md shows them all; tools/blips.mjs checks this).
local NO_PIN = {
	"ambient_", "emoji_", "app_", "overlay_", "heat_", "compass_", "vehicle_", "bag", "cash", "npc", "wanted_", "objective", "weapon_",
	"car", "taxi", "van", "boat", "bicycle", "motorcycle", "heli", "plane", "parking", "waypoint", "lock", "clock", "complete", "north",
	"law", "sonar", "warning_", "robbery_", "tip_", "collectible_",
}
local PIN_AFTER_ALL = { vehicle_stolen = true, collectible_card = true, weapon_warning_grenade = true }
local function bare(icon: string): boolean
	local name = icon:match("^blip_(.+)$")
	for _, start in name and not PIN_AFTER_ALL[name] and NO_PIN or {} do
		if name:sub(1, #start) == start then
			return true
		end
	end
	return false
end

local function mark(p, style: string)
	local cut = utf8.offset(p.label, 33)
	local m = { x = p.x, y = p.y, z = p.z, kind = "after", label = p.label:sub(1, cut and cut - 1 or -1) }
	if p.mapOnly then
		style = "icon" -- chosen for its icon, and no race flag with a ring on the ground
	end
	if style == "race" then
		m.kind = "start"
	elseif style == "icon" and icons then
		m.kind, m.icon = "place", p.icon
		-- The server knows it of the icons with a picture in the docs; the name tells the others.
		local no_pin = if p.pin ~= nil then not p.pin else (p.icon ~= nil and bare(p.icon))
		if p.icon and no_pin then
			m.icon_colour = if BARE[p.colour] then p.colour else "white"
		elseif p.icon and ON_PIN[p.colour] then
			m.colour = p.colour
		end
	end
	return m
end

set_interval(1000, function()
	local at = XEL.player and position()
	local list = {}
	for _, place in at and all or {} do
		if mine(place) and not place.mapOnly then
			table.insert(list, place)
		end
	end
	World.draw(list, at)
end)

set_interval(2000, function()
	if type(map) ~= "table" or type(map.marks) ~= "function" or not Page.settings then
		return
	end
	local blips = Page.settings.blips or {}
	local at = XEL.player and position()
	local always, nearby = {}, {}
	if at then
		for _, place in all do
			-- Its icon may be for everyone while its use stays for its job (a company's showroom).
			if place.blip and (place.seen == "everyone" or mine(place)) then
				local far = { place = place, distance = XEL.distance(place, at) }
				if place.mapOnly then
					table.insert(always, far)
				elseif blips.enabled then
					table.insert(nearby, far)
				end
			end
		end
	end
	local function closer(a, b)
		return a.distance < b.distance
	end
	table.sort(always, closer)
	table.sort(nearby, closer)
	table.move(nearby, 1, math.min(#nearby, tonumber(blips.max) or 0), #always + 1, always)
	local marks, ids, order = {}, {}, {}
	for i = 1, math.min(#always, most) do
		local p = always[i].place
		marks[i] = mark(p, blips.style)
		ids[i] = p.id .. p.label
		order[i] = i
	end
	-- The 12 nearest of them, staff blips or places, have a row in the list beside the game's map
	-- (FasterMP after build 194; earlier ones ignore it).
	if blips.listed ~= false then
		table.sort(order, function(a, b)
			return always[a].distance < always[b].distance
		end)
		for n = 1, math.min(#order, 12) do
			marks[order[n]].listed = true
		end
	end
	table.sort(ids)
	local key = table.concat(ids, "|")
	if key ~= shown or Places.redraw then
		shown, Places.redraw = key, false
		-- An older game raises for more than 20: the first 20 then (the staff's blips, then the nearest places).
		local ok = pcall(map.marks, marks)
		if not ok and #marks > 20 then
			ok = pcall(map.marks, table.move(marks, 1, 20, 1, {}))
		end
		if not ok and icons then
			icons, Places.redraw = false, true -- or no icons at all
		end
	end
end)

XEL.on("playerUnloaded", function()
	set_near(nil)
end)
