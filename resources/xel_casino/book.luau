-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Chips, and who owes what to whom. Chips are an item: they are in the pockets until they are bet.
--
-- The core saves things in the order they happened, so that its disk always holds some past moment
-- whole. This uses it: what someone has on the tables, and what is owed to them, is kept with their
-- character (metadata "casino"), and changes in the same breath as their pockets. A server killed at
-- any moment has the chips in one or the other, never in both or in neither. Whatever is still on a
-- table when we start belongs to a round nobody will finish: it goes back.

Casino = {}

local KEY = "casino"
local MOST = 1000000 -- of an item in one go: the core's limit
local english = Config.text.en

function Casino.texts()
	return Config.text[XEL.language(Config.locale)] or english
end
function Casino.say(key: string, values): string
	return ((tostring(Casino.texts()[key] or english[key] or key):gsub("{(%w+)}", values or {})))
end
local say = Casino.say

-- 1250 -> "1,250"
function Casino.count(n: number): string
	return XEL.comma(n)
end

function Casino.today(): string
	return os.date("%Y-%m-%d") :: string
end

---------------------------------------------------------------------------
-- One thing at a time for each person
---------------------------------------------------------------------------

local queues = {} -- name -> those waiting; there while somebody is in

-- Waits for its turn, then runs `fn`.
local function alone(name: string, fn, ...)
	local queue = queues[name]
	if queue then
		XEL.await(function(resolve)
			table.insert(queue, resolve)
		end)
	else
		queues[name] = {}
	end
	local result = table.pack(pcall(fn, ...))
	queue = queues[name]
	local next_one = table.remove(queue, 1)
	if next_one then
		set_timeout(0, next_one)
	else
		queues[name] = nil
	end
	if not result[1] then
		error(result[2], 0)
	end
	return table.unpack(result, 2, result.n)
end
Casino.alone = alone

---------------------------------------------------------------------------
-- The book of each person
---------------------------------------------------------------------------

-- citizen id -> {held = {table -> chips bet there}, chips, cash, bank, dirty: owed, items = {{name, amount}}: owed,
-- day, lost: chips lost that day, winnings taken off; wheel: the day of their last free turn, rev}
local books = {}
local OWED = { "chips", "cash", "bank", "dirty" }

local function whole(value: any, least: number): number
	return XEL.int(value, least) or 0
end

-- Waits. Nil when the core can't say.
local function book_of(cid: string)
	local book = books[cid]
	if book then
		return book
	end
	local who = XEL.getCharacter(cid)
	if not who then
		return nil
	elseif books[cid] then -- read by another meanwhile
		return books[cid]
	end
	local kept = who.metadata[KEY]
	kept = type(kept) == "table" and kept or {}
	book = { held = {}, items = {}, day = tostring(kept.day or ""), lost = math.floor(tonumber(kept.lost) or 0), wheel = tostring(kept.wheel or ""), rev = whole(kept.rev, 0) }
	for _, name in OWED do
		book[name] = whole(kept[name], 0)
	end
	for _, item in type(kept.items) == "table" and kept.items or {} do
		if type(item) == "table" and type(item.name) == "string" then
			table.insert(book.items, { name = item.name, amount = math.max(1, whole(item.amount, 1)) })
		end
	end
	-- Bets of a run that is over.
	local back = 0
	for _, chips in type(kept.held) == "table" and kept.held or {} do
		back += whole(chips, 0)
	end
	book.chips += back
	book.back = back > 0 and back or nil
	books[cid] = book
	return book
end
Casino.book = book_of

local function saved(book)
	local out = { held = book.held, items = book.items, day = book.day, lost = book.lost, wheel = book.wheel, rev = book.rev }
	for _, name in OWED do
		out[name] = book[name]
	end
	return out
end

local function day_of(book)
	local today = Casino.today()
	if book.day ~= today then
		book.day, book.lost = today, 0
	end
end

-- Waits. Two calls to the core at once: nothing comes between them there.
local function together(a, b)
	return XEL.await(function(resolve)
		local ok, why, open = a == nil, nil, a and 2 or 1
		local function done()
			open -= 1
			if open == 0 then
				resolve(ok, why)
			end
		end
		if a then
			XEL.call(a[1], a[2], a[3], a[4], a[5], function(yes, reason)
				ok, why = yes ~= nil, reason
				done()
			end)
		end
		XEL.call(b[1], b[2], b[3], b[4], function(yes, reason)
			if yes == nil then
				ok, why = false, reason
			end
			done()
		end)
	end)
end

local CALM = { timeout = true, not_ready = true, failed = true } -- the core said nothing: it may have done it or not

-- Waits; only inside `alone`. Changes the book, and the pockets with it. `op`: the core's call for the
-- pockets, or nil. `undo`: puts the book back when the pockets wouldn't.
local function change(cid: string, op, apply, undo): (boolean, string?)
	local book = books[cid]
	apply(book)
	book.rev += 1
	local rev = book.rev
	local ok, why = together(op, { "meta.set", cid, KEY, saved(book) })
	if ok then
		return true
	elseif CALM[why] then
		-- The book the core has says which: it changed with the pockets or not at all.
		for _ = 1, 30 do
			XEL.wait(2000)
			local data = XEL.call("character.get", cid)
			if data then
				local kept = data.metadata[KEY]
				if type(kept) == "table" and kept.rev == rev then
					return true
				end
				undo(book)
				return false, "unsure"
			end
		end
		print(`[casino] no answer from the core about {cid}: taken as not done`)
		undo(book)
		return false, "unsure"
	end
	undo(book)
	book.rev += 1
	together(nil, { "meta.set", cid, KEY, saved(book) })
	return false, why
end

local function nothing() end

-- Waits; only inside `alone`. What is owed goes to them; what doesn't fit stays owed.
local function deliver(cid: string)
	local book = books[cid]
	local full = nil
	while book.chips > 0 do
		local n = math.min(book.chips, MOST)
		if not XEL.call("item.canCarry", cid, Config.chip, n) then
			full = `{Casino.count(book.chips)} {say("chip")}`
			break
		end
		if not change(cid, { "item.add", cid, Config.chip, n }, function(b) b.chips -= n end, function(b) b.chips += n end) then
			break
		end
	end
	for _, account in { "cash", "bank", "dirty" } do
		local n = book[account]
		if n > 0 then
			change(cid, { "money.add", cid, account, n, say("reasonCash") }, function(b) b[account] = 0 end, function(b) b[account] += n end)
		end
	end
	for i = #book.items, 1, -1 do
		local item = book.items[i]
		local fits = XEL.call("item.canCarry", cid, item.name, item.amount)
		if fits then
			change(cid, { "item.add", cid, item.name, item.amount }, function(b) table.remove(b.items, i) end, function(b) table.insert(b.items, i, item) end)
		else
			local def = XEL.shared.items[item.name]
			full = full or `{item.amount} {def and def.label or item.name}`
		end
	end
	local live = full and XEL.getPlayerByCitizenId(cid)
	if live then
		live:notify(say("noRoom", { what = full }), "warning", 8000)
	end
end

local function drop(cid: string)
	local book = books[cid]
	if book and next(book.held) == nil and not XEL.getPlayerByCitizenId(cid) then
		books[cid] = nil
	end
end

---------------------------------------------------------------------------
-- What the games use. All of these wait.
---------------------------------------------------------------------------

-- Chips from the pockets to a table. True, or false and why.
function Casino.take(cid: string, at: string, n: number): (boolean, string?)
	return alone(cid, function()
		local book = book_of(cid)
		if not book then
			return false, "failed"
		end
		day_of(book)
		local out = 0
		for _, chips in book.held do
			out += chips
		end
		if Config.dailyLoss > 0 and book.lost + out + n > Config.dailyLoss then
			return false, "dailyLoss"
		end
		local ok, why = change(cid, { "item.remove", cid, Config.chip, n }, function(b)
			b.held[at] = (b.held[at] or 0) + n
		end, function(b)
			local left = (b.held[at] or 0) - n
			b.held[at] = left > 0 and left or nil
		end)
		if ok then
			return true
		end
		return false, why == "not_enough_items" and "noChips" or why == "unsure" and "unsure" or "failed"
	end)
end

-- From a table back to the pockets, as if never bet.
function Casino.back(cid: string, at: string, n: number)
	return alone(cid, function()
		local book = book_of(cid)
		if not book or n <= 0 then
			return
		end
		n = math.min(n, book.held[at] or 0)
		local function apply(b)
			local left = (b.held[at] or 0) - n
			b.held[at] = left > 0 and left or nil
			b.chips += n
		end
		change(cid, nil, apply, nothing) -- true in any case: the book in memory is ahead of the core's for a moment
		deliver(cid)
		drop(cid)
	end)
end

-- A round is decided: what they had on the table is gone and `n` is theirs. It stays in the book until
-- `Casino.deliver`, so that pockets don't tell the result before the table does.
function Casino.settle(cid: string, at: string, n: number)
	return alone(cid, function()
		local book = book_of(cid)
		if not book then
			return print(`[casino] owed: {n} chips to {cid}, table {at}: their character can't be read`)
		end
		day_of(book)
		change(cid, nil, function(b)
			b.lost += (b.held[at] or 0) - n
			b.held[at] = nil
			b.chips += n
		end, nothing)
	end)
end

function Casino.deliver(cid: string)
	return alone(cid, function()
		if book_of(cid) then
			deliver(cid)
			drop(cid)
		end
	end)
end

-- Their free turn of today. False when they had it. `part`: what it gives (Config.wheel.parts).
function Casino.turn(cid: string, part): boolean
	return alone(cid, function()
		local book = book_of(cid)
		if not book or book.wheel == Casino.today() then
			return false
		end
		local before = book.wheel
		local amount = XEL.int(part.amount, 1) or 1
		return (change(cid, nil, function(b)
			b.wheel = Casino.today()
			if part.give == "chips" then
				b.chips += amount
			elseif part.give == "money" then
				b.cash += amount
			elseif part.give == "item" then
				table.insert(b.items, { name = part.name, amount = amount })
			end
		end, function(b)
			b.wheel = before
			if part.give == "chips" then
				b.chips -= amount
			elseif part.give == "money" then
				b.cash -= amount
			elseif part.give == "item" then
				table.remove(b.items)
			end
		end))
	end)
end

-- Chips for money. The chips go first and the money is owed in the same breath.
function Casino.cashIn(cid: string, n: number, account: string): (boolean, string?)
	return alone(cid, function()
		if not book_of(cid) then
			return false, "failed"
		end
		local ok, why = change(cid, { "item.remove", cid, Config.chip, n }, function(b) b[account] += n end, function(b) b[account] -= n end)
		if not ok then
			return false, why == "not_enough_items" and "noChips" or why == "unsure" and "unsure" or "failed"
		end
		deliver(cid)
		return true
	end)
end

-- What the page shows of it, for someone who is here. Waits only the first time.
function Casino.purse(player)
	local book = book_of(player.citizenid)
	local out = { chips = player:itemCount(Config.chip), lost = 0, limit = Config.dailyLoss }
	if book then
		out.lost = book.day == Casino.today() and book.lost or 0
		out.turn = book.wheel ~= Casino.today()
		local kept = {}
		if book.chips > 0 then
			table.insert(kept, `{Casino.count(book.chips)} {say("chip")}`)
		end
		for _, account in { "cash", "bank", "dirty" } do
			if book[account] > 0 then
				table.insert(kept, XEL.money(book[account]))
			end
		end
		for _, item in book.items do
			local def = XEL.shared.items[item.name]
			table.insert(kept, `{item.amount} {def and def.label or item.name}`)
		end
		out.kept = kept
	end
	return out
end

-- They are here: bets of a round that was never finished come back, and what the cage kept.
local function welcome(player)
	local cid = player.citizenid
	alone(cid, function()
		local book = book_of(cid)
		if not book then
			return
		end
		local back = book.back
		book.back = nil
		if back then
			change(cid, nil, nothing, nothing) -- off the tables in the core's copy too
		end
		deliver(cid)
		if back and player.source then
			player:notify(say("givenBack", { count = Casino.count(back) }), "info", 8000)
		end
	end)
end
XEL.on("playerLoaded", welcome)
XEL.on("playerUnloaded", function(player)
	alone(player.citizenid, drop, player.citizenid)
end)

---------------------------------------------------------------------------
-- The house: the server's bank, or a company
---------------------------------------------------------------------------

House = {}
local company = Config.company
local owned = {} -- job -> whether somebody runs it
local funds = {} -- job -> what its account had when last seen
local risks = {} -- table -> {job, chips the round may cost}

-- What the server covered for each company, until its gains have paid it back.
local debts = store.get("debts")
debts = type(debts) == "table" and debts or {}
local function owe(job: string, n: number)
	debts[job] = n > 0 and n or nil
	store.set("debts", debts)
end

-- Waits.
local function look(job: string)
	local def = XEL.shared.jobs[job]
	local members = def and def.society and XEL.society.members(job)
	local found = false
	for _, m in members or {} do
		local grade = def.grades[m.grade + 1]
		found = found or grade ~= nil and grade.isBoss == true
	end
	if members then
		owned[job] = found
	end
	funds[job] = def and def.society and XEL.society.balance(job) or 0
end
House.look = look

-- The job a place belongs to, owned or not; nil: the server's.
function House.job(place): string?
	local own = place.data.company
	if own == "none" or not company.job and own == nil then
		return nil
	end
	local job = own ~= nil and tostring(own) or company.job
	return XEL.shared.jobs[job] and job or nil
end
function House.owned(place): string?
	local job = House.job(place)
	if job and owned[job] == nil then
		look(job)
	end
	return job and owned[job] and job or nil
end

-- Whether the house can lose `risk` at this table, all its other tables lost too. Waits the first time.
function House.can(t, risk: number): boolean
	local job = House.owned(t.place)
	if not job then
		risks[t.id] = nil
		return true
	end
	local sum = risk
	for id, r in risks do
		if r.job == job and id ~= t.id then
			sum += r.risk
		end
	end
	if sum > (funds[job] or 0) + company.credit - (debts[job] or 0) then
		return false
	end
	risks[t.id] = { job = job, risk = risk }
	return true
end
function House.calm(t)
	risks[t.id] = nil
end

-- Waits. A round is over: the house won `net` chips, or lost them. One dollar each.
function House.result(t, net: number)
	local job = House.owned(t.place)
	if not job or net == 0 then
		return
	end
	alone("house:" .. job, function()
		local reason = say("reasonHouse", { game = t.place.label })
		local debt = debts[job] or 0
		if net > 0 then
			local part = math.min(debt, net)
			if part > 0 then
				owe(job, debt - part)
			end
			if net > part and not XEL.society.add(job, net - part, reason) then
				print(`[casino] {net - part} didn't reach the account of {job}`)
			end
		else
			local lost = -net
			local ok, why = XEL.society.remove(job, lost, reason)
			if not ok and why == "not_enough_money" then
				local there = math.min(XEL.society.balance(job) or 0, lost)
				if there > 0 and not XEL.society.remove(job, there, reason) then
					there = 0
				end
				owe(job, debt + lost - there)
			elseif not ok then
				print(`[casino] {lost} not taken from the account of {job}: {why}`)
			end
		end
		funds[job] = XEL.society.balance(job) or funds[job]
	end)
end

-- Waits. The croupier's part of what was bet. Out of what the house can expect, not out of what it won:
-- otherwise a croupier and a friend could bet against each other and live on it.
function House.share(t, bet: number, edge: number)
	local croupier, job = t.croupier, House.owned(t.place)
	if not croupier or not job or company.croupierShare <= 0 then
		return
	end
	t.part = (t.part or 0) + bet * edge * math.min(company.croupierShare, 100) / 100
	local n = math.floor(t.part)
	local who = n > 0 and XEL.getPlayerByCitizenId(croupier.cid)
	if who and XEL.society.withdraw(job, who, "bank", n, say("reasonShare")) then
		t.part -= n
		croupier.earned += n
		funds[job] = math.max(0, (funds[job] or 0) - n)
	end
end

-- Whether they may run this table.
function House.croupier(player, place): boolean
	local job = House.job(place)
	return job ~= nil and player.job.name == job and player.job.onDuty and table.find(company.croupiers, player.job.grade.name) ~= nil
end

if Config.companyJob and company.job then
	local function word(label)
		return if type(label) == "table" then label[XEL.language(Config.locale)] or label.en else label
	end
	XEL.on("ready", function()
		local def = table.clone(Config.companyJob)
		def.label, def.grades = word(def.label), {}
		for i, grade in Config.companyJob.grades do
			def.grades[i] = table.clone(grade)
			def.grades[i].label = word(grade.label)
		end
		XEL.registerJob(company.job, def)
	end)
end
local function again()
	if XEL.isReady then
		for job in owned do
			XEL.thread(look, job)
		end
	end
end
set_interval(30000, again)
XEL.on("jobChanged", function(_, new, old)
	for _, job in { new, old } do
		if job and owned[job.name] ~= nil then
			look(job.name)
		end
	end
end)

XEL.registerItem(Config.chip, {
	label = function() return say("chip") end,
	description = function() return say("chipHelp") end,
	weight = 0,
})
