-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- The kinds of step. A kind says which fields it uses and what one action there brings: the engine (rounds.luau) does the
-- rest, the same for all of them: where to go, the key, the bar, the gesture, the tool, the pay, the crew.
--
-- fields: what staff can set. defaults: where they differ from StepFields.
-- missing(step): a word of words.luau when something it can't do without isn't set.
-- pending(round, member, step): whether there is anything left to do for them; without it, the count says.
-- ready(round, member, step, spot): a word and its values when it can't be done now. Asked before the bar and after it.
-- act(round, member, step, spot): what it brings: {take, give, pay, cargo = {name = +n or -n}, said = {word, values}}.
-- Nothing is changed by `act` itself: the engine does it, in one step, if everything fits.

Kinds = {}
KindOrder = { "go", "do", "gather", "turn", "load", "unload", "deliver", "sell" }

local COMMON = { "label", "spots", "map", "pick", "count", "level", "xp", "pay", "perKm", "marker", "markerColour", "markerSize", "by" }
local HAND = { "prompt", "seconds", "gesture", "prop", "tool", "wear" }

local function fields(...)
	local out = table.clone(COMMON)
	for _, list in { ... } do
		for _, key in list do
			table.insert(out, key)
		end
	end
	return out
end

local function item_label(name: string): string
	local item = XEL.shared.items[name]
	return item and item.label or name
end
ItemLabel = item_label

-- "2 x Iron ore, Coal"
function Listed(list): string
	local out = {}
	for i, entry in list do
		out[i] = entry.count > 1 and `{entry.count} x {item_label(entry.name)}` or item_label(entry.name)
	end
	return table.concat(out, ", ")
end

---------------------------------------------------------------------------
-- Going somewhere, doing something
---------------------------------------------------------------------------

-- Being there is enough, on foot or at the wheel. The other kinds are done on foot unless a step says otherwise.
Kinds.go = {
	fields = fields({ "radius" }),
	defaults = { by = "both" },
	auto = true,
	act = function()
		return {}
	end,
}

Kinds["do"] = {
	fields = fields(HAND),
	act = function()
		return {}
	end,
}

---------------------------------------------------------------------------
-- Items out of the ground, and into other items
---------------------------------------------------------------------------

-- One of the draw, by its weight. What needs a higher level isn't in it.
local function drawn(step, level: number)
	local total, can = 0, {}
	for _, entry in step.draw do
		if entry.level <= level then
			total += entry.weight
			table.insert(can, entry)
		end
	end
	local n = math.random() * total
	for _, entry in can do
		n -= entry.weight
		if n < 0 then
			return entry
		end
	end
	return can[#can]
end

Kinds.gather = {
	fields = fields(HAND, { "items", "draw", "stock", "back" }),
	defaults = { pick = "free" },
	missing = function(step)
		return #step.items == 0 and #step.draw == 0 and "noItems" or nil
	end,
	ready = function(round, member, step)
		local first = step.items[1]
		if first and not member.player:canCarry(first.name, first.count) then
			return "noRoom"
		end
		return nil
	end,
	act = function(_, member, step)
		local give = table.clone(step.items)
		if #step.draw > 0 then
			local got = drawn(step, member.level)
			if got and got.name ~= "" then
				table.insert(give, { name = got.name, count = got.count })
			end
		end
		if #give == 0 then
			return { said = { "gotNothing" } }
		end
		return { give = give, said = { "found", { items = Listed(give) } } }
	end,
}

-- The first recipe they have everything for, and how many times, up to the batch.
local function recipe_for(member, step)
	for _, r in step.recipes do
		local times = #r.take > 0 and step.batch or 0
		for _, entry in r.take do
			times = math.min(times, member.player:itemCount(entry.name) // entry.count)
		end
		if times > 0 then
			return r, times
		end
	end
	return nil, 0
end

local function times_of(list, times: number)
	local out = {}
	for i, entry in list do
		out[i] = { name = entry.name, count = entry.count * times }
	end
	return out
end

Kinds.turn = {
	fields = fields(HAND, { "recipes", "batch" }),
	defaults = { pick = "free", seconds = 6 },
	open = true, -- the count is of batches, and 0 is as long as there is something to turn
	missing = function(step)
		for _, r in step.recipes do
			if #r.take == 0 then
				return "noItems" -- something for nothing is a gather, with its limits
			end
		end
		return #step.recipes == 0 and "noRecipes" or nil
	end,
	pending = function(_, member, step)
		return recipe_for(member, step) ~= nil
	end,
	ready = function(_, member, step)
		return not recipe_for(member, step) and "nothingToTurn" or nil
	end,
	act = function(_, member, step)
		local r, times = recipe_for(member, step)
		return { take = times_of(r.take, times), give = times_of(r.give, times), times = times }
	end,
}

---------------------------------------------------------------------------
-- Cargo: counted with the round, for the whole crew. No box is seen: see docs/addons/xel_farm.md
---------------------------------------------------------------------------

local function needs_car(round, member, step): string?
	if step.into == "car" and round.job.car ~= "" and not Rounds.carNear(round, member) then
		return "bringCar"
	end
	return nil
end

local function cargo_of(round, step): number
	return round.cargo[step.cargo] or 0
end

Kinds.load = {
	fields = fields(HAND, { "cargo", "per", "into" }),
	defaults = { pick = "free", count = 1, gesture = "pickup", pay = 0 },
	missing = function(step)
		return step.cargo == "" and "noCargo" or nil
	end,
	ready = needs_car,
	act = function(_, _, step)
		return { cargo = { [step.cargo] = step.per }, said = { "loaded", { cargo = step.cargo, count = step.per } } }
	end,
}

Kinds.unload = {
	fields = fields(HAND, { "cargo", "per", "into" }),
	defaults = { pick = "free", gesture = "putdown" },
	open = true, -- 0 is until nothing is left
	missing = Kinds.load.missing,
	pending = function(round, _, step)
		return cargo_of(round, step) > 0
	end,
	ready = needs_car,
	act = function(round, _, step)
		local n = math.min(step.per, cargo_of(round, step))
		return { cargo = { [step.cargo] = -n }, times = n }
	end,
}

---------------------------------------------------------------------------
-- Delivering
---------------------------------------------------------------------------

local function stock_of(round, member, step): number
	return if step.item ~= "" then member.player:itemCount(step.item) else cargo_of(round, step)
end

Kinds.deliver = {
	fields = fields(HAND, { "cargo", "item", "per", "into", "tip", "limit", "late", "damage" }),
	defaults = { pick = "random", gesture = "putdown", seconds = 3 },
	missing = function(step)
		return step.cargo == "" and step.item == "" and "noCargo" or nil
	end,
	pending = function(round, member, step)
		return stock_of(round, member, step) > 0
	end,
	ready = function(round, member, step)
		if stock_of(round, member, step) <= 0 then
			return "nothingToDeliver"
		end
		return step.item == "" and needs_car(round, member, step) or nil
	end,
	act = function(round, member, step)
		local n = math.min(step.per, stock_of(round, member, step))
		-- The pay is for each one. Late costs a part of it and the tip; a battered vehicle costs a part too.
		local part, tip, said = 1, step.tip, "delivered"
		if step.limit > 0 then
			local left = step.limit - (now() - round.since)
			if left < 0 then
				part, tip, said = 1 - step.late / 100, 0, "deliveredLate"
			else
				tip = math.floor(tip * (0.25 + 0.75 * left / step.limit)) -- the sooner, the more
			end
		end
		if round.object then
			part *= 1 - step.damage / 100 * (1 - round.health)
		end
		return {
			take = step.item ~= "" and { { name = step.item, count = n } } or nil,
			cargo = step.item == "" and { [step.cargo] = -n } or nil,
			times = n,
			part = part,
			tip = tip,
			said = { said, { tip = XEL.money(tip) } },
		}
	end,
}

---------------------------------------------------------------------------
-- Selling. The price of a thing is the same for everyone, at all the places of the step
---------------------------------------------------------------------------

local sold = {} -- job/step/item -> {count, at}: what was sold lately

local function lately(key: string, back: number): number
	local s = sold[key]
	return s and math.max(0, s.count - (now() - s.at) / 60 * back) or 0
end

-- What `count` of them bring now: each one a little less than the one before, never under the least.
local function worth(key: string, price, count: number): number
	local before, sum = lately(key, price.back), 0
	for i = 0, count - 1 do
		sum += math.max(price.min, price.max * (1 - price.drop / 100 * (before + i)))
	end
	return math.floor(sum + 0.001)
end

local function market_key(round, name: string): string
	return `{round.job.id}/{round.step}/{name}`
end

function Kinds.offers(round, member, step)
	local out = {}
	for _, price in step.prices do
		local count = math.min(member.player:itemCount(price.name), 500)
		if count > 0 then
			table.insert(out, { name = price.name, count = count, worth = worth(market_key(round, price.name), price, count), price = price })
		end
	end
	return out
end

-- Before the money moves, so that the next seller sees it; `sign` -1 takes it back.
function Kinds.noteSale(round, offers, sign: number)
	for _, o in offers do
		local key = market_key(round, o.name)
		sold[key] = { count = math.max(0, lately(key, o.price.back) + o.count * sign), at = now() }
	end
end

function Kinds.forgetSales()
	local old = now() - 6 * 3600
	for key, s in table.clone(sold) do
		if s.at < old then
			sold[key] = nil
		end
	end
end

Kinds.sell = {
	fields = fields({ "prompt", "prices" }),
	defaults = { pick = "free" },
	open = true,
	menu = true, -- a list of prices in place of a bar
	missing = function(step)
		return #step.prices == 0 and "noPrices" or nil
	end,
	pending = function(round, member, step)
		return #Kinds.offers(round, member, step) > 0
	end,
	ready = function(round, member, step)
		return #Kinds.offers(round, member, step) == 0 and "nothingToSell" or nil
	end,
}

---------------------------------------------------------------------------
-- Kinds of other resources, and what they can ask: docs/addons/xel_farm.md#for-scripts
---------------------------------------------------------------------------

-- call("xel_farm", "addStepKind", {resource = "my_casino", name = "deal", label = "Deal cards"})
-- Their `farmStep` is called once the bar is full: call("my_casino", "farmStep", {...}) -> true, or false and what to say.
if type(provide) == "function" then
	provide("addStepKind", function(def)
		if type(def) ~= "table" or type(def.resource) ~= "string" or type(def.name) ~= "string" then
			return false
		end
		local name = `{def.resource}:{def.name}`
		if #name > 60 or not name:match("^[%w_-]+:[%w_-]+$") then
			return false
		end
		local own = {}
		for i, f in type(def.fields) == "table" and #def.fields <= 12 and def.fields or {} do
			if type(f) == "table" and type(f.name) == "string" and #f.name <= 30 and table.find({ "text", "number", "check" }, f.type) then
				table.insert(own, { name = f.name, label = tostring(f.label or f.name):sub(1, 60), type = f.type, default = f.default, min = tonumber(f.min), max = tonumber(f.max) or (f.type == "text" and 100 or nil) })
			end
		end
		if not table.find(KindOrder, name) then
			table.insert(KindOrder, name)
		end
		Kinds[name] = {
			fields = fields(HAND),
			resource = def.resource,
			label = tostring(def.label or def.name):sub(1, 60),
			open = def.untilDone == true, -- the count doesn't end the step: their answer {done = true} does
			ownFields = own,
			act = function(round, member, step, spot)
				local ok, more = call(def.resource, "farmStep", {
					kind = def.name, job = round.job.id, step = round.step, round = round.loop, test = round.test,
					source = member.player.source, citizenid = member.player.citizenid, level = member.level,
					spot = { x = spot[1], y = spot[2], z = spot[3] }, own = step.own,
				})
				if ok ~= true then
					return nil, type(more) == "string" and more:sub(1, 200) or nil
				end
				return { done = type(more) == "table" and more.done == true }
			end,
		}
		return true
	end)
	provide("jobs", function()
		local out = {}
		for _, job in Jobs.sorted() do
			table.insert(out, { id = job.id, label = job.label, live = job.live })
		end
		return out
	end)
	provide("round", function(citizenid)
		return Rounds.about(citizenid)
	end)
end
