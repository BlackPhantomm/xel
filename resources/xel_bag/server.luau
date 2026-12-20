-- Who may take whose bag is worked out here, from where everyone stands and looks. A player's game only says that the
-- key was pressed.

local platform_player = player

local function say(key: string, words): string
	local own = Config.text[XEL.language(Config.locale)] or Config.text.en
	local text = own[key] or Config.text.en[key] or key
	return (text:gsub("{(%w+)}", words or {}))
end

-- The name of the bag they carry, or nil.
local function bag_of(p): string?
	for name in p.items or {} do
		local def = XEL.shared.items[name]
		if def and def.holds and p:hasItem(name) then
			return name
		end
	end
	return nil
end

-- Where they stand on their feet, or nil.
local function stands(p)
	local at = p.source and platform_player(p.source)
	return at and at.pos and type(at.car) ~= "table" and at or nil
end

local function helpless(p): boolean
	if p.metadata.isDead or p.metadata.cuffed then
		return true
	end
	local gesture = call("xel_emotes", "gesture", p.source)
	return type(gesture) == "string" and gesture:sub(1, 7) == "handsup"
end

-- How far in front of who looks `heading` something is: 1 straight ahead, -1 right behind. The game's headings: 0 is
-- north, and they turn left.
local function ahead(heading: any, from, to): number
	local h, x, y = math.rad(tonumber(heading) or 0), to.x - from.x, to.y - from.y
	local d = math.sqrt(x * x + y * y)
	return if d < 0.01 then 1 else (-math.sin(h) * x + math.cos(h) * y) / d
end

-- "helpless", "snatch" or nil, and why not: "away" or "seen".
local function way(thief, victim, reach: number): (string?, string?)
	local a, b = stands(thief), stands(victim)
	if not a or not b or a.zone ~= b.zone or XEL.distance(a.pos, b.pos) > reach then
		return nil, "away"
	elseif Config.helpless and helpless(victim) then
		return "helpless"
	elseif not Config.snatch or ahead(b.heading, b.pos, a.pos) > -0.3 then
		return nil, "seen"
	end
	return "snatch"
end

local function free(p): boolean
	return not p.metadata.isDead and not p.metadata.cuffed
end

---------------------------------------------------------------------------
-- The prompt
---------------------------------------------------------------------------

local offers = {} -- source -> {victim = source, how}
local busy = {} -- source -> true, who takes one now
local spared = {} -- source -> until when nobody can pull at their bag

local function offer(source: number, to)
	local old = offers[source]
	if (old and old.victim) ~= (to and to.victim) or (old and old.how) ~= (to and to.how) then
		net.emit(source, "xel_bag:offer", to and say(if to.how == "snatch" then "pull" else "take") or false)
	end
	offers[source] = to
end

local function look()
	local all = XEL.getPlayers()
	local with = {}
	for _, p in all do
		if bag_of(p) and stands(p) then
			table.insert(with, p)
		end
	end
	for _, p in all do
		local best, least = nil, Config.reach
		local at = #with > 0 and free(p) and not busy[p.source] and stands(p)
		if at then
			for _, victim in with do
				local there = victim ~= p and victim.source ~= p.source and stands(victim)
				local d = there and XEL.distance(at.pos, there.pos)
				-- And they look at them: the key may be for something else in front of them.
				if d and d <= least and ahead(at.heading, at.pos, there.pos) > 0.4 then
					local how = way(p, victim, Config.reach)
					if how and not (how == "snatch" and now() < (spared[victim.source] or 0)) then
						best, least = { victim = victim.source, how = how }, d
					end
				end
			end
		end
		offer(p.source, best)
	end
end
set_interval(400, look)

net.on("xel_bag:hello", function(source)
	offers[source] = nil -- their script was started again: it shows nothing yet
end)

---------------------------------------------------------------------------
-- Taking it
---------------------------------------------------------------------------

local function act(p, clip)
	if p.source and type(clip) == "table" then
		net.emit(p.source, "xel_bag:act", clip[1], clip[2], clip[3])
	end
end

local function take(thief, victim, how: string)
	local name = bag_of(victim)
	if not name then
		return
	elseif bag_of(thief) then
		return thief:notify(say("full"), "warning")
	elseif not XEL.cooldown(thief.source, "xel_bag", Config.pause) then
		return thief:notify(say("soon"), "warning")
	end
	local snatch = how == "snatch"
	if snatch then
		victim:notify(say("warned"), "warning")
	end
	act(thief, if victim.metadata.isDead then Config.searches else Config.takes)
	-- While it lasts, a moment is enough for them to get out of it.
	local why = nil
	local done = thief:progress({
		label = say("taking"),
		ms = if snatch then Config.snatchMs else Config.helplessMs,
		cancel = true,
		stop = function()
			if not victim.source or not free(thief) then
				why = "away"
			else
				local now_, no = way(thief, victim, Config.reach + 0.8)
				why = not now_ and (no or "away") or nil
			end
			return why ~= nil
		end,
	})
	-- Everything may be different now.
	if not thief.source or not victim.source then
		return
	end
	if done and not why then
		local still, no = way(thief, victim, Config.reach + 0.8)
		why = not still and (no or "away") or nil
	end
	if not done or why or not free(thief) then
		if snatch then
			spared[victim.source] = now() + Config.spared
		end
		return thief:notify(say(why or if not done then "stopped" else "failed"), "warning")
	end
	local ok, reason = victim:giveItem(thief, name, 1)
	if not ok then
		return thief:notify(say(if reason == "one_bag" then "full" else "failed"), "error")
	end
	if not victim.metadata.isDead and not victim.metadata.cuffed then
		act(victim, Config.gives)
	end
	thief:notify(say("taken"), "success")
	victim:notify(if snatch then say("lostUnseen") else say("lost", { name = thief.fullname }), "error")
	print(`{thief.fullname} (#{thief.source}) took the bag of {victim.fullname} (#{victim.source}), {how}`)
end

net.on("xel_bag:take", function(source)
	local to = offers[source]
	if not to or busy[source] then
		return
	end
	XEL.thread(function()
		local thief, victim = XEL.getPlayer(source), XEL.getPlayer(to.victim)
		if not thief or not victim or not free(thief) then
			return
		end
		local how = way(thief, victim, Config.reach + 0.5)
		if not how then
			return thief:notify(say("away"), "warning")
		end
		busy[source] = true
		offer(source, nil)
		local ok, problem = pcall(take, thief, victim, how)
		busy[source] = nil
		if not ok then
			print("error: " .. tostring(problem))
		end
	end)
end)

---------------------------------------------------------------------------
-- On the back, where FasterMP can
---------------------------------------------------------------------------

local worn = {} -- source -> {prop, name}
local function wear()
	if type(props) ~= "table" or type(props.attach) ~= "function" or type(Config.back) ~= "table" then
		return
	end
	local seen = {}
	for _, p in XEL.getPlayers() do
		local name = bag_of(p)
		if name then
			seen[p.source] = true
			if not worn[p.source] then
				local called, prop = pcall(props.attach, p.source, Config.back.model, Config.back.bone, Config.back.offset, Config.back.rotation)
				worn[p.source] = called and prop and { prop = prop } or nil
			end
		end
	end
	for source, w in table.clone(worn) do
		if not seen[source] then
			worn[source] = nil
			pcall(props.detach, w.prop)
		end
	end
end
set_interval(1000, wear)

on("player_left", function(p)
	offers[p.id], busy[p.id], spared[p.id], worn[p.id] = nil, nil, nil, nil
end)
