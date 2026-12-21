-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- Who is on which frequency, and who hears a line. Only in memory: a radio is off when
-- its owner comes back.
-- A frequency is kept in tenths, 985 for 98.5: whole numbers are equal or they aren't.

local english = Config.text.en

local function say(key: string, values): string
	local text = Config.text[XEL.language(Config.locale)] or english
	return (((text[key] or english[key]):gsub("{(%w+)}", values or {})))
end

local function tenths(n: number): number
	return math.round(n * 10)
end

local function shown(frequency: number): string
	return string.format("%d.%d", frequency // 10, frequency % 10)
end

local LIMITS = { min = shown(tenths(Config.min)), max = shown(tenths(Config.max)) }

-- "98", "98.5" or "98,5", or nil.
local function read(text: string): number?
	local whole, digit = text:match("^(%d+)[.,]?(%d?)$")
	if not whole or #whole > 6 then
		return nil
	end
	local frequency = tonumber(whole) * 10 + (tonumber(digit) or 0)
	return frequency >= tenths(Config.min) and frequency <= tenths(Config.max) and frequency or nil
end

local function may(player, frequency: number): boolean
	local reserved = false
	for _, r in Config.reserved do
		if frequency >= tenths(r.from) and frequency <= tenths(r.to) then
			reserved = true
			local job = player.job
			if (table.find(r.jobs, job.name) or table.find(r.jobs, job.type)) and (job.onDuty or not Config.onDuty) then
				return true
			end
		end
	end
	return not reserved
end

local GREEN = { 143, 214, 168 } -- the name, in the chat

local tuned = {} -- player number -> frequency

-- The frequency they can hear now. Looked at again for every line, whatever the events
-- below have or haven't said yet.
local function hears(player): number?
	local frequency = player.source and tuned[player.source]
	return frequency and player:hasItem(Config.item) and may(player, frequency) and frequency or nil
end

local function able(player): boolean
	if player.metadata.isDead or player.metadata.cuffed then
		player:notify(say("unable"), "error")
		return false
	elseif not player:hasItem(Config.item) then
		player:notify(say("noRadio"), "error")
		return false
	end
	return true
end

local function tune(player, text: string)
	if not able(player) then
		return
	end
	text = XEL.trim(text):lower()
	if text == "off" or text == "" then
		tuned[player.source] = nil
		return player:notify(say("off"))
	end
	local frequency = read(text)
	if not frequency then
		return player:notify(say("wrong", LIMITS), "error")
	elseif not may(player, frequency) then
		return player:notify(say("reserved", { frequency = shown(frequency) }), "error")
	end
	tuned[player.source] = frequency
	player:notify(say("on", { frequency = shown(frequency) }), "success")
end

XEL.registerCommand("radio", {
	help = function() return say("helpRadio") end,
	playersOnly = true,
	args = { { name = "frequency", type = "string", optional = true, help = "such as 98.5, or off" } },
}, function(ctx, args)
	if args.frequency then
		return tune(ctx.player, args.frequency)
	end
	local frequency = hears(ctx.player)
	ctx.player:notify(frequency and say("on", { frequency = shown(frequency) }) or say("isOff"))
end)

XEL.registerUsableItem(Config.item, function(player)
	local frequency = hears(player)
	local form = player:input({
		title = say("title"),
		fields = { { name = "frequency", label = say("field", LIMITS), type = "text", max = 8, default = frequency and shown(frequency) or nil } },
	})
	-- The form may have been open for minutes: tune looks at everything again.
	if form and player.source then
		tune(player, form.frequency or "")
	end
end)

-- What they typed, ready to send. The length is looked at before anything walks it.
local function clean(player, text: string): string?
	if #text <= Config.length * 4 then
		text = XEL.trim((text:gsub("%c", " ")))
		local length = utf8.len(text)
		if length and length <= Config.length then
			return text ~= "" and text or nil
		end
	end
	player:notify(say("tooLong", { max = Config.length }), "error")
	return nil
end

XEL.registerCommand("rt", {
	help = function() return say("helpTalk") end,
	playersOnly = true,
	args = { { name = "text", type = "text", max = Config.length * 4 } },
}, function(ctx, args)
	local player = ctx.player
	if not able(player) then
		return
	end
	local frequency = hears(player)
	if not frequency then
		return player:notify(say("isOff"), "error")
	end
	local text = clean(player, args.text)
	if not text then
		return
	end
	if not XEL.cooldown(player.source, "talk", Config.pause) then
		return player:notify(say("slowDown"), "warning")
	end

	local line = {
		kind = "system",
		author = say(Config.names and "authorName" or "author", { frequency = shown(frequency), name = player.fullname }) .. ":",
		text = text,
		color = GREEN,
	}
	local heard = {}
	for _, other in XEL.getPlayers() do
		if hears(other) == frequency then
			heard[other.source] = true
			net.emit(other.source, "chat:add", line)
		end
	end
	-- Those next to them hear them speak, unless they just heard it on their own radio.
	if Config.aloud > 0 then
		for _, other in XEL.nearbyPlayers(player.source, Config.aloud) do
			if not heard[other.source] then
				net.emit(other.source, "chat:add", { kind = "near", author = player.fullname, author_id = player.source, text = text })
			end
		end
	end
	if Config.log then
		print(`[{shown(frequency)}] #{player.source} {player.fullname}: {text}`)
	end
end)

-- The item is gone, or the frequency isn't theirs any more.
local function check(player)
	local frequency = player.source and tuned[player.source]
	if frequency and not hears(player) then
		tuned[player.source] = nil
		player:notify(say("lost", { frequency = shown(frequency) }), "warning")
	end
end
XEL.on("playerUpdated", function(player, key)
	if key == "items" or key == "job" then
		check(player)
	end
end)

XEL.on("playerUnloaded", function(_, _, source)
	tuned[source] = nil
end)
