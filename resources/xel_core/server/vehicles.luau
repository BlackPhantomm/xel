-- Vehicles people own. The platform knows shared cars by a number that lasts as
-- long as the car does; this keeps the papers: who owns it, its plate, where it is.
-- The game shows no plate text of ours, so plates live in menus and scripts.

local Vehicles = {}
Core.vehicles = Vehicles

local out = {} -- shared car number -> vehicle
local known = {} -- vehicle id -> vehicle, for those that are out
local seats = {} -- player number -> shared car number they were last seen in
local last_id = 0
local taking = {} -- plates being given out right now

local COLUMNS = "id, plate, citizenid, model, label, garage, state, fee, note"

local function public(v)
	return {
		id = v.id,
		plate = v.plate,
		citizenid = v.citizenid,
		model = v.model,
		label = v.label,
		garage = v.garage,
		state = v.state,
		fee = v.fee,
		note = v.note,
		object = v.object,
	}
end

local function save(v)
	Core.db.touch("vehicle:" .. v.id, function()
		if v.deleted then
			return "DELETE FROM xel_vehicles WHERE id = ?", { v.id }
		end
		return "UPDATE xel_vehicles SET citizenid = ?, label = ?, garage = ?, state = ?, fee = ?, note = ? WHERE id = ?",
			{ v.citizenid, v.label, v.garage, v.state, v.fee, Core.db.maybe(v.note), v.id }
	end)
end

-- Waits. At start nothing is out: cars don't outlive the server.
function Vehicles.load(): boolean
	local highest, why = Core.db.scalar("SELECT coalesce(max(id), 0) FROM xel_vehicles")
	if why then
		return false
	end
	last_id = highest
	local state = Config.vehicles.onLeave == "impound" and "impound" or "stored"
	Core.db.append("UPDATE xel_vehicles SET state = ?, fee = ? WHERE state = 'out'", {
		state,
		state == "impound" and Config.vehicles.impoundFee or 0,
	})
	return true
end

-- Waits. A vehicle by id, the same table while it is out.
local function find(id: any)
	local n = type(id) == "number" and XEL.int(id, 1)
	if not n then
		return nil, "not_found"
	end
	if known[n] then
		return known[n]
	end
	local row, why = Core.db.one(`SELECT {COLUMNS} FROM xel_vehicles WHERE id = ?`, { n })
	if not row then
		return nil, why or "not_found"
	end
	return known[n] or Core.db.plain(row)
end

function Vehicles.get(id)
	local v, why = find(id)
	if not v then
		return nil, why
	end
	return public(v)
end

function Vehicles.byPlate(plate: any)
	if type(plate) ~= "string" then
		return nil, "not_found"
	end
	local row, why = Core.db.one(`SELECT {COLUMNS} FROM xel_vehicles WHERE plate = ?`, { plate:upper() })
	if not row then
		return nil, why or "not_found"
	end
	return public(known[row.id] or Core.db.plain(row))
end

function Vehicles.list(citizenid: string)
	local rows, why = Core.db.all(`SELECT {COLUMNS} FROM xel_vehicles WHERE citizenid = ? ORDER BY label, id LIMIT 200`, { citizenid })
	if not rows then
		return nil, why
	end
	local list = {}
	for _, row in rows do
		local live = known[row.id]
		if not live or live.citizenid == citizenid then
			table.insert(list, public(live or Core.db.plain(row)))
		end
	end
	return list
end

local function good_model(model: any): string?
	if type(model) ~= "string" then
		return nil
	end
	model = model:lower():gsub("^0x", "")
	if #model < 1 or #model > 16 or not model:match("^%x+$") or model:match("^0+$") then
		return nil
	end
	return model
end

-- Waits. A plate nobody has, held until it is written; nil and why.
local function free_plate(wanted: string?)
	for _ = 1, wanted and 1 or 8 do
		local plate = wanted or Core.randomPlate()
		if not taking[plate] then
			taking[plate] = true
			local found, why = Core.db.scalar("SELECT count(*) FROM xel_vehicles WHERE plate = ?", { plate })
			if found == 0 then
				return plate
			end
			taking[plate] = nil
			if why then
				return nil, why
			end
		end
	end
	return nil, "plate_taken"
end

-- Waits. A new vehicle in a character's name, parked in a garage. With a price it
-- is a purchase: the money and the papers are saved together, or neither is.
function Vehicles.create(c, model: any, options: any, price: number?, account: any, source: string?)
	options = type(options) == "table" and options or {}
	local hex = good_model(model)
	if not hex then
		return nil, "unknown_model"
	end
	local wanted = options.plate and Core.cleanText(options.plate, 2, 8)
	if options.plate and not (wanted and wanted:match("^[%w ]+$")) then
		return nil, "invalid_plate"
	end
	local label = Core.cleanText(options.label, 1, 40) or "Vehicle"
	local plate, why = free_plate(wanted and wanted:upper())
	if not plate then
		return nil, why
	end
	-- From here to the end nothing waits.
	if price and price > 0 then
		local ok
		ok, why = Core.money.remove(c, account, price, "vehicle: " .. label, source or "xel_core")
		if not ok then
			taking[plate] = nil
			return nil, why
		end
	end
	last_id += 1
	local v = {
		id = last_id,
		plate = plate,
		citizenid = c.citizenid,
		model = hex,
		label = label,
		garage = Core.cleanText(options.garage, 1, 40) or "central",
		state = "stored",
		fee = 0,
	}
	Core.db.append(
		"INSERT INTO xel_vehicles(id, plate, citizenid, model, label, garage, state, fee, created_at) VALUES(?, ?, ?, ?, ?, ?, 'stored', 0, ?)",
		{ v.id, v.plate, v.citizenid, v.model, v.label, v.garage, os.time() }
	)
	-- Reads wait for writes asked before them, so the plate is safe once written.
	taking[plate] = nil
	return public(v)
end

local function bring_in(v, state: string, fee: number)
	if v.object then
		remove_object(v.object)
		out[v.object] = nil
	end
	known[v.id] = nil
	v.object, v.state, v.fee = nil, state, fee
	save(v)
end

-- Waits. Brings a stored vehicle out near a player.
function Vehicles.takeOut(source: number, id: any, options: any)
	local s = Core.sessions[source]
	local v, why = find(id)
	if not v then
		return nil, why
	end
	if not s or not s.character or Core.sessions[source] ~= s then
		return nil, "offline"
	end
	if v.state == "impound" then
		return nil, "impounded"
	end
	if v.state == "out" then
		return nil, "already_out"
	end
	if v.busy then
		return nil, "busy"
	end
	local mine = {}
	for _, other in known do
		if other.citizenid == v.citizenid then
			table.insert(mine, other)
		end
	end
	if #mine >= Config.vehicles.maxOut then
		-- Left somewhere with nobody in it: it goes home and makes room.
		for _, other in mine do
			local used = false
			for _, seat in seats do
				used = used or seat == other.object
			end
			if not used then
				bring_in(other, "stored", 0)
				break
			end
		end
	end
	local count = 0
	for _, other in known do
		count += other.citizenid == v.citizenid and 1 or 0
	end
	if count >= Config.vehicles.maxOut then
		return nil, "too_many_out"
	end
	options = type(options) == "table" and options or {}
	local at = options.at and Core.point(options.at)
	local object
	if at then
		object = spawn_car(source, v.model, {
			handoff = true,
			at = { at.x, at.y, at.z },
			heading = tonumber(options.heading) or 0,
		})
	else
		object = spawn_car(source, v.model, { handoff = true })
	end
	if not object then
		return nil, "no_space"
	end
	v.object, v.state, v.fee = object, "out", 0
	out[object], known[v.id] = v, v
	save(v)
	return public(v)
end

-- The vehicle a player is in, if it has papers.
function Vehicles.of(source: number)
	local p = player(source)
	return p and type(p.car) == "table" and out[p.car.object] or nil
end

-- Puts away the vehicle a player drives.
function Vehicles.store(source: number, garage: any)
	local p = player(source)
	if not p or type(p.car) ~= "table" then
		return nil, "not_in_vehicle"
	end
	local v = out[p.car.object]
	if not v then
		return nil, "not_owned"
	end
	if not p.car.driver then
		return nil, "not_driver"
	end
	v.garage = Core.cleanText(garage, 1, 40) or v.garage
	bring_in(v, "stored", 0)
	return public(v)
end

function Vehicles.impound(id, fee, note)
	local v, why = find(id)
	if not v then
		return nil, why
	end
	v.note = Core.cleanText(note, 1, 100)
	bring_in(v, "impound", XEL.int(fee or Config.vehicles.impoundFee, 0, Config.money.max) or Config.vehicles.impoundFee)
	return public(v)
end

function Vehicles.release(id, garage)
	local v, why = find(id)
	if not v then
		return nil, why
	end
	if v.state ~= "impound" then
		return nil, "not_impounded"
	end
	v.garage, v.note = Core.cleanText(garage, 1, 40) or v.garage, nil
	bring_in(v, "stored", 0)
	return public(v)
end

-- Brings in one that is out, wherever it is.
function Vehicles.recall(id, garage)
	local v, why = find(id)
	if not v then
		return nil, why
	end
	if v.state ~= "out" then
		return nil, "not_out"
	end
	v.garage = Core.cleanText(garage, 1, 40) or v.garage
	bring_in(v, "stored", 0)
	return public(v)
end

-- `to`: a character that exists (the caller has looked).
function Vehicles.transfer(id, to: string)
	local v, why = find(id)
	if not v then
		return nil, why
	end
	v.citizenid = to
	save(v)
	return public(v)
end

function Vehicles.delete(id)
	local v, why = find(id)
	if not v then
		return nil, why
	end
	v.deleted = true
	bring_in(v, "stored", 0)
	return true
end

-- Who sits in what: once a second.
function Vehicles.watch()
	local here = {}
	for _, p in players() do
		local s = Core.sessions[p.id]
		if s and s.character then
			local object = type(p.car) == "table" and p.car.object or nil
			here[p.id] = object
			local before = seats[p.id]
			if object ~= before then
				if before and out[before] then
					emit("xel:vehicleLeft", p.id, public(out[before]))
				end
				if object and out[object] then
					emit("xel:vehicleEntered", p.id, public(out[object]), p.car.driver == true)
				end
			end
		end
	end
	seats = here
end

-- Their owner has left. The platform gives a car with someone in it to them and
-- takes the others away; the papers follow once it is empty.
function Vehicles.ownerLeft(citizenid: string)
	set_timeout(3000, function()
		local c = Core.characters.inMemory(citizenid)
		if c and c.source then
			return
		end
		for _, v in table.clone(known) do
			if v.citizenid == citizenid then
				if Config.vehicles.onLeave == "impound" then
					bring_in(v, "impound", Config.vehicles.impoundFee)
				else
					bring_in(v, "stored", 0)
				end
			end
		end
	end)
end
