-- A mechanic on duty takes charge of the vehicle in the bay, with a yes from whoever drives it. Parts are tried on
-- the vehicle itself, a quote is shown, the client pays, the parts stay. In every other case they come off.
--
-- The game at the wheel is the only one that can read and change a car, so it is asked, and what it says is
-- checked as far as it can be. Which parts exist, what they cost, who pays and who is paid is decided here.

local record = player -- the platform's player(id): below, `player` is a character
local english = Config.text.en

local function texts()
	return Config.text[XEL.language(Config.locale)] or english
end

local function say(key: string, values): string
	return ((texts()[key] or english[key]):gsub("{(%w+)}", values or {}))
end

-- A name of one of the lists of Config.text: parts, colours, drawers, page.
local function name_of(list: string, key: string): string
	return (texts()[list] or {})[key] or english[list][key] or key
end

-- A hash as the platform writes it: lower case, no zeros in front. Nil for anything else.
local function plain(hash: any): string?
	if type(hash) ~= "string" or #hash > 10 then
		return nil
	end
	local hex = hash:lower():gsub("^0x", ""):gsub("^0+(%x)", "%1")
	return #hex <= 8 and hex:match("^%x+$") and hex ~= "0" and hex or nil
end

---------------------------------------------------------------------------
-- What fits on what
---------------------------------------------------------------------------

-- No call of the platform lists the parts a model takes. But every car says what it wears, and the game gives
-- cars of one model different parts: so each car seen adds to what is known of its kit.

local named = {} -- slot -> true: those with a line of their own in parts.luau
for _, drawer in Drawers do
	for _, part in drawer.parts do
		part.slot = plain(part.slot)
		named[part.slot] = true
	end
end

local MOST = 120 -- parts kept for one spot of a model
local known = {} -- kit -> slot -> {part -> true}
local sizes = {} -- the same, how many
local refused = {} -- kit .. part -> {citizen id -> true}: whose game said that a car of that kit didn't take it
local colours = table.clone(Colours) -- paint -> name of the palette
local loaded = false
local palette = {} -- name -> its place in Config.palette
for i, c in Config.palette do
	palette[c[1]] = i
end

-- True when it wasn't known.
local function note(kit: string, slot: string, item: string): boolean
	known[kit] = known[kit] or {}
	sizes[kit] = sizes[kit] or {}
	local list = known[kit][slot] or {}
	local n = sizes[kit][slot] or 0
	if list[item] or n >= MOST then
		return false
	end
	list[item] = true
	known[kit][slot], sizes[kit][slot] = list, n + 1
	return true
end

for kit, slots in Known do
	for slot, items in slots do
		for _, item in items do
			note(kit, slot, item)
		end
	end
end

-- One player's word isn't enough to take a part off everybody's sheet.
local function hopeless(kit: string, item: string): boolean
	local who = refused[kit .. item]
	return who ~= nil and next(who, next(who)) ~= nil
end

local function write(sql: string, values)
	db.run(sql, values, function(_, problem)
		if problem then
			print(`database: {problem}`)
		end
	end)
end

-- {kit, parts = {slot -> part}} of looks as the platform gives them; nil for rubbish.
local function read_looks(looks: any)
	local kit = type(looks) == "table" and plain(looks.kit)
	if not kit or type(looks.parts) ~= "table" or #looks.parts == 0 or #looks.parts > 256 then
		return nil
	end
	local parts = {}
	for _, pair in looks.parts do
		local slot = type(pair) == "table" and plain(pair[1])
		local item = slot and plain(pair[2])
		if not slot or not item then
			return nil
		end
		parts[slot] = parts[slot] or item
	end
	return { kit = kit, parts = parts }
end

local function learn(looks)
	if not looks or not loaded then
		return
	end
	for slot, item in looks.parts do
		if (named[slot] or Config.unnamed.enabled) and note(looks.kit, slot, item) then
			write("INSERT INTO xel_mechanic_parts(kit, slot, item) VALUES(?, ?, ?) ON CONFLICT DO NOTHING", { looks.kit, slot, item })
		end
	end
end

XEL.thread(function()
	write("CREATE TABLE IF NOT EXISTS xel_mechanic_parts(kit TEXT NOT NULL, slot TEXT NOT NULL, item TEXT NOT NULL, PRIMARY KEY(kit, slot, item))", {})
	write("CREATE TABLE IF NOT EXISTS xel_mechanic_colours(item TEXT PRIMARY KEY, colour TEXT NOT NULL)", {})
	local function all(sql: string)
		return (XEL.await(function(resolve)
			db.all(sql, {}, resolve)
		end))
	end
	for _, row in all("SELECT kit, slot, item FROM xel_mechanic_parts") or {} do
		note(row.kit, row.slot, row.item)
	end
	for _, row in all("SELECT item, colour FROM xel_mechanic_colours") or {} do
		if palette[row.colour] then
			colours[row.item] = row.colour
		end
	end
	loaded = true
end)

-- The vehicles around, a few at a time: those people sit in and, where the platform lists them (FasterMP after
-- build 194), all that stand or drive there.
local cursor = 0
if Config.learn > 0 and type(car_looks) == "function" then
	set_interval(Config.learn * 1000, function()
		local list = {}
		if type(objects) == "function" then
			for _, o in objects() do
				if o.kind == "vehicle" then
					table.insert(list, o.id)
				end
			end
		else
			for _, p in players() do
				if type(p.car) == "table" then
					table.insert(list, p.car.object)
				end
			end
		end
		for _ = 1, math.min(25, #list) do
			cursor = cursor % #list + 1
			learn(read_looks(car_looks(list[cursor])))
		end
	end)
end

---------------------------------------------------------------------------
-- Who and where
---------------------------------------------------------------------------

local jobs = {} -- citizen id of the mechanic -> job
local clients = {} -- citizen id of the client -> true while they are asked, then the job
local cars = {} -- shared number of the vehicle -> the same
local pages = {} -- player number -> true: their game has our page
local papers = {} -- shared number of an owned vehicle -> {label, plate}

local function here(player): boolean
	return player.source ~= nil and XEL.getPlayer(player.source) == player and not player.metadata.isDead
end

local function at_work(player, place): boolean
	local job = player.job
	return here(player)
		and not player.metadata.cuffed
		and job.type == Config.jobs
		and job.onDuty == true
		and (place.data.company == nil or place.data.company == job.name)
		and player:isNear(place, Config.distance)
		and record(player.source).zone == 0 -- places are in the common world
end

local function in_bay(pos, place): boolean
	return pos ~= nil and XEL.distance(pos, place) <= math.max(Config.bay, (tonumber(place.data.radius) or 0) + 3)
end

-- Who sits at the wheel of a shared vehicle, as the platform sees it, and whether anyone is inside.
local function wheel(object: number): (any, boolean)
	local inside = false
	for _, p in players() do
		if type(p.car) == "table" and p.car.object == object then
			inside = true
			if p.car.driver == true then
				return p, true
			end
		end
	end
	return nil, inside
end

-- The number of the player whose game does the work: the client or the mechanic, at the wheel. Else nil and why.
local function hands(job): (number?, string?)
	local p = wheel(job.object)
	if not p then
		return nil, "needDriver"
	elseif p.id ~= job.client.source and p.id ~= job.m.source then
		return nil, "other"
	end
	return p.id
end

---------------------------------------------------------------------------
-- The game at the wheel
---------------------------------------------------------------------------

local SAID = { ok = true, old = true, noCar = true, moving = true, cant = true }
local asked = {} -- id -> {source, resolve}
local last_id = 0

-- Waits, 6 seconds at most. "ok" and what they sent, or why not: a key of Config.text.
local function their_game(source: number, order): (string, any)
	return XEL.await(function(resolve)
		last_id += 1
		local id = last_id
		asked[id] = { source = source, resolve = resolve }
		net.emit(source, "xel_mechanic:car", id, order)
		set_timeout(6000, function()
			if asked[id] then
				asked[id] = nil
				resolve("cant")
			end
		end)
	end)
end

net.on("xel_mechanic:done", function(source, id, said, data)
	local a = type(id) == "number" and asked[id]
	if a and a.source == source then
		asked[id] = nil
		a.resolve(type(said) == "string" and SAID[said] and said or "cant", data)
	end
end)

-- The repair is xel_repair's work. Waits. Whether it was done.
local repairs = {} -- id -> resolve
local function repair(source: number): boolean
	local id = call("xel_repair", "repair", source)
	if type(id) ~= "number" then
		return false
	end
	return (XEL.await(function(resolve)
		repairs[id] = resolve
		set_timeout(9000, function()
			if repairs[id] == resolve then
				repairs[id] = nil
				resolve("cant")
			end
		end)
	end)) == "ok"
end
on("xel_repair:answer", function(id, said)
	local resolve = repairs[id]
	if resolve then
		repairs[id] = nil
		resolve(said)
	end
end)

---------------------------------------------------------------------------
-- The job sheet
---------------------------------------------------------------------------

-- What is chosen and differs from what the vehicle came with, and the sum.
local function bill(job): (any, number)
	local lines, sum = {}, 0
	if job.repair then
		table.insert(lines, { label = say("repair"), price = job.repairPrice })
		sum += job.repairPrice
	end
	for i, line in job.lines do
		local at = job.at[i]
		if at ~= line.own then
			local colour = line.colour and colours[line.items[at]]
			local what = colour and name_of("colours", colour) or name_of("page", "option"):gsub("{n}", tostring(at))
			table.insert(lines, { label = say("line", { part = line.label, what = what }), price = line.price })
			sum += line.price
		end
	end
	return lines, sum
end

local function send(job, message)
	if job.m.source and not job.over then
		net.emit(job.m.source, "xel_mechanic:page", message)
	end
end

local function wheel_text(job): string
	local p, inside = wheel(job.object)
	if not p then
		return inside and say("needDriver", { name = job.client.fullname }) or name_of("page", "wheelNone")
	elseif p.id == job.m.source then
		return name_of("page", "wheelYou")
	elseif p.id == job.client.source then
		return (name_of("page", "wheel"):gsub("{(name)}", { name = job.client.fullname }))
	end
	return say("other", { name = job.client.fullname })
end

local function state(job)
	local lines, sum = bill(job)
	local shown = {}
	for i, line in lines do
		shown[i] = { label = line.label, price = XEL.money(line.price) }
	end
	job.wheelText = wheel_text(job)
	return {
		at = job.at,
		repair = job.repair,
		bill = shown,
		labour = job.labour,
		labourText = XEL.money(job.labour),
		total = XEL.money(#lines > 0 and sum + job.labour or 0),
		ready = #lines > 0,
		fitting = job.fitting == true,
		waiting = job.quote ~= nil,
		wheel = job.wheelText,
		told = job.told,
	}
end

local function update(job)
	send(job, { state = state(job) })
end

local function may_name(player): boolean
	return player:can(Config.naming) or player.job.grade.isBoss == true
end

local function colours_of(line)
	local list = {}
	for i, item in line.items do
		list[i] = colours[item] or ""
	end
	return list
end

local function show(job)
	local words = table.clone(english.page)
	for key, text in texts().page or {} do
		words[key] = text
	end
	words.waiting = words.waiting:gsub("{(name)}", { name = job.client.fullname })
	local drawers, lines, tins = { { id = "repair", label = name_of("drawers", "repair") } }, {}, {}
	for _, d in Drawers do
		table.insert(drawers, { id = d.id, label = name_of("drawers", d.id) })
	end
	if Config.unnamed.enabled then
		table.insert(drawers, { id = "unnamed", label = name_of("drawers", "unnamed") })
	end
	for i, line in job.lines do
		lines[i] = {
			drawer = line.drawer,
			label = line.label,
			price = XEL.money(line.price),
			own = line.own,
			count = #line.items,
			colours = line.colour and colours_of(line) or nil,
		}
	end
	for i, c in Config.palette do
		tins[i] = { id = c[1], hex = c[2], label = name_of("colours", c[1]) }
	end
	send(job, {
		sheet = {
			id = job.id,
			words = words,
			vehicle = job.label,
			papers = job.papers,
			client = if job.client == job.m then words.self else (words.client:gsub("{(name)}", { name = job.client.fullname })),
			body = job.body and math.floor(job.body * 100 + 0.5) or nil,
			windows = job.windows,
			doors = job.doors,
			repairPrice = job.repairPrice > 0 and XEL.money(job.repairPrice) or nil,
			readable = job.kit ~= nil,
			drawers = drawers,
			lines = lines,
			palette = tins,
			naming = may_name(job.m),
			labour = Config.labour,
		},
		state = state(job),
	})
end

-- The lines of the sheet: the spots this vehicle has, where something else is known to fit.
local function lines_of(kit: string, own)
	local lines = {}
	local function add(drawer: string, label: string, slot: string, price: number, part)
		local item = own[slot]
		if not item then
			return -- nothing there now: the server couldn't take it off again
		end
		local set = { [item] = true }
		for k, slots in known do
			if k == kit or part.shared then
				for other in slots[slot] or {} do
					set[other] = true
				end
			end
		end
		local items = {}
		for other in set do
			if other == item or not hopeless(kit, other) then
				table.insert(items, other)
			end
		end
		-- Colours with a name come first, in the order of the palette.
		local function rank(h: string): number
			return part.colour and colours[h] and palette[colours[h]] or 1000
		end
		table.sort(items, function(a, b)
			local x, y = rank(a), rank(b)
			return if x ~= y then x < y else a < b
		end)
		if #items > 1 then
			table.insert(lines, { drawer = drawer, label = label, slot = slot, price = price, items = items, own = table.find(items, item), colour = part.colour })
		end
	end
	for _, drawer in Drawers do
		for _, part in drawer.parts do
			add(drawer.id, name_of("parts", part.id), part.slot, part.price or drawer.price, part)
		end
	end
	if Config.unnamed.enabled then
		local rest = {}
		for slot in own do
			if not named[slot] then
				table.insert(rest, slot)
			end
		end
		table.sort(rest)
		for _, slot in rest do
			add("unnamed", (name_of("parts", "unnamed"):gsub("{slot}", slot)), slot, Config.unnamed.price, {})
		end
	end
	return lines
end

---------------------------------------------------------------------------
-- On the vehicle, and off it again
---------------------------------------------------------------------------

-- {{slot, part}} of every spot that was changed at least once, as it should be now.
local function wanted(job)
	local parts = {}
	for i in job.touched do
		local line = job.lines[i]
		table.insert(parts, { line.slot, line.items[job.at[i]] })
	end
	return parts
end

-- Their game says these spots didn't take their part: back to the vehicle's own there.
local function take_back(job, parts, left)
	local slots = {}
	for _, slot in type(left) == "table" and left or {} do
		slots[slot] = true
	end
	for _, pair in parts do
		for i in job.touched do
			local line = job.lines[i]
			-- Not if something else was chosen since, nor for its own part.
			if slots[pair[1]] and line.slot == pair[1] and line.items[job.at[i]] == pair[2] and job.at[i] ~= line.own then
				local key = job.kit .. pair[2]
				refused[key] = refused[key] or {}
				refused[key][job.client.citizenid] = true
				job.at[i] = line.own
				job.told, job.again = say("refusedPart"), true
			end
		end
	end
end

-- What is chosen goes on the vehicle; only the last choice, if several came meanwhile.
local function put_on(job)
	if job.fitting then
		job.again = true
		return
	end
	job.fitting = true
	update(job)
	XEL.thread(function()
		repeat
			job.again = false
			local parts = wanted(job)
			local source, no = hands(job)
			if source then
				local said, left = their_game(source, { what = "fit", kit = job.kit, parts = parts })
				if job.over then
					return
				elseif said == "ok" then
					take_back(job, parts, left)
				else
					job.told = say(said)
				end
			elseif select(2, wheel(job.object)) then
				job.told = say(no, { name = job.client.fullname })
			elseif not set_car_looks(job.object, { kit = job.kit, parts = parts }) then
				-- With nobody inside, the platform shows it to everyone by itself.
				job.told = say("cant")
			end
		until not job.again
		job.fitting = false
		update(job)
	end)
end

-- While parts are tried, the core keeps the looks the vehicle had.
local function hold(object: number, on_: boolean): boolean
	return call("xel_core", "holdLooks", object, on_) == true
end

-- Everything that was changed goes back: by the game at the wheel, and in what the server keeps of the vehicle.
local function undo(job)
	if next(job.touched) == nil then
		hold(job.object, false)
		return
	end
	local parts = {}
	for i in job.touched do
		local line = job.lines[i]
		table.insert(parts, { line.slot, line.items[line.own] })
	end
	local function back()
		local p = wheel(job.object)
		if p then
			net.emit(p.id, "xel_mechanic:back", { kit = job.kit, parts = parts })
		end
		set_car_looks(job.object, { kit = job.kit, parts = parts })
	end
	back()
	-- Their game may have been about to tell the server what it wore a moment ago. The core looks at the vehicle
	-- again only once that can't come any more.
	for _, ms in { 3000, 12000 } do
		set_timeout(ms, function()
			if cars[job.object] then
				return -- somebody works on it again
			end
			local now_ = read_looks(car_looks(job.object))
			for _, pair in now_ and parts or {} do
				if now_.parts[pair[1]] ~= pair[2] then
					back()
					break
				end
			end
			if ms == 12000 then
				hold(job.object, false)
			end
		end)
	end
end

local function let_go(job)
	job.over = true
	jobs[job.m.citizenid] = nil
	clients[job.client.citizenid] = nil
	cars[job.object] = nil
	if job.m.source then
		net.emit(job.m.source, "xel_mechanic:page", false)
	end
end

-- Over without anybody paying. The keys are what each of them is told, if anything.
local function finish(job, for_mechanic: string?, for_client: string?)
	if job.over then
		return
	elseif job.paying then
		job.leaving = { m = for_mechanic, client = for_client } -- never between the money and the parts
		return
	end
	let_go(job)
	undo(job)
	if for_mechanic and job.m.source then
		job.m:notify(say(for_mechanic, { name = job.client.fullname }), "warning")
	end
	if for_client and job.client ~= job.m and job.client.source then
		job.client:notify(say(for_client), "warning")
	end
end

set_interval(1000, function()
	for _, job in table.clone(jobs) do
		local p = wheel(job.object)
		if not at_work(job.m, job.place) then
			finish(job, "overSelf", "overMechanic")
		elseif not here(job.client) or not job.client:isNear(job.place, Config.distance) then
			finish(job, "overClient", "overClientSelf")
		elseif not car_model(job.object) or (p and not in_bay(p.pos, job.place)) then
			finish(job, "overCar", "overCarClient")
		elseif not job.working and job.wheelText ~= wheel_text(job) then
			update(job)
		end
	end
end)

---------------------------------------------------------------------------
-- The quote, the work, the money
---------------------------------------------------------------------------

-- Given back or paid out: what can't be is a line in the console, for the owner to settle.
local function give(player, amount: number, account: string, reason: string): boolean
	if amount <= 0 then
		return false
	end
	local ok, problem = player:addMoney(account, amount, reason)
	if not ok then
		print(`owed: {amount} ({account}) to {player.fullname} {player.citizenid}, {reason}: {problem}`)
	end
	return ok == true
end

-- Never more than the client paid: the supplier's part is gone, the company and the mechanic share the rest.
local function share_out(job, parts: number, labour: number)
	local rule = Config.money
	local rest = parts - math.floor(parts * math.clamp(rule.supplier, 0, 100) / 100) + labour
	local def = XEL.shared.jobs[job.company]
	local company = if def and def.society then math.floor(rest * math.clamp(rule.company, 0, 100) / 100) else 0
	if company > 0 then
		local ok, problem = XEL.society.add(job.company, company, say("companyReason", { name = job.m.fullname }))
		if not ok then
			print(`owed: {company} to the company {job.company}, work by {job.m.fullname}: {problem}`)
		end
	end
	local wage = rest - company
	if give(job.m, wage, rule.account, say("reason")) then
		job.m:notify(say("earned", { amount = XEL.money(wage) }), "success")
	end
end

-- The quote is dropped, the job goes on.
local function resume(job)
	job.quote, job.working = nil, nil
	local leaving = job.leaving
	if leaving then
		return finish(job, leaving.m, leaving.client)
	end
	show(job)
end

-- Waits. The client has agreed to `q`: nothing of it can change any more.
local function work(job, q, account: string)
	local m, client = job.m, job.client
	local function both(text: string)
		m:notify(text, "warning")
		if client ~= m then
			client:notify(text, "warning")
		end
	end
	job.working = true
	if client ~= m then
		net.emit(m.source, "xel_mechanic:page", false)
		m:notify(say("agreed", { name = client.fullname }), "info")
	end
	local done = m:progress({
		label = say("working"),
		ms = Config.ms,
		stop = function()
			return job.over == true
		end,
	})
	if job.over then
		return
	elseif not done then
		both(say("stopped"))
		return resume(job)
	end
	-- On the vehicle for sure, before anybody pays.
	local source, no = hands(job)
	if source and #q.parts > 0 then
		local said, left = their_game(source, { what = "fit", kit = job.kit, parts = q.parts })
		if said ~= "ok" then
			no = said
		elseif type(left) == "table" and #left > 0 then
			no = "refusedPart"
		else
			source, no = hands(job)
		end
	end
	if job.over then
		return
	elseif no then
		both(say("failed") .. " " .. say(no, { name = client.fullname }))
		return resume(job)
	end
	job.paying = true
	local ok, reason = client:removeMoney(account, q.total, say("reason"))
	job.paying = nil
	if not ok then
		if reason == "timeout" then
			print(`no answer: {q.total} ({account}) of {client.fullname} {client.citizenid} for work by {m.fullname} may have been taken`)
		end
		client:notify(say(reason == "timeout" and "unsure" or "noMoney"), "error")
		if client ~= m then
			m:notify(say("cantPay", { name = client.fullname }), "warning")
		end
		return resume(job)
	end
	-- Paid. Whatever happens from here on, the parts are theirs.
	let_go(job)
	if #q.parts > 0 then
		set_car_looks(job.object, { kit = job.kit, parts = q.parts })
	end
	hold(job.object, false)
	local parts, total = q.sum, q.total
	if q.repair > 0 and not repair(source) then
		parts, total = parts - q.repair, total - q.repair
		if give(client, q.repair, account, say("backReason")) then
			client:notify(say("repairBack", { price = XEL.money(q.repair) }), "warning")
		end
	end
	client:notify(say("paid", { price = XEL.money(total) }), "success")
	if client ~= m then
		m:notify(say("done", { price = XEL.money(total) }), "success")
	end
	share_out(job, parts, q.labour)
end

-- Waits. Shows the client what it comes to, and does the work if they agree.
local function quote(job)
	local lines, sum = bill(job)
	local source, no = hands(job)
	local client = job.client
	job.told = if #lines == 0 then say("nothing") elseif job.fitting then say("again") elseif not source then say(no, { name = client.fullname }) else nil
	if job.told then
		return update(job)
	end
	local q = { total = sum + job.labour, sum = sum, labour = job.labour, repair = job.repair and job.repairPrice or 0, parts = wanted(job) }
	job.quote = q
	local items = {}
	if q.labour > 0 then
		table.insert(lines, { label = say("labour"), price = q.labour })
	end
	for i, line in lines do
		items[i] = { label = line.label, right = XEL.money(line.price), disabled = true }
	end
	for _, account in Config.accounts do
		table.insert(items, { label = say(account), description = XEL.money(client:getMoney(account)), right = XEL.money(q.total), disabled = client:getMoney(account) < q.total, value = account })
	end
	if client == job.m then
		net.emit(client.source, "xel_mechanic:page", false) -- the menu needs the mouse
	else
		update(job)
	end
	local account = client:menu({
		title = say("quoteTitle", { name = job.m.fullname, price = XEL.money(q.total) }),
		subtitle = say("quoteHelp"),
		items = items,
		at = #lines + 1,
		timeout = Config.wait,
	})
	if job.over or job.quote ~= q then
		if account and client.source then
			client:notify(say("gone"), "warning")
		end
	elseif not account then
		job.told = say("no", { name = client.fullname })
		resume(job)
	else
		work(job, q, account)
	end
end

---------------------------------------------------------------------------
-- Taking charge
---------------------------------------------------------------------------

local offering = {} -- citizen id of a mechanic -> true while they choose or wait for a yes
local serial = 0

-- Waits. The vehicles in the bay with someone at the wheel: the one they mean, or nil.
local function choose(m, place)
	local bays = {}
	for _, p in players() do
		local client = type(p.car) == "table" and p.car.driver == true and p.zone == 0 and in_bay(p.pos, place) and XEL.getPlayer(p.id)
		if client and here(client) then
			local paper = papers[p.car.object]
			table.insert(bays, { label = client.fullname, right = paper and paper.label or nil, value = { client = client, object = p.car.object } })
		end
	end
	if #bays == 0 then
		m:notify(say("empty"), "info")
		return nil
	end
	return if #bays == 1 then bays[1].value else (m:menu({ title = say("which"), items = bays }))
end

local function open(m, client, place, object: number)
	local said, data = "noCar", nil
	if client.source then
		said, data = their_game(client.source, { what = "read" })
	end
	if not here(client) or not at_work(m, place) then
		return
	elseif said ~= "ok" or type(data) ~= "table" then
		return m:notify(say(said == "ok" and "cant" or said), "warning")
	end
	local p = wheel(object)
	if not p or p.id ~= client.source or not in_bay(p.pos, place) then
		return m:notify(say("empty"), "warning")
	end
	-- What the server has of it counts more than what their game says now.
	local looks, kept = read_looks(data.looks), read_looks(car_looks(object))
	if looks and kept and kept.kit == looks.kit then
		for slot in looks.parts do
			looks.parts[slot] = kept.parts[slot] or looks.parts[slot]
		end
	end
	learn(looks)
	local rule = Config.repair
	local body = tonumber(data.body)
	body = body and body == body and math.clamp(body, 0, 1) or nil
	local broken = XEL.int(data.broken, 0, 0xFFFF) or 0
	local windows, doors = 0, 0 -- a bit for each: windows first, doors from the ninth
	for i = 0, 7 do
		windows += bit32.extract(broken, i)
		doors += bit32.extract(broken, i + 8)
	end
	local _, missing = call("xel_repair", "repair", 0) -- only to see whether it runs: nobody is player 0
	local damaged = body ~= nil and missing == nil and (body < 0.999 or broken > 0)
	local paper, held = papers[object], hold(object, true)
	serial += 1
	local job = {
		id = serial,
		m = m,
		client = client,
		place = place,
		company = m.job.name,
		object = object,
		kit = looks and looks.kit or nil,
		lines = looks and lines_of(looks.kit, looks.parts) or {},
		at = {}, -- line -> which of its items is chosen
		touched = {}, -- line -> true once it was changed
		label = held and paper and paper.label or nil,
		papers = if not held then say("noPapers") elseif paper then say("papers", { plate = paper.plate }) else nil,
		body = body,
		windows = windows,
		doors = doors,
		repairPrice = damaged and math.floor(rule.base + rule.body * (1 - body) + rule.window * windows + rule.door * doors) or 0,
		repair = false,
		labour = math.clamp(Config.labour.usual, Config.labour.min, Config.labour.max),
	}
	for i, line in job.lines do
		job.at[i] = line.own
	end
	jobs[m.citizenid], clients[client.citizenid], cars[object] = job, job, job
	if client ~= m then
		client:notify(say("accepted", { name = m.fullname }), "info")
	end
	show(job)
end

local function desk(m, place)
	local choice = choose(m, place)
	if not choice or not at_work(m, place) then
		return
	end
	local client, object = choice.client, choice.object
	if cars[object] then
		return m:notify(say("busyCar"), "warning")
	elseif clients[client.citizenid] then
		return m:notify(say("busyClient", { name = client.fullname }), "warning")
	end
	clients[client.citizenid], cars[object] = true, true
	local ok, problem = pcall(function()
		if client ~= m then
			m:notify(say("asking", { name = client.fullname }), "info")
			if not client:confirm(say("offerTitle", { name = m.fullname }), say("offer")) then
				return m:notify(say("declined", { name = client.fullname }), "warning")
			end
		end
		open(m, client, place, object)
	end)
	if clients[client.citizenid] == true then
		clients[client.citizenid] = nil
	end
	if cars[object] == true then
		cars[object] = nil
	end
	if not ok then
		error(problem, 0)
	end
end

-- xel_repair asks this when a mechanic on duty uses their workshop. True: it is taken care of here.
provide("atWork", function(source, place)
	local m = XEL.getPlayer(source)
	if not m or type(place) ~= "table" or not at_work(m, place) then
		return false
	elseif not pages[source] then
		m:notify(say("noPage"), "warning")
		return false
	end
	local job = jobs[m.citizenid]
	if job then
		if not job.working and not (job.quote and job.client == m) then
			show(job)
		end
		return true
	elseif offering[m.citizenid] or not XEL.cooldown(source, "desk", 2) then
		m:notify(say("slowDown"), "warning")
		return true
	end
	offering[m.citizenid] = true
	XEL.thread(function()
		local ok, problem = pcall(desk, m, place)
		offering[m.citizenid] = nil
		if not ok then
			error(problem, 0)
		end
	end)
	return true
end)

---------------------------------------------------------------------------
-- What the mechanic presses
---------------------------------------------------------------------------

local press = {}

function press.pick(job, i, at)
	local line = type(i) == "number" and job.lines[i]
	if not line or not XEL.int(at, 1, #line.items) or job.at[i] == at then
		return
	end
	job.at[i], job.touched[i], job.told = at, true, nil
	put_on(job)
end

function press.repair(job, on_)
	job.repair, job.told = on_ == true and job.repairPrice > 0, nil
	update(job)
end

function press.labour(job, amount)
	local n = XEL.int(amount, Config.labour.min, Config.labour.max)
	if n then
		job.labour, job.told = n, nil
		update(job)
	end
end

-- The platform gives no way to read the colour of a paint: somebody who sees it says which it is, once for all.
function press.name(job, i, colour)
	local line = type(i) == "number" and job.lines[i]
	if not line or not line.colour or type(colour) ~= "string" or not palette[colour] or not may_name(job.m) then
		return
	end
	local item = line.items[job.at[i]]
	colours[item] = colour
	write("INSERT INTO xel_mechanic_colours(item, colour) VALUES(?, ?) ON CONFLICT(item) DO UPDATE SET colour = excluded.colour", { item, colour })
	job.told = say("namedColour", { colour = name_of("colours", colour) })
	for n, other in job.lines do
		if other.colour and table.find(other.items, item) then
			send(job, { colours = { line = n, list = colours_of(other) } })
		end
	end
	update(job)
end

function press.quote(job)
	XEL.thread(quote, job)
end

net.on("xel_mechanic:do", function(source, id, what, a, b)
	local m = XEL.getPlayer(source)
	local job = m and jobs[m.citizenid]
	if not job or job.id ~= id or type(what) ~= "string" or job.working then
		return
	elseif what == "end" then
		return finish(job, nil, "overEnd")
	elseif what == "withdraw" then
		if job.quote and job.client ~= m then
			job.quote = nil
			update(job)
		end
	elseif press[what] and not job.quote and at_work(m, job.place) then
		-- Not while the client reads the quote: nothing changes under their eyes.
		press[what](job, a, b)
	end
end)

net.on("xel_mechanic:ready", function(source)
	pages[source] = true
end)

on("player_left", function(p)
	pages[p.id] = nil
	for id, a in table.clone(asked) do
		if a.source == p.id then
			asked[id] = nil
			a.resolve("noCar")
		end
	end
end)

XEL.on("playerUnloaded", function(player)
	for _, job in table.clone(jobs) do
		if job.m.citizenid == player.citizenid then
			finish(job, nil, "overMechanic")
		elseif job.client.citizenid == player.citizenid then
			finish(job, "overClient")
		end
	end
end)

XEL.on("vehicleEntered", function(_, vehicle)
	if vehicle.object then
		papers[vehicle.object] = { label = vehicle.label, plate = vehicle.plate }
	end
end)

on("resource_stopping", function()
	for _, job in table.clone(jobs) do
		if not job.paying then
			finish(job)
			hold(job.object, false)
		end
	end
end)
