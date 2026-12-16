-- From connecting to playing: the player, their characters, choosing one, leaving.
--
-- A session goes: joined -> choosing -> loading -> playing (and back to choosing).
-- Its number is the connection's; every wait is followed by a check that it is
-- still the same session, since players leave at any moment.

local Sessions = {}
Core.sessionsApi = Sessions

local CHOOSING_ZONE = 700000 -- plus the player's number: a world of their own

local function alive(source: number, s): boolean
	return Core.sessions[source] == s
end

local users = {} -- the platform's key -> {id, staff}, for those seen since the start
local last_user = 0

-- Waits. At start: where new ids go on from.
function Sessions.load(): boolean
	local highest, why = Core.db.scalar("SELECT coalesce(max(id), 0) FROM xel_users")
	if why then
		return false
	end
	last_user = highest
	return true
end

-- Waits. The player's row, made on their first visit.
local function fetch_user(s)
	local p = s.info
	local t = os.time()
	local user = users[p.key]
	if not user then
		local row, why = Core.db.one("SELECT id, staff FROM xel_users WHERE license = ?", { p.key })
		if why then
			return nil, why
		end
		user = users[p.key] or row
	end
	if user then
		Core.db.append("UPDATE xel_users SET name = ?, last_seen = ? WHERE id = ?", { p.name, t, user.id })
	else
		last_user += 1
		user = { id = last_user, staff = Core.registry.lowest }
		Core.db.append(
			"INSERT INTO xel_users(id, license, name, staff, created_at, last_seen) VALUES(?, ?, ?, ?, ?, ?) ON CONFLICT DO NOTHING",
			{ user.id, p.key, p.name, user.staff, t, t }
		)
	end
	if not Core.shared.groups[user.staff] then
		user.staff = Core.registry.lowest -- a group taken out of the config
	end
	users[p.key] = user
	return user
end

function Sessions.staffChanged(user_id: number, group: string)
	for _, user in users do
		if user.id == user_id then
			user.staff = group
		end
	end
end

-- Waits. The character list, as the page shows it.
local function list_characters(s)
	local rows, why = Core.db.all(
		[[SELECT c.citizenid, c.firstname, c.lastname, c.dob, c.sex, c.job, c.job_grade, c.last_played,
			(SELECT balance FROM xel_accounts a WHERE a.citizenid = c.citizenid AND a.account = 'cash') AS cash,
			(SELECT balance FROM xel_accounts a WHERE a.citizenid = c.citizenid AND a.account = 'bank') AS bank
			FROM xel_characters c WHERE c.user_id = ? AND c.deleted_at IS NULL ORDER BY c.id LIMIT ?]],
		{ s.user.id, math.max(20, Config.characters.slots) }
	)
	if not rows then
		return nil, why
	end
	local out = {}
	for i, row in rows do
		row = Core.db.plain(row)
		local job = Core.registry.jobOf(row.job, row.job_grade, false)
		out[i] = {
			citizenid = row.citizenid,
			fullname = row.firstname .. " " .. row.lastname,
			dob = row.dob,
			sex = row.sex,
			job = job and job.label or row.job,
			cash = tonumber(row.cash) or 0,
			bank = tonumber(row.bank) or 0,
			lastPlayed = row.last_played,
			model = row.model,
		}
	end
	return out
end

-- What the page needs before anything else. Said once, and only when the rest works:
-- until then their game goes on asking.
local function send_init(source: number, s)
	if s.init then
		return
	end
	s.init = true
	net.emit(source, "xel:client:init", {
		locale = Core.pageText(),
		currency = Config.currency,
		keys = Config.keys,
		pad = Config.pad,
		theme = Config.theme,
		hudMode = Config.hud,
		hudShift = Config.hudShift,
		death = Config.death.enabled,
		blips = Config.blips,
		markers = Config.markers,
	})
end

-- The database let us down: back to the start, where their game asks again.
local function start_over(source: number, s, why: any)
	s.stage = "joined"
	Core.debug("joining: " .. tostring(why))
	if XEL.cooldown(source, "sorry", 20) then
		Core.tell(source, "error.database", nil, "error")
	end
end

-- Waits. Nothing can be chosen while the list is being read: what comes back would
-- be about a list that isn't true any more.
local function show_characters(source: number, s)
	s.stage = "listing"
	local list, why = list_characters(s)
	if not alive(source, s) or s.stage ~= "listing" or s.character then
		return
	end
	if not list then
		return start_over(source, s, why)
	end
	send_init(source, s)
	s.stage, s.list = "choosing", list
	if Config.characters.isolate then
		set_zone(source, CHOOSING_ZONE + source)
	end
	local models = {}
	for sex, models_of in Config.models do
		models[sex] = {}
		for i, m in models_of do
			models[sex][i] = { id = m.id, label = Core.name(m.label), model = m.model, made = m.made }
		end
	end
	net.emit(source, "xel:client:characters", {
		open = true,
		max = Config.characters.slots,
		canDelete = Config.characters.canDelete,
		list = list,
		models = models,
		minAge = Config.characters.minAge,
		maxAge = Config.characters.maxAge,
	})
end

local function refuse(source: number, key: string, vars)
	net.emit(source, "xel:client:charactersError", L(key, vars))
end

-- A connection, before anything is known of it.
function Sessions.join(p)
	Core.sessions[p.id] = { info = p, stage = "joined" }
end

local play

-- Their game has our client scripts running. Also after a restart of xel_core.
net.on("xel:hello:player", function(source, story)
	local s = Core.sessions[source]
	if not Core.ready then
		return -- the game asks again every few seconds
	end
	if not s then
		local p = player(source)
		if not p then
			return
		end
		Sessions.join(p)
		s = Core.sessions[source]
	end
	if s.stage ~= "joined" or not XEL.cooldown(source, "hello", 2) then
		return
	end
	if story == true then
		if XEL.cooldown(source, "story", 60) then
			Core.tell(source, "error.story", nil, "warning")
		end
		return
	end
	s.stage = "loading"
	XEL.thread(function()
		local user, why = fetch_user(s)
		if not alive(source, s) then
			return
		end
		if not user then
			return start_over(source, s, why)
		end
		s.user = user
		local before = s.resume
		if before then
			s.resume = nil
			send_init(source, s)
			play(source, s, before, true)
			if s.character or not alive(source, s) then
				return
			end
		end
		show_characters(source, s)
	end)
end)

-- Waits. Puts a session in a character. resumed: the core was restarted under them.
play = function(source: number, s, citizenid: string, resumed: boolean?)
	s.stage = "loading"
	local c, why = Core.characters.acquire(citizenid)
	if not alive(source, s) or s.stage ~= "loading" or s.character then
		return
	end
	if not c or c.userId ~= s.user.id then
		s.stage = "choosing"
		Core.debug("character: " .. tostring(why))
		return refuse(source, "error.database")
	end
	local holder = c.source and Core.sessions[c.source]
	if holder and holder.character == c then
		s.stage = "choosing"
		return refuse(source, "error.in_use")
	end
	c.source, c.name = source, s.info.name
	c.group = s.user.staff
	c.lastPlayed = os.time()
	s.character, s.stage, s.settled = c, "playing", false
	Core.characters.save(c)

	local data = Core.characters.mirror(c)
	emit("xel:playerLoaded", source, data)
	net.emit(source, "xel:client:load", data, Core.shared)
	Core.society.show(source, s)
	Core.anims.sendTo(source)
	Core.inventory.watch(c.inventory)
	net.emit(source, "xel:client:characters", { open = false })
	if Config.characters.isolate then
		set_zone(source, 0)
	end
	Core.places.sendTo(source)
	net.emit(source, "xel:client:spawn", {
		-- After a restart of the core they are already standing there.
		position = not resumed and (c.position or Core.spawnPoint or Config.characters.spawn) or nil,
		model = not resumed and c.model or nil,
		dead = Config.death.rejoinDead and c.metadata.isDead == true,
	})
	if not Config.death.rejoinDead and c.metadata.isDead then
		Core.characters.setMeta(c, "isDead", false)
	end
	print(`#{source} {s.info.name} plays {c.fullname} ({c.citizenid})`)
end

-- Their game has put the character where it belongs: its place counts from now.
net.on("xel:spawned", function(source)
	local s = Core.sessions[source]
	if s and s.character and not s.settled then
		s.settled = true
		Core.weapons.restore(source, s)
	end
end)

local function mine(s, citizenid: any): boolean
	for _, c in s.list or {} do
		if c.citizenid == citizenid then
			return true
		end
	end
	return false
end

local function choose(source: number, citizenid: any)
	local s = Core.sessions[source]
	if not s or s.stage ~= "choosing" or not mine(s, citizenid) then
		return
	end
	XEL.thread(play, source, s, citizenid)
end

-- "1994-02-30" is no date.
local function birth(text: any): string?
	if type(text) ~= "string" then
		return nil
	end
	local y, m, d = text:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	local year, month, day = tonumber(y), tonumber(m), tonumber(d)
	if not year or month < 1 or month > 12 or day < 1 then
		return nil
	end
	local days = { 31, (year % 4 == 0 and (year % 100 ~= 0 or year % 400 == 0)) and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
	if day > days[month] then
		return nil
	end
	local today = os.date("*t")
	local age = today.year - year - ((today.month < month or (today.month == month and today.day < day)) and 1 or 0)
	if age < Config.characters.minAge or age > Config.characters.maxAge then
		return nil
	end
	return text
end

-- A name: letters of any alphabet, with spaces, hyphens, apostrophes and dots between.
local function person_name(text: any): string?
	local name = Core.cleanText(text, 2, 24)
	if not name or name:find("[%d!-&(-,/:-@[-`{-~]") or name:match("^[%s'%.-]") or name:match("[%s'-]$") or name:find("  ", 1, true) then
		return nil
	end
	return name
end

local naming = {} -- names being given right now

local function create(source: number, form: any)
	local s = Core.sessions[source]
	if not s or s.stage ~= "choosing" or type(form) ~= "table" or not XEL.cooldown(source, "create", 1) then
		return
	end
	if #s.list >= Config.characters.slots then
		return refuse(source, "error.no_slot")
	end
	local first, last = person_name(form.firstname), person_name(form.lastname)
	if not first or not last then
		return refuse(source, "error.name")
	end
	local dob = birth(form.dob)
	if not dob then
		return refuse(source, "error.dob", { min = Config.characters.minAge, max = Config.characters.maxAge })
	end
	if form.sex ~= "m" and form.sex ~= "f" then
		return refuse(source, "error.form")
	end
	local nationality = Core.cleanText(form.nationality, 2, 40)
	if not nationality then
		return refuse(source, "error.nationality")
	end
	local model
	for _, m in Config.models[form.sex] do
		if m.id == form.model then
			model = m.model
		end
	end
	if not model then
		return refuse(source, "error.model")
	end
	s.stage = "loading"
	XEL.thread(function()
		if Config.characters.uniqueNames then
			-- Two who ask for the same name at the same moment: the first one has it.
			local key = (first .. " " .. last):lower()
			if naming[key] then
				s.stage = "choosing"
				return refuse(source, "error.person_taken")
			end
			naming[key] = true
			local taken, why = Core.characters.nameTaken(first, last)
			local here = alive(source, s) and s.stage == "loading"
			if taken or why or not here then
				naming[key] = nil
				if here then
					s.stage = "choosing"
					refuse(source, why and "error.database" or "error.person_taken")
				end
				return
			end
			set_timeout(10000, function()
				naming[key] = nil -- in the database by then, and found there
			end)
		end
		local citizenid, why = Core.characters.create(s.user, s.info.name, {
			firstname = first,
			lastname = last,
			dob = dob,
			sex = form.sex,
			nationality = nationality,
			model = model,
		})
		if not alive(source, s) or s.stage ~= "loading" then
			return
		end
		if not citizenid then
			s.stage = "choosing"
			Core.debug("create: " .. tostring(why))
			return refuse(source, "error.database")
		end
		play(source, s, citizenid)
	end)
end

net.on("xel:char:select", choose)
net.on("xel:char:create", create)
-- The same two from chat (/char), for a game without the page.
Sessions.choose, Sessions.create = choose, create

net.on("xel:char:delete", function(source, citizenid)
	local s = Core.sessions[source]
	if not s or s.stage ~= "choosing" or not Config.characters.canDelete or not mine(s, citizenid) then
		return
	end
	local c = Core.characters.inMemory(citizenid)
	if c and c.source then
		return refuse(source, "error.in_use")
	end
	-- Hidden, not erased: an admin can bring it back from the database.
	Core.db.append("UPDATE xel_characters SET deleted_at = ? WHERE citizenid = ?", { os.time(), citizenid })
	Core.characters.forget(citizenid)
	print(`#{source} {s.info.name} deleted their character {citizenid}`)
	XEL.thread(show_characters, source, s)
end)

-- Where a playing character stands now, if that can be trusted: not before their
-- game has put them there, and only in the main world.
function Sessions.locate(source: number, s)
	local p = player(source)
	if s.character and s.settled and p and p.pos and p.zone == 0 then
		s.character.position = { x = p.pos.x, y = p.pos.y, z = p.pos.z }
	end
end

-- Takes a session out of its character. reason: "left" or "logout".
function Sessions.release(source: number, s, reason: string)
	local c = s.character
	if not c then
		return
	end
	Core.inventory.close(source, true)
	-- Whoever was going through their pockets stops here.
	for viewer in table.clone(c.inventory.viewers) do
		Core.inventory.close(viewer)
	end
	c.lastPlayed = os.time()
	Core.characters.save(c)
	emit("xel:playerUnloaded", source, Core.characters.mirror(c), reason)
	c.source, c.usedAt = nil, now()
	c.inventory.viewers, c.inventory.told = {}, nil
	s.character, s.settled = nil, false
	Core.vehicles.holderLeft(c.citizenid, source)
end

-- Back to the list of characters.
function Sessions.logout(source: number)
	local s = Core.sessions[source]
	if not s or not s.character then
		return nil, "offline"
	end
	Sessions.locate(source, s)
	Core.weapons.leave(source, s.character)
	Sessions.release(source, s, "logout")
	net.emit(source, "xel:client:unload")
	XEL.thread(show_characters, source, s)
	return true
end

on("player_joined", function(p)
	-- The same key connecting again before its old connection has timed out takes
	-- over its number, and nobody is told that the first one left.
	local old = Core.sessions[p.id]
	if old then
		Sessions.release(p.id, old, "left")
	end
	Sessions.join(p)
end)

on("player_left", function(p)
	local s = Core.sessions[p.id]
	if s then
		-- The last place was noted a few seconds ago; it is gone from the server now.
		Sessions.release(p.id, s, "left")
		Core.sessions[p.id] = nil
	end
end)

-- A client resource that started late asks for what it missed. Several ask at
-- once when someone joins: one answer serves them all.
local asking = {}
net.on("xel:client:hello", function(source)
	if asking[source] then
		return
	end
	asking[source] = true
	set_timeout(250, function()
		asking[source] = nil
		local s = Core.sessions[source]
		if s and s.character then
			net.emit(source, "xel:client:load", Core.characters.mirror(s.character), Core.shared)
		end
	end)
end)
