-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
local PINNED = "pink" -- the one colour of pin the game keeps at the edge of the small map (seen on build 196)
local CLOSER = 50 -- metres another place must be nearer by to take over, so that two don't swap back and forth
local SURE = 100 -- marks the platform takes from one resource, unless server.toml says more
local ALL = math.huge

-- The platform after p11.201 keeps every icon as the big map opens (build 196 draws squares there, so pink stays pink then).
-- `peds.act` came a little later in the same version.
local ICONS_STAY = type(peds) == "table" and type(peds.act) == "function"

local function words(id: string)
	local own = Config.text[XEL.language(Config.locale)] or Config.text.en
	return own[id] or Config.text.en[id] or { id, id }
end

local kinds = {} -- {id, icon, colour, now, pins, marks}
for id, kind in Config.kinds do
	local always = if kind.always == nil then Config.always else kind.always
	local k = {
		id = id, icon = kind.icon, colour = kind.colour, marks = {},
		now = if not kind.on then "off" elseif always == "all" then "always" else "on", -- until the player chooses
		pins = if always == "all" then 1 else tonumber(always) or 0, -- of the nearest, when it is on
	}
	for _, at in kind.at do
		table.insert(k.marks, { x = at[1], y = at[2], z = 5, kind = "place", own = at[3], icon = kind.icon, colour = kind.colour })
	end
	table.insert(kinds, k)
end
table.sort(kinds, function(a, b)
	return a.id < b.id
end)

-- What the player chose in the Map tab of /ui, and where they are.
local chosen, nearest = {}, true
local at, open = nil, false -- open: the big map is
local most = ALL

local function state(k): string
	return chosen[k.id] or k.now
end

-- The nearest of each kind in the colour that stays, the others in their own; all in their own on the big map.
local function paint(k)
	local pins = if state(k) == "always" then ALL elseif nearest then k.pins else 0
	for i, m in k.marks do
		m.far = if at then math.sqrt((m.x - at.x) ^ 2 + (m.y - at.y) ^ 2) else i
		m.rank = m.far - (if m.pinned then CLOSER else 0) + i / 1e6
		m.label = m.own or words(k.id)[1]
	end
	local order = table.clone(k.marks)
	table.sort(order, function(a, b)
		return a.rank < b.rank
	end)
	for i, m in order do
		m.pinned = i <= pins and (at ~= nil or pins == ALL)
		m.colour = if m.pinned and not open then PINNED else k.colour
	end
end

-- More than the platform takes: the nearest ones. The others keep their order, so that few are drawn again.
local function cut(marks)
	if #marks <= most then
		return marks
	end
	local by, keep, out = table.clone(marks), {}, {}
	table.sort(by, function(a, b)
		return if a.far == b.far then a.x < b.x else a.far < b.far
	end)
	for i = 1, most do
		keep[by[i]] = true
	end
	for _, m in marks do
		if keep[m] then
			table.insert(out, m)
		end
	end
	return out
end

-- They stay until this resource stops. The map may not be there yet while the player is joining.
local shown = nil
local function show()
	local self = me()
	local p = self and player(self.id)
	at = p and p.pos or at
	local all = {}
	for _, k in kinds do
		if state(k) ~= "off" then
			paint(k)
			table.move(k.marks, 1, #k.marks, #all + 1, all)
		end
	end
	local marks, look = cut(all), {}
	for _, m in marks do
		table.insert(look, `{m.x} {m.y} {m.icon} {m.colour} {m.label}`)
	end
	local key = table.concat(look, "|")
	if key == shown then
		return
	end
	local ok, done = pcall(map.marks, marks)
	if not ok and most == ALL and #marks > SURE then
		most = SURE
		return show()
	elseif not ok then
		print("the map's marks were refused: " .. tostring(done))
	end
	if not ok or done == true then
		shown = key -- a refused list isn't sent again until it changes
	end
end

local function choose(c)
	if type(c) == "table" then
		chosen, nearest = type(c.kinds) == "table" and c.kinds or {}, c.nearest ~= false
	end
end

if type(map) == "table" and type(map.marks) == "function" then
	-- The core has the menu: it gets our kinds and says what the player chose.
	local function tell()
		if not XEL.isLoaded() then
			return
		end
		if type(call) == "function" then
			local offer = {}
			for _, k in kinds do
				table.insert(offer, { id = k.id, label = words(k.id)[2], icon = k.icon, colour = k.colour, count = #k.marks, now = k.now })
			end
			table.sort(offer, function(a, b)
				return a.label < b.label
			end)
			local title = (Config.text[XEL.language(Config.locale)] or Config.text.en).title
			choose((call("xel_core", "blipKinds", "xel_landmarks", title, offer)))
		end
		show()
	end
	if type(provide) == "function" then
		provide("blipsChosen", function(c)
			choose(c)
			show()
		end)
	end
	set_interval(2000, tell)
	if ICONS_STAY and type(IsTitleOverlayOpen) == "function" then
		set_interval(100, function()
			local now_open = IsTitleOverlayOpen() == true
			if now_open ~= open and XEL.isLoaded() then
				open = now_open
				show()
			end
		end)
	end
end
