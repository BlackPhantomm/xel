-- Characters. One object per character while it is in use, whether its player is
-- connected or a script is paying someone who is away: there is never a second
-- copy to save over the first.

local Characters = {}
Core.characters = Characters

local loaded = {} -- citizen id -> character
local loading = {} -- citizen id -> threads waiting for it

-- What other resources and the player's own game see (docs/dev/contracts.md, 4).
function Characters.mirror(c)
	return {
		source = c.source,
		name = c.name,
		charId = c.id,
		citizenid = c.citizenid,
		firstname = c.firstname,
		lastname = c.lastname,
		fullname = c.fullname,
		dob = c.dob,
		sex = c.sex,
		nationality = c.nationality,
		model = c.model,
		group = c.group,
		job = c.job,
		gang = c.gang,
		money = c.money,
		metadata = c.metadata,
		items = Core.inventory.totals(c.inventory),
	}
end

-- One part of it changed: everyone who keeps a mirror hears the new value.
function Characters.update(c, key: string)
	if not c.source then
		return
	end
	local value = key == "items" and Core.inventory.totals(c.inventory) or c[key]
	emit("xel:playerUpdated", c.source, key, value)
	net.emit(c.source, "xel:client:update", key, value)
end

local function save(c)
	Core.db.touch("character:" .. c.citizenid, function()
		local pos = c.position or {}
		local maybe = Core.db.maybe
		return [[UPDATE xel_characters SET model = ?, job = ?, job_grade = ?, on_duty = ?, gang = ?, gang_grade = ?,
			x = ?, y = ?, z = ?, metadata = ?, last_played = ? WHERE citizenid = ?]],
			{
				maybe(c.model),
				c.job.name,
				c.job.grade.level,
				c.job.onDuty and 1 or 0,
				c.gang.name,
				c.gang.grade.level,
				maybe(pos.x),
				maybe(pos.y),
				maybe(pos.z),
				next(c.metadata) == nil and "{}" or json.encode(c.metadata),
				maybe(c.lastPlayed),
				c.citizenid,
			}
	end)
end
Characters.save = save

local function from_row(row)
	local registry = Core.registry
	local c = {
		id = row.id,
		userId = row.user_id,
		citizenid = row.citizenid,
		firstname = row.firstname,
		lastname = row.lastname,
		fullname = row.firstname .. " " .. row.lastname,
		dob = row.dob,
		sex = row.sex,
		nationality = row.nationality,
		model = row.model,
		lastPlayed = row.last_played,
		position = row.x and row.y and row.z and { x = row.x, y = row.y, z = row.z } or nil,
		group = row.staff or registry.lowest,
		name = row.name,
		money = { cash = 0, bank = 0, dirty = 0 },
		usedAt = now(),
	}
	local ok, metadata = pcall(json.decode, row.metadata)
	c.metadata = ok and type(metadata) == "table" and metadata or {}
	-- A job taken out of the config: back to the first one, not a broken character.
	c.job = registry.jobOf(row.job, row.job_grade, row.on_duty == 1)
		or registry.jobOf(Config.start.job.name, Config.start.job.grade, false)
	c.gang = registry.gangOf(row.gang, row.gang_grade) or registry.gangOf("none", 0)
	return c
end

local function fetch(citizenid: string)
	local row, why = Core.db.one(
		[[SELECT c.*, u.staff, u.name FROM xel_characters c JOIN xel_users u ON u.id = c.user_id
			WHERE c.citizenid = ? AND c.deleted_at IS NULL]],
		{ citizenid }
	)
	if not row then
		return nil, why or "not_found"
	end
	local c = from_row(Core.db.plain(row))
	local accounts
	accounts, why = Core.db.all("SELECT account, balance FROM xel_accounts WHERE citizenid = ?", { citizenid })
	if not accounts then
		return nil, why
	end
	for _, a in accounts do
		if c.money[a.account] then
			c.money[a.account] = tonumber(a.balance)
		end
	end
	local inv
	inv, why = Core.inventory.acquire("player:" .. citizenid, { label = c.fullname })
	if not inv then
		return nil, why
	end
	inv.owner = c
	c.inventory = inv
	return c
end

-- Waits. The character, or nil and why.
function Characters.acquire(citizenid: any)
	if type(citizenid) ~= "string" or #citizenid > 20 then
		return nil, "not_found"
	end
	local c = loaded[citizenid]
	if c then
		c.usedAt = now()
		return c
	end
	if loading[citizenid] then
		return XEL.await(function(resolve)
			table.insert(loading[citizenid], resolve)
		end)
	end
	local waiting = {}
	loading[citizenid] = waiting
	local why
	c, why = fetch(citizenid)
	if c then
		loaded[citizenid] = c
	end
	loading[citizenid] = nil
	for _, resolve in waiting do
		resolve(c, why)
	end
	return c, why
end

function Characters.inMemory(citizenid: string)
	return loaded[citizenid]
end

-- Characters nobody plays or pays leave memory after two minutes.
function Characters.sweep()
	local t = now()
	local gone = {}
	for citizenid, c in loaded do
		if not c.source and t - c.usedAt > 120 and next(c.inventory.viewers) == nil then
			table.insert(gone, citizenid)
		end
	end
	for _, citizenid in gone do
		loaded[citizenid] = nil
		Core.inventory.drop("player:" .. citizenid)
	end
end

-- Waits. A new character for a user; the citizen id, or nil and why.
function Characters.create(user_id: number, who)
	local start = Config.start
	local job = Core.registry.jobOf(start.job.name, start.job.grade, Core.shared.jobs[start.job.name].defaultDuty)
	local citizenid, id, why
	for _ = 1, 5 do
		citizenid = Core.randomCode(8)
		id, why = Core.db.insert(
			[[INSERT INTO xel_characters(user_id, citizenid, firstname, lastname, dob, sex, nationality, model,
				job, job_grade, on_duty, gang, gang_grade, metadata, created_at)
				VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'none', 0, ?, ?)]],
			{
				user_id,
				citizenid,
				who.firstname,
				who.lastname,
				who.dob,
				who.sex,
				who.nationality,
				Core.db.maybe(who.model),
				job.name,
				job.grade.level,
				job.onDuty and 1 or 0,
				json.encode({ hunger = 100, thirst = 100 }),
				os.time(),
			}
		)
		if id then
			break
		end
	end
	if not id then
		return nil, why or "database"
	end
	local c
	c, why = Characters.acquire(citizenid)
	if not c then
		return nil, why
	end
	for account, amount in start.money do
		if amount > 0 then
			Core.money.add(c, account, amount, "starting money", "xel_core")
		end
	end
	for _, item in start.items do
		local metadata = item.metadata
		if item.name == "idcard" then
			metadata = { name = c.fullname, dob = c.dob, citizenid = citizenid }
		end
		local ok, reason = Core.inventory.add(c.inventory, item.name, item.count or 1, metadata)
		if not ok then
			print(`config: starting item {item.name} not given: {reason}`)
		end
	end
	return citizenid
end

---------------------------------------------------------------------------
-- Changes. Each returns true, or nil and why.
---------------------------------------------------------------------------

function Characters.setJob(c, name: any, level: any)
	local def = type(name) == "string" and Core.shared.jobs[name]
	if not def then
		return nil, "unknown_job"
	end
	local old = c.job
	local duty = if old.name == name then old.onDuty else def.defaultDuty
	local job = Core.registry.jobOf(name, XEL.int(level or 0, 0) or -1, duty)
	if not job then
		return nil, "unknown_grade"
	end
	c.job = job
	save(c)
	Characters.update(c, "job")
	if c.source then
		emit("xel:jobChanged", c.source, job, old)
	end
	return true
end

function Characters.setDuty(c, on_duty: any)
	if c.job.onDuty == (on_duty == true) then
		return true
	end
	local old = table.clone(c.job)
	c.job.onDuty = on_duty == true
	save(c)
	Characters.update(c, "job")
	if c.source then
		emit("xel:jobChanged", c.source, c.job, old)
	end
	return true
end

function Characters.setGang(c, name: any, level: any)
	if type(name) ~= "string" or not Core.shared.gangs[name] then
		return nil, "unknown_gang"
	end
	local gang = Core.registry.gangOf(name, XEL.int(level or 0, 0) or -1)
	if not gang then
		return nil, "unknown_grade"
	end
	local old = c.gang
	c.gang = gang
	save(c)
	Characters.update(c, "gang")
	if c.source then
		emit("xel:gangChanged", c.source, gang, old)
	end
	return true
end

-- The staff group belongs to the player, not the character: every character of
-- theirs has it.
function Characters.setGroup(c, group: any)
	if type(group) ~= "string" or not Core.shared.groups[group] then
		return nil, "unknown_group"
	end
	Core.db.touch("group:" .. c.userId, function()
		return "UPDATE xel_users SET staff = ? WHERE id = ?", { group, c.userId }
	end)
	for _, other in loaded do
		if other.userId == c.userId then
			other.group = group
			Characters.update(other, "group")
		end
	end
	return true
end

function Characters.setMeta(c, key: any, value: any)
	if type(key) ~= "string" or #key < 1 or #key > 60 then
		return nil, "invalid_metadata"
	end
	if type(value) == "number" and value ~= value then
		return nil, "invalid_metadata"
	end
	if #json.encode({ value }) > 16000 then
		return nil, "invalid_metadata"
	end
	if Core.same(c.metadata[key], value) then
		return true
	end
	c.metadata[key] = value
	save(c)
	Characters.update(c, "metadata")
	return true
end

function Characters.addMeta(c, key: any, delta: any, min: any, max: any)
	if type(delta) ~= "number" or delta ~= delta then
		return nil, "invalid_amount"
	end
	local old = tonumber(c.metadata[key]) or 0
	local value = math.clamp(old + delta, min or 0, math.max(min or 0, max or 100))
	local ok, why = Characters.setMeta(c, key, value)
	if not ok then
		return nil, why
	end
	return value
end

-- Waits. Everyone in a job, connected or not.
function Characters.members(job: any)
	if type(job) ~= "string" or not Core.shared.jobs[job] then
		return nil, "unknown_job"
	end
	local rows, why = Core.db.all(
		[[SELECT citizenid, firstname, lastname, job_grade FROM xel_characters
			WHERE job = ? AND deleted_at IS NULL ORDER BY job_grade DESC, lastname LIMIT 500]],
		{ job }
	)
	if not rows then
		return nil, why
	end
	local out = {}
	for _, row in rows do
		local c = loaded[row.citizenid]
		local level = c and c.job.grade.level or row.job_grade
		local grade = Core.registry.grade(Core.shared.jobs[job].grades, level)
		if not c or c.job.name == job then
			table.insert(out, {
				citizenid = row.citizenid,
				fullname = row.firstname .. " " .. row.lastname,
				grade = level,
				gradeLabel = grade and grade.label or tostring(level),
				online = c ~= nil and c.source ~= nil,
			})
		end
	end
	return out
end
