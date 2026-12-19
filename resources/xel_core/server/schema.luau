-- The tables, and how an older database becomes a newer one. Never change a step
-- that was released: add one at the end.

local STEPS = {
	{
		[[CREATE TABLE xel_users(
			id INTEGER PRIMARY KEY,
			license TEXT NOT NULL UNIQUE,
			name TEXT NOT NULL,
			staff TEXT NOT NULL DEFAULT 'user',
			created_at INTEGER NOT NULL,
			last_seen INTEGER NOT NULL)]],
		[[CREATE TABLE xel_characters(
			id INTEGER PRIMARY KEY,
			user_id INTEGER NOT NULL,
			citizenid TEXT NOT NULL UNIQUE,
			firstname TEXT NOT NULL,
			lastname TEXT NOT NULL,
			dob TEXT NOT NULL,
			sex TEXT NOT NULL,
			nationality TEXT NOT NULL,
			model TEXT,
			job TEXT NOT NULL,
			job_grade INTEGER NOT NULL,
			on_duty INTEGER NOT NULL,
			gang TEXT NOT NULL,
			gang_grade INTEGER NOT NULL,
			x REAL, y REAL, z REAL,
			metadata TEXT NOT NULL,
			created_at INTEGER NOT NULL,
			last_played INTEGER,
			deleted_at INTEGER)]],
		"CREATE INDEX xel_characters_user ON xel_characters(user_id)",
		"CREATE INDEX xel_characters_job ON xel_characters(job)",
		"CREATE INDEX xel_characters_gang ON xel_characters(gang)",
		[[CREATE TABLE xel_accounts(
			citizenid TEXT NOT NULL,
			account TEXT NOT NULL,
			balance INTEGER NOT NULL CHECK(balance >= 0),
			PRIMARY KEY(citizenid, account))]],
		[[CREATE TABLE xel_transactions(
			id TEXT PRIMARY KEY,
			holder TEXT NOT NULL,
			account TEXT NOT NULL,
			delta INTEGER NOT NULL,
			balance INTEGER NOT NULL,
			reason TEXT NOT NULL,
			source TEXT NOT NULL,
			at INTEGER NOT NULL)]],
		"CREATE INDEX xel_transactions_holder ON xel_transactions(holder, at)",
		"CREATE INDEX xel_transactions_at ON xel_transactions(at)",
		[[CREATE TABLE xel_inventories(
			id TEXT PRIMARY KEY,
			items TEXT NOT NULL,
			updated_at INTEGER NOT NULL)]],
		[[CREATE TABLE xel_vehicles(
			id INTEGER PRIMARY KEY,
			plate TEXT NOT NULL UNIQUE,
			citizenid TEXT NOT NULL,
			model TEXT NOT NULL,
			label TEXT NOT NULL,
			garage TEXT NOT NULL,
			state TEXT NOT NULL CHECK(state IN ('stored', 'out', 'impound')),
			fee INTEGER NOT NULL DEFAULT 0,
			note TEXT,
			created_at INTEGER NOT NULL)]],
		"CREATE INDEX xel_vehicles_owner ON xel_vehicles(citizenid)",
		[[CREATE TABLE xel_places(
			id INTEGER PRIMARY KEY,
			type TEXT NOT NULL,
			name TEXT NOT NULL,
			label TEXT NOT NULL,
			x REAL NOT NULL, y REAL NOT NULL, z REAL NOT NULL,
			heading REAL NOT NULL DEFAULT 0,
			data TEXT NOT NULL,
			created_at INTEGER NOT NULL,
			UNIQUE(type, name))]],
		[[CREATE TABLE xel_societies(
			name TEXT PRIMARY KEY,
			balance INTEGER NOT NULL CHECK(balance >= 0))]],
	},
	{
		"ALTER TABLE xel_vehicles ADD COLUMN looks TEXT",
	},
	-- The key of the look the game made the character's model with: the same clothes and face again.
	{
		"ALTER TABLE xel_characters ADD COLUMN preset TEXT",
	},
	-- The way each owned vehicle has gone, in metres.
	{
		"ALTER TABLE xel_vehicles ADD COLUMN odometer REAL NOT NULL DEFAULT 0",
	},
	-- The job "dealer" is "cardealer": its people, its company account and its journal, and the places
	-- set for it. Where both accounts exist, the old one's money goes into the new one.
	{
		"UPDATE xel_characters SET job = 'cardealer' WHERE job = 'dealer'",
		[[UPDATE xel_societies SET balance = balance + (SELECT balance FROM xel_societies WHERE name = 'dealer')
			WHERE name = 'cardealer' AND EXISTS (SELECT 1 FROM xel_societies WHERE name = 'dealer')]],
		"DELETE FROM xel_societies WHERE name = 'dealer' AND EXISTS (SELECT 1 FROM xel_societies WHERE name = 'cardealer')",
		"UPDATE xel_societies SET name = 'cardealer' WHERE name = 'dealer'",
		"UPDATE xel_transactions SET holder = 'society:cardealer' WHERE holder = 'society:dealer'",
		[[UPDATE xel_places SET data = REPLACE(REPLACE(REPLACE(REPLACE(data,
			'"job":"dealer"', '"job":"cardealer"'), '"job": "dealer"', '"job": "cardealer"'),
			'"company":"dealer"', '"company":"cardealer"'), '"company": "dealer"', '"company": "cardealer"')
			WHERE data LIKE '%"dealer"%']],
	},
	-- A dealership's delivery point ("dealerdelivery") was a garage where nothing could be stored: now it is
	-- one. Vehicles are stored by the garage's name, so one that shares its name with a garage was that
	-- garage already, and goes.
	{
		"DELETE FROM xel_places WHERE type = 'dealerdelivery' AND name IN (SELECT name FROM xel_places WHERE type = 'garage')",
		"UPDATE xel_places SET type = 'garage' WHERE type = 'dealerdelivery'",
	},
}

-- The steps are written for SQLite. On PostgreSQL its names for whole numbers and
-- fractions are too small, and the journal numbers its lines in a column of its own.
local function for_this(sql: string): string
	if not Core.db.postgres then
		return sql
	end
	sql = sql:gsub("INTEGER", "BIGINT"):gsub("REAL", "DOUBLE PRECISION")
	return (sql:gsub("(CREATE TABLE xel_transactions%()", "%1seq BIGINT GENERATED ALWAYS AS IDENTITY, "))
end

-- Waits. True when the database is ready to use.
function Core.migrate(): boolean
	local _, reason = db.run.await("CREATE TABLE IF NOT EXISTS xel_meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)")
	if reason then
		print("database: can't open it: " .. tostring(reason))
		return false
	end
	local found
	found, reason = db.scalar.await("SELECT value FROM xel_meta WHERE key = 'schema'")
	if reason then
		print("database: " .. tostring(reason))
		return false
	end
	local version = tonumber(found) or 0
	if version > #STEPS then
		print(`database: made by a newer xel_core (schema {version}, this one knows {#STEPS}). Update xel_core.`)
		return false
	end
	for step = version + 1, #STEPS do
		local list = {}
		for i, sql in STEPS[step] do
			list[i] = for_this(sql)
		end
		table.insert(list, {
			query = "INSERT INTO xel_meta(key, value) VALUES('schema', ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value",
			values = { tostring(step) },
		})
		local ok
		ok, reason = db.transaction.await(list)
		if not ok then
			print(`database: step {step} failed, nothing was changed: {reason}`)
			return false
		end
		print(`database: now at schema {step}`)
	end
	return true
end

-- Small settings admins change in game (the spawn point).
function Core.setSetting(key: string, value)
	Core.db.touch("meta:" .. key, function()
		return "INSERT INTO xel_meta(key, value) VALUES(?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value",
			{ "set:" .. key, json.encode({ value = value }) }
	end)
end

function Core.getSetting(key: string)
	local text = Core.db.scalar("SELECT value FROM xel_meta WHERE key = ?", { "set:" .. key })
	return type(text) == "string" and json.decode(text).value or nil
end
