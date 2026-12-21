-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- /farm: staff make and change jobs where they stand. Every screen reads the job again, and every change goes through
-- `change`: checked like anything that comes from outside, kept at once, and true for everyone from then on.

local record = player -- the platform's player(id): elsewhere `player` is a character
local PERMISSION = "command.farm"

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = copy(v)
	end
	return out
end

---------------------------------------------------------------------------
-- The points of the job they are at, shown to them
---------------------------------------------------------------------------

local showing = {} -- player number -> the id of the job whose points they see

local function plan_of(job)
	local out = {}
	local function add(list, name: string, mark)
		for i, s in list do
			table.insert(out, { s[1], s[2], s[3], #list > 1 and `{name} {i}` or name, if Jobs.marked(job, s) then false else mark })
		end
	end
	add(job.start, Named("fields", "start"), Jobs.markOf(job))
	add(job.garage, Named("fields", "car"), Jobs.markOf(job))
	for i, step in job.steps do
		add(step.spots, `{i}. {StepName(step)}`, Jobs.markOf(job, step))
	end
	return out
end

local function show_plan(source: number?)
	local job = source and Jobs.all[showing[source] or ""]
	if source then
		net.emit(source, "xel_farm:plan", job and plan_of(job) or false)
		if not job then
			showing[source] = nil
		end
	end
end

---------------------------------------------------------------------------
-- Changing a job
---------------------------------------------------------------------------

local function refused(player, wrong: string?)
	-- "steps.2.cargo": the last part is what they know it by.
	player:notify(Say("wrong", { field = Named("fields", (wrong or "?"):match("[^.]+$") or "?") }), "error", 8000)
end

-- `fn` changes a copy of the job as it is now. True once it is kept.
local function change(player, id: string, fn): boolean
	local old = Jobs.all[id]
	if not player.source or not player:can(PERMISSION) then
		return false
	elseif not old then
		player:notify(Say("gone"), "error")
		return false
	end
	local raw = copy(old)
	fn(raw)
	local job, wrong = Jobs.check(raw)
	if not job then
		refused(player, wrong)
		return false
	end
	job.id, job.live = id, old.live
	local word, what = Jobs.missing(job)
	Jobs.save(job)
	if old.live and word then
		player:notify(`{Say("isOff", { job = job.label })} {Say(word, { step = what })}`, "warning", 8000)
	end
	for source, shown in showing do
		if shown == id then
			show_plan(source)
		end
	end
	return true
end

local function create(player, job): string?
	if not player:can(PERMISSION) then
		return nil
	end
	job.id, job.live = Jobs.newId(job.label), false
	Jobs.save(job)
	return job.id
end

---------------------------------------------------------------------------
-- Points: walk, press, walk, press
---------------------------------------------------------------------------

local placing = {} -- player number -> what gets the next press

net.on("xel_farm:spot", function(source, heading)
	local resolve = placing[source]
	if resolve and XEL.cooldown(source, "spot", 0.3) then
		placing[source] = nil
		resolve(if heading == "next" then "next" else tonumber(heading) or 0)
	end
end)

local function spot_of(player, heading: number?)
	local at = player:position()
	local turn = heading and heading == heading and math.abs(heading) <= 720 and heading % 360 or nil
	return at and { at.x, at.y, at.z, turn }
end

-- Waits. The points they put down for `what`, each kept by `keep` as it comes; one only with `one`. How many, or nil
-- when they left in the middle.
local function walk(player, what: string, one: boolean, keep): number?
	local n = 0
	local keys = XEL.shared.config.keys
	local key = tostring(keys and keys.cancel or "x"):upper()
	while player.source do
		local source = player.source
		net.emit(source, "xel_farm:placing", Say("placing", { what = what, n = n + 1, key = key }))
		local answer = XEL.await(function(resolve)
			placing[source] = resolve
			set_timeout(600000, function()
				if placing[source] == resolve then
					placing[source] = nil
					resolve(nil)
				end
			end)
		end)
		if not answer or answer == "next" or not player.source then
			break
		end
		local spot = spot_of(player, answer)
		if spot and keep(spot) then
			n += 1
		else
			break
		end
		if one then
			break
		end
	end
	if not player.source then
		return nil
	end
	net.emit(player.source, "xel_farm:placing", false)
	return n
end

local function drop_placing(source: number)
	local resolve = placing[source]
	placing[source], showing[source] = nil, nil
	if resolve then
		resolve(nil)
	end
end
XEL.on("playerUnloaded", function(_, _, source)
	drop_placing(source)
end)
on("player_left", function(p)
	drop_placing(p.id)
end)

-- What has no point yet: {name, one, add(job, spot)}. A step done with the places of the map needs none.
local function unplaced(job)
	local out = {}
	if #job.start == 0 then
		table.insert(out, { name = Named("fields", "start"), one = true, add = function(j, spot)
			j.start = { spot }
		end })
	end
	if job.car ~= "" and #job.garage == 0 then
		table.insert(out, { name = Say("carSpots"), one = false, add = function(j, spot)
			table.insert(j.garage, spot)
		end })
	end
	for i, step in job.steps do
		if #step.spots == 0 and not step.map then
			table.insert(out, { name = `{i}. {StepName(step)}`, one = false, add = function(j, spot)
				if j.steps[i] then
					table.insert(j.steps[i].spots, spot)
				end
			end })
		end
	end
	return out
end

local function place_all(player, id: string)
	showing[player.source] = id
	show_plan(player.source)
	for _, want in unplaced(Jobs.all[id]) do
		local n = walk(player, want.name, want.one, function(spot)
			return change(player, id, function(job)
				want.add(job, spot)
			end)
		end)
		if not n then
			return
		end
	end
end

---------------------------------------------------------------------------
-- Forms, made from the fields themselves
---------------------------------------------------------------------------

local function item_options()
	local list = {}
	for name, item in XEL.shared.items do
		table.insert(list, { value = name, label = item.label })
	end
	table.sort(list, function(a, b)
		return a.label < b.label
	end)
	table.insert(list, 1, { value = "", label = Say("nothing") })
	return list
end

local function job_options(key: string)
	local list = {}
	for name, job in XEL.shared.jobs do
		if key == "job" or job.society then
			table.insert(list, { value = name, label = job.label })
		end
	end
	table.sort(list, function(a, b)
		return a.label < b.label
	end)
	table.insert(list, 1, { value = "", label = Say(key == "job" and "anyone" or "none") })
	return list
end

local function gesture_options(current: string)
	local list = { { value = "", label = Say("none") } }
	for _, name in GestureOrder do
		table.insert(list, { value = name, label = Named("gestures", name) })
	end
	if current ~= "" and not Gestures[current] then
		table.insert(list, { value = current, label = current:sub(-40) })
	end
	return list
end

-- Waits. The new values of `keys`, or nil when they cancel. `specs`: Fields or the like; `names`: other labels.
local function form(player, title: string, specs, keys, current, names)
	local fields = {}
	for _, key in keys do
		local f, label = specs[key], names and names[key] or Named("fields", key)
		local value = current[key]
		if value == nil then
			value = f.default
		end
		local field = { name = key, label = label, default = value }
		if f.type == "number" then
			field.type, field.min, field.max, field.decimals, field.required = "number", f.min, f.max, f.decimals, true
		elseif f.type == "check" then
			field.type = "check"
		elseif f.type == "select" then
			field.type, field.options = "select", {}
			for i, o in f.options do
				local label = if o == "" and f.usual then Say(f.usual) else Named("options", o)
				field.options[i] = { value = o, label = if MarkerUntried[o] then Say("untried", { label = label }) else label }
			end
		elseif f.type == "item" then
			field.type, field.options = "select", item_options()
		elseif f.type == "job" then
			field.type, field.options = "select", job_options(key)
		elseif f.type == "gesture" then
			field.type, field.options = "select", gesture_options(value)
		else
			field.max = f.max or 80
		end
		table.insert(fields, field)
		if f.type == "gesture" then
			table.insert(fields, { name = "ownGesture", label = Named("fields", "ownGesture"), max = 160 })
		end
	end
	local out = player:input({ title = title, fields = fields })
	if not out then
		return nil
	end
	for _, key in keys do
		if out[key] == nil then
			out[key] = "" -- emptied
		end
	end
	if out.ownGesture then
		out.gesture = out.ownGesture
	end
	out.ownGesture = nil
	return out
end

local function merge(into, values)
	for key, value in values do
		into[key] = value
	end
end

-- A list of small things (items, prices...): choose one to change or remove it, or add one. `at(job)` gives the list.
local function edit_list(player, id: string, title: string, specs, keys, at, describe)
	while true do
		local job = Jobs.all[id]
		local list = job and at(job)
		if not list then
			return
		end
		local items = {}
		for i, entry in list do
			local text, right = describe(entry, list)
			items[i] = { label = text, right = right, icon = "bag", value = i }
		end
		table.insert(items, { label = Say("add"), icon = "plus", value = 0 })
		local i = player:menu({ title = title, subtitle = job.label, items = items })
		if not i then
			return
		end
		local all = table.clone(keys)
		local with = specs
		if i > 0 then
			with = table.clone(specs)
			with.remove = { type = "check", default = false }
			table.insert(all, "remove")
		end
		local values = form(player, title, with, all, list[i] or {})
		if values then
			change(player, id, function(j)
				local now_ = at(j)
				if not now_ then
					return
				elseif values.remove then
					table.remove(now_, i)
				else
					values.remove = nil
					if i > 0 and now_[i] then
						merge(now_[i], values)
					else
						table.insert(now_, values)
					end
				end
			end)
		end
	end
end

---------------------------------------------------------------------------
-- A step
---------------------------------------------------------------------------

local LOOK = { "label", "prompt", "seconds", "gesture", "prop", "tool", "wear" }
local WHERE = { "pick", "count", "map", "radius", "stock", "back" }
local OWN = { "cargo", "item", "per", "into", "batch" }
local PAY = { "pay", "perKm", "tip", "limit", "late", "damage", "level", "xp" }
local MARK = { "marker", "markerColour", "markerSize" }
local BY = { "by" }

-- Recipes have a form of their own: up to three things in, and three out.
local RECIPE, RECIPE_KEYS, RECIPE_NAMES = {}, {}, {}
for _, side in { "take", "give" } do
	for n = 1, 3 do
		local key = side .. n
		RECIPE[key], RECIPE[key .. "n"] = { type = "item", default = "" }, { type = "number", min = 1, max = 1000, default = 1 }
		RECIPE_NAMES[key .. "n"] = "many"
		table.insert(RECIPE_KEYS, key)
		table.insert(RECIPE_KEYS, key .. "n")
	end
end

local function edit_recipes(player, id: string, index: number)
	while true do
		local job = Jobs.all[id]
		local step = job and job.steps[index]
		if not step or not step.recipes then
			return
		end
		local items = {}
		for i, r in step.recipes do
			items[i] = { label = Listed(r.take), description = `> {Listed(r.give)}`, icon = "move", value = i }
		end
		table.insert(items, { label = Say("add"), icon = "plus", value = 0 })
		local i = player:menu({ title = Say("recipes"), subtitle = StepName(step), items = items })
		if not i then
			return
		end
		local flat, old, names = {}, step.recipes[i], {}
		for _, side in { "take", "give" } do
			for n, entry in old and old[side] or {} do
				flat[side .. n], flat[side .. n .. "n"] = entry.name, entry.count
			end
		end
		for key, word in RECIPE_NAMES do
			names[key] = Named("fields", word)
		end
		local specs, keys = table.clone(RECIPE), table.clone(RECIPE_KEYS)
		if old then
			specs.remove = { type = "check", default = false }
			table.insert(keys, "remove")
		end
		local v = form(player, Say("recipes"), specs, keys, flat, names)
		if v then
			local new = { take = {}, give = {} }
			for _, side in { "take", "give" } do
				for n = 1, 3 do
					if v[side .. n] ~= "" then
						table.insert(new[side], { name = v[side .. n], count = v[`{side}{n}n`] })
					end
				end
			end
			change(player, id, function(j)
				local list = j.steps[index] and j.steps[index].recipes
				if not list then
					return
				elseif v.remove or #new.take == 0 then
					table.remove(list, i)
				else
					list[if i > 0 and list[i] then i else #list + 1] = new
				end
			end)
		end
	end
end

local LISTS = {
	items = { keys = { "name", "count" }, icon = "bag", describe = function(e)
		return ItemLabel(e.name), `x {e.count}`
	end },
	draw = { keys = { "name", "count", "weight", "level" }, icon = "star", describe = function(e, list)
		local total = 0
		for _, other in list do
			total += other.weight
		end
		return e.name == "" and Say("nothing") or `{e.count} x {ItemLabel(e.name)}`, string.format("%.0f %%", e.weight / total * 100)
	end },
	prices = { keys = { "name", "min", "max", "drop", "back" }, icon = "cash", describe = function(e)
		return ItemLabel(e.name), `{XEL.money(e.min)} - {XEL.money(e.max)}`
	end },
}

local function edit_points(player, id: string, index: number?)
	local function list_of(job)
		if not index then
			return job.garage
		end
		return job.steps[index] and job.steps[index].spots
	end
	while true do
		local job = Jobs.all[id]
		local list = job and list_of(job)
		if not list then
			return
		end
		local name = index and StepName(job.steps[index]) or Say("carSpots")
		local items = { { label = Say("pointsMany"), description = Say("pointsManyHelp"), icon = "move", value = "many" } }
		if index then -- which way a vehicle faces only comes with the key
			table.insert(items, 1, { label = Say("pointHere"), icon = "plus", value = "here" })
		end
		if #list > 0 then
			table.insert(items, { label = Say("pointNearest"), icon = "trash", value = "nearest" })
			table.insert(items, { label = Say("pointsNone"), icon = "cross", value = "none" })
		end
		for i in list do
			table.insert(items, { label = Say("pointGo", { n = i }), icon = "pin", value = i })
		end
		local choice = player:menu({ title = `{name}: {Say("placed", { count = #list })}`, subtitle = index and Say("pointsHelp") or nil, items = items })
		if not choice then
			return
		end
		local function add(spot)
			return change(player, id, function(j)
				table.insert(list_of(j), spot)
			end)
		end
		if choice == "here" then
			local spot = spot_of(player)
			if spot then
				add(spot)
			end
		elseif choice == "many" then
			walk(player, name, false, add)
		elseif choice == "none" then
			change(player, id, function(j)
				table.clear(list_of(j))
			end)
		elseif choice == "nearest" then
			local at = player:position()
			change(player, id, function(j)
				local best, least = nil, math.huge
				for i, s in list_of(j) do
					local d = XEL.distance(at, { x = s[1], y = s[2], z = s[3] })
					if d < least then
						best, least = i, d
					end
				end
				if best then
					table.remove(list_of(j), best)
				end
			end)
		elseif list[choice] then
			player:teleport({ x = list[choice][1], y = list[choice][2], z = list[choice][3] })
		end
	end
end

local function edit_step(player, id: string, index: number)
	while true do
		local job = Jobs.all[id]
		local step = job and job.steps[index]
		if not step then
			return
		end
		local kind = Kinds[step.kind]
		local specs = Jobs.stepFields(step.kind)
		local function of(keys)
			local out = {}
			for _, key in keys do
				if specs[key] then
					table.insert(out, key)
				end
			end
			return out
		end
		local items = {
			{ label = Say("points"), description = Say("pointsHelp"), right = tostring(#step.spots), icon = "pin", value = "points" },
			{ label = Say("stepLook"), icon = "paper", value = LOOK },
			{ label = Say("stepWhere"), icon = "split", value = WHERE },
			{ label = Say("stepMark"), icon = "pin", value = MARK },
			{ label = Say("stepBy"), right = Named("options", step.by or "foot"), icon = "car", value = BY },
		}
		for _, key in { "items", "draw", "prices" } do
			if specs[key] then
				table.insert(items, { label = Say(key), right = tostring(#step[key]), icon = LISTS[key].icon, value = key })
			end
		end
		if specs.recipes then
			table.insert(items, { label = Say("recipes"), right = tostring(#step.recipes), icon = "move", value = "recipes" })
		end
		if #of(OWN) > 0 then
			table.insert(items, { label = Say("stepOwn"), icon = "gear", value = OWN })
		end
		if kind and kind.ownFields and #kind.ownFields > 0 then
			table.insert(items, { label = Say("stepOwn"), icon = "gear", value = "own" })
		end
		table.insert(items, { label = Say("stepPay"), icon = "cash", value = PAY })
		table.insert(items, { label = Say("up"), icon = "left", value = "up", disabled = index == 1 })
		table.insert(items, { label = Say("down"), icon = "right", value = "down", disabled = index == #job.steps })
		table.insert(items, { label = Say("double"), icon = "plus", value = "double" })
		table.insert(items, { label = Say("remove"), icon = "trash", value = "remove" })
		local title = `{index}. {StepName(step)}`
		local choice = player:menu({ title = title, subtitle = KindName(step.kind), items = items })
		if not choice then
			return
		elseif choice == "points" then
			edit_points(player, id, index)
		elseif choice == "recipes" then
			edit_recipes(player, id, index)
		elseif choice == "own" then
			local fields = {}
			for i, f in kind.ownFields do
				fields[i] = { name = f.name, label = f.label, type = f.type, min = f.min, max = f.max, default = if step.own[f.name] ~= nil then step.own[f.name] else f.default }
			end
			local values = player:input({ title = kind.label, fields = fields })
			if values then
				change(player, id, function(j)
					if j.steps[index] then
						j.steps[index].own = values
					end
				end)
			end
		elseif type(choice) == "table" then
			local values = form(player, title, specs, of(choice), step)
			if values then
				change(player, id, function(j)
					if j.steps[index] then
						merge(j.steps[index], values)
					end
				end)
			end
		elseif LISTS[choice] then
			edit_list(player, id, Say(choice), StepFields[choice].fields, LISTS[choice].keys, function(j)
				return j.steps[index] and j.steps[index][choice]
			end, LISTS[choice].describe)
		elseif choice == "up" or choice == "down" then
			local to = index + (choice == "up" and -1 or 1)
			if change(player, id, function(j)
				j.steps[index], j.steps[to] = j.steps[to], j.steps[index]
			end) then
				index = to
			end
		elseif choice == "double" then
			change(player, id, function(j)
				table.insert(j.steps, index + 1, copy(j.steps[index]))
			end)
			return
		elseif choice == "remove" then
			change(player, id, function(j)
				table.remove(j.steps, index)
			end)
			return
		end
	end
end

local function edit_steps(player, id: string)
	while true do
		local job = Jobs.all[id]
		if not job then
			return
		end
		local items = {}
		for i, step in job.steps do
			items[i] = {
				label = `{i}. {StepName(step)}`,
				description = KindName(step.kind),
				right = Say("placed", { count = #step.spots }),
				icon = "pin",
				value = i,
			}
		end
		table.insert(items, { label = Say("addStep"), icon = "plus", value = 0, disabled = #job.steps >= 20 })
		local i = player:menu({ title = Say("steps"), subtitle = job.label, items = items })
		if not i then
			return
		elseif i > 0 then
			edit_step(player, id, i)
		else
			local kinds = {}
			for n, kind in KindOrder do
				kinds[n] = { label = KindName(kind), description = Say("help_" .. kind, nil, kind), value = kind }
			end
			local kind = player:menu({ title = Say("addStep"), items = kinds })
			if kind and change(player, id, function(j)
				table.insert(j.steps, { kind = kind })
			end) then
				edit_step(player, id, #Jobs.all[id].steps)
			end
		end
	end
end

---------------------------------------------------------------------------
-- The vehicle and the clothes
---------------------------------------------------------------------------

local function set_car(player, id: string, model: string, label: string)
	return change(player, id, function(job)
		job.car, job.carLabel = model, label
	end)
end

local function search_car(player, id: string)
	local asked = player:input({ title = Say("carSearch"), fields = { { name = "name", label = Say("carName"), required = true, max = 30 } } })
	if not asked then
		return
	end
	local models = type(call) == "function" and call("xel_core", "vehicleModels") or {}
	local wanted, items = asked.name:lower(), {}
	for name, entry in models or {} do
		if name:find(wanted, 1, true) or entry.label:lower():find(wanted, 1, true) then
			table.insert(items, { label = entry.label, icon = "car", value = entry })
		end
	end
	if #items == 0 then
		return player:notify(Say("carNone"), "warning")
	end
	table.sort(items, function(a, b)
		return a.label < b.label
	end)
	local entry = player:menu({ title = Say("carSearch"), items = items })
	if entry then
		set_car(player, id, entry.model, entry.label)
	end
end

local function edit_car(player, id: string)
	while true do
		local job = Jobs.all[id]
		if not job then
			return
		end
		local items = {
			{ label = Say("carHere"), icon = "car", value = "here" },
			{ label = Say("carSearch"), icon = "binoculars", value = "search" },
		}
		if job.car ~= "" then
			table.insert(items, { label = Say("carSettings"), right = XEL.money(job.deposit), icon = "cash", value = "form" })
			table.insert(items, { label = Say("carSpots"), right = tostring(#job.garage), icon = "pin", value = "spots" })
			table.insert(items, { label = Say("carNo"), icon = "cross", value = "none" })
		end
		local choice = player:menu({ title = Say("car"), subtitle = job.car ~= "" and (job.carLabel ~= "" and job.carLabel or job.car) or Say("none"), items = items })
		if not choice then
			return
		elseif choice == "here" then
			local who = record(player.source)
			local model = who and type(who.car) == "table" and type(car_model) == "function" and car_model(who.car.object)
			if not model then
				player:notify(Say("carNotIn"), "warning")
			else
				local label = ""
				for _, entry in type(call) == "function" and call("xel_core", "vehicleModels") or {} do
					if entry.model == model then
						label = entry.label
					end
				end
				set_car(player, id, model, label)
			end
		elseif choice == "search" then
			search_car(player, id)
		elseif choice == "form" then
			local values = form(player, Say("car"), Fields, { "carLabel", "deposit" }, job)
			if values then
				change(player, id, function(j)
					merge(j, values)
				end)
			end
		elseif choice == "spots" then
			edit_points(player, id, nil)
		else
			set_car(player, id, "", "")
		end
	end
end

local worn = {} -- player number -> what waits for the clothes of their game
net.on("xel_farm:worn", function(source, look)
	local resolve = worn[source]
	if resolve then
		worn[source] = nil
		resolve(look)
	end
end)

local function clothes_now(player)
	local source = player.source
	return XEL.await(function(resolve)
		worn[source] = resolve
		net.emit(source, "xel_farm:wearing")
		set_timeout(3000, function()
			if worn[source] == resolve then
				worn[source] = nil
				resolve(nil)
			end
		end)
	end)
end

local function edit_outfit(player, id: string)
	while true do
		local job = Jobs.all[id]
		if not job then
			return
		end
		local sex = player.sex == "f" and "f" or "m"
		local has = {}
		for _, s in { "m", "f" } do
			if job.outfit[s] then
				table.insert(has, Say(s == "m" and "men" or "women"))
			end
		end
		local choice = player:menu({
			title = Say("outfit"),
			subtitle = #has > 0 and table.concat(has, ", ") or Say("outfitNone"),
			items = {
				{ label = Say("outfitMine"), description = Say("outfitHelp", { who = Say(sex == "m" and "men" or "women") }), icon = "shirt", value = "mine" },
				{ label = Say("outfitNone"), icon = "cross", value = "none", disabled = #has == 0 },
			},
		})
		if not choice then
			return
		elseif choice == "none" then
			change(player, id, function(j)
				j.outfit = {}
			end)
		else
			local look = clothes_now(player)
			if type(look) ~= "table" or type(look.items) ~= "table" or #look.items == 0 then
				player:notify(Say("outfitBad"), "warning")
			else
				change(player, id, function(j)
					j.outfit[sex] = { items = look.items, variants = look.variants }
				end)
			end
		end
	end
end

---------------------------------------------------------------------------
-- A job
---------------------------------------------------------------------------

local FORMS = {
	what = { "label", "about", "icon", "colour", "account", "bonus" },
	rules = { "crew", "loops", "minutes", "cooldown", "levelXp", "levelMax", "levelPay" },
	who = { "job", "grade", "company", "percent" },
	marks = { "marker", "markerColour", "markerSize" },
}

local function switch(player, id: string)
	local job = Jobs.all[id]
	local word, what = Jobs.missing(job)
	if not job.live and word then
		return player:notify(Say(word, { step = what }), "warning", 8000)
	elseif not player:can(PERMISSION) then
		return
	end
	local new = table.clone(job)
	new.live = not job.live
	Jobs.save(new)
	player:notify(Say(new.live and "isOn" or "isOff", { job = job.label }), "success")
end

local function export(player, job)
	local code = Jobs.export(job)
	print(`{job.label}: {code}`)
	if #code <= 24000 then
		player:input({ title = Say("export"), text = job.label, fields = { { name = "code", label = Say("importText"), default = code, max = 24000 } } })
	end
end

-- True when they went on to try it: the menus are over.
local function edit_job(player, id: string): boolean?
	while true do
		local job = Jobs.all[id]
		if not job or not player.source then
			return
		end
		local todo, shown = #unplaced(job), showing[player.source] == id
		local items = {
			{ label = Say(job.live and "turnOff" or "turnOn"), right = Say(job.live and "on" or "off"), icon = job.live and "cross" or "check", value = "switch" },
			{ label = Say("placeAll"), description = Say("placeAllHelp"), right = tostring(todo), icon = "pin", value = "place", disabled = todo == 0 },
			{ label = Say("startPoint"), right = #job.start > 0 and "1" or "0", icon = "home", value = "start" },
			{ label = Say(shown and "hidePoints" or "showPoints"), description = Say("showHelp"), icon = "binoculars", value = "show" },
			{ label = Say("try"), description = Say("tryHelp"), icon = "right", value = "try", disabled = #job.steps == 0 },
			{ label = Say("steps"), right = tostring(#job.steps), icon = "split", value = "steps" },
			{ label = Say("what"), icon = "paper", value = "what" },
			{ label = Say("rules"), icon = "people", value = "rules" },
			{ label = Say("who"), icon = "lock", value = "who" },
			{ label = Say("marks"), description = Say("marksHelp"), icon = "pin", value = "marks" },
			{ label = Say("car"), right = job.car ~= "" and job.carLabel or Say("none"), icon = "car", value = "car" },
			{ label = Say("outfit"), icon = "shirt", value = "outfit" },
			{ label = Say("goods"), right = tostring(#job.shop), icon = "shop", value = "goods" },
			{ label = Say("export"), description = Say("exportHelp"), icon = "send", value = "export" },
			{ label = Say("delete"), icon = "trash", value = "delete" },
		}
		local choice = player:menu({ title = job.label, subtitle = `/farm > {id}`, items = items })
		job = Jobs.all[id]
		if not choice or not job then
			return
		elseif FORMS[choice] then
			local values = form(player, Say(choice), Fields, FORMS[choice], job)
			if values and change(player, id, function(j)
				merge(j, values)
			end) then
				player:notify(Say("saved"), "success", 2500)
			end
		elseif choice == "switch" then
			switch(player, id)
		elseif choice == "place" then
			place_all(player, id)
		elseif choice == "start" then
			local spot = spot_of(player)
			if spot and change(player, id, function(j)
				j.start = { spot }
			end) then
				player:notify(Say("saved"), "success", 2500)
			end
		elseif choice == "show" then
			showing[player.source] = not shown and id or nil
			show_plan(player.source)
		elseif choice == "steps" then
			edit_steps(player, id)
		elseif choice == "car" then
			edit_car(player, id)
		elseif choice == "outfit" then
			edit_outfit(player, id)
		elseif choice == "goods" then
			edit_list(player, id, Say("goods"), Fields.shop.fields, { "name", "price" }, function(j)
				return j.shop
			end, function(e)
				return ItemLabel(e.name), XEL.money(e.price)
			end)
		elseif choice == "export" then
			export(player, job)
		elseif choice == "try" then
			local word, what = Jobs.missing(job)
			if word and word ~= "noStart" then
				player:notify(Say(word, { step = what }), "warning", 8000)
			elseif Rounds.of[player.citizenid] then
				player:notify(Say("busyElsewhere"), "warning")
			else
				showing[player.source] = nil
				show_plan(player.source)
				local round = Rounds.gather(player, job, true)
				if round then
					Rounds.begin(round)
				end
				return true
			end
		elseif choice == "delete" then
			if player:confirm(Say("deleteSure", { job = job.label })) and player:can(PERMISSION) then
				Jobs.remove(id)
				show_plan(player.source)
				player:notify(Say("deleted", { job = job.label }), "success")
				return
			end
		end
	end
end

---------------------------------------------------------------------------
-- The list, and new ones
---------------------------------------------------------------------------

local function ask_import(player): string?
	local out = player:input({ title = Say("importJob"), text = Say("importHelp"), fields = { { name = "code", label = Say("importText"), required = true, max = 24000 } } })
	if not out then
		return nil
	end
	local job, wrong = Jobs.import(out.code)
	if not job then
		player:notify(Say("importBad", { wrong = wrong }), "error", 8000)
		return nil
	end
	player:notify(Say("imported", { job = job.label }), "success", 10000)
	return create(player, job)
end

-- Waits. The id of a new job, or nil.
local function new_job(player): string?
	local items = { { label = Say("blank"), icon = "plus", value = "blank" }, { label = Say("importJob"), description = Say("importHelp"), icon = "paper", value = "import" } }
	for _, t in Templates do
		table.insert(items, { label = Translated(t.label), description = Translated(t.about), right = Say("template"), icon = "star", value = t })
	end
	for _, job in Jobs.sorted() do
		table.insert(items, { label = Say("copyOf", { job = job.label }), icon = "move", value = job.id })
	end
	local choice = player:menu({ title = Say("new"), items = items })
	if not choice then
		return nil
	elseif choice == "import" then
		return ask_import(player)
	elseif choice == "blank" then
		local values = form(player, Say("new"), Fields, { "label", "about" }, {})
		local job, wrong = Jobs.check(values or {})
		if values and not job then
			refused(player, wrong)
		end
		return values and job and create(player, job) or nil
	end
	local raw = type(choice) == "table" and Translated(choice) or copy(Jobs.all[choice])
	if raw and type(choice) == "string" then
		raw.label = utf8.len(raw.label) < 36 and raw.label .. " 2" or raw.label
	end
	local job, wrong = Jobs.check(raw)
	if not job then
		print(`new job: {wrong}`)
		refused(player, wrong)
		return nil
	end
	return create(player, job)
end

local function edit(player)
	while player.source and player:can(PERMISSION) do
		local items = { { label = Say("new"), description = Say("newHelp"), icon = "plus", value = 0 } }
		for _, job in Jobs.sorted() do
			local todo = #job.start == 0 and Say("missingPoints", { count = #unplaced(job) }) or nil
			table.insert(items, { label = job.label, description = todo, right = Say(job.live and "on" or "off"), icon = "work", value = job.id })
		end
		local choice = player:menu({ title = Say("farmTitle"), subtitle = #items == 1 and Say("farmEmpty") or nil, items = items })
		if not choice then
			return
		end
		local id = if choice == 0 then new_job(player) else choice
		if id and edit_job(player, id) then
			return
		end
	end
end

XEL.registerCommand("farm", {
	help = function() return Say("farmHelp") end,
	permission = PERMISSION,
	args = {
		{ name = "action", type = "string", optional = true, help = "list, export, import, on or off. Nothing: the menus" },
		{ name = "what", type = "text", optional = true, max = 24000, help = "the id of a job, or the text to import" },
	},
}, function(ctx, args)
	local player, action = ctx.player, args.action
	if not action then
		if not player then
			return ctx.reply("farm list | export <id> | import <text> | on <id> | off <id>")
		end
		edit(player)
		-- The points of a job are for staff at work in /farm: once it is closed, only those of a round show.
		if player.source then
			showing[player.source] = nil
			show_plan(player.source)
		end
		return
	elseif action == "list" then
		for _, job in Jobs.sorted() do
			ctx.reply(`{job.id}: {job.label} ({Say(job.live and "on" or "off")})`)
		end
		return
	elseif action == "import" then
		local job, wrong = Jobs.import(args.what)
		if not job then
			return ctx.reply(Say("importBad", { wrong = wrong }))
		end
		job.id, job.live = Jobs.newId(job.label), false
		Jobs.save(job)
		return ctx.reply(`{job.id}: {Say("imported", { job = job.label })}`)
	end
	local job = Jobs.all[args.what or ""]
	if not job then
		return ctx.reply(Say("gone"))
	elseif action == "export" then
		return print(`{job.label}: {Jobs.export(job)}`)
	elseif action == "on" or action == "off" then
		local word, what = Jobs.missing(job)
		if action == "on" and word then
			return ctx.reply(Say(word, { step = what }))
		end
		local new = table.clone(job)
		new.live = action == "on"
		Jobs.save(new)
		return ctx.reply(Say(action == "on" and "isOn" or "isOff", { job = job.label }))
	end
	ctx.reply("farm list | export <id> | import <text> | on <id> | off <id>")
end)

XEL.on("ready", Jobs.settle)
Jobs.load()
