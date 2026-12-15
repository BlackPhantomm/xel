-- Saving and loading. The platform gives each resource one SQLite file, a queue
-- of 64 jobs and transactions of 64 statements. A busy server makes more changes
-- than that, so:
--
-- - The game's state lives in memory. A change marks what it touched
--   (`Db.touch`), and everything touched in the same moment is written as it is
--   then, in one transaction. A payment from one player to another is saved whole
--   or not at all.
-- - A write that fails is made again from what is in memory, so an old value can
--   never land on top of a newer one. Journal lines carry their own id: twice is once.
-- - A read waits for the writes asked for before it. A player who leaves and comes
--   straight back reads what was just saved.

local Db = { healthy = true, lost = 0 }
Core.db = Db

local MOST = 60 -- statements in one transaction (the platform's limit is 64)
local READS = 16 -- reads under way at once

local writes = {} -- {seq, key?, make}, oldest first
local by_key = {} -- key -> its entry in `writes`
local reads = {} -- {after, run, refuse}
local last_seq = 0
local flying = nil -- the entries of the transaction under way
local reading = 0
local alone = 0 -- after a failure: how many entries to try one at a time
local wait_until = 0
local kicked, closed = false, false

local pump

local function kick(ms: number?)
	if kicked or closed then
		return
	end
	kicked = true
	set_timeout(ms or 0, function()
		kicked = false
		pump()
	end)
end

local function push(key: string?, make)
	last_seq += 1
	local entry = { seq = last_seq, key = key, make = make }
	table.insert(writes, entry)
	if key then
		by_key[key] = entry
	end
	kick()
end

-- `make()` gives the statement that saves the present state of `key`:
-- sql, {values}. Asked once when it is written, however often it was touched.
function Db.touch(key: string, make)
	local entry = by_key[key]
	if entry then
		entry.make = make
		return
	end
	push(key, make)
end

-- A line added once, such as one of the money journal.
function Db.append(sql: string, values)
	push(nil, function()
		return sql, values
	end)
end

local function statements(entries)
	local list = {}
	for _, e in entries do
		local sql, values = e.make()
		if sql then
			table.insert(list, { query = sql, values = values })
		end
	end
	return list
end

local function put_back(entries)
	local kept = {}
	for _, e in entries do
		-- Touched again meanwhile: the newer entry saves the same thing.
		if not e.key or not by_key[e.key] then
			if e.key then
				by_key[e.key] = e
			end
			table.insert(kept, e)
		end
	end
	for _, e in writes do
		table.insert(kept, e)
	end
	writes = kept
end

local function written(entries, ok: boolean, reason: string?)
	flying = nil
	if ok then
		if not Db.healthy then
			print("database: saving works again")
		end
		Db.healthy = true
		alone = math.max(0, alone - #entries)
		return kick()
	end
	if #entries > 1 then
		-- One of them is wrong, or the disk is: find out one at a time.
		print(`database: a save of {#entries} changes failed ({reason}); trying them one by one`)
		put_back(entries)
		alone = #entries
		return kick()
	end
	-- Is it this one, or everything?
	local entry = entries[1]
	db.run("INSERT INTO xel_meta(key, value) VALUES('probe', '1') ON CONFLICT(key) DO UPDATE SET value = '1'", {}, function(_, problem)
		if problem then
			if Db.healthy then
				print(`database: CAN'T SAVE ({problem}). Nothing is lost yet: trying again every 5 seconds. Check the disk.`)
			end
			Db.healthy = false
			put_back(entries)
			wait_until = now() + 5
			return kick(5000)
		end
		local sql, values = entry.make()
		local shown, text = pcall(json.encode, values)
		Db.lost += 1
		print(`database: GAVE UP on one change ({reason}): {sql} {shown and text or ""}`)
		alone = math.max(0, alone - 1)
		kick()
	end)
end

pump = function()
	if now() < wait_until then
		return kick(1000)
	end
	if not flying and #writes > 0 then
		local n = math.min(#writes, alone > 0 and 1 or MOST)
		local batch = table.move(writes, 1, n, 1, {})
		writes = table.move(writes, n + 1, #writes, 1, {})
		for _, e in batch do
			if e.key then
				by_key[e.key] = nil
			end
		end
		local list = statements(batch)
		if #list == 0 then
			return kick()
		end
		flying = batch
		db.transaction(list, function(ok, reason)
			written(batch, ok == true, reason)
		end)
	end
	-- Reads whose earlier writes are all in.
	local oldest = if flying then flying[1].seq elseif #writes > 0 then writes[1].seq else math.huge
	while #reads > 0 and reading < READS and reads[1].after < oldest do
		reading += 1
		table.remove(reads, 1).run()
	end
end

local function read(kind: string, sql: string, values)
	if not Db.healthy then
		return nil, "database"
	end
	return XEL.await(function(resolve)
		table.insert(reads, {
			after = last_seq,
			run = function()
				db[kind](sql, values or {}, function(result, reason)
					reading -= 1
					if reason then
						print(`database: {reason} in {sql}`)
					end
					resolve(result, reason)
					kick()
				end)
			end,
		})
		kick()
	end)
end

-- These wait for their answer: result, or nil and a reason.
function Db.all(sql: string, values)
	return read("all", sql, values)
end
function Db.one(sql: string, values)
	return read("one", sql, values)
end
function Db.scalar(sql: string, values)
	return read("scalar", sql, values)
end
-- Adds a row and gives its new id.
function Db.insert(sql: string, values)
	return read("insert", sql, values)
end

-- For a value that may be missing: a hole in a list of values would shift the rest.
function Db.maybe(value)
	if value == nil then
		return db.NULL
	end
	return value
end

-- A NULL read back is db.NULL, which is true in an `if`.
function Db.plain(row)
	for k, v in row do
		if v == db.NULL then
			row[k] = nil
		end
	end
	return row
end

function Db.waiting(): number
	return #writes + (flying and #flying or 0)
end

-- The resource is stopping: hand over everything now. The platform finishes
-- jobs it has accepted, but calls nobody back.
function Db.close()
	closed = true
	local left = writes
	writes, by_key = {}, {}
	for first = 1, #left, MOST do
		local list = statements(table.move(left, first, math.min(first + MOST - 1, #left), 1, {}))
		if #list > 0 then
			db.transaction(list, function(ok, reason)
				if not ok and reason then
					print("database: a last save failed: " .. tostring(reason))
				end
			end)
		end
	end
end
