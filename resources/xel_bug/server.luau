-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- What testers report and what goes wrong by itself, in one list that outlives a restart.
-- It is kept in this resource's store.json, which `node tools/bugs.mjs` reads.

local record = player -- the platform's player(id): elsewhere `player` is a character
local english = Config.text.en

local function say(key: string, values): string
	local text = Config.text[XEL.language(Config.locale)] or english
	return (((text[key] or english[key]):gsub("{(%w+)}", values or {})))
end

-- The beginning of a text, never in the middle of a letter.
local function clip(text: string, max: number): string
	if #text <= max then
		return text
	end
	while max > 0 and bit32.band(text:byte(max + 1), 0xC0) == 0x80 do
		max -= 1
	end
	return text:sub(1, max)
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------

-- {next, reports = {[id] = ...}, errors = {[id] = ...}}: "B12" and "E7", numbered together.
local kept = store.get("bugs")
if type(kept) ~= "table" or type(kept.reports) ~= "table" or type(kept.errors) ~= "table" then
	kept = { next = 1, reports = {}, errors = {} }
end
local same = {} -- what an error is known by -> the error
for _, e in kept.errors do
	same[e.resource .. "\n" .. e.known] = e
end

local changed = false
local function write()
	if changed then
		changed = false
		local ok, why = pcall(store.set, "bugs", kept)
		if not ok then
			print(`the list was not saved: {why}`)
		end
	end
end
set_interval(Config.save * 1000, write)
on("resource_stopping", write)

local function new_id(letter: string): string
	local id = letter .. kept.next
	kept.next += 1
	changed = true
	return id
end

-- Room for one more: a closed one goes first, then the one nothing was heard of for longest.
local function make_room(list)
	local count, oldest = 0, nil
	for _, one in list do
		count += 1
		local before = not oldest
			or (one.closed ~= nil) ~= (oldest.closed ~= nil) and one.closed ~= nil
			or (one.closed ~= nil) == (oldest.closed ~= nil) and (one.last or one.at) < (oldest.last or oldest.at)
		if before then
			oldest = one
		end
	end
	if count >= Config.keep and oldest then
		list[oldest.id] = nil
		if oldest.known then
			same[oldest.resource .. "\n" .. oldest.known] = nil
		end
	end
end

---------------------------------------------------------------------------
-- Errors
---------------------------------------------------------------------------

-- The same error with other numbers or names in it is one error. Its place in the code stays.
local function known_by(text: string): string
	local place, rest = text:match("^(.-:%d+:)(.*)$")
	rest = (rest or text):gsub("0x%x+", "#"):gsub("%d+%.?%d*", "#"):gsub('"[^"]*"', '"..."'):gsub("'[^']*'", "'...'")
	return clip((place or "") .. rest, 300)
end

local had = {} -- player number -> {{id, at}}: the errors of their game, for their next report
local taken = {} -- player number -> {since, count}

-- `version` is the one of the SDK the script has: what is mended is compared with what they had.
local function add_error(side: string, name: string, text: string, version: string?, who: string?)
	local known = known_by(text)
	local e = same[name .. "\n" .. known]
	if not e then
		make_room(kept.errors)
		e = { id = new_id("E"), side = side, resource = name, version = version, known = known, text = text, at = os.time(), count = 0, players = {} }
		kept.errors[e.id] = e
		same[name .. "\n" .. known] = e
		print(`error {e.id} [{name}, {side}] {text}`)
	elseif e.closed then
		-- It is back. Mended or not, the version says.
		e.closed, e.back = nil, true
		print(`error {e.id} is back [{name}, {side}] {text}`)
	end
	e.count += 1
	e.last, e.version = os.time(), version or e.version
	if who and not table.find(e.players, who) and #e.players < 50 then
		table.insert(e.players, who)
	end
	changed = true
	return e
end

local function is_text(v, max: number): boolean
	return type(v) == "string" and #v > 0 and #v <= max
end

-- From a script of the server.
on("xel:bug:error", function(name, text, version)
	if is_text(name, 64) and is_text(text, 700) then
		add_error("server", name, text, is_text(version, 20) and version or nil)
	end
end)

-- From a player's game: anything may come, so it is only ever read, kept small and counted.
net.on("xel:bug:error", function(source, name, text, version)
	local them = record(source)
	if not them or not is_text(name, 64) or not is_text(text, 700) or not name:match("^xel_[%w_]+$") then
		return
	end
	local t = taken[source]
	if not t or now() - t.since > 60 then
		t = { since = now(), count = 0 }
		taken[source] = t
	end
	t.count += 1
	if t.count > Config.perMinute then
		return
	end
	local e = add_error("game", name, (text:gsub("%c", " ")), is_text(version, 20) and version:match("^[%w%.%-]+$") or nil, them.key:sub(1, 8))
	local list = had[source] or {}
	had[source] = list
	table.insert(list, { id = e.id, at = now() })
	if #list > 20 then
		table.remove(list, 1)
	end
end)

---------------------------------------------------------------------------
-- Reports
---------------------------------------------------------------------------

-- The names of their last commands. Never what followed: it may be a private message.
local trail = {} -- player number -> { {name, at} }
on("xel:command", function(from, name)
	if type(from) == "number" and from ~= 0 and type(name) == "string" and name ~= "bug" then
		local list = trail[from] or {}
		trail[from] = list
		table.insert(list, { name = clip(name, 32), at = now() })
		if #list > Config.trail then
			table.remove(list, 1)
		end
	end
end)

on("player_left", function(p)
	trail[p.id], had[p.id], taken[p.id] = nil, nil, nil
end)

local function is_staff(player): boolean
	return player:can(Config.permission) or (Config.group ~= nil and player:isAtLeast(Config.group))
end

local function round(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

-- What we would have to ask them otherwise.
local function around(player)
	local them = record(player.source)
	local out = { job = player.job and player.job.name, money = { cash = player:getMoney("cash"), bank = player:getMoney("bank") } }
	if them then
		out.zone = them.zone
		out.position = them.pos and { x = round(them.pos.x), y = round(them.pos.y), z = round(them.pos.z) }
		local car = type(them.car) == "table" and them.car
		out.vehicle = car and { model = car.model, driver = car.driver == true } or nil
		local near = 0
		for _, p in players() do
			if p.id ~= them.id and p.pos and them.pos and p.zone == them.zone and XEL.distance(p.pos, them.pos) < 50 then
				near += 1
			end
		end
		out.near = near
	end
	out.commands = {}
	for _, c in trail[player.source] or {} do
		table.insert(out.commands, `{math.floor(now() - c.at)} s before: /{c.name}`)
	end
	out.errors = {}
	for _, e in had[player.source] or {} do
		if now() - e.at <= Config.recent and not table.find(out.errors, e.id) then
			table.insert(out.errors, e.id)
		end
	end
	return out
end

local last = {} -- key -> when they may send the next one

local function slowed(player): boolean
	local them = record(player.source)
	local till = them and last[them.key]
	if till and till > now() then
		player:notify(say("slowDown", { seconds = math.ceil(till - now()) }), "warning")
		return true
	end
	return them == nil
end

local function add_report(player, kind: string, text: string, again: string?)
	local length = utf8.len(text)
	if not length or length > Config.length then
		return player:notify(say("tooLong", { max = Config.length }), "error")
	end
	text = XEL.trim((text:gsub("%c", " ")))
	if text == "" or slowed(player) then
		return
	end
	local them = record(player.source)
	for key, till in last do
		if till <= now() then
			last[key] = nil
		end
	end
	last[them.key] = now() + Config.pause
	make_room(kept.reports)
	local r = around(player)
	r.id, r.at, r.up = new_id("B"), os.time(), math.floor(now())
	r.who, r.name, r.kind, r.again, r.text, r.version = them.key:sub(1, 8), player.fullname, kind, again, text, XEL.version
	kept.reports[r.id] = r
	write() -- at once: the next thing that happens may be a crash
	print(`report {r.id} [{kind}] {r.name}: {text}`)
	player:notify(say("sent", { id = r.id }), "success")
	for _, p in XEL.getPlayers() do
		if p ~= player and is_staff(p) then
			p:notify(say("new", { id = r.id, name = r.name, text = clip(text, 160) }), "warning")
		end
	end
end

XEL.registerCommand("bug", {
	help = function() return say("helpBug") end,
	playersOnly = true,
	args = { { name = "text", type = "text", optional = true, max = Config.length * 4 } },
}, function(ctx, args)
	local player = ctx.player
	if slowed(player) then
		return
	elseif args.text then
		return add_report(player, "broken", args.text)
	end
	local kinds, again = {}, {}
	for _, id in Config.kinds do
		table.insert(kinds, { label = say("kind_" .. id), value = id })
	end
	for _, id in { "unknown", "yes", "sometimes", "no" } do
		table.insert(again, { label = say("again_" .. id), value = id })
	end
	local form = player:input({
		title = say("form"),
		fields = {
			{ name = "kind", label = say("kind"), type = "select", options = kinds, default = kinds[1].value, required = true },
			{ name = "what", label = say("what"), type = "text", min = 1, max = Config.length, required = true },
			{ name = "again", label = say("again"), type = "select", options = again, default = "unknown", required = true },
		},
	})
	if form and player.source then
		add_report(player, form.kind, form.what, form.again)
	end
end)

XEL.on("playerLoaded", function(player)
	if Config.announce then
		net.emit(player.source, "chat:add", { kind = "system", text = say("hello") })
	end
end)

---------------------------------------------------------------------------
-- Staff
---------------------------------------------------------------------------

-- What is open, the latest first.
local function open_ones(): ({ any }, number, number)
	local list, reports, errors = {}, 0, 0
	for _, r in kept.reports do
		if not r.closed then
			reports += 1
			table.insert(list, r)
		end
	end
	for _, e in kept.errors do
		if not e.closed then
			errors += 1
			table.insert(list, e)
		end
	end
	table.sort(list, function(a, b)
		local x, y = a.last or a.at, b.last or b.at
		return x > y or (x == y and a.id > b.id)
	end)
	return list, reports, errors
end

local function close(id: string): boolean
	local one = kept.reports[id] or kept.errors[id]
	if not one or one.closed then
		return false
	end
	one.closed, changed = os.time(), true
	write()
	return true
end

local function may_act(player): boolean
	if not player.source or XEL.getPlayer(player.source) ~= player then
		return false
	elseif not is_staff(player) then
		player:notify(say("notAllowed"), "error")
		return false
	end
	return true
end

-- False when they step back to the list.
local function look(player, one): boolean
	local items = { { label = one.name or one.resource, right = one.kind or one.side, description = one.text, icon = one.known and "alert" or "person", disabled = true } }
	if one.known then
		table.insert(items, { label = say("times", { count = one.count, players = #one.players }), right = one.version, icon = "clock", disabled = true })
	end
	if one.position and player:can("command.tpto") then
		table.insert(items, { label = say("where"), icon = "pin", value = "where" })
	end
	table.insert(items, { label = say("close"), icon = "check", value = "close" })
	local choice = player:menu({ title = one.id, items = items })
	if not choice then
		return false
	elseif not may_act(player) then
		return true
	elseif choice == "where" then
		player:teleport(one.position)
	elseif close(one.id) then
		player:notify(say("closed", { id = one.id }), "success")
	end
	return true
end

XEL.registerCommand("bugs", {
	help = function() return say("helpBugs") end,
	permission = Config.permission,
	group = Config.group,
	args = { { name = "close", type = "string", optional = true, help = "in the server's window: close <id>" }, { name = "id", type = "string", optional = true } },
}, function(ctx, args)
	if args.close == "close" and args.id then
		local id = args.id:upper()
		return ctx.reply(close(id) and say("closed", { id = id }) or `Nothing open is called {id}.`)
	end
	local list, reports, errors = open_ones()
	if not ctx.player then
		print(say("counts", { reports = reports, errors = errors }))
		for i = 1, math.min(#list, 30) do
			local one = list[i]
			print(`{one.id} {one.known and `[{one.resource}, {one.side}] {one.count}x` or one.name}: {clip(one.text, 200)}`)
		end
		return
	elseif #list == 0 then
		return ctx.player:notify(say("none"))
	end
	local items = {}
	for i = 1, math.min(#list, 40) do
		local one = list[i]
		table.insert(items, {
			label = `{one.id} {one.name or one.resource}`,
			right = one.known and `{one.count}x` or one.kind,
			description = clip(one.text, 80),
			icon = one.known and "alert" or "person",
			value = one,
		})
	end
	local one
	repeat
		one = ctx.player:menu({ title = say("title"), subtitle = say("counts", { reports = reports, errors = errors }), items = items })
	until not one or not may_act(ctx.player) or look(ctx.player, one)
end)
