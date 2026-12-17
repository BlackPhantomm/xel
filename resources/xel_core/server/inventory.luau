-- Inventories: what is in a character's pockets, a stash, a trunk.
-- Each is a set of numbered slots. Every change is worked out first and applied
-- whole, so nothing is ever half added or left in two places.

local Inventory = {}
Core.inventory = Inventory

local open = {} -- id -> inventory in memory
-- The same, for as long as anything still holds one: a script that waited while an
-- inventory was put away gets the same table back, never a second copy.
local alive = setmetatable({}, { __mode = "v" })
local loading = {} -- id -> threads waiting for it

local function definition(name: any)
	return type(name) == "string" and Core.shared.items[name] or nil
end

local function new(id: string, options)
	return {
		id = id,
		label = options.label or id,
		slots = options.slots or Config.inventory.slots,
		maxWeight = options.maxWeight or Config.inventory.maxWeight,
		items = {}, -- slot number -> {name, count, metadata}
		owner = options.owner, -- the character whose pockets these are
		viewers = {}, -- player number -> true
		usedAt = now(),
	}
end

-- Reads what was saved. An item this server no longer has is kept, not lost:
-- it shows by its name and comes back to life when its definition does.
local function fill(inv, text: any)
	if type(text) ~= "string" then
		return
	end
	local ok, list = pcall(json.decode, text)
	if not ok or type(list) ~= "table" then
		print(`inventory {inv.id}: what was saved can't be read; left as it is, starting empty in memory`)
		inv.frozen = true
		return
	end
	for _, item in list do
		if type(item) == "table" and type(item.name) == "string" and XEL.int(item.slot, 1) and XEL.int(item.count, 1) then
			inv.items[item.slot] = { name = item.name, count = item.count, metadata = item.metadata }
		else
			print(`inventory {inv.id}: one entry can't be read and is left out`)
		end
	end
end

local function saved(inv): string
	local list = {}
	for slot, item in inv.items do
		table.insert(list, { slot = slot, name = item.name, count = item.count, metadata = item.metadata })
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	return #list == 0 and "[]" or json.encode(list)
end

function Inventory.weight(inv): number
	local total = 0
	for _, item in inv.items do
		local def = definition(item.name)
		total += (def and def.weight or 0) * item.count
	end
	return total
end

function Inventory.count(inv, name: string): number
	local total = 0
	for _, item in inv.items do
		if item.name == name then
			total += item.count
		end
	end
	return total
end

-- {name = count}, as players' mirrors carry it.
function Inventory.totals(inv)
	local out = {}
	for _, item in inv.items do
		out[item.name] = (out[item.name] or 0) + item.count
	end
	return out
end

-- As the page and other resources read it.
function Inventory.public(inv)
	local list = {}
	for slot, item in inv.items do
		local def = definition(item.name)
		table.insert(list, {
			slot = slot,
			name = item.name,
			label = def and def.label or item.name,
			count = item.count,
			weight = (def and def.weight or 0) * item.count,
			description = def and def.description or nil,
			usable = def ~= nil and def.usable,
			drawn = def ~= nil and def.weapon ~= nil and Core.weapons.drawn(inv.owner, def.weapon) or nil,
			metadata = item.metadata,
		})
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	return {
		id = inv.id,
		label = inv.label,
		slots = inv.slots,
		weight = Inventory.weight(inv),
		maxWeight = inv.maxWeight,
		items = list,
	}
end

-- Tells a player what came into their pockets and what left them, all that happened at
-- once in one go. `inv.told`: what they know of; nil while they aren't playing.
local function tell(inv)
	if inv.telling or not inv.told then
		return
	end
	inv.telling = true
	set_timeout(60, function()
		inv.telling = nil
		local source, before = inv.owner and inv.owner.source, inv.told
		if not source or not before then
			return
		end
		local after = Inventory.totals(inv)
		inv.told = after
		local news = {}
		local function look(name: string)
			local by = (after[name] or 0) - (before[name] or 0)
			if by ~= 0 then
				local def = definition(name)
				table.insert(news, { name = name, label = def and def.label or name, by = by })
			end
		end
		for name in after do
			look(name)
		end
		for name in before do
			if not after[name] then
				look(name)
			end
		end
		if #news > 0 then
			table.sort(news, function(a, b)
				return a.label < b.label
			end)
			net.emit(source, "xel:client:items", news)
		end
	end)
end

-- From here on, changes are news to them.
function Inventory.watch(inv)
	inv.told = Inventory.totals(inv)
end

-- Shows it again to whoever is looking, when only its look changed.
function Inventory.refresh(inv)
	for source in inv.viewers do
		Inventory.show(source)
	end
end

-- Saves it and tells whoever is looking.
local function changed(inv)
	inv.usedAt = now()
	tell(inv)
	if not inv.frozen then
		Core.db.touch("inventory:" .. inv.id, function()
			return "INSERT INTO xel_inventories(id, items, updated_at) VALUES(?, ?, ?) ON CONFLICT(id) DO UPDATE SET items = excluded.items, updated_at = excluded.updated_at",
				{ inv.id, saved(inv), os.time() }
		end)
	end
	if inv.owner then
		Core.weapons.check(inv.owner)
		Core.characters.update(inv.owner, "items")
	end
	for source in inv.viewers do
		Inventory.show(source)
	end
end

-- The slots `count` of an item would go to, or nil and why not.
-- {{slot, count, metadata}}, nothing is changed yet.
local function plan(inv, name: string, count: number, metadata, slot: number?)
	local def = definition(name)
	if not def then
		return nil, "unknown_item"
	end
	if Inventory.weight(inv) + def.weight * count > inv.maxWeight then
		return nil, "too_heavy"
	end
	if slot then
		local there = inv.items[slot]
		if slot < 1 or slot > inv.slots then
			return nil, "no_room"
		end
		if there and not (def.stack and there.name == name and Core.same(there.metadata, metadata)) then
			return nil, "no_room"
		end
		if not def.stack and count > 1 then
			return nil, "no_room"
		end
		return { { slot = slot, count = count, metadata = metadata } }
	end
	if def.stack then
		for s = 1, inv.slots do
			local item = inv.items[s]
			if item and item.name == name and Core.same(item.metadata, metadata) then
				return { { slot = s, count = count, metadata = metadata } }
			end
		end
	end
	local steps = {}
	local left = def.stack and 1 or count
	for s = 1, inv.slots do
		if left == 0 then
			break
		end
		if not inv.items[s] then
			table.insert(steps, { slot = s, count = def.stack and count or 1, metadata = metadata })
			left -= 1
		end
	end
	if left > 0 then
		return nil, "no_room"
	end
	return steps
end

local function place(inv, name: string, steps)
	local def = definition(name)
	for _, step in steps do
		local there = inv.items[step.slot]
		if there then
			there.count += step.count
		else
			local metadata = Core.copy(step.metadata)
			-- Something with its own history: a weapon gets a serial number.
			if def.weapon and not def.stack and not (metadata and metadata.serial) then
				metadata = metadata or {}
				metadata.serial = Core.randomCode(8)
			end
			inv.items[step.slot] = { name = name, count = step.count, metadata = metadata }
		end
	end
end

local function good_count(count: any): number?
	return type(count) == "number" and XEL.int(count, 1, 1000000) or nil
end

local function depth_of(value: any, deep: number): number
	if type(value) ~= "table" or deep > 12 then
		return deep
	end
	local most = deep
	for _, v in value do
		most = math.max(most, depth_of(v, deep + 1))
	end
	return most
end

-- Plain data, small and shallow: it is saved inside the whole inventory.
local function good_metadata(metadata: any): boolean
	if metadata == nil then
		return true
	end
	if type(metadata) ~= "table" or depth_of(metadata, 1) > 10 then
		return false
	end
	local ok, text = pcall(json.encode, metadata)
	return ok and #text <= 4000
end

function Inventory.canCarry(inv, name, count)
	local n = good_count(count)
	if not n then
		return nil, "invalid_amount"
	end
	local steps, why = plan(inv, name, n)
	if not steps then
		return nil, why
	end
	return true
end

function Inventory.add(inv, name, count, metadata, slot)
	local n = good_count(count)
	if not n then
		return nil, "invalid_amount"
	end
	if not good_metadata(metadata) then
		return nil, "invalid_metadata"
	end
	if metadata and next(metadata) == nil then
		metadata = nil
	end
	local steps, why = plan(inv, name, n, metadata, slot)
	if not steps then
		return nil, why
	end
	place(inv, name, steps)
	changed(inv)
	return true
end

-- Several at once, all or none. list = {{name, count, metadata?}}.
-- `before` runs once everything is known to fit; returning nil and a reason
-- there stops it all (the money of a purchase).
function Inventory.addAll(inv, list, before)
	-- Tried on a copy: later items have to fit beside the earlier ones.
	local trial = { slots = inv.slots, maxWeight = inv.maxWeight, items = Core.copy(inv.items) }
	local all = {}
	for _, entry in list do
		local n = good_count(entry.count)
		if not n then
			return nil, "invalid_amount"
		end
		if not good_metadata(entry.metadata) then
			return nil, "invalid_metadata"
		end
		local steps, why = plan(trial, entry.name, n, entry.metadata)
		if not steps then
			return nil, why
		end
		place(trial, entry.name, steps)
		table.insert(all, { name = entry.name, steps = steps })
	end
	if before then
		local ok, why = before()
		if not ok then
			return nil, why
		end
	end
	for _, entry in all do
		place(inv, entry.name, entry.steps)
	end
	changed(inv)
	return true
end

-- An empty one that isn't in the database yet: a new character's pockets.
function Inventory.fresh(id: string, options)
	local inv = new(id, options)
	open[id], alive[id] = inv, inv
	return inv
end

local function take(inv, slot: number, count: number)
	local item = inv.items[slot]
	item.count -= count
	if item.count <= 0 then
		inv.items[slot] = nil
	end
end

-- Out of `inv`, or nil and why not. Nobody is told and nothing saved yet.
local function pull(inv, name, count, slot)
	local n = good_count(count)
	if not n then
		return nil, "invalid_amount"
	end
	if slot then
		local item = inv.items[slot]
		if not item or item.name ~= name or item.count < n then
			return nil, "not_enough_items"
		end
		take(inv, slot, n)
	else
		if type(name) ~= "string" or Inventory.count(inv, name) < n then
			return nil, "not_enough_items"
		end
		for s = inv.slots, 1, -1 do
			local item = inv.items[s]
			if item and item.name == name and n > 0 then
				local part = math.min(n, item.count)
				take(inv, s, part)
				n -= part
			end
		end
		-- Slots beyond the present size, from a time when it was bigger.
		for s, item in Core.copy(inv.items) do
			if item.name == name and n > 0 then
				local part = math.min(n, item.count)
				take(inv, s, part)
				n -= part
			end
		end
	end
	return true
end

-- Takes `count` of an item, from `slot` only if given.
function Inventory.remove(inv, name, count, slot)
	local ok, why = pull(inv, name, count, slot)
	if ok then
		changed(inv)
	end
	return ok, why
end

-- Some things out and others in, all or nothing: what leaves makes room for what comes.
-- takes = {{name, count, slot?}}, gives = {{name, count, metadata?}}.
function Inventory.exchange(inv, takes, gives)
	local trial = { slots = inv.slots, maxWeight = inv.maxWeight, items = Core.copy(inv.items) }
	for _, entry in takes do
		local ok, why = pull(trial, entry.name, entry.count, entry.slot)
		if not ok then
			return nil, why
		end
	end
	for _, entry in gives do
		local n = good_count(entry.count)
		if not n then
			return nil, "invalid_amount"
		end
		if not good_metadata(entry.metadata) then
			return nil, "invalid_metadata"
		end
		local metadata = entry.metadata
		if metadata and next(metadata) == nil then
			metadata = nil
		end
		local steps, why = plan(trial, entry.name, n, metadata)
		if not steps then
			return nil, why
		end
		place(trial, entry.name, steps)
	end
	inv.items = trial.items
	changed(inv)
	return true
end

-- Moves part or all of a slot, within one inventory or to another. Onto a
-- different item: the two change places, if both fit.
local function move(from, from_slot, to, to_slot, count)
	local item = type(from_slot) == "number" and from.items[from_slot]
	if not item then
		return nil, "not_enough_items"
	end
	local n = good_count(count or item.count)
	if not n or n > item.count then
		return nil, "invalid_amount"
	end
	local target = type(to_slot) == "number" and XEL.int(to_slot, 1, to.slots)
	if not target or (from == to and from_slot == target) then
		return nil, "no_room"
	end
	local def = definition(item.name)
	if not def then
		return nil, "unknown_item"
	end
	local there = to.items[target]
	local merge = there ~= nil and def.stack and there.name == item.name and Core.same(there.metadata, item.metadata)
	if there and not merge then
		if n ~= item.count then
			return nil, "no_room"
		end
		if from ~= to then
			local other = definition(there.name)
			local mine, theirs = def.weight * item.count, (other and other.weight or 0) * there.count
			if
				Inventory.weight(to) - theirs + mine > to.maxWeight
				or Inventory.weight(from) - mine + theirs > from.maxWeight
			then
				return nil, "too_heavy"
			end
		end
		from.items[from_slot], to.items[target] = there, item
	else
		if from ~= to and Inventory.weight(to) + def.weight * n > to.maxWeight then
			return nil, "too_heavy"
		end
		take(from, from_slot, n)
		if merge then
			there.count += n
		else
			to.items[target] = { name = item.name, count = n, metadata = item.metadata }
		end
	end
	changed(from)
	if from ~= to then
		changed(to)
	end
	return true
end

function Inventory.move(...)
	return Core.db.atomic(move, ...)
end

-- To the first place that takes it, whole or not at all.
local function give(from, slot, to, count)
	local item = type(slot) == "number" and from.items[slot]
	local n = item and good_count(count or item.count)
	if not item or not n or n > item.count then
		return nil, "not_enough_items"
	end
	local steps, why = plan(to, item.name, n, item.metadata)
	if not steps then
		return nil, why
	end
	local name = item.name
	take(from, slot, n)
	place(to, name, steps)
	changed(from)
	changed(to)
	return true
end

function Inventory.give(...)
	return Core.db.atomic(give, ...)
end

-- By name, from whichever slots have it, each with its own metadata.
function Inventory.transfer(from, to, name: any, count: any)
	local n = good_count(count)
	if not n then
		return nil, "invalid_amount"
	end
	if type(name) ~= "string" or Inventory.count(from, name) < n then
		return nil, "not_enough_items"
	end
	local list, left = {}, n
	for slot = 1, from.slots do
		local item = from.items[slot]
		if item and item.name == name and left > 0 then
			local part = math.min(left, item.count)
			table.insert(list, { name = name, count = part, metadata = item.metadata, slot = slot })
			left -= part
		end
	end
	if left > 0 then
		return nil, "not_enough_items"
	end
	return Core.db.atomic(function()
		return Inventory.addAll(to, list, function()
			for _, part in list do
				take(from, part.slot, part.count)
			end
			changed(from)
			return true
		end)
	end)
end

function Inventory.setMetadata(inv, slot, metadata)
	local item = type(slot) == "number" and inv.items[slot]
	if not item then
		return nil, "not_enough_items"
	end
	if not good_metadata(metadata) then
		return nil, "invalid_metadata"
	end
	item.metadata = metadata
	changed(inv)
	return true
end

function Inventory.clear(inv)
	table.clear(inv.items)
	changed(inv)
	return true
end

-- Waits. The inventory `id`, from memory or the database. A character's
-- pockets ("player:<citizen id>") are loaded with the character.
function Inventory.acquire(id: string, options)
	local inv = open[id] or alive[id]
	open[id] = inv
	if inv then
		inv.usedAt = now()
		if options and not inv.owner then
			inv.label = options.label or inv.label
			inv.slots = options.slots or inv.slots
			inv.maxWeight = options.maxWeight or inv.maxWeight
		end
		return inv
	end
	if loading[id] then
		return XEL.await(function(resolve)
			table.insert(loading[id], resolve)
		end)
	end
	local waiting = {}
	loading[id] = waiting
	local text, why = Core.db.scalar("SELECT items FROM xel_inventories WHERE id = ?", { id })
	if not why then
		inv = new(id, options or {})
		fill(inv, text)
		open[id], alive[id] = inv, inv
	end
	loading[id] = nil
	for _, resolve in waiting do
		resolve(inv, why)
	end
	return inv, why
end

function Inventory.drop(id: string)
	open[id] = nil
end

-- What the player has on screen: their pockets, and `other` beside them.
function Inventory.show(source: number)
	local s = Core.sessions[source]
	if not s or not s.character or not s.looking then
		return
	end
	local near = {}
	for _, p in XEL.nearbyPlayers(source, Config.money.giveDistance) do
		table.insert(near, { id = p.source, name = p.fullname })
	end
	net.emit(source, "xel:client:inventory", {
		open = true,
		player = Inventory.public(s.character.inventory),
		other = s.looking.other and Inventory.public(s.looking.other) or nil,
		nearby = near,
	})
end

function Inventory.open(source: number, other)
	local s = Core.sessions[source]
	if not s or not s.character then
		return nil, "offline"
	end
	Inventory.close(source, true)
	s.looking = { other = other }
	s.character.inventory.viewers[source] = true
	if other then
		other.viewers[source] = true
		s.looking.at = player(source) and player(source).pos
	end
	Inventory.show(source)
	return true
end

function Inventory.close(source: number, quiet: boolean?)
	local s = Core.sessions[source]
	if not s or not s.looking then
		return
	end
	local other = s.looking.other
	s.looking = nil
	if s.character then
		s.character.inventory.viewers[source] = nil
	end
	if other then
		other.viewers[source] = nil
	end
	if not quiet then
		net.emit(source, "xel:client:inventory", { open = false })
	end
end

-- Stashes nobody has touched for a while leave memory; they are in the database.
function Inventory.sweep()
	local t = now()
	local gone = {}
	for id, inv in open do
		if not inv.owner and next(inv.viewers) == nil and t - inv.usedAt > 600 then
			table.insert(gone, id)
		end
	end
	for _, id in gone do
		open[id] = nil
	end
end

---------------------------------------------------------------------------
-- From players' games. Nothing here is believed: the server has the slots.
---------------------------------------------------------------------------

local function session(source: number)
	local s = Core.sessions[source]
	local meta = s and s.character and s.character.metadata
	if meta and not meta.isDead and not meta.cuffed then
		return s, s.character
	end
	return nil
end

local function refuse(source: number, why: string?)
	if why then
		Core.tell(source, "error." .. why, nil, "error")
	end
	Inventory.show(source)
end

net.on("xel:inv:open", function(source)
	local s = session(source)
	if s and XEL.cooldown(source, "inventory", 0.3) then
		Inventory.open(source, nil)
	end
end)

net.on("xel:inv:close", function(source)
	Inventory.close(source, true)
end)

-- "player" or "other", for this player, as long as they stand where they opened it.
local function side(s, source: number, which: any)
	if which == "player" then
		return s.character.inventory
	end
	local looking = s.looking
	if which ~= "other" or not looking or not looking.other then
		return nil
	end
	local owner = looking.other.owner
	local p = player(source)
	local at = looking.at
	if owner then
		-- Someone's pockets go where they go, and with them when they leave.
		local them = owner.source and player(owner.source)
		at = them and them.pos
		if not at then
			Inventory.close(source)
			return nil
		end
	end
	if at and (not p or XEL.distance(p.pos, at) > 8) then
		Inventory.close(source)
		return nil
	end
	return looking.other
end

net.on("xel:inv:move", function(source, from, from_slot, to, to_slot, count)
	local s = session(source)
	if not s then
		return
	end
	local a, b = side(s, source, from), side(s, source, to)
	if not a or not b then
		return
	end
	local ok, why = Inventory.move(a, from_slot, b, to_slot, count)
	if not ok then
		refuse(source, why)
	elseif a ~= b then
		Core.debug(`inventory: #{source} moved from {a.id} to {b.id}`)
	end
end)

net.on("xel:inv:destroy", function(source, slot, count)
	local s, c = session(source)
	if not s then
		return
	end
	local item = type(slot) == "number" and c.inventory.items[slot]
	if item then
		local ok, why = Inventory.remove(c.inventory, item.name, count, slot)
		if not ok then
			refuse(source, why)
		end
	end
end)

net.on("xel:inv:give", function(source, slot, count, target)
	local s, c = session(source)
	local them = type(target) == "number" and Core.sessions[target]
	local other = them and them.character
	if not s or not other or source == target then
		return
	end
	local mine, theirs = player(source), player(target)
	if not mine or not theirs or mine.zone ~= theirs.zone or XEL.distance(mine.pos, theirs.pos) > Config.money.giveDistance + 1 then
		return refuse(source, "too_far")
	end
	local item = type(slot) == "number" and c.inventory.items[slot]
	if not item then
		return
	end
	local label = (definition(item.name) or { label = item.name }).label
	local n = count or item.count
	local ok, why = Inventory.give(c.inventory, slot, other.inventory, count)
	if not ok then
		return refuse(source, why)
	end
	Core.tell(source, "item.gave", { count = n, item = label, name = other.fullname }, "success")
	Core.tell(target, "item.got", { count = n, item = label, name = c.fullname }, "info")
end)

net.on("xel:inv:use", function(source, slot)
	local s, c = session(source)
	if not s or not XEL.cooldown(source, "use", 0.5) then
		return
	end
	local item = type(slot) == "number" and c.inventory.items[slot]
	local def = item and definition(item.name)
	if not def or not def.usable then
		return
	end
	local use = Core.registry.uses[item.name]
	if use then
		if use.weapon then
			local ok, why = Core.weapons.equip(source, use.weapon)
			if not ok then
				return refuse(source, why)
			end
		end
		if not use.keep then
			Inventory.remove(c.inventory, item.name, 1, slot)
		end
		if use.anim or use.hunger or use.thirst then
			Core.anims.play(source, use.anim or ((use.hunger or 0) >= (use.thirst or 0) and "eat" or "drink"))
		end
		for _, need in { "hunger", "thirst" } do
			if use[need] then
				Core.characters.addMeta(c, need, use[need], 0, 100)
			end
		end
		if use.health then
			net.emit(source, "xel:body:heal")
		end
	end
	emit("xel:itemUsed", source, { name = item.name, slot = slot, count = item.count, metadata = item.metadata })
end)
