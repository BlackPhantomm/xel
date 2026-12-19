-- The staff's menus: /admin, and /place with nothing after it. A line does what the
-- command of its name does, and only those who may use that command see it.

local Admin = {}
Core.admin = Admin

local function may(p, name: string): boolean
	return p.source ~= nil and p:can("command." .. name)
end

-- Runs a staff command as if they had typed it. Its answers come as notices.
local function run(p, name: string, args)
	if may(p, name) and Core.staff[name] then
		Core.staff[name]({
			source = p.source,
			player = p,
			isConsole = false,
			reply = function(text)
				p:notify(tostring(text), "info", 7000)
			end,
		}, args or {})
	end
end

-- A menu that comes back after each choice, until they close it. lines(): {{label, run, ...}}.
local function loop(p, title: string, lines, subtitle)
	local at = 1
	while p.source do
		local list, items = lines(), {}
		for i, line in list do
			items[i] = { label = line.label, description = line.description, right = line.right, icon = line.icon, value = i }
		end
		local choice = p:menu({ title = title, subtitle = type(subtitle) == "function" and subtitle() or subtitle, items = items, at = at })
		at = choice or 1
		local line = choice and list[choice]
		if not line then
			return
		end
		if line.run() == "close" then
			return
		end
	end
end

-- One thing out of a list: its value, or nil.
local function pick(p, title: string, items)
	local choice = p:menu({ title = title, items = items })
	return choice or nil
end

local function ask(p, title: string, field)
	local form = p:input({ title = title, fields = { field } })
	return form and form[field.name]
end

local function ask_amount(p, title: string)
	return ask(p, title, { name = "n", label = L("admin.amount"), type = "number", min = 1, max = Config.money.max, default = 1, required = true })
end

---------------------------------------------------------------------------
-- People
---------------------------------------------------------------------------

local function pick_item(p)
	local items = {}
	for name, def in Core.shared.items do
		table.insert(items, { label = def.label, right = name, icon = name, value = name })
	end
	table.sort(items, function(a, b)
		return a.label < b.label
	end)
	return pick(p, L("admin.giveitem"), items)
end

-- A job or a gang, then a grade of it.
local function pick_grade(p, title: string, list): (string?, number?)
	local items = {}
	for name, def in list do
		table.insert(items, { label = def.label, right = name, value = name })
	end
	table.sort(items, function(a, b)
		return a.label < b.label
	end)
	while true do
		local name = pick(p, title, items)
		local def = name and list[name]
		if not def then
			return nil
		end
		local grades = {}
		for level = 0, 50 do
			local g = def.grades[level] or def.grades[tostring(level)]
			if g then
				table.insert(grades, { label = g.label, right = tostring(level), value = level })
			end
		end
		if #grades < 2 then
			return name, 0
		end
		local level = pick(p, def.label, grades)
		if level then
			return name, level
		end
	end
end

local function pick_account(p, title: string)
	local items = {}
	for _, account in { "cash", "bank", "dirty" } do
		table.insert(items, { label = L("admin.account_" .. account), value = account })
	end
	return pick(p, title, items)
end

local function person(p, them)
	local function act(name: string, args)
		return function()
			if them.source then
				args = args or {}
				args.player = them
				run(p, name, args)
			end
		end
	end
	local all = {
		{ "playerinfo", act("playerinfo") },
		{ "tpto", act("tpto") },
		{ "tphere", act("tphere") },
		{ "revive", act("revive") },
		{ "heal", act("heal") },
		{ "kill", act("kill") },
		{ "openinv", function()
			act("openinv")()
			return "close" -- the pockets take the screen
		end },
		{ "giveitem", function()
			local item = pick_item(p)
			local n = item and ask_amount(p, item)
			if n then
				act("giveitem", { item = item, count = n })()
			end
		end },
		{ "addmoney", function()
			local account = pick_account(p, L("admin.addmoney"))
			local n = account and ask_amount(p, L("admin.addmoney"))
			if n then
				act("addmoney", { account = account, amount = n })()
			end
		end },
		{ "removemoney", function()
			local account = pick_account(p, L("admin.removemoney"))
			local n = account and ask_amount(p, L("admin.removemoney"))
			if n then
				act("removemoney", { account = account, amount = n })()
			end
		end },
		{ "setjob", function()
			local job, grade = pick_grade(p, L("admin.setjob"), Core.shared.jobs)
			if job then
				act("setjob", { job = job, grade = grade })()
			end
		end },
		{ "setgang", function()
			local gang, grade = pick_grade(p, L("admin.setgang"), Core.shared.gangs)
			if gang then
				act("setgang", { gang = gang, grade = grade })()
			end
		end },
		{ "givevehicle", function()
			local model = ask(p, L("admin.givevehicle"), { name = "model", label = L("admin.model"), type = "text", min = 1, max = 40, required = true })
			if model then
				act("givevehicle", { model = model })()
			end
		end },
		{ "setgroup", function()
			local items = {}
			for _, g in Config.groups do
				table.insert(items, { label = g.label or g.name, right = g.name, value = g.name })
			end
			local group = pick(p, L("admin.setgroup"), items)
			if group then
				act("setgroup", { group = group })()
			end
		end },
	}
	loop(p, them.fullname, function()
		local lines = {}
		if them.source then
			for _, a in all do
				if may(p, a[1]) then
					table.insert(lines, { label = L("admin." .. a[1]), run = a[2] })
				end
			end
		end
		return lines
	end, function()
		return them.source and `#{them.source} {them.name}, {them.job.label}` or nil
	end)
end

local function people(p)
	loop(p, L("admin.people"), function()
		local lines = {}
		for _, them in XEL.getPlayers() do
			table.insert(lines, {
				label = them.fullname,
				description = them.name,
				right = `#{them.source}`,
				run = function()
					person(p, them)
				end,
			})
		end
		table.sort(lines, function(a, b)
			return a.label < b.label
		end)
		return lines
	end)
end

---------------------------------------------------------------------------
-- Vehicles
---------------------------------------------------------------------------

local function vehicles(p)
	loop(p, L("admin.vehicles"), function()
		local lines = {}
		if may(p, "car") then
			table.insert(lines, { label = L("admin.car"), run = function()
				local model = ask(p, L("admin.car"), { name = "model", label = L("admin.model"), type = "text", min = 1, max = 40, required = true })
				if model then
					run(p, "car", { model = model })
				end
			end })
		end
		if may(p, "dv") then
			table.insert(lines, { label = L("admin.dv"), run = function()
				run(p, "dv")
			end })
			table.insert(lines, { label = L("admin.dv_radius"), run = function()
				local radius = ask(p, L("admin.dv_radius"), { name = "n", label = L("admin.metres"), type = "number", min = 1, max = 500, default = 20, required = true })
				if radius then
					run(p, "dv", { radius = radius })
				end
			end })
		end
		for _, name in { "vehicleinfo", "impound" } do
			if may(p, name) then
				table.insert(lines, { label = L("admin." .. name), run = function()
					run(p, name)
				end })
			end
		end
		return lines
	end)
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------

local function type_label(type_: string): string
	local t = Core.places.types[type_]
	return t and t.label or type_
end

-- What players do there: the type's own words, else the core's for XEL's types.
local function type_about(type_: string): string
	local t = Core.places.types[type_]
	if t and t.description then
		return t.description
	end
	local key = "place.about." .. type_
	local text = L(key)
	return text ~= key and text or ""
end

-- A setting whose help ends in a list ("what it sells: general, hardware") is a choice.
local function choices_of(help: string, current: any)
	-- Ending with a type in brackets, as in "where vehicles go: <garage>": the places of that type, by name.
	local kind = help:match(":%s*<([%w_%-]+)>$")
	if kind then
		local options, seen = { { value = "", label = "-" } }, {}
		for _, place in Core.places.list(kind) do
			if not seen[place.name] then
				seen[place.name] = true
				table.insert(options, { value = place.name, label = place.label ~= "" and place.label ~= place.name and `{place.label} ({place.name})` or place.name })
			end
		end
		if current ~= nil and current ~= "" and not seen[tostring(current)] then
			table.insert(options, { value = tostring(current), label = tostring(current) })
		end
		return options
	end
	local list = help:match(":%s*([%w_%-, ]+)$")
	if not list then
		return nil
	end
	local options, seen = { { value = "", label = "-" } }, {}
	for word in list:gmatch("[^,]+") do
		word = XEL.trim(word)
		if not word:match("^[%w_%-]+$") then
			return nil
		end
		seen[word] = true
		table.insert(options, { value = word, label = word })
	end
	if #options < 3 then
		return nil
	end
	if current ~= nil and current ~= "" and not seen[tostring(current)] then
		table.insert(options, { value = tostring(current), label = tostring(current) })
	end
	return options
end

local function job_field(data)
	local jobs = { { value = "", label = L("admin.everyone") } }
	for name, def in Core.shared.jobs do
		if name ~= "unemployed" then
			table.insert(jobs, { value = name, label = def.label })
		end
	end
	table.sort(jobs, function(a, b)
		return a.value == "" or (b.value ~= "" and a.label < b.label)
	end)
	return { name = "job", label = L("admin.place_job"), type = "select", options = jobs, default = data.job or "" }
end

-- The settings of a type of its own. A new one gets the next `step` after those already there.
local function own_fields(type_: string, data, fresh: boolean)
	local own = {}
	for name, help in Core.places.types[type_] and Core.places.types[type_].fields or {} do
		if name ~= "job" and name ~= "radius" and name ~= "ped" and type(name) == "string" then
			help = tostring(help)
			local value = data[name]
			if fresh and name == "step" and value == nil then
				local most = 0
				for _, place in Core.places.list(type_) do
					most = math.max(most, tonumber(place.data.step) or 0)
				end
				value = most + 1
			end
			local options = choices_of(help, value)
			if options then
				table.insert(own, { name = name, label = `{name}: {help:match("^(.-):") or help}`, type = "select", options = options, default = value ~= nil and tostring(value) or "" })
			else
				table.insert(own, { name = name, label = `{name}: {help}`, type = "text", max = 60, default = value ~= nil and tostring(value) or "" })
			end
		end
	end
	table.sort(own, function(a, b)
		return a.name < b.name
	end)
	return own
end

local function shows(t): boolean
	return t ~= nil and not t.hidden
end

-- Who stands there: as its type says, nobody, or someone; their model, empty for one chosen at random.
-- Both go in the setting `ped`: nil, "none", "random" or a model.
local function people_fields(data)
	local ped = data.ped
	local mode = if ped == nil then "" elseif ped == "none" or ped == false then "none" else "yes"
	local options = { { value = "", label = L("admin.place_default") }, { value = "none", label = L("admin.people.none") }, { value = "yes", label = L("admin.people.yes") } }
	return {
		{ name = "people", label = L("admin.place_people"), type = "select", options = options, default = mode },
		{ name = "pedModel", label = L("admin.place_ped_model"), type = "text", max = 80, default = if mode == "yes" and ped ~= "random" then tostring(ped) else "" },
	}
end

local function set_people(p, id: number, form)
	if form.people == nil and form.pedModel == nil then
		return true
	end
	local model = type(form.pedModel) == "string" and XEL.trim(form.pedModel) or ""
	local value = nil
	if form.people == "none" then
		value = "none"
	elseif form.people == "yes" or model ~= "" then
		value = if model ~= "" then model else "random"
	end
	local ok, why = Core.places.setData(id, "ped", value)
	if not ok then
		p:notify(L("error." .. tostring(why)), "error")
	end
	return ok
end

-- The settings every place may have, then those of its type.
local function place_fields(type_: string, place)
	local data = place and place.data or {}
	local fields = {
		{ name = "label", label = L("admin.place_label"), type = "text", max = 60, default = place and place.ownLabel or "" },
		job_field(data),
		{ name = "radius", label = L("admin.place_radius"), type = "text", max = 5, default = data.radius and tostring(data.radius) or "" },
	}
	if shows(Core.places.types[type_]) then
		local people = people_fields(data)
		table.move(people, 1, #people, #fields + 1, fields)
	end
	local own = own_fields(type_, data, false)
	return table.move(own, 1, #own, #fields + 1, fields)
end

local function value_of(text: any)
	if type(text) ~= "string" then
		return text
	end
	text = XEL.trim(text)
	if text == "" then
		return nil
	end
	return tonumber(text) or (if text == "true" then true elseif text == "false" then false else text)
end

local function settle(p, id: number, fields, form)
	for _, field in fields do
		if field.name ~= "label" and field.name ~= "name" and field.name ~= "mapicon" and field.name ~= "people" and field.name ~= "pedModel" then
			local ok, why = Core.places.setData(id, field.name, value_of(form[field.name]))
			if not ok then
				p:notify(L("error." .. tostring(why)), "error")
			end
		end
	end
	set_people(p, id, form)
end

local function free_name(type_: string): string
	local taken = {}
	for _, place in Core.places.list(type_) do
		taken[place.name] = true
	end
	local n = 1
	while taken[tostring(n)] do
		n += 1
	end
	return tostring(n)
end

-- Which way they look: only their own game knows. Waits; 0 without an answer.
local waiting = {}
local function heading_of(p): number
	local source = p.source
	return XEL.await(function(resolve)
		local id = tostring(now()) .. "-" .. source
		waiting[source] = { id = id, resolve = resolve }
		net.emit(source, "xel:body:heading", id)
		set_timeout(2000, function()
			if waiting[source] and waiting[source].id == id then
				waiting[source] = nil
				resolve(0)
			end
		end)
	end)
end
net.on("xel:heading", function(source, id, heading)
	local w = waiting[source]
	if w and w.id == id then
		waiting[source] = nil
		w.resolve(type(heading) == "number" and heading == heading and heading % 360 or 0)
	end
end)

-- How a place shows: its icon on the map and its mark on the ground. Kept in its settings.
-- An icon an admin types: a name of the game's list (server/blips.luau), or a code, named or not, as
-- docs/xel_core/blips.md gives them. Its tidy form, or nil.
local function icon_of(text: any): string?
	if type(text) ~= "string" then
		return nil
	end
	text = XEL.trim(text)
	local code = text:match("^0[xX](%x%x%x%x%x%x%x%x)$")
	if code then
		return "0x" .. code:upper()
	end
	text = text:lower()
	return Core.blips[text] and text or nil
end
local MAP_COLOURS = { "white", "black", "grey", "blue", "green", "pink", "purple", "red", "teal", "yellow" }
-- The marks on the ground. FasterMP lists more than were seen in the game: those come last.
local MARKER_KINDS = { { "cylinder", true }, { "chevron", true }, { "pink_cylinder", false } }
local MARKER_COLOURS = {
	{ "red", true }, { "blue", true }, { "green", true }, { "yellow", true }, { "white", true },
	{ "orange", false }, { "purple", false }, { "pink", false }, { "black", false }, { "grey", false },
}

local function untried(label: string, seen: boolean): string
	return seen and label or L("admin.place_untried", { label = label })
end

local function colour_options(list)
	local options = { { value = "", label = L("admin.place_default") } }
	for _, c in list do
		local name, seen = if type(c) == "table" then c[1] else c, if type(c) == "table" then c[2] else true
		table.insert(options, { value = name, label = untried(L("admin.colour." .. name), seen) })
	end
	return options
end

-- The fields of the ground mark, as they are.
local function marker_fields(data)
	local kinds = { { value = "", label = L("admin.place_default") }, { value = "none", label = L("admin.marker.none") } }
	for _, k in MARKER_KINDS do
		table.insert(kinds, { value = k[1], label = untried(L("admin.marker." .. k[1]), k[2]) })
	end
	local sizes = { { value = "", label = L("admin.place_default") } }
	for _, s in { "small", "normal", "large" } do
		table.insert(sizes, { value = s, label = L("admin.size." .. s) })
	end
	return {
		{ name = "marker", label = L("admin.place_marker"), type = "select", options = kinds, default = data.marker or "" },
		{ name = "markerColour", label = L("admin.place_marker_colour"), type = "select", options = colour_options(MARKER_COLOURS), default = data.markerColour or "" },
		{ name = "markerSize", label = L("admin.place_marker_size"), type = "select", options = sizes, default = data.markerSize or "" },
	}
end

-- Who sees its icon: as usual (everyone, or its job when it has one), everyone, or staff only.
local function seen_options()
	local options = { { value = "", label = L("admin.seen.usual") } }
	for _, v in { "everyone", "job", "staff" } do
		table.insert(options, { value = v, label = L("admin.seen." .. v) })
	end
	return options
end

-- The fields of the map icon, for a new place: empty for its type's, none, or a name or code typed in.
local function map_fields(type_: string)
	return {
		{ name = "seen", label = L("admin.place_seen"), type = "select", options = seen_options(), default = "" },
		{ name = "mapicon", label = L("admin.place_icon_field"), type = "text", max = 60, default = "" },
		{ name = "colour", label = L("admin.place_colour"), type = "select", options = colour_options(MAP_COLOURS), default = "" },
	}
end

-- "" or "default": as its type; "none": off the map; else a name.
local function set_icon(id: number, icon: string)
	local own = icon ~= "none" and icon ~= "" and icon ~= "default"
	Core.places.setData(id, "blip", if icon == "none" then "none" else nil)
	return Core.places.setData(id, "icon", if own then icon else nil)
end

local function icon_now(place): string
	if not place then
		return ""
	elseif place.data.blip == "none" or place.data.blip == false then
		return L("admin.place_icon_off")
	end
	local icon = type(place.data.icon) == "string" and place.data.icon
	return icon or L("admin.place_default")
end

local function marker_now(place): string
	local kind = place and place.data.marker
	if kind == "none" or kind == false then
		return L("admin.marker.none")
	end
	return kind and L("admin.marker." .. tostring(kind)) or L("admin.place_default")
end

-- Its icon on the map: as its type, none, or a name or code they type; then its colour.
local function pick_icon(p, id: number, tell)
	local choice = pick(p, L("admin.place_mapicon"), {
		{ label = L("admin.place_default"), value = "default" },
		{ label = L("admin.place_icon_none"), value = "none" },
		{ label = L("admin.place_icon_type"), icon = "pin", value = "type" },
		{ label = L("admin.place_colour"), value = "colour" },
	})
	if choice == "type" then
		local text = ask(p, L("admin.place_mapicon"), { name = "icon", label = L("admin.place_icon_field"), type = "text", min = 1, max = 60, required = true })
		if text == nil then
			return
		end
		choice = icon_of(text)
		if not choice then
			return p:notify(L("admin.place_icon_bad", { text = tostring(text) }), "error", 9000)
		end
	elseif choice == "colour" then
		local items = {}
		for _, o in colour_options(MAP_COLOURS) do
			table.insert(items, { label = o.label, value = o.value == "" and "-" or o.value })
		end
		local colour = pick(p, L("admin.place_colour"), items)
		if colour and may(p, "place") then
			local ok, why = Core.places.setData(id, "colour", if colour == "-" then nil else colour)
			tell(ok, why, "colour")
		end
		return
	end
	if choice ~= nil and may(p, "place") then
		local ok, why = set_icon(id, choice)
		tell(ok, why, "icon")
	end
end

-- Further down: what comes after a place of a type that has a `next`.
local then_next

-- The next `step` of a type that has steps, after those there are.
local function next_step(type_: string): number
	local most = 0
	for _, place in Core.places.list(type_) do
		most = math.max(most, tonumber(place.data.step) or 0)
	end
	return most + 1
end

-- A copy of a place where they stand and face: its type, label and every setting. Its name is the next free
-- number, as for one put down; someone standing beside it stands beside the copy the same way. Waits.
local function copy_here(p, place)
	local at = p:position()
	if not at then
		return nil
	end
	local heading = heading_of(p)
	if not p.source or not may(p, "place") then
		return nil
	end
	local data = json.decode(json.encode(place.data))
	data.pedAt = Core.places.carry(Core.places.standOf(place), place, { x = at.x, y = at.y, z = at.z, heading = heading })
	local t = Core.places.types[place.type]
	if t and t.fields and t.fields.step then
		data.step = next_step(place.type)
	end
	local made, why = Core.places.add({
		type = place.type,
		name = free_name(place.type),
		label = place.ownLabel ~= "" and place.ownLabel or nil,
		x = at.x,
		y = at.y,
		z = at.z,
		heading = heading,
		data = data,
	})
	if not made then
		p:notify(L("error." .. tostring(why)), "error")
		return nil
	end
	print(`[staff] #{p.source} {p.fullname}: place {made.id}: copy of {place.id}, {made.type} "{made.name}"`)
	p:notify(L("admin.place_copied", { label = made.label, name = made.name }), "success")
	return made
end

local function one_place(p, id: number)
	local function find()
		for _, place in Core.places.list() do
			if place.id == id then
				return place
			end
		end
		return nil
	end
	local first = find()
	if not first then
		return
	end
	local function tell(ok, why, done: string)
		if ok then
			print(`[staff] #{p.source} {p.fullname}: place {id}: {done}`)
			return p:notify(L("admin.place_saved"), "success")
		end
		p:notify(L("error." .. tostring(why)), "error")
	end
	loop(p, first.label, function()
		local lines = { { label = L("admin.place_goto"), run = function()
			local place = find()
			if place and may(p, "place") then
				Core.life.teleport(p.source, place)
			end
		end } }
		-- Many of the same (fuel pumps, ATMs): walk on with the menu open, and choose again at each.
		table.insert(lines, { label = L("admin.place_copy"), description = L("admin.place_copy_about"), icon = "plus", run = function()
			local place = find()
			local made = place and may(p, "place") and copy_here(p, place)
			if made then
				then_next(p, made, { job = made.data.job })
			end
			return nil
		end })
		if id > 0 then
			-- What the map and the prompt show: the owner's own words, else the type's.
			local now_ = find()
			table.insert(lines, { label = L("admin.place_mapname", { name = now_ and now_.label or "" }), run = function()
				local place = find()
				if not place then
					return "close"
				end
				local form = p:input({ title = place.label, fields = { { name = "label", label = L("admin.place_label"), type = "text", max = 32, default = place.label } } })
				if form and may(p, "place") then
					-- The type's own name, kept as it came, stays in whatever language the server has.
					local text = type(form.label) == "string" and XEL.trim(form.label) or ""
					local ok, why = Core.places.change(id, nil, text == type_label(place.type) and "" or text)
					tell(ok, why, "renamed")
				end
				return nil
			end })
			table.insert(lines, { label = L("admin.place_edit"), run = function()
				local place = find()
				if not place then
					return "close"
				end
				local fields = place_fields(place.type, place)
				local form = p:input({ title = place.label, fields = fields })
				if form and may(p, "place") then
					local ok, why = Core.places.change(id, nil, form.label)
					settle(p, id, fields, form)
					tell(ok, why, "changed")
				end
				return nil
			end })
			table.insert(lines, { label = L("admin.place_move"), run = function()
				local at = may(p, "place") and p:position()
				if at then
					local ok, why = Core.places.change(id, at, nil)
					if ok then
						ok, why = Core.places.turn(id, heading_of(p))
					end
					tell(ok, why, "moved")
				end
			end })
			if shows(Core.places.types[first.type]) then
				-- Where its person stands: on the point, or where the staff stand now, facing their way.
				local own_spot = now_ and type(now_.data.pedAt) == "table"
				table.insert(lines, { label = L("admin.place_stand"), right = L(own_spot and "admin.place_stand_own" or "admin.place_stand_point"), run = function()
					local choice = pick(p, L("admin.place_stand"), {
						{ label = L("admin.place_stand_here"), icon = "plus", value = "here" },
						{ label = L("admin.place_stand_back"), value = "point" },
					})
					local place = find()
					if not choice or not place or not may(p, "place") then
						return nil
					end
					if choice == "point" then
						local ok, why = Core.places.setData(id, "pedAt", nil)
						tell(ok, why, "person on the point")
						return nil
					end
					local at = p:position()
					if not at then
						return nil
					end
					local ok, why = Core.places.setData(id, "pedAt", { x = at.x, y = at.y, z = at.z, heading = heading_of(p) })
					-- Nobody stood there: someone does now, chosen at random.
					local t = Core.places.types[place.type]
					if ok and (place.data.ped == "none" or (place.data.ped == nil and not t.ped)) then
						ok, why = Core.places.setData(id, "ped", "random")
					end
					tell(ok, why, "person placed")
					return nil
				end })
				local seen = now_ and now_.data.seen
				table.insert(lines, { label = L("admin.place_seen"), right = L("admin.seen." .. (if seen == "everyone" or seen == "job" or seen == "staff" then seen else "usual")), run = function()
					local items = {}
					for _, o in seen_options() do
						table.insert(items, { label = o.label, value = o.value == "" and "usual" or o.value })
					end
					local choice = pick(p, L("admin.place_seen"), items)
					if choice and may(p, "place") then
						local ok, why = Core.places.setData(id, "seen", if choice == "usual" then nil else choice)
						tell(ok, why, "seen")
					end
				end })
				table.insert(lines, { label = L("admin.place_mapicon"), right = icon_now(find()), run = function()
					pick_icon(p, id, tell)
				end })
				table.insert(lines, { label = L("admin.place_marker"), right = marker_now(find()), run = function()
					local place = find()
					if not place then
						return "close"
					end
					local fields = marker_fields(place.data)
					local form = p:input({ title = place.label, fields = fields })
					if form and may(p, "place") then
						settle(p, id, fields, form)
						tell(true, nil, "marker")
					end
					return nil
				end })
			end
			table.insert(lines, { label = L("admin.place_remove"), run = function()
				if p:confirm(L("admin.place_remove"), `{first.label} ({first.type} {first.name})`) and may(p, "place") then
					local ok, why = Core.places.remove(id)
					tell(ok, why, "removed")
					return "close"
				end
				return nil
			end })
		end
		return lines
	end, `{type_label(first.type)}, {first.name}`)
end

-- Places as lines, nearest first. `with_type`: say which type each is.
local function place_lines(p, list, with_type: boolean)
	local at = p:position()
	local lines = {}
	for _, place in list do
		local far = at and XEL.distance(place, at) or 0
		local about = { place.name }
		if with_type then
			table.insert(about, 1, type_label(place.type))
		end
		local keys = {}
		for key in place.data do
			table.insert(keys, key)
		end
		table.sort(keys)
		for _, key in keys do
			local value = place.data[key]
			table.insert(about, if type(value) == "table" then key else `{key} {tostring(value)}`)
		end
		table.insert(lines, {
			far = far,
			label = place.label,
			description = table.concat(about, ", "),
			right = far < 10000 and string.format("%d m", far) or "",
			run = function()
				one_place(p, place.id)
			end,
		})
	end
	table.sort(lines, function(a, b)
		return a.far < b.far
	end)
	return lines
end

---------------------------------------------------------------------------
-- /place alone: what a server owner knows. Each job, then each service, with
-- what it needs and what is missing. Scripts say where their types go: `group`,
-- `need`, `jobs`, `next` (see docs/xel_core/places.md).
---------------------------------------------------------------------------

-- The services, in this order. A group a script names that isn't here comes after them.
local GROUPS = { "banks", "garages", "fuel", "repair", "shops", "clothes", "hospital", "prison", "school", "fishing", "delivery", "casino", "jobcenter", "farm" }

-- The service a type shows under: "" for none (a type only for jobs).
local function group_of(t): string
	return t.group or (t.jobs and "" or "other")
end

local function group_label(group: string): string
	local key = "place.group." .. group
	local text = L(key)
	return text ~= key and text or group
end

-- Whether a job needs a type: true, false when it may have some, nil when it isn't for that job.
local function for_job(t, job: string): boolean?
	local def = Core.shared.jobs[job]
	if not t.jobs or job == "unemployed" or (t.except and table.find(t.except, job)) or (t.duty and def and def.duty == false) then
		return nil
	elseif t.jobs == true then
		return true
	elseif t.jobs == "optional" then
		return false
	end
	return if table.find(t.jobs, job) then true else nil
end

local function scope_label(scope): string
	if scope.job then
		local job = Core.shared.jobs[scope.job]
		return job and job.label or scope.job
	end
	return group_label(scope.group)
end

-- The places of a type that count for a job or a service. In a job: those set for it, and what comes
-- after one of them, by its name (where the vehicles of the police garage appear).
local function places_in(type_: string, scope, all, depth: number?)
	local t = Core.places.types[type_]
	local out = {}
	if not t then
		return out
	end
	if scope.job and not t.jobs then
		local names = {}
		for parent, pt in Core.places.types do
			if pt.next == type_ and parent ~= type_ and (depth or 0) < 5 then
				for _, place in places_in(parent, scope, all, (depth or 0) + 1) do
					names[place.name] = true
				end
			end
		end
		for _, place in all do
			if place.type == type_ and names[place.name] then
				table.insert(out, place)
			end
		end
	else
		for _, place in all do
			-- In a service, a job's own garage isn't one for everyone.
			-- A job's own place open to everyone (its showroom) is that job's whatever its settings.
			local mine = if scope.job then (t.public or place.data.job == scope.job) else (t.public or not (t.jobs and place.data.job))
			if place.type == type_ and mine then
				table.insert(out, place)
			end
		end
	end
	return out
end

-- The lines of a job or a service: {type, need, list}, each followed by what comes after it.
-- What comes after is needed once there is one before it.
local function entries(scope, all)
	local mine = {}
	for type_, t in Core.places.types do
		local need
		if scope.job then
			need = for_job(t, scope.job)
		elseif group_of(t) == scope.group then
			need = t.need
		end
		if need ~= nil then
			mine[type_] = need
		end
	end
	local roots = {}
	for type_ in mine do
		local after = false
		for other in mine do
			if other ~= type_ and Core.places.types[other].next == type_ then
				after = true
			end
		end
		if not after then
			table.insert(roots, type_)
		end
	end
	table.sort(roots, function(a, b)
		if mine[a] ~= mine[b] then
			return mine[a]
		end
		return type_label(a) < type_label(b)
	end)
	local out, seen = {}, {}
	local function add(type_: string, need: boolean)
		seen[type_] = true
		local e = { type = type_, need = need, list = places_in(type_, scope, all) }
		table.insert(out, e)
		local next_ = Core.places.types[type_].next
		if next_ and Core.places.types[next_] and not seen[next_] and (scope.job or mine[next_] ~= nil) then
			-- Needed once any type that comes before it has one here (a garage, or the service vehicles).
			local need_it = false
			for parent, pt in Core.places.types do
				if pt.next == next_ and parent ~= next_ and (mine[parent] ~= nil or not scope.job) then
					need_it = need_it or #places_in(parent, scope, all) > 0
				end
			end
			add(next_, need_it)
		end
	end
	for _, type_ in roots do
		if not seen[type_] then
			add(type_, mine[type_])
		end
	end
	for type_, need in mine do -- in a loop of types, if a script made one
		if not seen[type_] then
			add(type_, need)
		end
	end
	return out
end

-- Every job of the server that needs a place, then every service there are types for.
local function scopes()
	local list = {}
	local jobs = {}
	for name, def in Core.shared.jobs do
		if name ~= "unemployed" then
			table.insert(jobs, { job = name, label = def.label or name })
		end
	end
	table.sort(jobs, function(a, b)
		return a.label < b.label
	end)
	for _, scope in jobs do
		local needs = false
		for _, t in Core.places.types do
			needs = needs or for_job(t, scope.job) == true
		end
		if needs then
			table.insert(list, scope)
		end
	end
	local groups = {}
	for _, t in Core.places.types do
		local g = group_of(t)
		if g ~= "" then
			groups[g] = true
		end
	end
	for _, g in GROUPS do
		if groups[g] then
			table.insert(list, { group = g })
			groups[g] = nil
		end
	end
	local rest = {}
	for g in groups do
		if g ~= "other" then
			table.insert(rest, g)
		end
	end
	table.sort(rest, function(a, b)
		return group_label(a) < group_label(b)
	end)
	for _, g in rest do
		table.insert(list, { group = g })
	end
	if groups.other then
		table.insert(list, { group = "other" })
	end
	return list
end

-- The name a new one starts with: after a place of the type before it that has none yet, its name.
local function name_for(type_: string, scope, all): string
	local taken = {}
	for _, place in Core.places.list(type_) do
		taken[place.name] = true
	end
	for parent, pt in Core.places.types do
		if pt.next == type_ and parent ~= type_ then
			for _, place in places_in(parent, scope, all) do
				if not taken[place.name] then
					return place.name
				end
			end
		end
	end
	return free_name(type_)
end

-- After a place, the one its type says comes next: they walk there with the menu open, then choose.
-- Then the one after that, and so on (each point on the way of a driving test).
function then_next(p, place, scope)
	for _ = 1, 50 do
		local t = Core.places.types[place.type]
		local next_ = t and t.next
		local nt = next_ and Core.places.types[next_]
		if not nt then
			return
		end
		local choice = p:menu({
			title = type_label(next_),
			subtitle = L("admin.place_next", { label = place.label, next = type_label(next_), about = type_about(next_) }),
			items = { { label = L("admin.place_next_here"), icon = "plus", value = "here" }, { label = L("admin.place_next_later"), value = "later" } },
		})
		local at = choice == "here" and may(p, "place") and p:position()
		if not at then
			return
		end
		local name = place.name
		for _, other in Core.places.list(next_) do
			if other.name == name then
				name = free_name(next_)
				break
			end
		end
		local made, why = Core.places.add({ type = next_, name = name, x = at.x, y = at.y, z = at.z, heading = heading_of(p) })
		if not made then
			return p:notify(L("error." .. tostring(why)), "error")
		end
		if nt.fields and nt.fields.step then
			Core.places.setData(made.id, "step", next_step(next_) )
		end
		if scope and scope.job and nt.jobs then
			Core.places.setData(made.id, "job", scope.job)
		end
		print(`[staff] #{p.source} {p.fullname}: place {made.id}: {next_} "{made.name}"`)
		p:notify(L("admin.place_made", { label = made.label }), "success")
		place = made
	end
end

-- One more of a type, where they stand and face: a short form, every answer filled in already.
-- In a job, it is that job's: nothing to ask about it.
local function put_here(p, type_: string, scope)
	scope = scope or {}
	local t = Core.places.types[type_]
	local all = Core.places.list()
	local fields = {
		{ name = "label", label = L("admin.place_label"), type = "text", max = 32, default = type_label(type_) },
		{ name = "name", label = L("admin.place_name"), type = "text", min = 1, max = 40, default = name_for(type_, scope, all), required = true },
	}
	local own_job = scope.job and t and t.jobs and not t.public and scope.job
	if not scope.job then
		table.insert(fields, job_field({}))
	end
	for _, field in own_fields(type_, {}, true) do
		table.insert(fields, field)
	end
	if shows(t) then
		for _, list in { people_fields({}), map_fields(type_), marker_fields({}) } do
			table.move(list, 1, #list, #fields + 1, fields)
		end
	end
	local text = scope.job and L("admin.place_here_for", { job = scope_label(scope) }) or L("admin.place_here")
	local form = p:input({ title = type_label(type_), text = text, fields = fields, confirm = L("admin.place_create") })
	local at = form and may(p, "place") and p:position()
	if not at then
		return
	end
	-- Kept as it came, the label stays the type's own, in whatever language the server has then.
	local label = form.label ~= type_label(type_) and form.label or nil
	local place, why = Core.places.add({ type = type_, name = form.name, label = label, x = at.x, y = at.y, z = at.z, heading = heading_of(p) })
	if not place then
		return p:notify(L("error." .. tostring(why)), "error")
	end
	settle(p, place.id, fields, form)
	if own_job then
		Core.places.setData(place.id, "job", own_job)
	end
	local typed = type(form.mapicon) == "string" and XEL.trim(form.mapicon) or ""
	if typed ~= "" then
		local icon = if typed:lower() == "none" then "none" else icon_of(typed)
		if icon then
			set_icon(place.id, icon)
		else
			p:notify(L("admin.place_icon_bad", { text = typed }), "error", 9000)
		end
	end
	print(`[staff] #{p.source} {p.fullname}: place {place.id}: {type_} "{place.label}"`)
	p:notify(L("admin.place_made", { label = place.label }), "success")
	then_next(p, place, scope)
end

-- A type in a job or a service: one more here, or one of those there already.
local function one_type(p, type_: string, scope)
	loop(p, type_label(type_), function()
		local lines = place_lines(p, places_in(type_, scope, Core.places.list()), false)
		table.insert(lines, 1, { label = L("admin.place_put"), description = type_about(type_), icon = "plus", run = function()
			if may(p, "place") then
				put_here(p, type_, scope)
			end
		end })
		return lines
	end, `{scope_label(scope)}: {type_about(type_)}`)
end

-- What a type is called in the menu: the core's words for it when the type's own name says too little.
local function line_label(type_: string): string
	local key = "place.line." .. type_
	local text = L(key)
	return text ~= key and text or type_label(type_)
end

-- One line of a checklist: how many there are and the nearest, or MISSING.
local function entry_line(p, e, scope, at)
	local n, right = #e.list, nil
	if n == 0 then
		right = e.need and L("admin.place_missing") or "0"
	else
		local least = math.huge
		for _, place in e.list do
			least = math.min(least, at and XEL.distance(place, at) or math.huge)
		end
		right = least < 10000 and `{n} · {string.format("%d m", least)}` or tostring(n)
	end
	return {
		label = line_label(e.type),
		description = e.need and type_about(e.type) or L("admin.place_optional", { about = type_about(e.type) }),
		right = right,
		icon = if e.need then (if n > 0 then "check" else "alert") else nil,
		run = function()
			one_type(p, e.type, scope)
		end,
	}
end

local function one_scope(p, scope)
	loop(p, scope_label(scope), function()
		local at, lines = p:position(), {}
		for _, e in entries(scope, Core.places.list()) do
			table.insert(lines, entry_line(p, e, scope, at))
		end
		return lines
	end, L(scope.job and "admin.place_job_sub" or "admin.place_group_sub"))
end

-- Every point still missing, everywhere: picking one puts it here.
local function missing_lines(p)
	local all, lines = Core.places.list(), {}
	for _, scope in scopes() do
		for _, e in entries(scope, all) do
			if e.need and #e.list == 0 then
				table.insert(lines, {
					label = `{scope_label(scope)}: {line_label(e.type)}`,
					description = type_about(e.type),
					icon = "alert",
					run = function()
						if may(p, "place") then
							put_here(p, e.type, scope)
						end
					end,
				})
			end
		end
	end
	return lines
end

function Admin.places(p)
	if not may(p, "place") then
		return
	end
	loop(p, L("admin.places"), function()
		local all, lines, missing = Core.places.list(), {}, 0
		for _, scope in scopes() do
			local need, done, count, lacks = 0, 0, 0, {}
			for _, e in entries(scope, all) do
				count += #e.list
				if e.need then
					need += 1
					if #e.list > 0 then
						done += 1
					else
						table.insert(lacks, line_label(e.type))
					end
				end
			end
			missing += need - done
			table.insert(lines, {
				label = scope_label(scope),
				description = #lacks > 0 and L("admin.place_lacks", { list = table.concat(lacks, ", ") }) or nil,
				right = need > 0 and `{done}/{need}` or tostring(count),
				icon = if need == 0 then nil elseif done == need then "check" else "alert",
				run = function()
					one_scope(p, scope)
				end,
			})
		end
		table.insert(lines, 1, {
			label = L("admin.place_whats_missing"),
			right = tostring(missing),
			icon = missing > 0 and "alert" or "check",
			run = function()
				loop(p, L("admin.place_whats_missing"), function()
					local list = missing_lines(p)
					if #list == 0 then
						return { { label = L("admin.place_none_missing"), icon = "check", run = function()
							return "close"
						end } }
					end
					return list
				end)
			end,
		})
		table.insert(lines, { label = L("admin.place_near"), right = tostring(#all), run = function()
			loop(p, L("admin.place_near"), function()
				return place_lines(p, Core.places.list(), true)
			end)
		end })
		return lines
	end)
end

---------------------------------------------------------------------------

function Admin.open(p)
	loop(p, L("admin.title"), function()
		local lines = {}
		if may(p, "playerinfo") then
			table.insert(lines, { label = L("admin.people"), right = tostring(#XEL.getPlayers()), run = function()
				people(p)
			end })
		end
		if may(p, "car") or may(p, "dv") then
			table.insert(lines, { label = L("admin.vehicles"), run = function()
				vehicles(p)
			end })
		end
		if may(p, "place") then
			table.insert(lines, { label = L("admin.places"), right = tostring(#Core.places.list()), run = function()
				Admin.places(p)
			end })
		end
		if may(p, "broadcast") then
			table.insert(lines, { label = L("admin.broadcast"), run = function()
				local text = ask(p, L("admin.broadcast"), { name = "text", label = L("admin.text"), type = "text", min = 1, max = 200, required = true })
				if text then
					run(p, "broadcast", { text = text })
				end
			end })
		end
		for _, name in { "coords", "xel", "saveall" } do
			if may(p, name) then
				table.insert(lines, { label = L("admin." .. name), run = function()
					run(p, name)
				end })
			end
		end
		return lines
	end)
end
