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

-- A readable name for the script that brings types of places.
local function script_label(resource: string): string
	local key = "place.script." .. resource
	local text = L(key)
	return text ~= key and text or resource
end

-- A setting whose help ends in a list ("what it sells: general, hardware") is a choice.
local function choices_of(help: string, current: any)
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

-- The settings every place may have, then those of its type.
local function place_fields(type_: string, place)
	local data = place and place.data or {}
	local fields = {
		{ name = "label", label = L("admin.place_label"), type = "text", max = 60, default = place and place.ownLabel or "" },
		job_field(data),
		{ name = "radius", label = L("admin.place_radius"), type = "text", max = 5, default = data.radius and tostring(data.radius) or "" },
		{ name = "ped", label = L("admin.place_ped"), type = "text", max = 80, default = data.ped or "" },
	}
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
		if field.name ~= "label" and field.name ~= "name" then
			local ok, why = Core.places.setData(id, field.name, value_of(form[field.name]))
			if not ok then
				p:notify(L("error." .. tostring(why)), "error")
			end
		end
	end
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

-- After a garage, where its vehicles appear: they walk there with the menu open, then choose.
local function then_next(p, place)
	local t = Core.places.types[place.type]
	local next_ = t and t.next
	if not next_ or not Core.places.types[next_] then
		return
	end
	local choice = p:menu({
		title = type_label(next_),
		subtitle = L("admin.place_next", { label = place.label }),
		items = { { label = L("admin.place_next_here"), icon = "plus", value = "here" }, { label = L("admin.place_next_later"), value = "later" } },
	})
	local at = choice == "here" and may(p, "place") and p:position()
	if not at then
		return
	end
	local made, why = Core.places.add({ type = next_, name = place.name, x = at.x, y = at.y, z = at.z, heading = heading_of(p) })
	if not made then
		return p:notify(L("error." .. tostring(why)), "error")
	end
	print(`[staff] #{p.source} {p.fullname}: place {made.id}: {next_} "{made.name}"`)
	p:notify(L("admin.place_made", { label = made.label }), "success")
end

-- One more of a type, where they stand and face: a short form, every answer filled in already.
local function put_here(p, type_: string)
	local fields = { { name = "label", label = L("admin.place_label"), type = "text", max = 60, default = type_label(type_) } }
	table.insert(fields, { name = "name", label = L("admin.place_name"), type = "text", min = 1, max = 40, default = free_name(type_), required = true })
	table.insert(fields, job_field({}))
	for _, field in own_fields(type_, {}, true) do
		table.insert(fields, field)
	end
	local form = p:input({ title = type_label(type_), text = L("admin.place_here"), fields = fields, confirm = L("admin.place_create") })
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
	print(`[staff] #{p.source} {p.fullname}: place {place.id}: {type_} "{place.label}"`)
	p:notify(L("admin.place_made", { label = place.label }), "success")
	then_next(p, place)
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
		if id > 0 then
			table.insert(lines, { label = L("admin.place_rename"), run = function()
				local place = find()
				if not place then
					return "close"
				end
				local form = p:input({ title = place.label, fields = { { name = "label", label = L("admin.place_label"), type = "text", max = 60, default = place.ownLabel } } })
				if form and may(p, "place") then
					local ok, why = Core.places.change(id, nil, form.label or "")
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
			table.insert(about, `{key} {tostring(place.data[key])}`)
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

-- A type: one more here, or one of those there already.
local function one_type(p, type_: string)
	loop(p, type_label(type_), function()
		local lines = place_lines(p, Core.places.list(type_), false)
		table.insert(lines, 1, { label = L("admin.place_put"), description = type_about(type_), icon = "plus", run = function()
			if may(p, "place") then
				put_here(p, type_)
			end
		end })
		return lines
	end, type_about(type_))
end

local function counts(): { [string]: number }
	local n = {}
	for _, place in Core.places.list() do
		n[place.type] = (n[place.type] or 0) + 1
	end
	return n
end

-- A script: every type of place it brings.
local function one_script(p, resource: string)
	loop(p, script_label(resource), function()
		local n, lines = counts(), {}
		for type_, t in Core.places.types do
			if t.resource == resource then
				table.insert(lines, {
					label = t.label,
					description = type_about(type_),
					right = tostring(n[type_] or 0),
					run = function()
						one_type(p, type_)
					end,
				})
			end
		end
		table.sort(lines, function(a, b)
			return a.label < b.label
		end)
		return lines
	end, resource)
end

-- /place alone: the scripts that bring places, then their types.
function Admin.places(p)
	if not may(p, "place") then
		return
	end
	loop(p, L("admin.places"), function()
		local n, scripts = counts(), {}
		for type_, t in Core.places.types do
			local s = scripts[t.resource] or { types = 0, places = 0 }
			s.types += 1
			s.places += n[type_] or 0
			scripts[t.resource] = s
		end
		local lines = {}
		for resource, s in scripts do
			table.insert(lines, {
				label = script_label(resource),
				description = L("admin.place_types", { n = s.types }),
				right = tostring(s.places),
				run = function()
					one_script(p, resource)
				end,
			})
		end
		table.sort(lines, function(a, b)
			return a.label < b.label
		end)
		table.insert(lines, 1, { label = L("admin.place_near"), right = tostring(#Core.places.list()), run = function()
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
