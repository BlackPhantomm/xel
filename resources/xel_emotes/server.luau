-- The menu of gestures. The list is in emotes.luau; the player's own game plays the one
-- it is told to, and the others see it on their screens.

local platform_player = player -- the platform's own record: {pos, car, ...}
local ORDER = { "attitude", "dance", "ground", "lying", "kneel", "seat", "lean", "smoke", "phone", "workout", "work" }

local function texts()
	return Config.text[XEL.language(Config.locale)] or Config.text.en
end

local function say(key: string, values): string
	return (((texts()[key] or Config.text.en[key]):gsub("{(%w+)}", values or {})))
end

local function group_name(group: string): string
	return texts().groups[group] or Config.text.en.groups[group] or group
end

-- {name, group, place, words, sex?} -> {name, group, dict, male, female, words}
local all, by_name, groups = {}, {}, {}
for _, e in Emotes do
	local name, group, place, words, sex = e[1], e[2], e[3], e[4], e[5]
	if not table.find(Config.hidden, name) and not table.find(Config.hidden, group) then
		local one = { name = name, group = group, place = place, words = words:split(" "), sex = sex }
		table.insert(all, one)
		by_name[name] = one
		groups[group] = groups[group] or {}
		table.insert(groups[group], one)
	end
end

-- "Phone, smoking", in the server's language.
local function label(e): string
	local words = EmoteWords[XEL.language(Config.locale)] or EmoteWords.en
	local parts = {}
	for _, w in e.words do
		if w ~= "" then
			table.insert(parts, words[w] or EmoteWords.en[w] or w)
		end
	end
	if #parts == 0 then
		return say("plain")
	end
	local text = table.concat(parts, ", ")
	local first = utf8.offset(text, 2) or #text + 1
	local letter = text:sub(1, first - 1)
	return (if #letter == 1 then letter:upper() else letter) .. text:sub(first)
end

local recent = {} -- citizen id -> names, the last one first

local function remember(player, name: string)
	if Config.recent < 1 then
		return
	end
	local list = recent[player.citizenid] or {}
	local at = table.find(list, name)
	if at then
		table.remove(list, at)
	end
	table.insert(list, 1, name)
	list[Config.recent + 1] = nil
	recent[player.citizenid] = list
end

-- Nil, or why they can't move about as they like now.
local function hindered(player): string?
	if player.metadata.isDead or player.metadata.cuffed then
		return "busy"
	end
	local p = player.source and platform_player(player.source)
	return p and type(p.car) == "table" and "inCar" or nil
end

local function play(player, e)
	local why = hindered(player)
	if why then
		return player:notify(say(why), "warning")
	end
	-- What the game has for one sex only, everyone plays with that one's clip.
	local sex = e.sex or (player.sex == "f" and "f" or "m")
	local dict = `ambient@scenarios@{e.place}@{sex == "f" and "female" or "male"}_a@average@base`
	net.emit(player.source, "xel_emotes:play", dict, "base")
	remember(player, e.name)
end

local function stop(player)
	net.emit(player.source, "xel_emotes:stop")
end

-- A list of gestures that stays open, so that one can try them in a row.
local function browse(player, title: string, list)
	local at = 1
	while player.source do
		local items = {}
		for i, e in list do
			items[i] = { label = label(e), description = e.name, value = i }
		end
		local choice = player:menu({ title = title, items = items, at = at })
		if not choice then
			return
		end
		at = choice
		play(player, list[choice])
	end
end

local function search(player)
	local form = player:input({ title = say("search"), fields = { { name = "text", label = say("searchLabel"), type = "text", min = 1, max = 30, required = true } } })
	local text = form and XEL.trim(form.text):lower()
	if not text or text == "" then
		return
	end
	local found = {}
	for _, e in all do
		if (e.name .. " " .. label(e):lower() .. " " .. group_name(e.group):lower()):find(text, 1, true) then
			table.insert(found, e)
		end
	end
	if #found == 0 then
		return player:notify(say("nothing"), "warning")
	end
	browse(player, `{say("search")}: {text}`, found)
end

local open = {} -- player numbers with the menu open

local function menu(player)
	local source = player.source
	if open[source] then
		return
	end
	local why = hindered(player)
	if why then
		return player:notify(say(why), "warning")
	end
	open[source] = true
	local at = 1
	while player.source do
		local items = {
			{ label = say("stop"), icon = "cross", value = "stop" },
			{ label = say("search"), icon = "info", value = "search" },
		}
		local last = {}
		for _, name in recent[player.citizenid] or {} do
			table.insert(last, by_name[name])
		end
		if #last > 0 then
			table.insert(items, { label = say("recent"), right = tostring(#last), value = "recent" })
		end
		for _, group in ORDER do
			if groups[group] then
				table.insert(items, { label = group_name(group), right = tostring(#groups[group]), value = group })
			end
		end
		local choice = player:menu({ title = say("title"), items = items, at = at })
		if not choice then
			break
		end
		for i, item in items do
			if item.value == choice then
				at = i
			end
		end
		if choice == "stop" then
			stop(player)
		elseif choice == "search" then
			search(player)
		elseif choice == "recent" then
			browse(player, say("recent"), last)
		else
			browse(player, group_name(choice), groups[choice])
		end
	end
	open[source] = nil
end

XEL.registerCommand("emotes", { help = function() return say("helpMenu") end, playersOnly = true }, function(ctx)
	menu(ctx.player)
end)

XEL.registerCommand("e", {
	help = function() return say("helpPlay") end,
	playersOnly = true,
	args = { { name = "name", type = "string", optional = true, help = "a name of the menu, or stop" } },
}, function(ctx, args)
	if not args.name then
		return menu(ctx.player)
	end
	local name = args.name:lower()
	if name == "stop" then
		return stop(ctx.player)
	end
	if not by_name[name] then
		return ctx.player:notify(say("unknown", { name = args.name:sub(1, 40) }), "error")
	end
	if XEL.cooldown(ctx.source, "emote", 0.5) then
		play(ctx.player, by_name[name])
	end
end)

-- Their game asks for the keys, and says when it can't play anything.
net.on("xel_emotes:hello", function(source, able)
	net.emit(source, "xel_emotes:keys", { menu = Config.menuKey, stop = Config.stopKey })
	if able == false then
		local player = XEL.getPlayer(source)
		if player then
			player:notify(say("old"), "warning")
		end
	end
end)

net.on("xel_emotes:menu", function(source)
	local player = XEL.getPlayer(source)
	if player and XEL.cooldown(source, "emotes", 0.7) then
		XEL.thread(menu, player)
	end
end)

XEL.on("playerUnloaded", function(player, _, source)
	open[source] = nil
	recent[player.citizenid] = nil
end)
XEL.on("playerDown", function(player)
	if player.source then
		stop(player)
	end
end)
