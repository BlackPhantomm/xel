-- Who looks like what. The look is kept with the character, as hashes of this server's own list:
-- what a player's game sends is read through Pieces.checked and never worn as it came.

local able = {} -- player number -> their game can make faces; nil: not heard yet
local choosing = {} -- player number -> {citizenid, fresh}

local function texts()
	return Config.text[XEL.language(Config.locale)] or Config.text.en
end
local function say(key: string): string
	return texts()[key] or Config.text.en[key] or key
end

local function sex_of(player): string
	return player.sex == "f" and "f" or "m"
end
local function same_model(a: any, b: string): boolean
	return type(a) == "string" and a:lower():gsub("^0+", "") == b:lower():gsub("^0+", "")
end
local function ours(player): boolean
	return same_model(player.model, Pieces.model(sex_of(player)))
end

local function wear(player)
	local look = player:getMeta("look")
	if player.source and look and ours(player) then
		local sex = sex_of(player)
		net.emit(player.source, "xel_character:wear", sex, Pieces.checked(sex, look, Config.drop))
	end
end

-- The screen, for a player who is in the city. True, or false and why.
local function open(player, fresh: boolean): (boolean, string?)
	local source = player.source
	if not source or able[source] ~= true then
		return false, "old"
	end
	local sex = sex_of(player)
	if not ours(player) then
		local ok, why = player:setModel(Pieces.model(sex))
		if not ok then
			return false, why
		end
	end
	choosing[source] = { citizenid = player.citizenid, fresh = fresh }
	local words = table.clone(Config.text.en)
	for key, text in texts() do
		words[key] = text
	end
	net.emit(source, "xel_character:open", {
		sex = sex,
		look = Pieces.checked(sex, player:getMeta("look"), Config.drop),
		name = `{player.firstname} {player.lastname}`,
		words = words,
		ready = say(fresh and "ready" or "keep"),
		drop = Config.drop,
	})
	return true
end

local function keep(source, look)
	local player, c = XEL.getPlayer(source), choosing[source]
	if not player or not c or c.citizenid ~= player.citizenid or not XEL.cooldown(source, "face", 1) then
		return
	end
	local sex = sex_of(player)
	local kept = Pieces.checked(sex, look, Config.drop)
	local ok, why = player:setMeta("look", kept)
	if not ok then
		print(`look of {player.citizenid} not saved: {why}`)
		return player:notify(say("failed"), "error")
	end
	choosing[source] = nil
	net.emit(source, "xel_character:close", sex, kept)
	player:notify(say("saved"), "success")
end
net.on("xel_character:done", function(source, look)
	XEL.thread(keep, source, look)
end)

local function begin(player)
	if not player.source or able[player.source] == nil then
		return -- heard of again when their game says hello
	end
	if player:getMeta("look") then
		wear(player)
	elseif Config.onCreate and ours(player) then
		local ok, why = open(player, true)
		if not ok and why == "old" then
			player:notify(say("old"), "warning")
		end
	end
end

-- Their game stands in the city, and can or can't do this.
net.on("xel_character:hello", function(source, can)
	able[source] = can == true
	local player = XEL.getPlayer(source)
	if player and XEL.cooldown(source, "look", 1) then
		XEL.thread(begin, player)
	end
end)
XEL.on("playerUnloaded", function(_, _, source)
	choosing[source] = nil
	net.emit(source, "xel_character:close")
end)
on("player_left", function(p)
	able[p.id], choosing[p.id] = nil, nil
end)

XEL.registerCommand("face", {
	help = function() return say("command") end,
	group = "admin",
	args = { { name = "player", type = "player", optional = true } },
}, function(ctx, args)
	local player = args.player or ctx.player
	local ok, why = false, nil
	if player then
		ok, why = open(player, false)
	end
	if not ok then
		ctx.reply(say(why == "old" and "old" or "failed"))
	end
end)
