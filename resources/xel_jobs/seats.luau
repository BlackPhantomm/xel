-- Putting someone into a vehicle and taking them out, for the police and the ambulance.
-- Only a player's own game can seat them: it is asked, and then the server looks where
-- they are. What their game says about it is only used to stop waiting sooner.

local say = Jobs.say
local record = player -- the platform's player(id): elsewhere `player` is a character
local rule = Config.seat

---------------------------------------------------------------------------
-- Where vehicles are. The server isn't told, but it knows where people sit.
---------------------------------------------------------------------------

local cars = {} -- shared object number -> {pos, zone, moving}
local held = {} -- citizen id -> {object, officer}: cuffed, and put in there by us

local function gone(object): boolean
	return type(car_model) == "function" and car_model(object) == nil
end

local function car_of(player)
	local who = player.source and record(player.source)
	return who and type(who.car) == "table" and who.car.object or nil
end

set_interval(1000, function()
	local seen = {}
	for _, p in players() do
		local object = type(p.car) == "table" and p.car.object
		if object and p.pos and not seen[object] then
			seen[object] = true
			local before = cars[object]
			cars[object] = { pos = p.pos, zone = p.zone, moving = before ~= nil and XEL.distance(before.pos, p.pos) > 2 }
		end
	end
	for object, car in table.clone(cars) do
		if not seen[object] then
			car.moving = false
			if gone(object) then
				cars[object] = nil
			end
		end
	end
	for citizenid, h in table.clone(held) do
		local prisoner = XEL.getPlayerByCitizenId(citizenid)
		if not prisoner or not prisoner.metadata.cuffed then
			held[citizenid] = nil
		elseif car_of(prisoner) ~= h.object then
			held[citizenid] = nil
			h.officer:notify(say("gotAway", { name = prisoner.fullname }), "warning", 8000)
		end
	end
end)

-- The vehicle an officer means: the one they sit in, or the nearest in reach.
local function vehicle_near(officer): number?
	local who = record(officer.source)
	local own = car_of(officer)
	if own or not who or not who.pos then
		return own
	end
	local best, least = nil, rule.reach
	for object, car in cars do
		local d = car.zone == who.zone and XEL.distance(car.pos, who.pos) or math.huge
		if d <= least and not gone(object) then
			best, least = object, d
		end
	end
	return best
end

---------------------------------------------------------------------------
-- Asking a game
---------------------------------------------------------------------------

local answers = {} -- ticket -> {source, why}
local tickets = 0

net.on("xel_jobs:seat", function(source, ticket, why)
	local a = type(ticket) == "number" and answers[ticket]
	if a and a.source == source and type(why) == "string" then
		a.why = why:sub(1, 80)
	end
end)

-- Waits until `there()` or no hope. True, or false and why.
local function ask_game(target, event: string, there, ...): (boolean, string?)
	tickets += 1
	local ticket, a = tickets, { source = target.source, why = nil }
	answers[ticket] = a
	net.emit(target.source, event, ticket, rule.seconds, ...)
	local till, good = now() + rule.seconds + 1, false
	while not good and not a.why and now() < till and Jobs.here(target) do
		XEL.wait(250)
		good = there()
	end
	answers[ticket] = nil
	return good or there(), a.why
end

---------------------------------------------------------------------------
-- What both have in common
---------------------------------------------------------------------------

local function refuse(officer, key: string, target): boolean
	officer:notify(say(key, { name = target.fullname }), "warning")
	return false
end

-- allowed: asked before each wait and after it. Their consent is asked once, of someone
-- who is neither in handcuffs nor down; the police don't ask, they need handcuffs.
local function act(officer, target, texts, allowed, done)
	local medical = officer.job.type == "medical"
	local willing = false
	local function may(): boolean
		if target == officer then
			officer:notify(say("notYourself"), "error")
			return false
		end
		-- Those in a vehicle are further away than someone to handcuff: `allowed` looks.
		if not Jobs.can(officer, medical and "medical" or "law", rule.grade) or not Jobs.here(target) then
			return false
		end
		if not allowed() then
			return false
		end
		local helpless = target.metadata.cuffed or target.metadata.isDead
		return helpless or medical or refuse(officer, "cuffsFirst", target)
	end
	if not may() then
		return
	end
	local name = target.fullname
	local alone = Jobs.once("seat:" .. target.citizenid, function()
		if not (target.metadata.cuffed or target.metadata.isDead) then
			if not XEL.cooldown(officer.source, "seat", 5) then
				return officer:notify(say("slowDown"), "warning")
			end
			officer:notify(say("seatAsked", { name = name }))
			willing = target:confirm(say(texts.ask), say("seatAskText", { name = officer.fullname }))
			if not willing then
				return officer:notify(say("seatRefused", { name = name }), "warning")
			elseif not may() then
				return
			end
		end
		if not officer:progress({ label = say(texts.doing, { name = name }), ms = rule.ms }) then
			return officer:notify(say("stopped"), "warning")
		end
		if not may() then
			return
		elseif not (willing or target.metadata.cuffed or target.metadata.isDead) then
			return refuse(officer, "seatRefused", target) -- free again meanwhile: nobody asked them
		end
		local ok, why = done()
		if ok then
			officer:notify(say(texts.done, { name = name }), "success")
			target:notify(say(texts.told, { name = officer.fullname }))
		elseif Jobs.here(target) then
			local known = { full = "seatFull", missing = "seatMissing" }
			if why and not known[why] then
				print(`{texts.doing}: {why}`)
			end
			officer:notify(say(known[why] or "seatFailed", { name = name }), "error")
		else
			officer:notify(Jobs.why("offline"), "error")
		end
	end)
	if not alone then
		officer:notify(say("somebodyElse"), "warning")
	end
end

---------------------------------------------------------------------------
-- The commands
---------------------------------------------------------------------------

function Jobs.putIn(officer, target)
	local object
	act(officer, target, { ask = "putInAsk", doing = "puttingIn", done = "putIn", told = "youPutIn" }, function()
		if car_of(target) then
			return refuse(officer, "inVehicle", target)
		end
		-- The same one to the end, also when another has stopped nearer meanwhile.
		local near = vehicle_near(officer)
		object = object or near
		local car = object and cars[object]
		local at = officer:position()
		if not car or gone(object) or (car_of(officer) ~= object and XEL.distance(at, car.pos) > rule.reach) then
			return refuse(officer, "noVehicle", target)
		elseif car.moving then
			return refuse(officer, "vehicleMoves", target)
		elseif not table.find(XEL.nearbyPlayers(officer.source, rule.reach), target) then
			officer:notify(say("tooFar"), "error")
			return false
		elseif XEL.distance(target:position(), car.pos) > rule.reach then
			return refuse(officer, "vehicleFar", target)
		end
		return true
	end, function()
		local ok, why = ask_game(target, "xel_jobs:putIn", function()
			return car_of(target) == object
		end, object, Config.seatOrder)
		if ok and target.metadata.cuffed then
			held[target.citizenid] = { object = object, officer = officer }
		end
		return ok, why
	end)
end

XEL.registerCommand("putin", {
	help = function() return say("helpPutIn") end,
	playersOnly = true,
	args = { { name = "player", type = "player" } },
}, function(ctx, args)
	Jobs.putIn(ctx.player, args.player)
end)

function Jobs.takeOut(officer, target)
	act(officer, target, { ask = "takeOutAsk", doing = "takingOut", done = "takenOut", told = "youTakenOut" }, function()
		local object = car_of(target)
		if not table.find(XEL.nearbyPlayers(officer.source, rule.reach), target) then
			officer:notify(say("tooFar"), "error")
			return false
		elseif not object then
			return refuse(officer, "notInVehicle", target)
		elseif cars[object] and cars[object].moving then
			return refuse(officer, "vehicleMoves", target)
		end
		return true
	end, function()
		local before = held[target.citizenid]
		held[target.citizenid] = nil -- not an escape
		local ok, why = ask_game(target, "xel_jobs:takeOut", function()
			return target.source ~= nil and car_of(target) == nil
		end)
		if not ok and before and car_of(target) == before.object then
			held[target.citizenid] = before
		end
		return ok, why
	end)
end

XEL.registerCommand("takeout", {
	help = function() return say("helpTakeOut") end,
	playersOnly = true,
	args = { { name = "player", type = "player" } },
}, function(ctx, args)
	Jobs.takeOut(ctx.player, args.player)
end)
