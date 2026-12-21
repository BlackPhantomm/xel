-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- What every table has: who stands at it, what they see, and bets that go from pockets to table. The
-- games are in the files after this one, each a set of functions in `Games_[kind]`:
--   open(t)   a new table        view(t, player)  what the page is told
--   act(t, player, what, a, b)   tick(t)          five times a second while somebody is there or a round runs
--   left(t, cid)                 idle(t)          whether nothing is going on

Kinds = {}
local say = Casino.say
local tables = {} -- place number -> table
local at = {} -- player number -> table they stand at
local pages = {} -- player number -> true: their game has our page
local spent = {} -- player number -> {second, how many}

Tables = { all = tables }

function Tables.well(player): boolean
	return player.source ~= nil and XEL.getPlayer(player.source) == player and not player.metadata.isDead and not player.metadata.cuffed
end

-- The limits of one table: its place's own, else those of the config.
function Tables.rule(place, rule)
	local out = table.clone(rule)
	out.min = XEL.int(tonumber(place.data.min), 1) or rule.min
	out.max = math.max(out.min or 1, XEL.int(tonumber(place.data.max), 1) or rule.max or 1)
	return out
end

-- The hour of the game, if a server has opening hours. True when one can play.
function Tables.open(): boolean
	local hours = Config.hours
	if not hours or type(world) ~= "table" or type(world.get) ~= "function" then
		return true
	end
	local hour = world.get().hour
	if hours.from <= hours.to then
		return hour >= hours.from and hour < hours.to
	end
	return hour >= hours.from or hour < hours.to
end

---------------------------------------------------------------------------
-- What they see
---------------------------------------------------------------------------

local function purse(player)
	local p = Casino.purse(player)
	p.well = Tables.well(player)
	return p
end

local function tell(t, player)
	local state = Kinds[t.kind].view(t, player)
	state.purse = purse(player)
	state.croupier = t.croupier and t.croupier.name or nil
	state.running = t.croupier ~= nil and t.croupier.cid == player.citizenid
	state.mayRun = t.croupier == nil and Kinds[t.kind].croupier == true and House.croupier(player, t.place)
	if player.source and at[player.source] == t then
		net.emit(player.source, "xel_casino:page", { state = state })
	end
end

-- To everybody at the table, once for all that happened in this moment.
function Tables.show(t)
	if t.telling then
		return
	end
	t.telling = true
	set_timeout(40, function()
		t.telling = nil
		for _, player in t.here do
			XEL.thread(tell, t, player)
		end
	end)
end

-- A short line on their page.
function Tables.say(player, key: string, values, good: boolean?)
	if player.source and at[player.source] then
		net.emit(player.source, "xel_casino:page", { told = say(key, values), good = good == true })
	elseif player.source then
		player:notify(say(key, values), good and "success" or "warning")
	end
end

---------------------------------------------------------------------------
-- Bets
---------------------------------------------------------------------------

-- What `cid` has at the table should become `total`: the difference leaves their pockets or comes back.
-- Only the newest wish counts while one is on its way. `done(ok)` runs after each, without waiting.
function Tables.stake(t, cid: string, total: number, done)
	t.wishes[cid] = { total = total, done = done }
	if t.staking[cid] then
		return
	end
	t.staking[cid] = true
	XEL.thread(function()
		local ok, problem = pcall(function()
			while t.wishes[cid] do
				local wish = t.wishes[cid]
				t.wishes[cid] = nil
				local have = t.stakes[cid] or 0
				local moved, why = true, nil
				if wish.total > have then
					moved, why = Casino.take(cid, t.key, wish.total - have)
				elseif wish.total < have then
					Casino.back(cid, t.key, have - wish.total)
				end
				if moved then
					t.stakes[cid] = wish.total > 0 and wish.total or nil
				else
					local player = XEL.getPlayerByCitizenId(cid)
					if player then
						Tables.say(player, why or "failed")
					end
				end
				wish.done(moved)
				Tables.show(t)
			end
		end)
		t.staking[cid] = nil
		if not ok then
			error(problem, 0)
		end
	end)
end

-- Waits until no bet is on its way.
function Tables.settled(t)
	while next(t.staking) ~= nil do
		XEL.wait(30)
	end
end

-- Waits. The round is decided: `back` (citizen id -> chips that come back). What each of them had on the
-- table is read from t.stakes. Returns who won what, for the page.
function Tables.payOut(t, back)
	local net = 0
	for cid, had in table.clone(t.stakes) do
		local n = back[cid] or 0
		t.stakes[cid] = nil
		net += had - n
		Casino.settle(cid, t.key, n)
		if Config.bigWin > 0 and n - had >= Config.bigWin then
			print(`[casino] {cid} won {n - had} chips: {t.place.label} ({t.place.name})`)
		end
	end
	House.calm(t)
	XEL.thread(House.result, t, net)
end

function Tables.deliver(back)
	for cid in back do
		XEL.thread(Casino.deliver, cid)
	end
end

-- Something broke in the middle: everybody has their bets back.
local function void(t)
	for cid, had in table.clone(t.stakes) do
		t.stakes[cid] = nil
		XEL.thread(Casino.back, cid, t.key, had)
	end
	House.calm(t)
	Kinds[t.kind].open(t)
	Tables.show(t)
end

-- Runs a step of a round that waits. One at a time.
function Tables.step(t, fn, ...)
	t.working = true
	local args = table.pack(...)
	XEL.thread(function()
		local ok, problem = pcall(fn, t, table.unpack(args, 1, args.n))
		t.working = false
		if not ok then
			void(t)
			error(problem, 0)
		end
	end)
end

---------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------

local function leave(source: number, close: boolean)
	local t = at[source]
	if not t then
		return
	end
	at[source] = nil
	for i, player in t.here do
		if player.source == source or player.was == source then
			table.remove(t.here, i)
			if t.croupier and t.croupier.cid == player.citizenid then
				t.croupier = nil
			end
			Kinds[t.kind].left(t, player.citizenid)
			break
		end
	end
	if close then
		net.emit(source, "xel_casino:page", false)
	end
	Tables.show(t)
end
Tables.leave = leave

-- Waits. The odds, for the "i" button: {text, rows = {{label, value}}}.
local function opening(t, player)
	local kind = Kinds[t.kind]
	local words = Casino.texts()
	local mine = words.games[t.kind] or Config.text.en.games[t.kind]
	local page = setmetatable({}, { __index = Config.text.en.page })
	local out = {}
	for key in Config.text.en.page do
		out[key] = words.page and words.page[key] or page[key]
	end
	return {
		game = t.kind:gsub("^casino_", ""),
		id = t.key,
		title = mine.title,
		place = t.place.label,
		words = out,
		theme = XEL.shared.config.theme,
		currency = XEL.shared.config.currency or "$",
		info = mine.info,
		rows = kind.odds(t, mine.rows or {}, out),
		setup = kind.setup and kind.setup(t) or nil,
	}
end

local function enter(player, place, kind: string)
	if not Tables.well(player) then
		return player:notify(say("unable"), "error")
	elseif not pages[player.source] then
		return player:notify(say("noPage"), "warning")
	elseif not Kinds[kind].always and not Tables.open() then
		return player:notify(say("closed", { from = Config.hours.from }), "warning")
	end
	leave(player.source, false)
	local t = tables[place.id]
	if not t then
		t = { id = place.id, key = tostring(place.id), kind = kind, here = {}, stakes = {}, staking = {}, wishes = {} }
		tables[place.id] = t
	end
	t.place = place
	if not t.phase then
		Kinds[kind].open(t)
	end
	if Kinds[kind].alone and #t.here > 0 then
		return player:notify(say("taken"), "warning")
	end
	player.was = player.source -- known again once they have gone
	table.insert(t.here, player)
	at[player.source] = t
	House.owned(place)
	if at[player.source or -1] ~= t then
		return
	end
	if Kinds[kind].came then
		Kinds[kind].came(t, player)
	end
	net.emit(player.source, "xel_casino:page", { open = opening(t, player) })
	tell(t, player)
	Tables.show(t)
end

for kind, word in { casino_cage = "cage", casino_roulette = "roulette", casino_blackjack = "blackjack", casino_slots = "slots", casino_wheel = "wheel" } do
	XEL.registerPlaceType(kind, {
		label = function() return say(kind) end,
		prompt = function() return say(word .. "Prompt") end,
		radius = 2,
		group = "casino",
		need = kind == "casino_cage", -- the rest: as many as they like
		fields = {
			min = kind ~= "casino_cage" and kind ~= "casino_wheel" and Config.text.en.minField or nil,
			max = kind ~= "casino_cage" and kind ~= "casino_wheel" and Config.text.en.maxField or nil,
			company = Config.text.en.companyField,
		},
	}, function(player, place)
		enter(player, place, kind)
	end)
end

net.on("xel_casino:ready", function(source)
	pages[source] = true
end)

-- Everything a page can ask for. `what` and the rest can be anything: each game looks for itself.
net.on("xel_casino:do", function(source, id, what, a, b)
	local t, player = at[source], XEL.getPlayer(source)
	if not t or not player or id ~= t.key or type(what) ~= "string" then
		return
	end
	local second = math.floor(now())
	local s = spent[source]
	if not s or s[1] ~= second then
		s = { second, 0 }
		spent[source] = s
	end
	s[2] += 1
	if s[2] > 12 then
		return
	end
	if what == "leave" then
		return leave(source, true)
	elseif not Tables.well(player) then
		return
	end
	local kind = Kinds[t.kind]
	if what == "run" and kind.croupier then
		if t.croupier and t.croupier.cid == player.citizenid then
			t.croupier = nil
		elseif not t.croupier and House.croupier(player, t.place) and not t.stakes[player.citizenid] and not t.staking[player.citizenid] then
			t.croupier = { cid = player.citizenid, name = player.fullname, earned = 0 }
		end
		return Tables.show(t)
	end
	XEL.thread(kind.act, t, player, what, a, b)
end)

local function is_croupier(t, player): boolean
	return t.croupier ~= nil and t.croupier.cid == player.citizenid
end
Tables.isCroupier = is_croupier

-- A bet someone wants to make: whether it can be, and if not they are told why.
function Tables.may(t, player, total: number, risk: number): boolean
	if not player.source or at[player.source] ~= t then
		return false
	end
	local no, values = nil, nil
	if is_croupier(t, player) then
		no = "croupierNoBet"
	elseif not Tables.open() then
		no, values = "closed", { from = Config.hours.from }
	elseif total > t.rule.max then
		no, values = "overMax", { max = Casino.count(t.rule.max) }
	elseif total - (t.stakes[player.citizenid] or 0) > player:itemCount(Config.chip) then
		no = "noChips"
	elseif not House.can(t, risk) then
		no = "houseShort"
	end
	if no then
		Tables.say(player, no, values)
	end
	return no == nil
end

set_interval(200, function()
	for id, t in table.clone(tables) do
		local kind = Kinds[t.kind]
		if #t.here == 0 and next(t.stakes) == nil and next(t.staking) == nil and not t.working and kind.idle(t) then
			tables[id] = nil
		elseif not t.working then
			local ok, problem = pcall(kind.tick, t)
			if not ok then
				void(t)
				error(problem, 0)
			end
		end
	end
end)

-- Too far, down or tied up: they have left.
set_interval(1000, function()
	for source, t in table.clone(at) do
		local player = XEL.getPlayer(source)
		if not player then
			leave(source, false)
		elseif not Tables.well(player) or not player:isNear(t.place, (tonumber(t.place.radius) or 2) + Config.reach) then
			leave(source, true)
			player:notify(say("walkedAway"), "info")
		elseif t.croupier and t.croupier.cid == player.citizenid and not House.croupier(player, t.place) then
			t.croupier = nil
			Tables.show(t)
		end
	end
end)

-- Their chips are counted on the page.
XEL.on("playerUpdated", function(player, key)
	local t = player.source and at[player.source]
	if t and (key == "items" or t.kind == "casino_cage" and key == "money") then
		tell(t, player)
	end
end)
XEL.on("playerUnloaded", function(_, _, source)
	leave(source, true)
end)
on("player_left", function(p)
	leave(p.id, false)
	pages[p.id], spent[p.id] = nil, nil
end)
